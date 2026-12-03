class_name Bab1Navigator
extends Node2D
## Penunjuk jalan di lantai untuk ruangan Bab 1.
##
## Dua bentuk, keduanya digambar lewat kode (tidak ada aset baru):
##
##   PENANDA (titik tujuan) — lingkaran cahaya berdenyut + panah kecil di atas
##     tempat yang harus dikerjakan pemain (zona Felix, titik perbaikan tangan/
##     kaki, zona ventilasi). "di sinilah yang harus kamu lakukan."
##
##   JEJAK (ke pintu) — rangkaian titik cahaya tipis di lantai dari Bara menuju
##     tujuan (mis. pintu bengkel). Mengalir ke arah tujuan seperti lampu
##     landasan, jadi pemain tahu harus ke mana tanpa teks.
##
## Dipakai dari skrip ruangan:
##     var nav := Bab1Navigator.new()
##     add_child(nav)
##     nav.ikuti(player)                       # butuh ini untuk jejak
##     nav.tandai(posisi_global)               # satu penanda titik tujuan
##     nav.jejak_ke(posisi_global)             # jejak dari Bara ke tujuan
##     nav.bersihkan()                          # hapus semua

## Warna cahaya penunjuk (biru kehijauan lembut, terbaca di lantai gelap).
const WARNA := Color(0.45, 0.85, 1.0)

## Titik tujuan yang sedang ditandai (global), atau null.
var _penanda: Array[Vector2] = []
## Tujuan jejak di lantai (global), atau null.
var _tujuan_jejak = null
var _pemain: Node2D = null
var _t := 0.0


func _ready() -> void:
	z_index = 3   # di atas lantai, di bawah aktor
	set_notify_transform(false)


func ikuti(pemain: Node2D) -> void:
	_pemain = pemain


## Taruh satu penanda titik tujuan di `global`. Bisa dipanggil beberapa kali
## untuk beberapa titik sekaligus (mis. tangan + kaki WAHANA).
func tandai(global: Vector2) -> void:
	_penanda.append(global)
	queue_redraw()


## Jejak cahaya di lantai dari Bara ke `global`. null = matikan jejak.
func jejak_ke(global) -> void:
	_tujuan_jejak = global
	queue_redraw()


func bersihkan() -> void:
	_penanda.clear()
	_tujuan_jejak = null
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	# Jejak & denyut bergerak terus, jadi perlu gambar ulang tiap frame.
	if not _penanda.is_empty() or _tujuan_jejak != null:
		queue_redraw()


func _draw() -> void:
	# Jejak ke pintu: titik-titik yang mengalir ke tujuan.
	if _tujuan_jejak != null and is_instance_valid(_pemain):
		_gambar_jejak(to_local(_pemain.global_position), to_local(_tujuan_jejak))
	# Penanda titik tujuan: lingkaran denyut + panah.
	for g in _penanda:
		_gambar_penanda(to_local(g))


## Rangkaian titik cahaya dari `a` ke `b`, mengalir ke arah `b`.
func _gambar_jejak(a: Vector2, b: Vector2) -> void:
	var jarak := a.distance_to(b)
	if jarak < 24.0:
		return   # sudah dekat, tidak perlu dituntun
	var arah := (b - a) / jarak
	# Mulai sedikit di depan Bara, berhenti sebelum tepat di tujuan.
	var mulai := 16.0
	var habis := jarak - 14.0
	const JARAK_TITIK := 15.0
	var alir := fmod(_t * 26.0, JARAK_TITIK)   # animasi mengalir
	var d := mulai + alir
	while d < habis:
		var p := a + arah * d
		# Memudar di ujung-ujungnya supaya tidak kaku.
		var tepi := minf(d - mulai, habis - d)
		var a_mod := clampf(tepi / 40.0, 0.0, 1.0)
		# Denyut lembut sepanjang jalur.
		var denyut := 0.6 + 0.4 * sin(_t * 4.0 - d * 0.1)
		var r := 2.2 + denyut
		draw_circle(p, r + 1.5, Color(WARNA, 0.10 * a_mod))
		draw_circle(p, r, Color(WARNA, 0.55 * a_mod * denyut))
		d += JARAK_TITIK


## Lingkaran denyut + panah menunjuk ke bawah, di titik yang harus dikerjakan.
func _gambar_penanda(c: Vector2) -> void:
	var denyut := 0.5 + 0.5 * sin(_t * 3.4)
	# Cincin yang membesar-mengecil di lantai.
	var r := 10.0 + denyut * 4.0
	draw_arc(c, r, 0.0, TAU, 32, Color(WARNA, 0.35 + 0.35 * denyut), 1.6, true)
	draw_arc(c, r * 0.6, 0.0, TAU, 24, Color(WARNA, 0.25 + 0.25 * denyut), 1.2, true)
	draw_circle(c, 2.5, Color(WARNA, 0.8))
	# Panah kecil melayang di atasnya, naik-turun.
	var ay := -20.0 - denyut * 3.0
	var ujung := c + Vector2(0.0, ay)
	var sayap := 4.0
	var pts := PackedVector2Array([
		ujung + Vector2(0.0, 6.0),
		ujung + Vector2(-sayap, 0.0),
		ujung + Vector2(sayap, 0.0),
	])
	draw_colored_polygon(pts, Color(WARNA, 0.5 + 0.4 * denyut))
