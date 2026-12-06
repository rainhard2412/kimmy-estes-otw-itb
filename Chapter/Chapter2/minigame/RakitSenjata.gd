class_name RakitSenjata
extends Control
## MINIGAME MERAKIT SENJATA (Bab 2) — cetak biru + urutan + ketukan.
##
## Bentuk senjatanya BELUM pasti (gambarnya sedang dibuat teman pemilik), jadi
## minigame ini sengaja tidak terikat pada satu gambar: senjata = daftar BAGIAN
## (lihat `CETAK_BIRU`), tiap bagian cuma nama + kotak di cetak biru + warna.
## Bagian digambar lewat kode sebagai bentuk sederhana. Begitu gambar senjatanya
## jadi, cukup:
##   - ubah daftar bagian di `CETAK_BIRU` (nama, letak, ukuran, urutan), dan
##   - (opsional) isi `tex` tiap bagian dengan potongan gambarnya — kalau ada,
##     gambar itu yang dipakai, bukan bentuk kode.
## Tidak ada kode lain yang perlu diubah.
##
## Jalannya:
##   1. Cetak biru tampil: garis putus-putus tiap slot bagian, BERNOMOR urutan.
##   2. Bagian-bagian berserakan di baki bawah (urutannya diacak).
##   3. Pemain menyeret bagian ke slotnya. HARUS urut: bagian yang belum
##      waktunya ditolak & Felix menegur (`ditegur`), bukan gagal.
##   4. Bagian yang masuk slot harus DIKUNCI: bar timing (TimingBar yang sudah
##      ada) muncul, tekan E pas di hijau. Meleset = coba lagi, tidak gagal.
##   5. Semua terkunci -> senjata menyala, `selesai` dipancarkan.
##
## Cara pakai:
##     var mg := RakitSenjata.new()
##     mg.senjata = "wahana_blade"
##     parent.add_child(mg)
##     mg.start()
##     var hasil: Dictionary = await mg.selesai   # {success, salah_urut, meleset}
##     mg.ditegur.connect(func(teks): ...)         # opsional: dialog Felix

signal selesai(hasil: Dictionary)
## Pemain mencoba bagian yang belum waktunya. `teks` = teguran Felix.
signal ditegur(teks: String)
## Satu bagian berhasil dikunci (indeks urutan, nama).
signal terkunci(urutan: int, nama: String)

## CETAK BIRU SENJATA. Satu-satunya tempat yang perlu diubah saat gambar senjata
## dari teman pemilik sudah jadi.
##
## Tiap senjata:
##   "nama"    nama yang tampil di cetak biru
##   "bagian"  Array, URUT sesuai cara merakitnya (urutan = nomor di slot):
##       "nama"   nama bagian (tampil di baki & teguran Felix)
##       "kotak"  Rect2 slot di cetak biru, dalam pecahan (0..1) area cetak biru
##       "bentuk" "kotak" / "bilah" / "bulat" / "segitiga"  (gambar kode sementara)
##       "warna"  warna bagian
##       "tex"    (opsional) Texture2D bagian — kalau diisi, dipakai menggantikan bentuk
##       "felix"  teguran Felix kalau bagian ini dipasang terlalu cepat
const CETAK_BIRU := {
	"wahana_blade": {
		"nama": "SENJATA WAHANA (prototipe)",
		"bagian": [
			{"nama": "Gagang", "kotak": Rect2(0.04, 0.38, 0.22, 0.24), "bentuk": "kotak",
				"warna": Color(0.55, 0.42, 0.32),
				"felix": "Pegangannya dulu, Bar. Tanpa gagang, mau dipegang pakai apa?"},
			{"nama": "Inti energi", "kotak": Rect2(0.27, 0.3, 0.16, 0.4), "bentuk": "bulat",
				"warna": Color(0.35, 0.9, 1.0),
				"felix": "Inti energi dipasang setelah gagang, tersambung ke tangan WAHANA."},
			{"nama": "Bilah", "kotak": Rect2(0.44, 0.36, 0.48, 0.28), "bentuk": "bilah",
				"warna": Color(0.78, 0.82, 0.92),
				"felix": "Bilahnya nanti, intinya belum terpasang. Bisa menyetrum kamu."},
			{"nama": "Pengunci", "kotak": Rect2(0.25, 0.14, 0.2, 0.16), "bentuk": "segitiga",
				"warna": Color(1.0, 0.72, 0.3),
				"felix": "Pengunci paling akhir, untuk mengunci semuanya supaya tidak lepas."},
		],
	},
}

