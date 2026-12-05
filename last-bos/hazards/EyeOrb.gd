class_name LastBossEyeOrb
extends LastBossHazard
## SKILL MATA: satu bola merah yang keluar dari mata di bahu bos. Menyembur
## keluar sebentar, lalu MENGEJAR Bara dengan belokan terbatas. Kena = BUTA
## (layar gelap, hanya lingkaran kecil di sekitar Bara yang terlihat).
##
## Cara menghindar: bola sedikit LEBIH CEPAT dari Bara, jadi lari lurus akan
## tersusul. Tapi belokannya tumpul: DASH menyamping saat bola sudah dekat
## membuat bola melebar melewati Bara dan harus memutar balik.

var velocity := Vector2.ZERO
var top_speed := LastBossConfig.EYE_ORB_SPEED

var _trail: Array[Vector2] = []
var _phase := 0.0


static func make(at: Vector2, dir: Vector2, speed_max: float) -> LastBossEyeOrb:
	var o := LastBossEyeOrb.new()
	o.position = at
	o.velocity = dir.normalized() * LastBossConfig.EYE_BURST_SPEED
	o.top_speed = speed_max
	o._phase = randf() * TAU
	return o


func _ready() -> void:
	z_index = 9
	_trail.append(global_position)


func _tick(dt: float) -> void:
	var life := LastBossConfig.EYE_ORB_LIFE
	if age >= life:
		fizzle(0.25)
		return
	var pl := player()
	if age < LastBossConfig.EYE_BURST_TIME:
		# Menyembur keluar: melambat sedikit, belum mengejar.
		velocity = velocity.move_toward(velocity.normalized() * top_speed * 0.6, 160.0 * dt)
	elif pl != null:
		var want := (pl.center() - global_position).angle()
		var cur := velocity.angle()
		var turn := clampf(wrapf(want - cur, -PI, PI), -LastBossConfig.EYE_ORB_TURN * dt,
			LastBossConfig.EYE_ORB_TURN * dt)
		var spd := move_toward(velocity.length(), top_speed, LastBossConfig.EYE_ORB_ACCEL * dt)
		velocity = Vector2.from_angle(cur + turn) * spd
	global_position += velocity * dt
	_trail.append(global_position)
	while _trail.size() > 9:
		_trail.pop_front()

	# Detik terakhir: memudar dan tidak berbahaya lagi.
	if age > life - 0.35:
		modulate.a = clampf((life - age) / 0.35, 0.0, 1.0)
		return
	var target := hittable_player()
	if target != null and target.center().distance_to(global_position) <= LastBossConfig.EYE_ORB_RADIUS + target.radius:
		hit_player(LastBossConfig.EYE_ORB_DAMAGE, velocity.normalized(), 40.0)
		var la := last_arena()
		if la != null:
			la.blind_player(LastBossConfig.BLIND_TIME)
		var layer := fx_layer()
		if layer != null:
			ArenaFx.spawn(layer, ArenaFx.Kind.HURT, global_position, velocity, 1.2)
		fizzle(0.05)


func _draw() -> void:
	var n := _trail.size()
	for i in range(n - 1):
		var k := float(i + 1) / float(n)
		draw_line(to_local(_trail[i]), to_local(_trail[i + 1]),
			Color(1.0, 0.08, 0.05, 0.55 * k), maxf(5.0 * k, 1.0))
	var r := LastBossConfig.EYE_ORB_RADIUS
	var pulse := 1.0 + 0.2 * sin(age * 18.0 + _phase)
	draw_circle(Vector2.ZERO, (r + 3.0) * pulse, Color(0.9, 0.0, 0.0, 0.25))
	draw_circle(Vector2.ZERO, r * pulse, Color(0.85, 0.02, 0.02))
	# Pupil vertikal: kelihatan seperti "mata" kecil yang mengejar.
	draw_line(Vector2(0.0, -r * 0.7), Vector2(0.0, r * 0.7), Color(0.25, 0.0, 0.0), 1.0)
	draw_circle(Vector2(-r * 0.35, -r * 0.35), r * 0.28, Color(1.0, 0.7, 0.65))
