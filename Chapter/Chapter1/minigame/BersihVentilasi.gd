class_name BersihVentilasi
extends Control
## MINIGAME MEMBERSIHKAN VENTILASI (Bab 1). UI-nya (bar, kotoran, kerak, lap)
## digambar lewat kode, TAPI kipasnya memakai gambar buatan tangan dari scene
## ventilasi (asset/FelixArea/Untitled85_*, 4 frame) — bukan kipas gambar kode.
##
## Tiga tahap, makin "tangan kotor":
##
##   1. BUKA TUTUP — bar hijau bolak-balik (TimingBar yang sudah ada). Tekan E
##      pas di hijau untuk mencongkel baut tutup ventilasi. 3x pas = terbuka.
##      Pas = "BRESHH!" + combo naik; meleset = combo putus, mulai lagi.
##
##   2. ANGKAT KOTORAN — gumpalan sampah (debu, plastik, sisa makanan) menyumbat
##      kisi kipas. Klik-tahan gumpalan, seret ke tempat sampah di kanan.
##      Dilepas di luar tempat sampah = jatuh balik ke kisi.
##
##   3. GOSOK KERAK — sisa kerak menempel di bilah kipas. Tahan klik dan gosok
##      bolak-balik di atas kerak sampai bersih. Kursor jadi lap.
##
## Total ±25 detik kalau lancar. Semua angka di bagian "Angka" di bawah.
##
## Pakai:
##     var mg := BersihVentilasi.new()
##     parent.add_child(mg)
##     mg.start()
##     var hasil: Dictionary = await mg.selesai   # {success, meleset, combo_terbaik}

signal selesai(hasil: Dictionary)
## Satu tekanan di tahap 1 (untuk efek ruangan: kipas & debu).
signal tekanan(pas: bool, combo: int)
signal tahap_berganti(tahap: int)

enum Tahap { BUKA, ANGKAT, GOSOK, BERES }

## Gambar kipas buatan tangan (sama dengan scene ventilasi): 4 frame berputar.
const KIPAS_FRAME := [
	"res://asset/FelixArea/Untitled85_20261128174512.png",
	"res://asset/FelixArea/Untitled85_20261128174442.png",
	"res://asset/FelixArea/Untitled85_20261128174318.png",
	"res://asset/FelixArea/Untitled85_20261128174345.png",
]

# ------------------------------------------------------------------ angka

## Tahap 1: tekanan pas berturut-turut untuk membuka tutup.
const TARGET_BUKA := 3
## Tahap 2: jumlah gumpalan kotoran.
const JUMLAH_KOTORAN := 5
## Tahap 3: jumlah kerak & berapa "gosokan" (px gerak kursor) per kerak.
const JUMLAH_KERAK := 4
const GOSOK_PER_KERAK := 260.0

const WARNA_TEKS := Color(0.92, 0.95, 1.0)
const WARNA_REDUP := Color(0.6, 0.66, 0.82)
const WARNA_HIJAU := Color(0.55, 1.0, 0.7)
const WARNA_MERAH := Color(1.0, 0.55, 0.45)

var tahap: int = Tahap.BUKA
var combo := 0
var combo_terbaik := 0
var meleset := 0

## Font teks papan (Poppins kalau ada). Diisi pemanggil; null = bawaan.
var font: Font = null

# --- tahap 1
var _bar: TimingBar

# --- tahap 2: gumpalan {pos, r, warna, bentuk, aman(bool), seret(bool)}
var _kotoran: Array[Dictionary] = []
var _diseret := -1
var _seret_offset := Vector2.ZERO

# --- tahap 3: kerak {pos, r, sisa(0..1)}
var _kerak: Array[Dictionary] = []
var _menggosok := false
var _mouse_lalu := Vector2.ZERO

var _mouse := Vector2.ZERO
var _t := 0.0
var _getar := 0.0
var _pesan := ""
var _pesan_sisa := 0.0
var _pesan_warna := WARNA_HIJAU
## Percikan kecil (debu/air) {pos, vel, umur, warna}.
var _percik: Array[Dictionary] = []

