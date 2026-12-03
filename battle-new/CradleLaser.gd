class_name CradleLaser
extends Node2D
## Laser attack_6 A Cradle: SATU node untuk seluruh serangan. Garis bidik tipis
## selalu tampak (telegraf), MELEBAR sesaat sebelum tembakan (tell), lalu
## menyala penuh saat ditembak dan surut lagi ke garis tipis. Visualnya
## sepenuhnya shader (CradleLaser.gdshader) pada satu ColorRect, tidak ada
## gambar. Kena-tidaknya BUKAN urusan node ini: tembakannya hitscan, diuji
## sekali dengan CradleBeam.hits() oleh pemiliknya.
##
## Pemilik memanggil tiap frame:
##   aim_at(from, dir)  - pangkal & arah sinar (dunia)
##   tell(p)            - p 0..1: seberapa dekat ke tembakan (0 = istirahat)
##   fire()             - tembak sekarang (menyala, lalu surut sendiri)
##   advance(dt)        - majukan waktu (pakai dt arena supaya ikut hitstop)

## Panjang sinar (px). Cukup untuk keluar arena dari titik mana pun.
const LENGTH := 1400.0
## Tinggi rect = lebar sinar saat menyala x ini, supaya glow-nya muat.
const GLOW_ROOM := 2.2
const SHADER := preload("res://battle-new/CradleLaser.gdshader")

## Setengah lebar sinar saat MENYALA (px) = setengah lebar hitbox-nya.
var half_width := 8.0
## Setengah lebar garis bidik saat istirahat (px).
var rest_half_width := 1.0
## Lama sinar menyala setelah ditembak sebelum kembali jadi garis bidik (detik).
var linger := 0.15
## Sesaat setelah tembak, sinar melebar sekian x lalu menyusut (pop).
var pop := 1.6
## Warna pilihan pemilik: bentuk varian C (tebal & berat) dengan warna emas A.
var glow_color := Color(1.0, 0.78, 0.35)
var core_color := Color(1.0, 0.98, 0.9)

## Kedipan telegraf: frekuensi (Hz) saat tell mulai -> saat tepat sebelum tembak.
## Tell cuma ~0.2 dtk, jadi frekuensinya dibuat rendah supaya kedipnya terbaca
## (2-3 kedip jelas), bukan getaran cepat yang tampak sebagai garis redup.
var blink_hz_min := 9.0
var blink_hz_max := 13.0
## Kecerahan fase "mati" kedipan (x kecerahan normal). 0 = padam total.
var blink_dim := 0.0
## Kecerahan fase "nyala" kedipan selama tell (x kecerahan normal): lebih terang
## dari garis istirahat supaya kontrasnya tajam.
var blink_boost := 1.8

var _blink_phase := 0.0
var _rect := ColorRect.new()
var _mat := ShaderMaterial.new()
var _tell := 0.0
var _fire_left := 0.0   ## > 0 = sedang menyala, menghitung mundur dari linger


func _ready() -> void:
	_mat.shader = SHADER
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := half_width * pop * GLOW_ROOM
	_rect.size = Vector2(LENGTH, h * 2.0)
	_rect.position = Vector2(0.0, -h)
	add_child(_rect)
	_mat.set_shader_parameter("beam_length", LENGTH)
	_mat.set_shader_parameter("glow_color", glow_color)
	_mat.set_shader_parameter("core_color", core_color)
	_apply()


func aim_at(from: Vector2, dir: Vector2) -> void:
	global_position = from
	if dir.length_squared() > 0.0001:
		global_rotation = dir.angle()


## p = 0 istirahat .. 1 tepat sebelum tembak. Diabaikan selama sinar menyala.
func tell(p: float) -> void:
	_tell = clampf(p, 0.0, 1.0)


func fire() -> void:
	_fire_left = maxf(linger, 0.01)
	_tell = 0.0


func is_firing() -> bool:
	return _fire_left > 0.0


func advance(dt: float) -> void:
	if _fire_left > 0.0:
		_fire_left = maxf(_fire_left - dt, 0.0)
	# Fase (siklus) dijumlah per frame, bukan dihitung dari _tell, supaya naiknya
	# frekuensi tidak membuat kedipan melompat.
	if _tell > 0.0 and _fire_left <= 0.0:
		_blink_phase += dt * lerpf(blink_hz_min, blink_hz_max, _tell)
	else:
		_blink_phase = 0.0
	_apply()


## Lebar & kecerahan saat ini (px setengah lebar, intensitas) — dihitung dari
## keadaan, lalu diteruskan ke shader sebagai pecahan tinggi rect.
func current_half_width() -> float:
	if _fire_left > 0.0:
		var k := _fire_left / maxf(linger, 0.01)   # 1 saat tembak -> 0
		# Pop: langsung lebar penuh x pop, menyusut ke lebar penuh, lalu di
		# akhir menipis kembali ke garis bidik.
		var full := half_width * lerpf(1.0, pop, k * k)
		return lerpf(rest_half_width, full, smoothstep(0.0, 0.35, k))
	# Saturasi eksponen: melebar CEPAT lalu menetap persis di lebar penuh
	# (= setengah lebar hitbox) sebelum tembak, jadi garis telegraf == zona kena.
	var g := (1.0 - exp(-5.0 * _tell)) / (1.0 - exp(-5.0))
	return lerpf(rest_half_width, half_width, g)


func _current_intensity() -> float:
	if _fire_left > 0.0:
		var k := _fire_left / maxf(linger, 0.01)
		return lerpf(0.55, 2.6, k)
	var base := lerpf(0.45, 1.1, _tell)
	# Selama tell garis berkedip; makin dekat tembakan makin rapat. Mulai dari menyala.
	if _tell > 0.0 and fposmod(_blink_phase, 1.0) >= 0.5:
		return base * blink_dim
	return base * (blink_boost if _tell > 0.0 else 1.0)


func _apply() -> void:
	var h := _rect.size.y * 0.5
	_mat.set_shader_parameter("width", clampf(current_half_width() / maxf(h, 0.01), 0.0, 1.0))
	_mat.set_shader_parameter("intensity", _current_intensity())
	# Garis bidik tenang; getaran energi hanya terasa saat menyala.
	_mat.set_shader_parameter("wave_strength", 0.25 if _fire_left > 0.0 else 0.06)
	_mat.set_shader_parameter("flicker", 0.12 if _fire_left > 0.0 else 0.04)
