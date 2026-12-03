class_name LastBossShard
extends LastBossHazard
## Serpihan merah kecil yang menyebar dari ledakan MATA RAKSASA. Terbang lurus
## (tidak mengejar), melambat, lalu memudar. Gampang dihindari satu-satu — yang
## berbahaya adalah pola menyebarnya.

const COLOR := Color(1.0, 0.3, 0.35)

var velocity := Vector2.ZERO

var _trail: Array[Vector2] = []
var _spin := 0.0


static func make(at: Vector2, dir: Vector2, speed: float) -> LastBossShard:
	var s := LastBossShard.new()
	s.position = at
	s.velocity = dir.normalized() * speed
	s._spin = randf() * TAU
	return s


func _ready() -> void:
	z_index = 9
	_trail.append(global_position)


func _tick(dt: float) -> void:
	var life := 1.6
	if age >= life:
		fizzle(0.15)
		return
	# Melambat pelan (seperti serpihan yang kehabisan tenaga).
	velocity = velocity.move_toward(Vector2.ZERO, 40.0 * dt)
	global_position += velocity * dt
	_trail.append(global_position)
	while _trail.size() > 5:
		_trail.pop_front()
	if age > life - 0.3:
		modulate.a = clampf((life - age) / 0.3, 0.0, 1.0)
		return
	var pl := hittable_player()
	if pl != null and pl.center().distance_to(global_position) <= 3.0 + pl.radius:
		hit_player(LastBossConfig.BIGEYE_SHARD_DAMAGE, velocity.normalized(), 50.0)
		var layer := fx_layer()
		if layer != null:
			ArenaFx.spawn(layer, ArenaFx.Kind.HIT, global_position, velocity, 0.6, 0.0, COLOR)
		fizzle(0.05)
		return
	var size := ArenaConfig.ARENA_SIZE
	var p := global_position
	if p.x < -20.0 or p.y < -20.0 or p.x > size.x + 20.0 or p.y > size.y + 20.0:
		fizzle(0.05)


func _draw() -> void:
	var n := _trail.size()
	for i in range(n - 1):
		var k := float(i + 1) / float(n)
		draw_line(to_local(_trail[i]), to_local(_trail[i + 1]), Color(COLOR, 0.4 * k), maxf(3.0 * k, 1.0))
	# Serpihan: belah ketupat kecil yang berputar.
	var r := 3.2
	var rot := _spin + age * 8.0
	var pts := PackedVector2Array()
	for k in 4:
		var ang := rot + TAU * float(k) / 4.0
		var rr := r if k % 2 == 0 else r * 0.5
		pts.append(Vector2.from_angle(ang) * rr)
	draw_colored_polygon(pts, COLOR)
	draw_circle(Vector2.ZERO, 1.2, Color(1.0, 0.85, 0.85))