## Tata letak (dihitung tiap gambar).
var _papan := Rect2()
var _kisi := Rect2()
var _tong := Rect2()
var _rng := RandomNumberGenerator.new()

## Gambar tutup ventilasi tertutup (tahap 1), dari aset yang sudah ada.
const TUTUP_TEX := "res://asset/FelixArea/vent_closed.png"

## Kipas buatan tangan: gambar 4 frame yang diputar bergantian.
var _kipas_tex: Array[Texture2D] = []
var _kipas_frame := 0.0
var _tutup_tex: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func start() -> void:
	_rng.randomize()
	combo = 0
	combo_terbaik = 0
	meleset = 0
	_muat_kipas()
	_layout()
	_mulai_buka()
	show()


## Muat gambar kipas buatan tangan (4 frame). Kalau filenya hilang, daftarnya
## kosong dan _gambar_kisi() memakai gambaran sederhana sebagai cadangan.
func _muat_kipas() -> void:
	if not _kipas_tex.is_empty():
		return
	for p: String in KIPAS_FRAME:
		if ResourceLoader.exists(p):
			_kipas_tex.append(load(p) as Texture2D)
		else:
			push_warning("BersihVentilasi: gambar kipas tidak ada: %s" % p)
	if _tutup_tex == null and ResourceLoader.exists(TUTUP_TEX):
		_tutup_tex = load(TUTUP_TEX) as Texture2D


# ------------------------------------------------------------------ tata letak

func _layout() -> void:
	var vs := size if size.x > 0.0 else get_viewport_rect().size
	var w := minf(vs.x * 0.84, 250.0)
	var h := minf(vs.y * 0.82, 146.0)
	_papan = Rect2((vs - Vector2(w, h)) / 2.0, Vector2(w, h))
	# Kisi ventilasi di kiri-tengah, tempat sampah di kanan.
	# Sisakan ruang di bawah untuk bar hijau tahap 1 + pesan.
	var ks := minf(h - 62.0, 86.0)
	_kisi = Rect2(_papan.position + Vector2(18.0, 30.0), Vector2(ks, ks))
	_tong = Rect2(Vector2(_papan.end.x - 58.0, _papan.position.y + 44.0), Vector2(42.0, 52.0))


# ------------------------------------------------------------------ tahap 1: buka tutup

func _mulai_buka() -> void:
	tahap = Tahap.BUKA
	tahap_berganti.emit(tahap)
	_pasang_bar()


func _pasang_bar() -> void:
	if is_instance_valid(_bar):
		_bar.queue_free()
	_bar = TimingBar.create()
	_bar.action = "interact"
	_bar.ping_pong = true
	_bar.caption = "combo x%d" % combo if combo > 0 else "Tekan E pas di hijau"
	# Makin tinggi combo, makin cepat & sempit (makin menegangkan).
	_bar.pass_time = maxf(1.05 - combo * 0.17, 0.62)
	_bar.good_width = maxf(0.34 - combo * 0.05, 0.2)
	_bar.perfect_width = maxf(0.16 - combo * 0.03, 0.09)
	_bar.zone_center = _rng.randf_range(0.35, 0.72)
	add_child(_bar)
	_bar.size = Vector2(_papan.size.x - 40.0, 10.0)
	_bar.position = Vector2(_papan.position.x + 20.0, _papan.end.y - 26.0)
	if font != null:
		_bar.get_node("%Caption").add_theme_font_override("font", font)
	_bar.start()
	_bar.resolved.connect(_on_tekan, CONNECT_ONE_SHOT)


