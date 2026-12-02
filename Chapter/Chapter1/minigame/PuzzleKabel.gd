class_name PuzzleKabel
extends Control
## MINIGAME KABEL untuk bengkel Bab 1. Digambar seluruhnya lewat kode (tidak
## ada aset baru), jadi tidak ada file scene yang perlu dijaga.
##
## Dua mode, keduanya memakai papan yang sama:
##
##   Mode.COCOK ("tangan nyetrum")
##     Tiga ujung kabel di kiri (merah, biru, hijau) masih menggantung. Tarik
##     tiap kabel ke soket berwarna sama di kanan. Salah warna = kabel memantul
##     balik + percikan + layar bergetar.
##
##   Mode.TUKER ("kaki ketuker")
##     Kabel-kabelnya SUDAH tersambung, tapi ketuker antar soket. Klik kabel
##     yang salah untuk mencabutnya dulu, lalu pasang ke soket yang benar.
##
## Cara pakai (seperti Minigame lain di proyek ini):
##     var mg := PuzzleKabel.new()
##     mg.mode = PuzzleKabel.Mode.COCOK
##     parent.add_child(mg)
##     mg.start()
##     await mg.selesai

signal selesai(hasil: Dictionary)

enum Mode {
	COCOK,   ## kabel menggantung, cocokkan ke soket sewarna
	TUKER,   ## kabel sudah terpasang tapi ketuker: cabut dulu, pasang benar
}

## Warna kabel (juga warna soket pasangannya). Merah, biru, hijau — sesuai naskah.
const WARNA: Array[Color] = [
	Color(0.90, 0.25, 0.25),
	Color(0.30, 0.55, 0.95),
	Color(0.35, 0.85, 0.45),
]
const NAMA_WARNA := ["MERAH", "BIRU", "HIJAU"]

const WARNA_PAPAN := Color(0.07, 0.09, 0.16, 0.94)
const WARNA_GARIS := Color(0.25, 0.32, 0.5)
const WARNA_TEKS := Color(0.90, 0.93, 1.0)
const WARNA_REDUP := Color(0.55, 0.60, 0.78)

@export var mode: Mode = Mode.COCOK
@export var judul := "Perbaiki kabel"
## Font teks papan (Poppins kalau ada). Diisi pemanggil; null = bawaan.
var font: Font = null

var jalan := false
## Soket tempat tiap kabel menancap sekarang; -1 = menggantung (belum/baru dicabut).
var sambungan: Array[int] = []
var salah := 0

## Kabel yang sedang ditarik tangan pemain (-1 = tidak ada).
var _ditarik := -1
var _mouse := Vector2.ZERO
var _getar := 0.0
## Kilau per soket setelah sambungan benar / salah.
var _kilau: Array[float] = [0.0, 0.0, 0.0]
var _kilau_salah: Array[float] = [0.0, 0.0, 0.0]
var _pesan := ""
var _pesan_sisa := 0.0
var _beres := false

## Tata letak papan (dihitung ulang tiap gambar supaya ikut ukuran layar).
var _papan := Rect2()
var _r_kabel := 5.0
var _r_soket := 7.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func start() -> void:
	sambungan.clear()
	salah = 0
	_beres = false
	_ditarik = -1
	match mode:
		Mode.COCOK:
			# Semua ujung kabel masih menggantung.
			for i in WARNA.size():
				sambungan.append(-1)
		Mode.TUKER:
			# Sudah tersambung, tapi ketuker: tidak ada satu pun yang benar.
			sambungan = _acak_ketuker()
	jalan = true
	show()
	queue_redraw()