const WARNA_PAPAN := Color(0.05, 0.09, 0.18, 0.96)
const WARNA_BIRU := Color(0.35, 0.65, 1.0)
const WARNA_TEKS := Color(0.90, 0.93, 1.0)
const WARNA_REDUP := Color(0.55, 0.60, 0.78)

@export var senjata := "wahana_blade"
## Font papan (Poppins kalau ada). Diisi pemanggil.
var font: Font = null

var jalan := false
## Berapa bagian sudah terkunci (= indeks bagian berikutnya yang harus dipasang).
var terpasang := 0
var salah_urut := 0
var meleset := 0

var _data: Dictionary = {}
var _bagian: Array = []
## Posisi tiap bagian di layar (indeks = urutan di cetak biru).
var _pos: Array[Vector2] = []
var _asal: Array[Vector2] = []
var _diseret := -1
var _seret_offset := Vector2.ZERO
var _mouse := Vector2.ZERO
## Bagian yang sudah di slot tapi sedang dikunci (bar timing aktif), -1 = tidak ada.
var _dikunci := -1
var _bar: TimingBar = null
var _papan := Rect2()
var _cetak := Rect2()
var _getar := 0.0
var _pesan := ""
var _pesan_sisa := 0.0
var _nyala := 0.0
var _beres := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func start() -> void:
	_rng.randomize()
	_data = CETAK_BIRU.get(senjata, CETAK_BIRU.values()[0])
	_bagian = _data["bagian"]
	terpasang = 0
	salah_urut = 0
	meleset = 0
	_beres = false
	_dikunci = -1
	_pos.clear()
	_asal.clear()
	for i in _bagian.size():
		_pos.append(Vector2.ZERO)
		_asal.append(Vector2.ZERO)
	_layout()
	# Baki: urutan bagian diacak supaya pemain membaca nomornya, bukan hafal letak.
	var slot_baki: Array[int] = []
	for i in _bagian.size():
		slot_baki.append(i)
	slot_baki.shuffle()
	for i in _bagian.size():
		_asal[i] = _titik_baki(slot_baki[i])
		_pos[i] = _asal[i]
	_pesan = "Pasang sesuai nomor di cetak biru"
	_pesan_sisa = 2.6
	jalan = true
	show()
	queue_redraw()


## Bagian yang harus dipasang berikutnya (indeks), atau -1 kalau sudah semua.
func bagian_berikutnya() -> int:
	return terpasang if terpasang < _bagian.size() else -1


func jumlah_bagian() -> int:
	return _bagian.size()


# ------------------------------------------------------------------ tata letak

func _layout() -> void:
	var vs := size if size.x > 0.0 else get_viewport_rect().size
	var lebar := minf(vs.x * 0.82, 256.0)
	var tinggi := minf(vs.y * 0.88, 156.0)
	_papan = Rect2((vs - Vector2(lebar, tinggi)) / 2.0, Vector2(lebar, tinggi))
	_cetak = Rect2(_papan.position + Vector2(14, 26), Vector2(_papan.size.x - 28.0, _papan.size.y * 0.46))


func _titik_baki(i: int) -> Vector2:
	var n := maxi(_bagian.size(), 1)
	return Vector2(_papan.position.x + _papan.size.x * (float(i) + 0.5) / float(n),
		_papan.end.y - 34.0)


## Kotak slot bagian `i` di layar.
func _slot(i: int) -> Rect2:
	var k: Rect2 = _bagian[i]["kotak"]
	return Rect2(_cetak.position + k.position * _cetak.size, k.size * _cetak.size)