func _on_tekan(hasil: int) -> void:
	if tahap != Tahap.BUKA:
		return
	if hasil == TimingBar.Result.MISS:
		combo = 0
		meleset += 1
		_getar = 3.0
		_kabar("Yah, meleset! Bautnya balik lagi.", WARNA_MERAH)
		tekanan.emit(false, combo)
	else:
		combo += 1
		combo_terbaik = maxi(combo_terbaik, combo)
		_getar = 1.5
		_semprot(_kisi.get_center(), 10, Color(0.75, 0.68, 0.5))
		_kabar("BRESHH!" if combo < 2 else "BRESHH! x%d" % combo, WARNA_HIJAU)
		tekanan.emit(true, combo)
	if combo >= TARGET_BUKA:
		_bar.queue_free()
		_bar = null
		_kabar("Tutup ventilasi terbuka!", WARNA_HIJAU)
		await get_tree().create_timer(0.6).timeout
		_mulai_angkat()
		return
	await get_tree().create_timer(0.3).timeout
	if tahap == Tahap.BUKA:
		_pasang_bar()


# ------------------------------------------------------------------ tahap 2: angkat kotoran

func _mulai_angkat() -> void:
	tahap = Tahap.ANGKAT
	tahap_berganti.emit(tahap)
	_kotoran.clear()
	var warna := [Color(0.45, 0.36, 0.22), Color(0.55, 0.5, 0.38), Color(0.38, 0.42, 0.3),
		Color(0.62, 0.45, 0.3), Color(0.5, 0.48, 0.52)]
	for i in JUMLAH_KOTORAN:
		var p := _kisi.position + Vector2(
			_rng.randf_range(14.0, _kisi.size.x - 14.0),
			_rng.randf_range(14.0, _kisi.size.y - 14.0))
		_kotoran.append({
			"pos": p, "asal": p, "r": _rng.randf_range(6.5, 9.5),
			"warna": warna[i % warna.size()], "bentuk": _bentuk_acak(),
			"aman": false,
		})


## Lepas gumpalan: masuk tong = aman; di luar = jatuh balik ke kisi.
func _lepas_kotoran() -> void:
	if _diseret < 0:
		return
	var k := _kotoran[_diseret]
	_diseret = -1
	if _tong.grow(4.0).has_point(k["pos"]):
		k["aman"] = true
		k["pos"] = _tong.get_center() + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(4, 14))
		_semprot(_tong.get_center() + Vector2(0, -20), 6, k["warna"])
		var sisa := _sisa_kotoran()
		_kabar("Masuk!" if sisa > 0 else "Kisi bersih dari sampah!", WARNA_HIJAU)
		if sisa == 0:
			await get_tree().create_timer(0.6).timeout
			_mulai_gosok()
	else:
		# Jatuh balik ke tempat asalnya di kisi.
		k["pos"] = k["asal"]
		meleset += 1
		_getar = 2.0
		_kabar("Jatuh lagi! Seret sampai ke tempat sampah.", WARNA_MERAH)


func _sisa_kotoran() -> int:
	var n := 0
	for k in _kotoran:
		if not k["aman"]:
			n += 1
	return n


# ------------------------------------------------------------------ tahap 3: gosok kerak

func _mulai_gosok() -> void:
	tahap = Tahap.GOSOK
	tahap_berganti.emit(tahap)
	_kerak.clear()
	var c := _kisi.get_center()
	for i in JUMLAH_KERAK:
		var sudut := TAU * i / JUMLAH_KERAK + 0.4
		_kerak.append({
			"pos": c + Vector2.from_angle(sudut) * _kisi.size.x * 0.27,
			"r": 11.0, "sisa": 1.0,
		})


func _gosok(dari: Vector2, ke: Vector2) -> void:
	var gerak := dari.distance_to(ke)
	if gerak <= 0.0:
		return
	var kena := false
	for k in _kerak:
		if k["sisa"] <= 0.0:
			continue
		if ke.distance_to(k["pos"]) <= k["r"] + 6.0:
			k["sisa"] = maxf(k["sisa"] - gerak / GOSOK_PER_KERAK, 0.0)
			kena = true
			if _rng.randf() < 0.35:
				_semprot(ke, 1, Color(0.7, 0.85, 1.0, 0.8))
			if k["sisa"] <= 0.0:
				_kabar("Kinclong!", WARNA_HIJAU)
	if kena and _sisa_kerak() == 0:
		_beres()


