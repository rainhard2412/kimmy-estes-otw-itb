class_name CradleChargeStar
extends Node2D
## Bintang yang TERBENTUK di sela telapak A Cradle saat attack_2. Membesar dari
## nol ke CRADLE_BEAM_STAR_RADIUS sambil berputar pelan, sampai penanda
## `fire_star` lewat — lalu A Cradle menembakkannya sebagai sinar (CradleBeam).
## Hanya visual: tidak melukai. Posisinya diatur pemiliknya tiap frame (ikut
## sela telapak yang bergerak).

var _sprite := Sprite2D.new()
var _spin := 0.0
## 0..1 seberapa penuh. Diisi pemilik dari waktu animasi.
var progress := 0.0


func _init() -> void:
	_sprite.texture = ArenaArt.cradle_star_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	z_index = 9


## Maju `dt` detik waktu dunia dengan kemajuan `p` (0..1).
func advance(dt: float, p: float) -> void:
	progress = clampf(p, 0.0, 1.0)
	_spin += dt * 1.4   # berputar PELAN
	_sprite.rotation = _spin
	var tex := _sprite.texture
	var side := minf(tex.get_width(), tex.get_height())
	var r := ArenaConfig.CRADLE_BEAM_STAR_RADIUS * ease(progress, 0.7)
	var k := (r * 10.0) / maxf(side, 1.0)
	_sprite.scale = Vector2(k, k)
	# Makin terang menjelang tembak: tanda "sebentar lagi".
	var glow := 1.0 + 0.8 * progress
	_sprite.modulate = Color(glow, glow, glow, 0.4 + 0.6 * progress)
