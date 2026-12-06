class_name TambalLambung
extends Control
## MINIGAME BENAHI LAMBUNG KAPAL (Bab 2). Semua digambar lewat kode — tidak ada
## satu pun file aset baru, dan tidak ada scene yang perlu dijaga.
##
## Dua tahap, satu lubang:
##
##   Tahap 1 — TAMBAL
##     Lambung kapal bolong. Di bawah ada beberapa pelat baja; hanya SATU yang
##     bentuknya pas dengan lubangnya. Seret pelat ke lubang: bentuk salah
##     memantul balik ("pelatnya ga pas!"), bentuk benar menempel.
##
##   Tahap 2 — LAS
##     Pelat sudah menempel tapi belum rapat. Titik las berjalan sendiri
##     mengelilingi tepi pelat; TAHAN klik (atau E) supaya lasnya menyala dan
##     GERAKKAN kursor mengikuti titik itu. Selama kursor dekat titiknya, jahitan
##     las bertambah; kalau jauh atau klik dilepas, jahitan berhenti (dan sedikit
##     berkurang) sambil memercik. Penuh 100% = lubang tertutup rapat.
##
## Sengaja TIDAK bisa gagal total: pemain cuma jadi lebih lama kalau ngawur,
## karena ini bagian cerita, bukan ujian.
##
## Cara pakai (kontrak sama seperti minigame lain di proyek ini):
##     var mg := TambalLambung.new()
##     mg.bentuk_benar = 1         # pelat mana yang pas (0..2); -1 = acak
##     mg.judul = "Lambung sektor 3"
##     parent.add_child(mg)
##     mg.start()
##     var hasil: Dictionary = await mg.selesai   # {success, salah, las_lepas}

signal selesai(hasil: Dictionary)
## Dipancarkan tiap kali pelat dicoba dipasang (benar/salah) — ruangan memakainya
## untuk memercik & menggetarkan kamera.
signal dicoba(benar: bool)
## Dipancarkan saat jahitan las bertambah (0..1), untuk bunyi & efek di ruangan.
signal mengelas(maju: float)

enum Tahap { TAMBAL, LAS, BERES }

## Tiga bentuk pelat: bundar, segitiga, kotak panjang. Lubangnya mengikuti
## bentuk yang benar, jadi pemain memang harus melihat bentuknya.
enum Bentuk { BUNDAR, SEGITIGA, BALOK }

const NAMA_BENTUK := ["BUNDAR", "SEGITIGA", "BALOK"]

const WARNA_PAPAN := Color(0.07, 0.09, 0.16, 0.94)
const WARNA_GARIS := Color(0.25, 0.32, 0.5)
const WARNA_TEKS := Color(0.90, 0.93, 1.0)
const WARNA_REDUP := Color(0.55, 0.60, 0.78)
const WARNA_BAJA := Color(0.52, 0.57, 0.68)
const WARNA_LUAR := Color(0.02, 0.02, 0.05)
const WARNA_LAS := Color(1.0, 0.75, 0.3)

## Jarak kursor ke titik las yang masih dianggap "mengikuti" (pixel layar kecil).
const TOLERANSI_LAS := 11.0
## Kecepatan titik las mengelilingi tepi pelat (putaran per detik).
const PUTARAN_LAS := 0.26
## Pertambahan jahitan per detik saat mengikuti dengan benar.
const LAJU_LAS := 0.34
## Pengurangan jahitan per detik saat klik ditahan tapi kursor jauh.
const LUNTUR_LAS := 0.12

@export var judul := "Tambal lambung kapal"
## Pelat yang pas (indeks Bentuk). -1 = diacak saat start().
@export var bentuk_benar := -1
## Font papan (Poppins kalau ada). Diisi pemanggil.
var font: Font = null