## Susunan awal mode TUKER: permutasi yang TIDAK punya satu pun kabel benar
## (derangement), supaya pemain memang harus mencabut semuanya.
func _acak_ketuker() -> Array[int]:
	var n := WARNA.size()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var urut: Array[int] = []
	for i in n:
		urut.append(i)
	# n = 3, jadi mengacak sampai dapat derangement selalu cepat.
	for _coba in 50:
		for i in range(n - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := urut[i]
			urut[i] = urut[j]
			urut[j] = tmp
		var aman := true
		for i in n:
			if urut[i] == i:
				aman = false
				break
		if aman:
			return urut
	# Jatuh ke pergeseran satu langkah: pasti tidak ada yang benar.
	var geser: Array[int] = []
	for i in n:
		geser.append((i + 1) % n)
	return geser


# ------------------------------------------------------------------ tata letak

func _layout() -> void:
	var vs := size
	var lebar := minf(vs.x * 0.74, 230.0)
	var tinggi := minf(vs.y * 0.8, 140.0)
	_papan = Rect2((vs - Vector2(lebar, tinggi)) / 2.0, Vector2(lebar, tinggi))


## Tinggi baris kabel ke-`i`: dibagi rata di antara judul (atas) dan
## keterangan (bawah) supaya kabel tidak pernah menimpa teks.
func _baris_y(i: int) -> float:
	var atas := _papan.position.y + 38.0
	var bawah := _papan.end.y - 30.0
	return lerpf(atas, bawah, (i + 0.5) / WARNA.size())


## Titik ujung kabel `i` menempel di sisi kiri papan.
func _pangkal(i: int) -> Vector2:
	return Vector2(_papan.position.x + 20.0, _baris_y(i))


## Titik soket `s` di sisi kanan papan.
func _soket(s: int) -> Vector2:
	return Vector2(_papan.end.x - 20.0, _baris_y(s))


## Ujung kabel `i` sekarang: di tangan pemain, di soketnya, atau menggantung.
func _ujung(i: int) -> Vector2:
	if _ditarik == i:
		return _mouse
	var s := sambungan[i]
	if s >= 0:
		return _soket(s)
	# Menggantung: sedikit ke kanan pangkal, turun seperti kabel lemas.
	return _pangkal(i) + Vector2(26.0, 5.0)


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if not jalan or _beres:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		if _ditarik >= 0:
			queue_redraw()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		_mouse = mb.position
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_mulai_tarik()
		else:
			_lepas_tarik()
		queue_redraw()


## Ambil kabel terdekat dari kursor (dari ujungnya, terpasang atau tidak).
func _mulai_tarik() -> void:
	var pilih := -1
	var jarak := 18.0
	for i in WARNA.size():
		var d := _mouse.distance_to(_ujung(i))
		if d < jarak:
			jarak = d
			pilih = i
	if pilih < 0:
		return
	_ditarik = pilih
	# Mencabut: kabel yang diambil langsung lepas dari soketnya.
	var tadinya := sambungan[pilih]
	sambungan[pilih] = -1
	var kata := "dicabut" if tadinya >= 0 else "diambil"
	_pesan = "Kabel %s %s" % [NAMA_WARNA[pilih], kata]
	_pesan_sisa = 1.4


## Lepas kabel: kalau ujungnya di atas soket, coba sambungkan.
func _lepas_tarik() -> void:
	if _ditarik < 0:
		return
	var i := _ditarik
	_ditarik = -1
	var tujuan := -1
	for s in WARNA.size():
		if _mouse.distance_to(_soket(s)) < 16.0:
			tujuan = s
			break
	if tujuan < 0:
		return   # dilepas di udara: kabel menggantung lagi
	if _terpakai(tujuan, i):
		_pesan = "Soket itu sudah terpakai"
		_pesan_sisa = 1.4
		return
	if tujuan != i:
		# Warna tidak cocok: percikan, getar, kabel memantul balik.
		salah += 1
		_kilau_salah[tujuan] = 1.0
		_getar = 4.0
		_pesan = "Salah soket! Kabel %s bukan ke situ" % NAMA_WARNA[i]
		_pesan_sisa = 1.6
		return
	sambungan[i] = tujuan
	_kilau[tujuan] = 1.0
	_pesan = "Kabel %s tersambung" % NAMA_WARNA[i]
	_pesan_sisa = 1.2
	_cek_beres()


## Soket `s` sudah dipakai kabel lain?
func _terpakai(s: int, kecuali: int) -> bool:
	for i in sambungan.size():
		if i != kecuali and sambungan[i] == s:
			return true
	return false


func _cek_beres() -> void:
	for i in sambungan.size():
		if sambungan[i] != i:
			return
	_beres = true
	_pesan = "Sirkuit normal!"
	_pesan_sisa = 2.0
	_tutup.call_deferred()


func _tutup() -> void:
	await get_tree().create_timer(0.7).timeout
	jalan = false
	selesai.emit({"success": true, "salah": salah})


# ------------------------------------------------------------------ gambar

func _process(delta: float) -> void:
	if not jalan:
		return
	_getar = maxf(_getar - delta * 14.0, 0.0)
	_pesan_sisa = maxf(_pesan_sisa - delta, 0.0)
	for i in _kilau.size():
		_kilau[i] = maxf(_kilau[i] - delta * 2.0, 0.0)
		_kilau_salah[i] = maxf(_kilau_salah[i] - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	_layout()
	var geser := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _getar
	draw_set_transform(geser, 0.0, Vector2.ONE)

	# Latar gelap + papan.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.55))
	draw_rect(_papan, WARNA_PAPAN)
	draw_rect(_papan, WARNA_GARIS, false, 1.0)

	var f: Font = font if font != null else ThemeDB.fallback_font
	draw_string(f, _papan.position + Vector2(10, 14), judul,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 7, WARNA_TEKS)
	draw_line(_papan.position + Vector2(8, 19), Vector2(_papan.end.x - 8, _papan.position.y + 19),
		WARNA_GARIS, 1.0)

	# Soket (kanan): cincin berwarna; menyala saat baru tersambung benar.
	for s in WARNA.size():
		var c := _soket(s)
		var warna := WARNA[s]
		if _kilau_salah[s] > 0.0:
			warna = warna.lerp(Color.WHITE, _kilau_salah[s])
		draw_circle(c, _r_soket + 2.0, Color(0.02, 0.03, 0.07))
		draw_arc(c, _r_soket, 0.0, TAU, 20, warna, 2.0, true)
		if _kilau[s] > 0.0:
			draw_arc(c, _r_soket + 3.0 + 4.0 * (1.0 - _kilau[s]), 0.0, TAU, 20,
				Color(warna, _kilau[s]), 1.5, true)
		if sambungan[s] == s:
			draw_circle(c, _r_soket - 2.5, warna)

	# Kabel: garis dari pangkal ke ujungnya sekarang, melengkung sedikit.
	for i in WARNA.size():
		var a := _pangkal(i)
		var b := _ujung(i)
		var warna: Color = WARNA[i]
		var lemas := sambungan[i] < 0 and _ditarik != i
		_gambar_kabel(a, b, warna if not lemas else warna.darkened(0.25))
		# Pangkal kabel di dinding.
		draw_circle(a, _r_kabel + 1.5, Color(0.05, 0.06, 0.12))
		draw_circle(a, _r_kabel, warna)
		# Ujung kabel (steker).
		draw_circle(b, _r_kabel - 0.5, warna.lightened(0.2))
		# Percikan kalau baru salah soket.
		if _getar > 1.0 and _ditarik < 0:
			for k in 3:
				var arah := Vector2.from_angle(randf() * TAU) * randf_range(4.0, 11.0)
				draw_line(b, b + arah, Color(1.0, 0.95, 0.6, 0.8), 1.0)

	# Keterangan & pesan.
	var sudah := 0
	for i in sambungan.size():
		if sambungan[i] == i:
			sudah += 1
	draw_string(f, Vector2(_papan.position.x + 10, _papan.end.y - 18),
		"Tersambung %d/%d" % [sudah, WARNA.size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 6, WARNA_REDUP)
	draw_string(f, Vector2(_papan.position.x + 10, _papan.end.y - 8),
		"Tarik kabel ke soket sewarna" if not _beres else "Beres!",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 6, WARNA_REDUP)
	if _pesan_sisa > 0.0:
		var warna_pesan := Color(1.0, 0.6, 0.45) if _getar > 0.5 else Color(0.75, 1.0, 0.85)
		draw_string(f, Vector2(_papan.position.x + 10, _papan.position.y + 32), _pesan,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(warna_pesan, minf(_pesan_sisa, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Kabel sebagai kurva melengkung ke bawah (seperti kabel sungguhan yang lemas).
func _gambar_kabel(a: Vector2, b: Vector2, warna: Color) -> void:
	var titik := PackedVector2Array()
	var lengkung := minf(a.distance_to(b) * 0.16, 10.0)
	for i in 13:
		var t := float(i) / 12.0
		var p := a.lerp(b, t)
		p.y += sin(t * PI) * lengkung
		titik.append(p)
	draw_polyline(titik, Color(0.02, 0.03, 0.06, 0.8), 4.0)
	draw_polyline(titik, warna, 2.0)
