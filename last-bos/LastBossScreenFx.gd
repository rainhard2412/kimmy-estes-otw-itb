class_name LastBossScreenFx
extends Node
## EFEK SELURUH LAYAR untuk Bos Terakhir: lensa lubang hitam (menekuk map),
## layar HITAM-PUTIH (aba-aba super nova), dan JUMPSCARE (layar tiba-tiba gelap).
##
## Kenapa satu node untuk ketiganya: semuanya perlu membaca layar yang sudah
## digambar, dan itu butuh `BackBufferCopy`. Menyalin layar itu MAHAL, jadi
## di sini hanya ADA SATU salinan, dipakai bersama, dan hanya aktif kalau ada
## efek yang benar-benar jalan (`_refresh_active`). Saat tidak ada efek, seluruh
## rantai disembunyikan dan biayanya nol.
##
## Urutan node (dari bawah ke atas) di dalam CanvasLayer khusus:
##   BackBufferCopy  menyalin dunia yang sudah digambar ke screen_tex
##   _lens           ColorRect fullscreen: menekuk map di sekitar lubang hitam
##   _gray           ColorRect fullscreen: membuang warna (hitam-putih)
##   _dark           ColorRect hitam biasa: jumpscare (tidak perlu baca layar)
##
## Lapisan ini berada DI BAWAH HUD (layer < HUD) supaya bar HP & slot skill tidak
## ikut tertekuk/abu-abu — yang berubah hanya DUNIA pemain.

## Batas jumlah lubang yang bisa ditekuk sekaligus (sama dengan array shader).
const MAX_HOLES := 8

const LENS_SHADER := "res://last-bos/shaders/black_hole_lens.gdshader"
const GRAY_SHADER := "res://last-bos/shaders/gray_world.gdshader"

## CanvasLayer khusus: DI ATAS dunia (dunia di layer default 0) tapi DI BAWAH HUD
## arena (HUD dinaikkan ke layer 5 oleh LastBossArena), supaya bar HP & slot
## skill tidak ikut tertekuk/abu-abu — yang berubah hanya DUNIA pemain.
const LAYER := 1

var _canvas: CanvasLayer = null
var _bbc: BackBufferCopy = null
var _lens: ColorRect = null
var _gray: ColorRect = null
var _dark: ColorRect = null

## Lubang hitam yang sedang minta lensa (diisi tiap frame oleh BlackHole.gd).
var _holes: Array[Dictionary] = []
## Kekuatan hitam-putih sekarang (0..1) dan tujuannya.
var _gray_amount := 0.0
var _gray_target := 0.0
var _gray_speed := 4.0
## Jumpscare: sisa waktu gelap & lama pudarnya.
var _dark_left := 0.0
var _dark_fade := 0.12


