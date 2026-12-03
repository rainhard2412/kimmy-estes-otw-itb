class_name LastBossRock
extends LastBossHazard
## SERANGAN DASAR: batu planet kecil yang dilempar bos saat idle. Terbang lurus,
## berputar (frame asteroid yang sudah ada di asset/asteroids/small/), pecah
## kalau kena Bara, kena asteroid, atau keluar arena.

const ROCK_SETS := ["a1", "a3", "b1", "b3"]

var velocity := Vector2.ZERO
var radius := LastBossConfig.ROCK_RADIUS
var damage := LastBossConfig.ROCK_DAMAGE

var _frames: Array[Texture2D] = []
var _sprite := Sprite2D.new()
var _spin_rate := 14.0
var _trail: Array[Vector2] = []


static func make(at: Vector2, dir: Vector2, speed: float, set_index := 0) -> LastBossRock:
	var r := LastBossRock.new()
	r.position = at
	r.velocity = dir.normalized() * speed
	r._frames = ArenaArt.asteroid_frames("small", ROCK_SETS[absi(set_index) % ROCK_SETS.size()])
	r._spin_rate = 10.0 + float(absi(set_index) % 3) * 4.0
	return r


func _ready() -> void:
	z_index = 8
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	if not _frames.is_empty():
		_sprite.texture = _frames[0]
		var side := float(maxi(_frames[0].get_width(), 1))
		var k := (radius * 2.6) / side
		_sprite.scale = Vector2(k, k)
	_trail.append(global_position)


func _tick(dt: float) -> void:
	if age > LastBossConfig.ROCK_LIFE:
		fizzle(0.15)
		return
	if not _frames.is_empty():
		_sprite.texture = _frames[int(age * _spin_rate) % _frames.size()]
	var from := global_position
	var to := from + velocity * dt
	# Asteroid rintangan menahan batu (sama seperti panah musuh).
	if arena != null and is_instance_valid(arena):
		for ob: Dictionary in arena.obstacles():
			var c: Vector2 = ob["pos"]
			if Geometry2D.get_closest_point_to_segment(c, from, to).distance_to(c) <= float(ob["radius"]) + radius:
				_shatter(false)
				return
	var pl := hittable_player()
	if pl != null and Geometry2D.get_closest_point_to_segment(pl.center(), from, to).distance_to(pl.center()) \
			<= radius + pl.radius:
		global_position = to
		hit_player(damage, velocity.normalized(), LastBossConfig.ROCK_KNOCKBACK)
		_shatter(true)
		return
	global_position = to
	_trail.append(global_position)
	while _trail.size() > 6:
		_trail.pop_front()
	var size := ArenaConfig.ARENA_SIZE
	if to.x < -20.0 or to.y < -20.0 or to.x > size.x + 20.0 or to.y > size.y + 20.0:
		fizzle(0.05)


func _shatter(hit: bool) -> void:
	var layer := fx_layer()
	if layer != null:
		ArenaFx.spawn(layer, ArenaFx.Kind.HIT if hit else ArenaFx.Kind.DEATH, global_position,
			-velocity, 0.6, 0.0, Color(1.0, 0.85, 0.6))
	fizzle(0.06)


func _draw() -> void:
	# Ekor debu tipis di belakang batu.
	var n := _trail.size()
	for i in range(n - 1):
		var k := float(i + 1) / float(n)
		draw_line(to_local(_trail[i]), to_local(_trail[i + 1]),
			Color(1.0, 0.8, 0.5, 0.35 * k), maxf(radius * 1.2 * k, 1.0))
	if _frames.is_empty():
		draw_circle(Vector2.ZERO, radius, Color(0.6, 0.5, 0.45))
