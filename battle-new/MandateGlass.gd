class_name MandateGlass
extends Node2D
## VFX kaca pecah Mandate of Heaven: SATU ColorRect dengan shader
## (MandateGlass.gdshader) yang pecahannya terlempar dari titik pecah.
## Hanya visual — kena-tidaknya diuji ArenaEnemy saat pecah (satu kali, radius).
##
## Pakai: MandateGlass.burst(arena, titik)

const SHADER := preload("res://battle-new/MandateGlass.gdshader")
## Pecahan terbang sejauh ini x jari-jari lingkaran retakan.
const SPREAD := 1.1
## Jumlah pecahan = N di shader: 1 tengah + 6 cincin dalam + 13 cincin luar.
const RINGS := [[1, 0.0], [6, 0.42], [13, 0.8]]

var arena: BattleArena = null
var _rect := ColorRect.new()
var _mat := ShaderMaterial.new()
var _age := 0.0


## Satu ledakan kaca di `at` (dunia), di lapisan efek arena. Membersihkan dirinya sendiri.
static func burst(arena_node: BattleArena, at: Vector2) -> MandateGlass:
	if arena_node == null or not is_instance_valid(arena_node) or not arena_node.is_inside_tree():
		return null
	var g := MandateGlass.new()
	g.arena = arena_node
	g.position = at
	g.z_index = 14
	arena_node.fx_layer().add_child(g)
	return g


func _init() -> void:
	var r := ArenaConfig.MANDATE_STRIKE_RADIUS * (1.0 + SPREAD) * 1.25
	var start := ArenaConfig.MANDATE_STRIKE_RADIUS / r
	# Benih pecahan: cincin dengan sudut & jarak acak sedikit, supaya tiap ledakan
	# beda bentuk. Luar terbang lebih cepat; dekat pusat = sisa tumbukan.
	var seeds := PackedVector2Array()
	var motion := PackedVector2Array()
	for ring: Array in RINGS:
		var n: int = ring[0]
		var turn := randf() * TAU
		for k in n:
			var ang := turn + TAU * (k + randf_range(-0.3, 0.3)) / n
			var dist: float = float(ring[1]) * randf_range(0.85, 1.12)
			seeds.append(Vector2.from_angle(ang) * dist * start)
			var speed := clampf(float(ring[1]) + randf_range(0.1, 0.3), 0.15, 1.0)
			motion.append(Vector2(speed, randf_range(1.0, 3.2) * (1.0 if randf() < 0.5 else -1.0)))
	_mat.shader = SHADER
	_mat.set_shader_parameter("start_radius", start)
	_mat.set_shader_parameter("spread", ArenaConfig.MANDATE_STRIKE_RADIUS * SPREAD / r)
	_mat.set_shader_parameter("seeds", seeds)
	_mat.set_shader_parameter("motion", motion)
	_mat.set_shader_parameter("progress", 0.0)
	_rect.material = _mat
	_rect.size = Vector2(r, r) * 2.0
	_rect.position = -Vector2(r, r)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


## Waktu arena, supaya hitstop & jeda ikut membekukannya.
func _process(delta: float) -> void:
	_age += delta * (arena.time_scale if arena != null and is_instance_valid(arena) else 1.0)
	var t := _age / maxf(ArenaConfig.MANDATE_GLASS_TIME, 0.01)
	if t >= 1.0:
		queue_free()
		return
	_mat.set_shader_parameter("progress", t)