func _sisa_kerak() -> int:
	var n := 0
	for k in _kerak:
		if k["sisa"] > 0.0:
			n += 1
	return n


func _beres() -> void:
	if tahap == Tahap.BERES:
		return
	tahap = Tahap.BERES
	tahap_berganti.emit(tahap)
	_menggosok = false
	_kabar("Ventilasi bersih!", WARNA_HIJAU)
	await get_tree().create_timer(0.9).timeout
	selesai.emit({"success": true, "meleset": meleset, "combo_terbaik": combo_terbaik})


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var lalu := _mouse
		_mouse = (event as InputEventMouseMotion).position
		if tahap == Tahap.ANGKAT and _diseret >= 0:
			_kotoran[_diseret]["pos"] = _mouse + _seret_offset
		elif tahap == Tahap.GOSOK and _menggosok:
			_gosok(lalu, _mouse)
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	_mouse = mb.position
	match tahap:
		Tahap.ANGKAT:
			if mb.pressed:
				_ambil_kotoran()
			else:
				_lepas_kotoran()
		Tahap.GOSOK:
			_menggosok = mb.pressed


func _ambil_kotoran() -> void:
	var pilih := -1
	var jarak := 14.0
	for i in _kotoran.size():
		var k := _kotoran[i]
		if k["aman"]:
			continue
		var d: float = _mouse.distance_to(k["pos"])
		if d < float(k["r"]) + jarak - 6.0 and d < jarak + 6.0:
			jarak = d
			pilih = i
	if pilih < 0:
		return
	_diseret = pilih
	_seret_offset = _kotoran[pilih]["pos"] - _mouse


# ------------------------------------------------------------------ gambar

func _process(delta: float) -> void:
	_t += delta
	# Kipas berputar: makin lancar pengerjaan tahapnya, makin kencang. Dipakai
	# sebagai frame gambar buatan tangan (4 frame).
	var laju: float = [2.5, 4.0, 8.0, 20.0][tahap]
	_kipas_frame = fmod(_kipas_frame + delta * laju, 4.0)
	_getar = maxf(_getar - delta * 12.0, 0.0)
	_pesan_sisa = maxf(_pesan_sisa - delta, 0.0)
	for p in _percik:
		p["umur"] -= delta
		p["pos"] += p["vel"] * delta
		p["vel"] += Vector2(0.0, 140.0) * delta
	_percik = _percik.filter(func(p: Dictionary) -> bool: return p["umur"] > 0.0)
	queue_redraw()