var jalan := false
var tahap: int = Tahap.TAMBAL
## Berapa kali pelat salah dicoba dipasang.
var salah := 0
## Berapa kali jahitan las terputus (kursor lari / klik dilepas di tengah).
var las_lepas := 0
## Jahitan las 0..1.
var las := 0.0

var _papan := Rect2()
var _lubang := Vector2.ZERO
var _r_lubang := 26.0
## Posisi tiap pelat di baki bawah; indeksnya = Bentuk.
var _pelat: Array[Dictionary] = []
var _diseret := -1
var _seret_offset := Vector2.ZERO
var _mouse := Vector2.ZERO
var _tempel := false
var _menekan := false
## Sudut titik las sekarang (radian).
var _sudut_las := -PI / 2.0
var _getar := 0.0
var _pesan := ""
var _pesan_sisa := 0.0
var _kilau := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func start() -> void:
	_rng.randomize()
	if bentuk_benar < 0 or bentuk_benar >= NAMA_BENTUK.size():
		bentuk_benar = _rng.randi() % NAMA_BENTUK.size()
	tahap = Tahap.TAMBAL
	salah = 0
	las_lepas = 0
	las = 0.0
	_tempel = false
	_diseret = -1
	_pesan = "Seret pelat yang bentuknya pas ke lubangnya"
	_pesan_sisa = 2.6
	_pelat.clear()
	for i in NAMA_BENTUK.size():
		_pelat.append({"bentuk": i, "pos": Vector2.ZERO, "asal": Vector2.ZERO})
	jalan = true
	show()
	queue_redraw()


# ------------------------------------------------------------------ tata letak

func _layout() -> void:
	var vs := size if size.x > 0.0 else get_viewport_rect().size
	var lebar := minf(vs.x * 0.78, 244.0)
	var tinggi := minf(vs.y * 0.84, 150.0)
	_papan = Rect2((vs - Vector2(lebar, tinggi)) / 2.0, Vector2(lebar, tinggi))
	# Lubang di tengah-atas papan (bagian "lambung"), baki pelat di bawahnya.
	_lubang = Vector2(_papan.position.x + _papan.size.x * 0.5,
		_papan.position.y + _papan.size.y * 0.42)
	_r_lubang = minf(_papan.size.y * 0.19, 26.0)
	var baki_y := _papan.end.y - 36.0
	for i in _pelat.size():
		var asal := Vector2(
			_papan.position.x + _papan.size.x * (0.26 + 0.24 * float(i)), baki_y)
		_pelat[i]["asal"] = asal
		if _diseret != i and not (_tempel and i == bentuk_benar):
			_pelat[i]["pos"] = asal


## Titik-titik poligon satu bentuk pelat, berpusat di `c` dengan radius `r`.
func _poligon(bentuk: int, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match bentuk:
		Bentuk.BUNDAR:
			for i in 16:
				var a := TAU * float(i) / 16.0
				pts.append(c + Vector2.from_angle(a) * r)
		Bentuk.SEGITIGA:
			for i in 3:
				var a := -PI / 2.0 + TAU * float(i) / 3.0
				pts.append(c + Vector2.from_angle(a) * r * 1.12)
		_:
			var w := r * 1.25
			var h := r * 0.62
			pts.append(c + Vector2(-w, -h))
			pts.append(c + Vector2(w, -h))
			pts.append(c + Vector2(w, h))
			pts.append(c + Vector2(-w, h))
	return pts


## Jarak dari pusat ke tepi bentuk pada sudut `a` (untuk jalur titik las).
func _tepi(bentuk: int, a: float, r: float) -> Vector2:
	var poly := _poligon(bentuk, Vector2.ZERO, r)
	# Potong sinar dari pusat dengan tiap sisi poligon; ambil yang kena.
	var arah := Vector2.from_angle(a)
	var jauh := arah * r * 4.0
	for i in poly.size():
		var p1 := poly[i]
		var p2 := poly[(i + 1) % poly.size()]
		var titik: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, jauh, p1, p2)
		if titik != null:
			return titik
	return arah * r


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if not jalan or tahap == Tahap.BERES:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		if _diseret >= 0:
			_pelat[_diseret]["pos"] = _mouse + _seret_offset
		queue_redraw()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_mouse = mb.position
		_menekan = mb.pressed
		if tahap == Tahap.TAMBAL:
			if mb.pressed:
				_ambil_pelat()
			else:
				_lepas_pelat()
		elif not mb.pressed and las > 0.0 and las < 1.0:
			# Klik dilepas di tengah jahitan: jahitannya terputus.
			las_lepas += 1
			_pesan = "Lasnya lepas. Tahan klik & ikuti titiknya."
			_pesan_sisa = 1.4
		queue_redraw()


