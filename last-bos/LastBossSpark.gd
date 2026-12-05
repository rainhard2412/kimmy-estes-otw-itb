class_name LastBossSpark
extends Node2D
## PARTIKEL & KILAT kecil untuk ABA-ABA skill (lihat LastBossFx.eye_charge /
## lightning_charge). Dibuat sebagai node yang bergerak sendiri lewat tween,
## BUKAN digambar ulang dari `_draw` tiap frame — itu sebab versi lama terasa
## berat saat banyak efek sekaligus.
##
## Dua bentuk:
##   make()       titik bercahaya kecil (partikel merah yang mengitari Amora)
##   make_bolt()  potongan KILAT, memakai gambar efek milik pemilik di
##                asset/LastBoss/efekSerangan/ (efek1/2/3.png). Gambar itu
##                berupa coretan kilat & bintang; di sini dipilih acak, diputar,
##                dan diwarnai supaya satu sambaran tidak pernah sama.
##
## Warna ditulis di ATAS 1.0 supaya ikut memancar lewat glow (ini SERANGAN /
## aba-aba serangan — lihat LastBossBloom.gd).

## Gambar kilat milik pemilik. efek1 = coretan hitam (dipakai sebagai siluet
## terang lewat modulate), efek2 = mint, efek3 = merah.
const BOLT_TEX := [
	preload("res://asset/LastBoss/efekSerangan/efek1.png"),
	preload("res://asset/LastBoss/efekSerangan/efek2.png"),
	preload("res://asset/LastBoss/efekSerangan/efek3.png"),
]
## Tinggi satu potongan kilat di layar (px) pada skala 1.0. Gambar aslinya
## 2048 px, jadi diperkecil jauh.
const BOLT_HEIGHT := 56.0

var _color := Color.WHITE
var _radius := 2.5


## Titik bercahaya kecil (partikel aba-aba).
static func make(col: Color, radius := 2.5) -> LastBossSpark:
	var s := LastBossSpark.new()
	s._color = col
	s._radius = maxf(radius, 0.5)
	s.z_index = 12
	return s


## Potongan KILAT dari gambar efek pemilik, di `at`, ukuran x`scale_mult`.
## Lahir TIDAK terlihat: LastBossFx yang menyalakannya lewat tween, jadi
## kilatnya muncul mendadak (seperti petir) bukan memudar masuk.
static func make_bolt(at: Vector2, scale_mult := 1.0) -> LastBossSpark:
	var s := LastBossSpark.new()
	s.z_index = 13
	s.global_position = at
	s.visible = false
	var spr := Sprite2D.new()
	var tex: Texture2D = BOLT_TEX[randi() % BOLT_TEX.size()]
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k := BOLT_HEIGHT * maxf(scale_mult, 0.1) / float(maxi(tex.get_height(), 1))
	spr.scale = Vector2(k, k)
	spr.rotation = randf() * TAU
	# Biru-putih menyala (warna petir skill ini), > 1.0 supaya memancar.
	spr.modulate = Color(2.4, 3.0, 3.6, 0.95)
	spr.flip_h = randf() < 0.5
	s.add_child(spr)
	return s


func _draw() -> void:
	if _radius <= 0.0:
		return
	# Titik: inti putih + halo warna. > 1.0 = ikut memancar.
	draw_circle(Vector2.ZERO, _radius * 2.0, Color(_color.r, _color.g, _color.b, 0.28))
	draw_circle(Vector2.ZERO, _radius, Color(_color.r * 1.6, _color.g * 1.6, _color.b * 1.6, 0.95))
	draw_circle(Vector2.ZERO, _radius * 0.45, Color(1.6, 1.5, 1.6, 1.0))