func _draw() -> void:
	_layout()
	var f: Font = font if font != null else ThemeDB.fallback_font
	var geser := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _getar
	draw_set_transform(geser, 0.0, Vector2.ONE)

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.55))
	draw_rect(_papan, Color(0.07, 0.09, 0.16, 0.95))
	draw_rect(_papan, Color(0.25, 0.32, 0.5), false, 1.0)

	# Judul + langkah.
	var judul: String = ["Langkah 1/3: Buka tutup ventilasi",
		"Langkah 2/3: Angkat kotorannya",
		"Langkah 3/3: Gosok keraknya",
		"Ventilasi bersih!"][tahap]
	draw_string(f, _papan.position + Vector2(10, 14), judul, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, WARNA_TEKS)
	draw_line(_papan.position + Vector2(8, 19), Vector2(_papan.end.x - 8, _papan.position.y + 19),
		Color(0.25, 0.32, 0.5), 1.0)

	_gambar_kisi()
	match tahap:
		Tahap.BUKA:
			_gambar_tutup()
		Tahap.ANGKAT:
			_gambar_tong(f)
			_gambar_kotoran()
		Tahap.GOSOK, Tahap.BERES:
			_gambar_kerak()

	for p in _percik:
		draw_circle(p["pos"], 1.3, Color(p["warna"], clampf(p["umur"] * 2.0, 0.0, 1.0)))

	# Petunjuk di sisi kanan.
	var tips: String = ["", "Klik & tahan sampah, seret ke tempat sampah.",
		"Tahan klik, gosok bolak-balik di atas kerak.", ""][tahap]
	if tips != "":
		var x := _kisi.end.x + 10.0
		var lebar := (_tong.position.x - 8.0 - x) if tahap == Tahap.ANGKAT else (_papan.end.x - 10.0 - x)
		draw_multiline_string(f, Vector2(x, _papan.position.y + 40.0), tips,
			HORIZONTAL_ALIGNMENT_LEFT, lebar, 6, -1, WARNA_REDUP)
	# Hitungan per tahap.
	var hitung := ""
	match tahap:
		Tahap.BUKA: hitung = "Baut terbuka %d/%d" % [combo, TARGET_BUKA]
		Tahap.ANGKAT: hitung = "Sampah %d/%d" % [JUMLAH_KOTORAN - _sisa_kotoran(), JUMLAH_KOTORAN]
		Tahap.GOSOK: hitung = "Kerak %d/%d" % [JUMLAH_KERAK - _sisa_kerak(), JUMLAH_KERAK]
	if hitung != "":
		# Tahap 1: bar hijau ada di bawah, jadi hitungan ditaruh di atas.
		var hy := _papan.position.y + 42.0 if tahap == Tahap.BUKA else _kisi.end.y - 2.0
		draw_string(f, Vector2(_kisi.end.x + 10.0, hy), hitung,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 7, WARNA_TEKS)

	if _pesan_sisa > 0.0:
		var a := minf(_pesan_sisa * 1.5, 1.0)
		var w := f.get_string_size(_pesan, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var y := _papan.end.y - 44.0 if tahap == Tahap.BUKA else _papan.end.y - 10.0
		draw_string(f, Vector2(_papan.get_center().x - w / 2.0, y), _pesan,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(_pesan_warna, a))

	# Lap di kursor saat menggosok.
	if tahap == Tahap.GOSOK:
		var lap := Rect2(_mouse + Vector2(-6, -4), Vector2(12, 8))
		draw_rect(lap, Color(0.85, 0.9, 1.0, 0.9 if _menggosok else 0.55))
		draw_rect(lap, Color(0.4, 0.5, 0.7), false, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Kipas ventilasi: GAMBAR BUATAN TANGAN (4 frame, sama dengan scene
## ventilasi), diputar bergantian. Makin bersih = makin kencang. Saat masih
## kotor, gambarnya diredupkan (kesan berdebu).
func _gambar_kisi() -> void:
	if _kipas_tex.is_empty():
		# Cadangan kalau gambar kipas hilang: kotak gelap saja (tanpa menggambar
		# kipas lewat kode — gambar aslinya yang dipakai).
		draw_rect(_kisi, Color(0.04, 0.05, 0.09))
		draw_rect(_kisi, Color(0.35, 0.42, 0.58), false, 1.5)
		return
	var tex: Texture2D = _kipas_tex[int(_kipas_frame) % _kipas_tex.size()]
	# Makin kotor, makin redup (mengikuti VentFan.gd di ruangan).
	var kotor: float = [1.0, 0.7, 0.35, 0.0][tahap]
	var terang := lerpf(1.0, 0.78, kotor)
	# Pixel art: tanpa penghalusan, sama seperti kipas di scene ventilasi.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect(tex, _kisi, false, Color(terang, terang, terang))


## Tahap 1: tutup ventilasi (gambar yang sudah ada) dengan 3 baut; baut yang
## sudah lepas hilang.
func _gambar_tutup() -> void:
	if _tutup_tex != null:
		draw_texture_rect(_tutup_tex, _kisi, false)
	else:
		draw_rect(_kisi.grow(-2.0), Color(0.3, 0.34, 0.42, 0.85))
	var baut := [_kisi.position + Vector2(8, 8), Vector2(_kisi.end.x - 8, _kisi.position.y + 8),
		Vector2(_kisi.get_center().x, _kisi.end.y - 8)]
	for i in baut.size():
		if i < combo:
			continue
		draw_circle(baut[i], 4.0, Color(0.75, 0.78, 0.85))
		draw_line(baut[i] - Vector2(2.5, 0), baut[i] + Vector2(2.5, 0), Color(0.3, 0.32, 0.38), 1.0)


func _gambar_tong(f: Font) -> void:
	var siap := _diseret >= 0 and _tong.grow(4.0).has_point(_mouse)
	var warna := Color(0.55, 1.0, 0.7) if siap else Color(0.5, 0.58, 0.72)
	draw_rect(_tong, Color(0.12, 0.14, 0.2))
	draw_rect(_tong, warna, false, 1.5)
	draw_rect(Rect2(_tong.position + Vector2(-3, -5), Vector2(_tong.size.x + 6, 5)), warna)
	var w := f.get_string_size("Sampah", HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
	draw_string(f, Vector2(_tong.get_center().x - w / 2.0, _tong.end.y + 9.0), "Sampah",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 6, WARNA_REDUP)
	if _diseret >= 0:
		# Panah lembut ke tong supaya jelas harus ke mana.
		var a: Vector2 = _tong.get_center() + Vector2(0, -34.0 - sin(_t * 5.0) * 2.0)
		draw_colored_polygon(PackedVector2Array([a + Vector2(0, 6), a + Vector2(-4, 0), a + Vector2(4, 0)]),
			Color(0.55, 1.0, 0.7, 0.8))


func _gambar_kotoran() -> void:
	for i in _kotoran.size():
		var k := _kotoran[i]
		var pos: Vector2 = k["pos"]
		var r: float = k["r"]
		var diangkat := i == _diseret
		if diangkat:
			# Bayangan di bawahnya supaya terasa terangkat.
			draw_circle(pos + Vector2(2, 5), r * 0.9, Color(0, 0, 0, 0.35))
			pos += Vector2(0, -3)
		var pts := PackedVector2Array()
		var bentuk: Array = k["bentuk"]
		for j in bentuk.size():
			pts.append(pos + Vector2.from_angle(TAU * j / bentuk.size()) * r * float(bentuk[j]))
		draw_colored_polygon(pts, k["warna"])
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(k["warna"]).darkened(0.4), 1.0)
		draw_circle(pos + Vector2(-r * 0.3, -r * 0.3), r * 0.25, Color(k["warna"]).lightened(0.25))
		# Kotoran yang belum diangkat berkedip pelan di kisi: "ambil aku".
		if not k["aman"] and not diangkat and _diseret < 0:
			var d := 0.5 + 0.5 * sin(_t * 4.0 + i)
			draw_arc(pos, r + 3.0, 0.0, TAU, 16, Color(0.55, 0.9, 1.0, 0.25 + 0.3 * d), 1.0)


func _gambar_kerak() -> void:
	for k in _kerak:
		var sisa: float = k["sisa"]
		if sisa <= 0.0:
			# Bekas kerak berkilau sebentar.
			draw_arc(k["pos"], 6.0, 0.0, TAU, 12, Color(0.8, 1.0, 0.9, 0.35), 1.0)
			continue
		var r: float = k["r"]
		draw_circle(k["pos"], r * (0.55 + 0.45 * sisa), Color(0.3, 0.26, 0.15, 0.4 + 0.5 * sisa))
		draw_circle(k["pos"] + Vector2(2, 1), r * 0.5 * sisa, Color(0.22, 0.2, 0.12, 0.6 * sisa))
		# Cincin kemajuan gosokan.
		draw_arc(k["pos"], r + 3.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - sisa), 20,
			Color(0.55, 1.0, 0.7, 0.8), 1.5)


# ------------------------------------------------------------------ bantuan

func _kabar(teks: String, warna: Color) -> void:
	_pesan = teks
	_pesan_warna = warna
	_pesan_sisa = 1.4


func _semprot(at: Vector2, n: int, warna: Color) -> void:
	for i in n:
		_percik.append({
			"pos": at, "vel": Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-90, -20)),
			"umur": _rng.randf_range(0.35, 0.7), "warna": warna,
		})


func _bentuk_acak() -> Array:
	var out := []
	for j in 7:
		out.append(_rng.randf_range(0.7, 1.15))
	return out