## Tombol E juga bisa dipakai untuk mengelas (biar tidak wajib pakai mouse).
func _unhandled_input(event: InputEvent) -> void:
	if not jalan or tahap != Tahap.LAS:
		return
	if event.is_action_pressed("interact"):
		_menekan = true
		get_viewport().set_input_as_handled()
	elif event.is_action_released("interact"):
		_menekan = false
		get_viewport().set_input_as_handled()


func _ambil_pelat() -> void:
	for i in _pelat.size():
		var p: Vector2 = _pelat[i]["pos"]
		if _mouse.distance_to(p) < _r_lubang * 0.8:
			_diseret = i
			_seret_offset = p - _mouse
			return


func _lepas_pelat() -> void:
	if _diseret < 0:
		return
	var i := _diseret
	_diseret = -1
	var p: Vector2 = _pelat[i]["pos"]
	if p.distance_to(_lubang) > _r_lubang * 1.3:
		# Dilepas di udara: pelat kembali ke baki.
		_pelat[i]["pos"] = _pelat[i]["asal"]
		return
	if i != bentuk_benar:
		salah += 1
		_getar = 4.5
		_pelat[i]["pos"] = _pelat[i]["asal"]
		_pesan = "Pelat %s tidak pas di lubang ini!" % NAMA_BENTUK[i]
		_pesan_sisa = 1.6
		dicoba.emit(false)
		return
	# Pas: pelat menempel di lubang, lanjut ke tahap las.
	_pelat[i]["pos"] = _lubang
	_tempel = true
	_kilau = 1.0
	tahap = Tahap.LAS
	_sudut_las = -PI / 2.0
	_pesan = "Pas! Sekarang TAHAN klik dan ikuti titik lasnya."
	_pesan_sisa = 2.8
	dicoba.emit(true)


# ------------------------------------------------------------------ jalan

func _process(delta: float) -> void:
	if not jalan:
		return
	_getar = maxf(_getar - delta * 14.0, 0.0)
	_pesan_sisa = maxf(_pesan_sisa - delta, 0.0)
	_kilau = maxf(_kilau - delta * 1.6, 0.0)
	if tahap == Tahap.LAS:
		_tick_las(delta)
	queue_redraw()


func _tick_las(delta: float) -> void:
	_sudut_las = fposmod(_sudut_las + TAU * PUTARAN_LAS * delta, TAU)
	var titik := _titik_las()
	var dekat := _mouse.distance_to(titik) <= TOLERANSI_LAS
	if not _menekan:
		return
	if dekat:
		var sebelum := las
		las = minf(las + LAJU_LAS * delta, 1.0)
		if floori(las * 10.0) > floori(sebelum * 10.0):
			mengelas.emit(las)
		if las >= 1.0:
			_beres()
	else:
		las = maxf(las - LUNTUR_LAS * delta, 0.0)
		if _pesan_sisa <= 0.0:
			_pesan = "Kursornya jauh dari titik las!"
			_pesan_sisa = 0.8


## Posisi titik las sekarang (layar).
func _titik_las() -> Vector2:
	return _lubang + _tepi(bentuk_benar, _sudut_las, _r_lubang)


