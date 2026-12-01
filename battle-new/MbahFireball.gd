class_name MbahFireball
extends Node2D
## Bola api Mbah Bagas saat DIISI. Menempel di ujung tongkatnya dan membesar
## dari MBAH_FIREBALL_START_SCALE ke MBAH_FIREBALL_END_SCALE selama `duration`
## detik (waktu dunia, jadi ikut melambat saat slow-mo ultimate). Begitu penuh,
## Mbah Bagas melepaskannya sebagai ArenaProjectile dengan gambar yang sama.
##
## Hanya visual + angka "seberapa penuh". Tidak melukai siapa pun selama diisi.

## 0..1: seberapa jauh pengisian berjalan.
var progress := 0.0
## Lama pengisian penuh (detik waktu dunia).
var duration := 1.9
## Radius bola api penuh (px).
var full_radius := 11.0

var _sprite := Sprite2D.new()
var _t := 0.0


func _init() -> void:
	_sprite.texture = ArenaArt.fireball_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	z_index = 9


func _ready() -> void:
	_apply()


## Maju `dt` detik waktu dunia. Mengembalikan true kalau sudah penuh.
func advance(dt: float) -> bool:
	_t += maxf(dt, 0.0)
	progress = clampf(_t / maxf(duration, 0.01), 0.0, 1.0)
	_apply()
	return progress >= 1.0


## Radius bola sekarang (px).
func current_radius() -> float:
	return full_radius * current_scale()


## Skala bola sekarang (0.2 .. 1.0 dengan angka default).
func current_scale() -> float:
	return lerpf(ArenaConfig.MBAH_FIREBALL_START_SCALE, ArenaConfig.MBAH_FIREBALL_END_SCALE, ease(progress, 0.6))


func _apply() -> void:
	# Gambar bola dipotong rapat; tinggi gambar = diameter bola + ekor api.
	# Skala dihitung supaya DIAMETER bola (sisi pendek potongan) = 2 * radius.
	var tex := _sprite.texture
	if tex == null:
		return
	var side := minf(tex.get_width(), tex.get_height())
	var s := (current_radius() * 2.0) / maxf(side, 1.0)
	_sprite.scale = Vector2(s, s)
	# Berkedip makin terang menjelang penuh: tanda "sebentar lagi lepas".
	var glow := 1.0 + 0.6 * progress * (0.5 + 0.5 * sin(_t * 26.0))
	_sprite.modulate = Color(glow, glow, glow, 0.55 + 0.45 * progress)
