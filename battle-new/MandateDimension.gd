class_name MandateDimension
extends Node2D
## Latar "dimensi" Mandate fase 2: SATU ColorRect menutupi arena dengan shader
## MandateDimension.gdshader (tiga mode: kaleidoskop / garis terpelintir /
## pusaran derau). Tidak ada aset baru — semuanya dihitung shader.
##
## Pakai:
##   var d := MandateDimension.start(arena)   # dimulai di mode KALEIDOSCOPE
##   d.set_mode(MandateDimension.Mode.VORTEX) # cross-fade ke mode lain
##   d.set_inverted(true)                     # warna terbalik (ujung dash)
##
## Ditaruh di `World` arena di bawah segalanya (z_index -100, setara lapisan
## nebula lama yang disembunyikan BattleArena saat fase 2 dimulai).

enum Mode { KALEIDOSCOPE, TWISTED, VORTEX }

const SHADER := preload("res://battle-new/MandateDimension.gdshader")
## Jauh lebih besar dari arena: kamera boleh ikut Bara ke tepi tanpa melihat ujung latar.
const OVERSCAN := 2.0

var arena: BattleArena = null
var mode := Mode.KALEIDOSCOPE

var _rect := ColorRect.new()
var _mat := ShaderMaterial.new()
var _fade: Tween = null


## Latar baru di lapisan dunia arena. null kalau arena tidak siap.
static func start(arena_node: BattleArena) -> MandateDimension:
	if arena_node == null or not is_instance_valid(arena_node) or not arena_node.is_inside_tree():
		return null
	var d := MandateDimension.new()
	d.arena = arena_node
	arena_node.world_layer().add_child(d)
	return d


func _init() -> void:
	z_index = -100   # di bawah asteroid (-5) dan lapisan angkasa (-99/-100)
	var size := ArenaConfig.ARENA_SIZE * OVERSCAN
	_mat.shader = SHADER
	_mat.set_shader_parameter("mode_a", int(mode))
	_mat.set_shader_parameter("mode_b", int(mode))
	_mat.set_shader_parameter("blend", 0.0)
	_mat.set_shader_parameter("invert", 0.0)
	_mat.set_shader_parameter("aspect", ArenaConfig.ARENA_SIZE)
	_rect.material = _mat
	_rect.size = size
	_rect.position = (ArenaConfig.ARENA_SIZE - size) * 0.5
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


## Ganti dimensi: cross-fade dari mode sekarang ke `m` selama MANDATE_P2_BG_FADE.
func set_mode(m: Mode) -> void:
	if m == mode:
		return
	mode = m
	if _fade != null and _fade.is_valid():
		_fade.kill()
	# Yang tampak sekarang jadi A, yang baru jadi B, lalu blend 0 -> 1. Setelah
	# selesai B dipindah ke A supaya cross-fade berikutnya mulai dari bersih.
	_mat.set_shader_parameter("mode_b", int(m))
	_mat.set_shader_parameter("blend", 0.0)
	_fade = create_tween()
	_fade.tween_method(_set_blend, 0.0, 1.0, maxf(ArenaConfig.MANDATE_P2_BG_FADE, 0.01))
	_fade.tween_callback(_settle)


## Ganti dimensi SEKETIKA (dipakai saat layar sedang hitam: tidak perlu fade).
func snap_mode(m: Mode) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	mode = m
	_mat.set_shader_parameter("mode_a", int(m))
	_mat.set_shader_parameter("mode_b", int(m))
	_mat.set_shader_parameter("blend", 0.0)


## Warna dimensi terbalik (ruang pecah di ujung dash). Seketika: itu kejutannya.
func set_inverted(on: bool) -> void:
	_mat.set_shader_parameter("invert", 1.0 if on else 0.0)


func is_inverted() -> bool:
	return float(_mat.get_shader_parameter("invert")) > 0.5


func _set_blend(v: float) -> void:
	_mat.set_shader_parameter("blend", v)


func _settle() -> void:
	_mat.set_shader_parameter("mode_a", int(mode))
	_mat.set_shader_parameter("blend", 0.0)
	_fade = null