func _ukuran_baki(i: int) -> Vector2:
	# Di baki: ukuran slot diperkecil supaya muat berjajar.
	var s := _slot(i).size
	var skala := minf(1.0, minf(46.0 / maxf(s.x, 1.0), 22.0 / maxf(s.y, 1.0)))
	return s * skala


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if not jalan or _beres:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		if _diseret >= 0:
			_pos[_diseret] = _mouse + _seret_offset
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_mouse = mb.position
		if mb.pressed:
			_ambil()
		else:
			_lepas()


func _ambil() -> void:
	if _dikunci >= 0:
		return   # sedang mengunci: selesaikan dulu
	for i in range(_bagian.size() - 1, -1, -1):
		if i < terpasang:
			continue
		var r := Rect2(_pos[i] - _ukuran_baki(i) / 2.0, _ukuran_baki(i)).grow(4.0)
		if r.has_point(_mouse):
			_diseret = i
			_seret_offset = _pos[i] - _mouse
			return


func _lepas() -> void:
	if _diseret < 0:
		return
	var i := _diseret
	_diseret = -1
	# Slot-slot bisa bertumpuk (mis. gagang & bilah): slot milik bagian ini
	# diperiksa lebih dulu supaya tidak salah dianggap "slot lain".
	var tujuan := -1
	if _slot(i).grow(6.0).has_point(_pos[i]):
		tujuan = i
	else:
		for s in _bagian.size():
			if _slot(s).grow(6.0).has_point(_pos[i]):
				tujuan = s
				break
	if tujuan < 0:
		_pos[i] = _asal[i]
		return
	if tujuan != i:
		# Slot yang salah: bentuknya tidak cocok, kembali ke baki.
		_pos[i] = _asal[i]
		_getar = 3.5
		_pesan = "%s bukan buat slot itu" % _bagian[i]["nama"]
		_pesan_sisa = 1.5
		return
	if i != terpasang:
		# Slot benar tapi BELUM waktunya: Felix menegur.
		salah_urut += 1
		_pos[i] = _asal[i]
		_getar = 2.5
		var teks: String = _bagian[i].get("felix", "Urutannya, Bar. Lihat nomornya.")
		_pesan = "Urutan salah! Pasang nomor %d dulu" % (terpasang + 1)
		_pesan_sisa = 1.8
		ditegur.emit(teks)
		return
	# Benar & urut: bagian masuk slot, lalu harus dikunci.
	_pos[i] = _slot(i).get_center()
	_mulai_kunci(i)


func _mulai_kunci(i: int) -> void:
	_dikunci = i
	_pesan = "Kunci %s: tekan E pas di hijau" % _bagian[i]["nama"]
	_pesan_sisa = 2.0
	_bar = TimingBar.create()
	_bar.action = "interact"
	_bar.ping_pong = true
	_bar.caption = "KUNCI: tekan E pas di hijau"
	# Bagian belakangan sedikit lebih cepat: rasa "makin rumit".
	_bar.pass_time = maxf(1.1 - float(i) * 0.12, 0.7)
	_bar.zone_center = _rng.randf_range(0.35, 0.7)
	add_child(_bar)
	_bar.size = Vector2(_papan.size.x - 40.0, 10.0)
	_bar.position = Vector2(_papan.position.x + 20.0, _papan.end.y - 24.0)
	if font != null:
		_bar.get_node("%Caption").add_theme_font_override("font", font)
	_bar.start()
	var hasil: int = await _bar.resolved
	if not is_inside_tree():
		return
	if is_instance_valid(_bar):
		_bar.queue_free()
	_bar = null
	if hasil == TimingBar.Result.MISS:
		meleset += 1
		_getar = 2.0
		_pesan = "Belum kekunci, coba lagi"
		_pesan_sisa = 1.2
		await get_tree().create_timer(0.35).timeout
		if is_inside_tree() and jalan:
			_mulai_kunci(i)
		return
	_dikunci = -1
	terpasang += 1
	_nyala = 1.0
	_pesan = "%s terkunci!" % _bagian[i]["nama"]
	_pesan_sisa = 1.2
	terkunci.emit(i, String(_bagian[i]["nama"]))
	if terpasang >= _bagian.size():
		_selesai_rakit()