func _beres() -> void:
	if tahap == Tahap.BERES:
		return
	tahap = Tahap.BERES
	las = 1.0
	_pesan = "Lambung rapat kembali!"
	_pesan_sisa = 2.0
	_tutup.call_deferred()


func _tutup() -> void:
	await get_tree().create_timer(0.8).timeout
	jalan = false
	selesai.emit({"success": true, "salah": salah, "las_lepas": las_lepas})


# ------------------------------------------------------------------ gambar

func _draw() -> void:
	_layout()
	var geser := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _getar
	draw_set_transform(geser, 0.0, Vector2.ONE)

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.55))
	draw_rect(_papan, WARNA_PAPAN)
	draw_rect(_papan, WARNA_GARIS, false, 1.0)

	var f: Font = font if font != null else ThemeDB.fallback_font
	draw_string(f, _papan.position + Vector2(10, 14), judul,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 7, WARNA_TEKS)
	draw_line(_papan.position + Vector2(8, 19), Vector2(_papan.end.x - 8, _papan.position.y + 19),
		WARNA_GARIS, 1.0)

	_gambar_lambung()
	_gambar_lubang()
	_gambar_pelat()
	if tahap == Tahap.LAS:
		_gambar_las(f)
	_gambar_teks(f)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pelat lambung di sekitar lubang: garis-garis baja + beberapa baut.
func _gambar_lambung() -> void:
	var area := Rect2(_papan.position + Vector2(8, 24),
		Vector2(_papan.size.x - 16.0, _papan.size.y * 0.52))
	draw_rect(area, Color(0.13, 0.15, 0.22))
	for i in 5:
		var y := area.position.y + area.size.y * float(i + 1) / 6.0
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(0.18, 0.21, 0.3), 1.0)
	for i in 6:
		var p := area.position + Vector2(
			area.size.x * (0.08 + 0.168 * float(i)), 5.0)
		draw_circle(p, 1.4, Color(0.3, 0.34, 0.45))
		draw_circle(area.position + Vector2(area.size.x * (0.08 + 0.168 * float(i)),
			area.size.y - 5.0), 1.4, Color(0.3, 0.34, 0.45))
	draw_rect(area, WARNA_GARIS, false, 1.0)


## Lubangnya: bentuk yang benar, hitam (luar angkasa) + bintik bintang.
func _gambar_lubang() -> void:
	var poly := _poligon(bentuk_benar, _lubang, _r_lubang)
	draw_colored_polygon(poly, WARNA_LUAR)
	# Bintang di balik lubang (seed tetap, jadi tidak berkedip acak).
	var rng := RandomNumberGenerator.new()
	rng.seed = 99 + bentuk_benar
	for i in 7:
		var p := _lubang + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * _r_lubang * 0.6
		draw_circle(p, rng.randf_range(0.5, 1.1), Color(0.85, 0.9, 1.0, 0.8))
	# Tepi lubang: logam terkoyak.
	var tepi := poly.duplicate()
	tepi.append(poly[0])
	draw_polyline(tepi, Color(0.75, 0.45, 0.3), 1.6)
	if not _tempel:
		# Denyut merah supaya mata pemain tertarik ke lubangnya.
		var denyut := 0.35 + 0.25 * sin(Time.get_ticks_msec() / 260.0)
		draw_polyline(tepi, Color(1.0, 0.4, 0.3, denyut), 2.6)


