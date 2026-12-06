class_name MandateRig
extends PoseAnimator
## Gambar Mandate of Heaven: retakan (6 frame), "Retakan" (lubang pecah), dan
## pupil yang menatap Bara dari dalam lubang. Turunan PoseAnimator (seperti
## TiangRig) supaya kode arena (play, flash, shake, tint) tetap jalan, tapi
## pose tidak dipakai: ArenaEnemy mengatur tampilannya lewat show_crack() /
## show_shatter() / look_at_point(). Pudar = modulate musuhnya.
##
## Pusat semua gambar = center() musuh. Ukuran di layar: ArenaConfig.MANDATE_*.

## portal-crack-open.png: kisi 2x3, 1280x1280 per frame, kiri->kanan, atas->bawah.
const CRACK_CELL := 1280
const CRACK_COLS := 2
const CRACK_FRAMES := 6
## Diameter lingkaran retakan di dalam frame (px texture, diukur di frame 6),
## supaya lingkaran yang tampak = MANDATE_STRIKE_RADIUS.
const CRACK_DIAMETER := 1244.0
## Pupil.png sekanvas dengan Retakan.png (2560x2560) dan pupilnya sudah tepat
## di tengah lubang, jadi posisi diamnya (0,0). Jangkauan geraknya (px texture):
## lubang ~ +-340 x +-330 dikurangi setengah pupil (32 x 138) dan sedikit sisa.
const PUPIL_RANGE := Vector2(290.0, 170.0)

static var _crack_cache: Array[AtlasTexture] = []

var _holder := Node2D.new()
var _crack := Sprite2D.new()
var _shatter := Sprite2D.new()
var _pupil := Sprite2D.new()
var _shake_amt := 0.0


## Potongan satu frame retakan (0..5). Dibuat sekali, dipakai bersama.
static func crack_frame(i: int) -> AtlasTexture:
	if _crack_cache.is_empty():
		for n in CRACK_FRAMES:
			var tex := AtlasTexture.new()
			tex.atlas = ArenaArt.MANDATE_CRACK
			tex.region = Rect2(Vector2(n % CRACK_COLS, n / CRACK_COLS) * CRACK_CELL,
				Vector2(CRACK_CELL, CRACK_CELL))
			tex.filter_clip = true   # jangan mengambil pixel frame sebelah
			_crack_cache.append(tex)
	return _crack_cache[clampi(i, 0, CRACK_FRAMES - 1)]


func _ready() -> void:
	# Diperkecil ~14-27x: linear + mipmap supaya garis retaknya tidak berkedip.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_holder.position = ArenaActor.CENTER_OFFSET   # rig diskala size_scale -> pusat = center()
	_holder.z_index = -2   # di bawah Bara & musuh lain, di atas asteroid (-5)
	add_child(_holder)
	_crack.scale = Vector2.ONE * (2.0 * ArenaConfig.MANDATE_STRIKE_RADIUS / CRACK_DIAMETER)
	# Frame 1-2 aslinya nyaris transparan (alpha ~0.1): dikuatkan supaya terbaca.
	_crack.self_modulate = Color(1.0, 1.0, 1.0, ArenaConfig.MANDATE_CRACK_ALPHA_BOOST)
	_holder.add_child(_crack)
	_shatter.texture = ArenaArt.MANDATE_SHATTER
	_shatter.scale = Vector2.ONE * (ArenaConfig.MANDATE_SHATTER_SIZE / float(_shatter.texture.get_width()))
	_holder.add_child(_shatter)
	_pupil.texture = ArenaArt.MANDATE_PUPIL
	_shatter.add_child(_pupil)
	show_crack(0)


## Tampilkan retakan di frame `i` (0..5).
func show_crack(i: int) -> void:
	_crack.texture = crack_frame(i)
	_crack.visible = true
	_shatter.visible = false


## Retakan pecah: ganti ke lubang pecah, pupil mulai dari tengah.
func show_shatter() -> void:
	_crack.visible = false
	_shatter.visible = true
	_pupil.position = Vector2.ZERO


func is_shatter_shown() -> bool:
	return _shatter.visible


## Frame retakan yang tampak (0..5), -1 kalau retakan tidak tampak.
func crack_index() -> int:
	return _crack_cache.find(_crack.texture) if _crack.visible else -1


## Geser pupil dari posisi diamnya (px texture Retakan). Dipakai tes.
func pupil_offset() -> Vector2:
	return _pupil.position


## Pupil menatap `target` (dunia) tanpa keluar dari lubang: arah = arah Bara,
## jauhnya ke tepi lubang ikut jarak Bara (penuh di MANDATE_PUPIL_REACH).
## Titik tujuan selalu di dalam elips PUPIL_RANGE, dan lerp di antara dua titik
## di dalam elips tetap di dalam, jadi pupil tidak pernah keluar.
func look_at_point(target: Vector2, dt: float) -> void:
	var local := _shatter.to_local(target)
	var want := Vector2.ZERO
	if local.length_squared() > 0.0001:
		var reach := clampf(_shatter.global_position.distance_to(target)
			/ maxf(ArenaConfig.MANDATE_PUPIL_REACH, 1.0), 0.0, 1.0)
		want = local.normalized() * PUPIL_RANGE * reach
	_pupil.position = _pupil.position.lerp(want, 1.0 - exp(-ArenaConfig.MANDATE_PUPIL_FOLLOW * dt))


# ------------------------------------------------------------------ pengganti PoseAnimator

## Tidak ada pose: tampilan diatur langsung oleh ArenaEnemy.
func play(_pose: StringName, _speed := 1.0) -> float:
	return 0.0


func _process(delta: float) -> void:
	if _shake_amt <= 0.0:
		return
	_shake_amt = maxf(_shake_amt - delta * 28.0 * time_scale, 0.0)
	_holder.position = ArenaActor.CENTER_OFFSET + Vector2(
		randf_range(-_shake_amt, _shake_amt), randf_range(-_shake_amt, _shake_amt))


func shake(strength: float) -> void:
	_shake_amt = maxf(_shake_amt, strength)


## Kedip terang sebentar (kena pukul). Hanya lubang pecahnya: itulah badannya.
func flash(color := Color(4.0, 4.0, 4.0), seconds := 0.12) -> void:
	_shatter.modulate = color
	create_tween().tween_property(_shatter, "modulate", Color.WHITE, maxf(seconds, 0.01))


func tint(_color: Color) -> void:
	pass