## Dipakai tes: kunci bagian yang sedang menunggu bar timing.
func kunci_sekarang(hasil: int = TimingBar.Result.PERFECT) -> void:
	if _bar != null and is_instance_valid(_bar):
		_bar._finish(hasil)


## Dipakai tes: coba pasang bagian `i` ke slotnya sendiri (seperti diseret).
func coba_pasang(i: int) -> void:
	if i < 0 or i >= _bagian.size():
		return
	_diseret = i
	_pos[i] = _slot(i).get_center()
	_lepas()


func _selesai_rakit() -> void:
	_beres = true
	_pesan = "%s siap dipakai!" % _data["nama"]
	_pesan_sisa = 3.0
	await get_tree().create_timer(1.6).timeout
	jalan = false
	selesai.emit({"success": true, "salah_urut": salah_urut, "meleset": meleset})


# ------------------------------------------------------------------ gambar

func _process(delta: float) -> void:
	if not jalan:
		return
	_getar = maxf(_getar - delta * 14.0, 0.0)
	_pesan_sisa = maxf(_pesan_sisa - delta, 0.0)
	_nyala = maxf(_nyala - delta * 1.4, 0.0)
	queue_redraw()


func _draw() -> void:
	_layout()
	var geser := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _getar
	draw_set_transform(geser, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.6))
	draw_rect(_papan, WARNA_PAPAN)
	draw_rect(_papan, Color(WARNA_BIRU, 0.6), false, 1.0)

	var f: Font = font if font != null else ThemeDB.fallback_font
	draw_string(f, _papan.position + Vector2(10, 14), "CETAK BIRU: %s" % _data.get("nama", "?"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 7, WARNA_TEKS)
	draw_line(_papan.position + Vector2(8, 19), Vector2(_papan.end.x - 8, _papan.position.y + 19),
		Color(WARNA_BIRU, 0.4), 1.0)

	_gambar_kisi()
	for i in _bagian.size():
		_gambar_slot(f, i)
	for i in _bagian.size():
		if i < terpasang or i == _dikunci:
			_gambar_bagian(i, _slot(i), 1.0)
	if _beres:
		_gambar_nyala()
	for i in _bagian.size():
		if i >= terpasang and i != _dikunci:
			var u := _ukuran_baki(i) if _diseret != i else _slot(i).size
			_gambar_bagian(i, Rect2(_pos[i] - u / 2.0, u), 1.0)
			if _diseret != i:
				draw_string(f, _pos[i] + Vector2(-24, u.y / 2.0 + 7.0), _bagian[i]["nama"],
					HORIZONTAL_ALIGNMENT_CENTER, 48, 5, WARNA_REDUP)

	var petunjuk := "Seret bagian ke slotnya, ikuti nomornya" if not _beres else "Selesai!"
	draw_string(f, Vector2(_papan.position.x + 10, _papan.end.y - 6), petunjuk,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 5, WARNA_REDUP)
	draw_string(f, Vector2(_papan.end.x - 60, _papan.end.y - 6),
		"%d/%d terpasang" % [terpasang, _bagian.size()],
		HORIZONTAL_ALIGNMENT_RIGHT, 50, 5, WARNA_REDUP)
	if _pesan_sisa > 0.0:
		var warna := Color(1.0, 0.6, 0.45) if _getar > 0.5 else Color(0.75, 1.0, 0.85)
		draw_string(f, Vector2(_papan.position.x + 10, _cetak.end.y + 9), _pesan,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(warna, minf(_pesan_sisa, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Kisi kertas cetak biru.
func _gambar_kisi() -> void:
	draw_rect(_cetak, Color(0.08, 0.16, 0.32))
	var langkah := 8.0
	var x := _cetak.position.x
	while x < _cetak.end.x:
		draw_line(Vector2(x, _cetak.position.y), Vector2(x, _cetak.end.y), Color(WARNA_BIRU, 0.1), 1.0)
		x += langkah
	var y := _cetak.position.y
	while y < _cetak.end.y:
		draw_line(Vector2(_cetak.position.x, y), Vector2(_cetak.end.x, y), Color(WARNA_BIRU, 0.1), 1.0)
		y += langkah
	draw_rect(_cetak, Color(WARNA_BIRU, 0.5), false, 1.0)


## Slot: garis putus-putus + nomor urut. Slot yang harus diisi sekarang berdenyut.
func _gambar_slot(f: Font, i: int) -> void:
	var r := _slot(i)
	var sekarang := i == terpasang and not _beres
	var warna := Color(WARNA_BIRU, 0.75)
	if sekarang:
		warna = Color(1.0, 0.85, 0.4, 0.6 + 0.35 * sin(Time.get_ticks_msec() / 200.0))
	if i < terpasang:
		warna = Color(0.5, 1.0, 0.7, 0.5)
	_garis_putus(r, warna)
	draw_string(f, r.position + Vector2(2, 7), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, warna)


func _garis_putus(r: Rect2, warna: Color) -> void:
	var sudut := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		var a: Vector2 = sudut[k]
		var b: Vector2 = sudut[(k + 1) % 4]
		var panjang := a.distance_to(b)
		var t := 0.0
		while t < panjang:
			var u := minf(t + 3.0, panjang)
			draw_line(a.lerp(b, t / panjang), a.lerp(b, u / panjang), warna, 1.0)
			t += 5.0


## Satu bagian senjata di kotak `r`. Pakai gambar kalau ada, kalau tidak bentuk kode.
func _gambar_bagian(i: int, r: Rect2, alpha: float) -> void:
	var d: Dictionary = _bagian[i]
	var warna: Color = d.get("warna", Color.WHITE)
	warna.a = alpha
	var tex: Texture2D = d.get("tex", null)
	if tex != null:
		draw_texture_rect(tex, r, false, Color(1, 1, 1, alpha))
		return
	var c := r.get_center()
	match String(d.get("bentuk", "kotak")):
		"bulat":
			var rad := minf(r.size.x, r.size.y) * 0.5
			draw_circle(c, rad, warna)
			draw_circle(c, rad * 0.45, warna.lightened(0.5))
			draw_arc(c, rad, 0.0, TAU, 20, warna.darkened(0.4), 1.0, true)
		"bilah":
			var pts := PackedVector2Array([
				Vector2(r.position.x, r.position.y + r.size.y * 0.2),
				Vector2(r.end.x - r.size.y * 0.6, r.position.y + r.size.y * 0.2),
				Vector2(r.end.x, c.y),
				Vector2(r.end.x - r.size.y * 0.6, r.end.y - r.size.y * 0.2),
				Vector2(r.position.x, r.end.y - r.size.y * 0.2)])
			draw_colored_polygon(pts, warna)
			draw_line(Vector2(r.position.x + 2.0, c.y), Vector2(r.end.x - 4.0, c.y),
				warna.lightened(0.4), 1.0)
		"segitiga":
			var pts := PackedVector2Array([
				Vector2(c.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
			draw_colored_polygon(pts, warna)
		_:
			draw_rect(r, warna)
			for k in 3:
				var x := r.position.x + r.size.x * (float(k) + 1.0) / 4.0
				draw_line(Vector2(x, r.position.y + 2.0), Vector2(x, r.end.y - 2.0),
					warna.darkened(0.35), 1.0)
	draw_rect(r, Color(1, 1, 1, 0.25 * alpha), false, 1.0)


## Senjata jadi: cahaya menyapu sepanjang cetak biru.
func _gambar_nyala() -> void:
	var t := fposmod(Time.get_ticks_msec() / 900.0, 1.0)
	var x := lerpf(_cetak.position.x, _cetak.end.x, t)
	draw_rect(Rect2(Vector2(x - 6.0, _cetak.position.y), Vector2(12.0, _cetak.size.y)),
		Color(0.7, 1.0, 1.0, 0.18))
	draw_rect(_cetak, Color(0.5, 1.0, 0.9, 0.6 + 0.3 * _nyala), false, 2.0)