func _gambar_pelat() -> void:
	for i in _pelat.size():
		var d := _pelat[i]
		var c: Vector2 = d["pos"]
		var dipakai: bool = _tempel and i == bentuk_benar
		# Saat mengelas, pelat cadangan di baki disingkirkan (bar las di situ).
		if tahap != Tahap.TAMBAL and not dipakai:
			continue
		var r := _r_lubang * (1.0 if dipakai or _diseret == i else 0.6)
		var poly := _poligon(i, c, r)
		var warna := WARNA_BAJA
		if dipakai:
			warna = WARNA_BAJA.lightened(0.12 + 0.3 * _kilau)
		draw_colored_polygon(poly, warna)
		var tepi := poly.duplicate()
		tepi.append(poly[0])
		draw_polyline(tepi, Color(0.75, 0.8, 0.95), 1.0)
		# Baut kecil di tengah pelat.
		draw_circle(c, 1.6, Color(0.3, 0.33, 0.42))
		if not dipakai:
			var f: Font = font if font != null else ThemeDB.fallback_font
			draw_string(f, c + Vector2(-14, r + 6.0), NAMA_BENTUK[i],
				HORIZONTAL_ALIGNMENT_CENTER, 28, 5, WARNA_REDUP)


## Jalur las di tepi pelat: bagian yang sudah dijahit menyala, titik las
## berjalan, dan nyala las kalau pemain sedang menahan klik di tempat yang benar.
func _gambar_las(f: Font) -> void:
	# Jahitan yang sudah selesai: busur dari sudut awal sepanjang `las`.
	var mulai := -PI / 2.0
	var jml := 40
	var jalur := PackedVector2Array()
	for i in jml + 1:
		var a := mulai + TAU * las * float(i) / float(jml)
		jalur.append(_lubang + _tepi(bentuk_benar, a, _r_lubang))
	if jalur.size() >= 2:
		draw_polyline(jalur, Color(WARNA_LAS, 0.9), 2.4)
		draw_polyline(jalur, Color(1.0, 0.95, 0.75, 0.7), 1.0)

	# Titik las yang harus diikuti.
	var titik := _titik_las()
	var dekat := _mouse.distance_to(titik) <= TOLERANSI_LAS
	var warna_titik := Color(1.0, 0.9, 0.5) if (dekat and _menekan) else Color(0.55, 0.85, 1.0)
	draw_circle(titik, TOLERANSI_LAS, Color(warna_titik, 0.12))
	draw_arc(titik, TOLERANSI_LAS, 0.0, TAU, 18, Color(warna_titik, 0.5), 1.0, true)
	draw_circle(titik, 2.6, warna_titik)
	if _menekan and dekat:
		# Nyala & percikan las (digambar, bukan partikel: ini Control).
		for k in 4:
			var arah := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.0, 9.0)
			draw_line(titik, titik + arah, Color(1.0, 0.95, 0.65, 0.85), 1.0)
		draw_circle(titik, 4.5, Color(1.0, 0.95, 0.7, 0.35))

	# Bar kemajuan jahitan.
	var bar := Rect2(Vector2(_papan.position.x + 20.0, _papan.end.y - 40.0),
		Vector2(_papan.size.x - 40.0, 5.0))
	draw_rect(bar, Color(0.1, 0.12, 0.2))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * las, bar.size.y)), WARNA_LAS)
	draw_rect(bar, WARNA_GARIS, false, 1.0)
	draw_string(f, bar.position + Vector2(0, -3), "JAHITAN LAS %d%%" % int(round(las * 100.0)),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 5, WARNA_REDUP)


func _gambar_teks(f: Font) -> void:
	var petunjuk := "Seret pelat yang bentuknya pas ke lubang"
	if tahap == Tahap.LAS:
		petunjuk = "Tahan klik (atau E) & gerakkan kursor mengikuti titik las"
	elif tahap == Tahap.BERES:
		petunjuk = "Beres!"
	draw_string(f, Vector2(_papan.position.x + 10, _papan.end.y - 8), petunjuk,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 6, WARNA_REDUP)
	if _pesan_sisa > 0.0:
		var warna := Color(1.0, 0.6, 0.45) if _getar > 0.5 else Color(0.75, 1.0, 0.85)
		draw_string(f, Vector2(_papan.position.x + 10, _papan.position.y + 32), _pesan,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(warna, minf(_pesan_sisa, 1.0)))