func _ready() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = LAYER
	add_child(_canvas)

	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_canvas.add_child(_bbc)

	_lens = _full_rect(LENS_SHADER)
	_canvas.add_child(_lens)
	_gray = _full_rect(GRAY_SHADER)
	_canvas.add_child(_gray)

	_dark = ColorRect.new()
	_dark.color = Color(0.0, 0.0, 0.0, 1.0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	_canvas.add_child(_dark)

	_refresh_active()
	set_process(true)


## ColorRect fullscreen ber-shader (menutupi layar, tidak menangkap mouse).
func _full_rect(shader_path: String) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	var mat := ShaderMaterial.new()
	var sh: Shader = load(shader_path)
	if sh == null:
		push_warning("LastBossScreenFx: shader tidak ada: %s" % shader_path)
	mat.shader = sh
	r.material = mat
	return r


# ------------------------------------------------------------------ lensa lubang hitam

## Lubang hitam melaporkan dirinya untuk frame ini. `center` = posisi DUNIA,
## `radius` = jangkauan lensa (px dunia), `strength` 0..1.
## Dipanggil tiap frame oleh tiap lubang yang aktif; daftar dikosongkan setelah
## dipakai, jadi lubang yang mati otomatis berhenti menekuk.
func push_hole(center: Vector2, radius: float, strength: float) -> void:
	if _holes.size() >= MAX_HOLES or strength <= 0.0:
		return
	_holes.append({"at": center, "r": radius, "s": clampf(strength, 0.0, 1.0)})


# ------------------------------------------------------------------ hitam-putih

## Layar jadi hitam-putih (1.0) atau normal (0.0), dengan transisi `speed`/dtk.
func set_gray(target: float, speed := 4.0) -> void:
	_gray_target = clampf(target, 0.0, 1.0)
	_gray_speed = maxf(speed, 0.05)


func gray_amount() -> float:
	return _gray_amount


# ------------------------------------------------------------------ jumpscare

## JUMPSCARE: layar tiba-tiba GELAP `seconds` detik, lalu balik normal cepat.
## Dipakai saat laser lubang hitam menembak (permintaan pemilik).
func jumpscare(seconds := 0.1, fade := 0.12) -> void:
	_dark_left = maxf(_dark_left, maxf(seconds, 0.01))
	_dark_fade = maxf(fade, 0.01)
	_refresh_active()


## Sedang gelap karena jumpscare? (tes)
func is_jumpscaring() -> bool:
	return _dark_left > 0.0


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	# Hitam-putih bergerak ke tujuannya.
	if not is_equal_approx(_gray_amount, _gray_target):
		_gray_amount = move_toward(_gray_amount, _gray_target, _gray_speed * delta)
	# Jumpscare memudar.
	if _dark_left > 0.0:
		_dark_left = maxf(_dark_left - delta, 0.0)
	_apply()
	_holes.clear()


func _apply() -> void:
	var vs := _viewport_size()
	# --- lensa
	var n := mini(_holes.size(), MAX_HOLES)
	if n > 0 and _lens != null:
		var centers := PackedVector2Array()
		var radii := PackedFloat32Array()
		var strengths := PackedFloat32Array()
		for h in _holes:
			var uv := _world_to_uv(h["at"] as Vector2, vs)
			centers.append(uv)
			# Radius dunia -> UV-x. Kamera bisa di-zoom, jadi ikut skalanya.
			radii.append(maxf((h["r"] as float) * _world_to_screen_scale() / maxf(vs.x, 1.0), 0.0005))
			strengths.append(h["s"] as float)
		# Array shader berukuran tetap: sisanya diisi nol (strength 0 = dilewati).
		while centers.size() < MAX_HOLES:
			centers.append(Vector2.ZERO)
			radii.append(0.001)
			strengths.append(0.0)
		var mat := _lens.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("aspect", maxf(vs.x, 1.0) / maxf(vs.y, 1.0))
			mat.set_shader_parameter("hole_count", n)
			mat.set_shader_parameter("holes", centers)
			mat.set_shader_parameter("radii", radii)
			mat.set_shader_parameter("strengths", strengths)
	# --- hitam-putih
	if _gray != null:
		LastBossShade.set_param(_gray, "amount", _gray_amount)
	# --- jumpscare
	if _dark != null:
		var a := 1.0 if _dark_left > _dark_fade else _dark_left / _dark_fade
		_dark.color.a = clampf(a, 0.0, 1.0)
	_refresh_active()


## Nyalakan hanya yang perlu: kalau tidak ada efek, seluruh rantai (termasuk
## salinan layar yang mahal) dimatikan.
func _refresh_active() -> void:
	var want_lens := not _holes.is_empty()
	var want_gray := _gray_amount > 0.002
	var want_dark := _dark_left > 0.0
	if _lens != null:
		_lens.visible = want_lens
	if _gray != null:
		_gray.visible = want_gray
	if _dark != null:
		_dark.visible = want_dark
	if _bbc != null:
		# Salinan layar hanya dibutuhkan oleh lensa & hitam-putih.
		_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if (want_lens or want_gray) \
			else BackBufferCopy.COPY_MODE_DISABLED
	if _canvas != null:
		_canvas.visible = want_lens or want_gray or want_dark


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2(320.0, 180.0)
	var s := vp.get_visible_rect().size
	return s if s != Vector2.ZERO else Vector2(320.0, 180.0)


## Skala dunia -> piksel layar (ikut zoom kamera).
func _world_to_screen_scale() -> float:
	var arena := get_parent() as BattleArena
	if arena == null or not is_instance_valid(arena):
		return 1.0
	var cam := arena.camera()
	if cam == null or not is_instance_valid(cam):
		return 1.0
	return cam.zoom.x


## Titik dunia -> UV layar (0..1).
func _world_to_uv(at: Vector2, vs: Vector2) -> Vector2:
	var arena := get_parent() as BattleArena
	if arena == null or not is_instance_valid(arena):
		return Vector2(0.5, 0.5)
	var cam := arena.camera()
	if cam == null or not is_instance_valid(cam):
		return Vector2(0.5, 0.5)
	var screen := (at - cam.get_screen_center_position()) * cam.zoom + vs * 0.5
	return Vector2(screen.x / maxf(vs.x, 1.0), screen.y / maxf(vs.y, 1.0))
