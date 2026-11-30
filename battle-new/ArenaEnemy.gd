class_name ArenaEnemy
extends ArenaActor
## Satu musuh di arena real-time. Dua perilaku, dipilih dari datanya:
##
##   PENGEJAR (Kapak) : kejar Bara -> berhenti & ancang-ancang (tanda "!" + garis
##                      merah) -> meluncur menebas -> jeda pulih -> kejar lagi.
##   PEMANAH  (Panah) : jaga jarak sambil menyamping -> tarik busur (garis bidik
##                      ungu, terkunci sesaat sebelum lepas) -> panah terbang
##                      lurus -> pindah posisi -> ulang.
##
## Ancang-ancang TIDAK bisa dibatalkan oleh pukulan (kalau bisa, spam serangan
## dasar membuat musuh tidak pernah menyerang). Pukulan hanya mendorong.
## Semua angka di ArenaConfig.gd; varian per musuh di ArenaEnemyData.gd.

enum Kind { CHASER, ARCHER }
enum State { SPAWNING, MOVE, WINDUP, ATTACK, RECOVER, DEAD }

const SPAWN_TIME := 0.6
## Ancang-ancang terkunci arahnya pada titik ini (0..1). Setelahnya pemain
## masih punya waktu untuk menghindar.
const AIM_LOCK_AT := 0.65
const COLOR_WINDUP_CHASER := Color(1.0, 0.35, 0.25)
const COLOR_WINDUP_ARCHER := Color(0.85, 0.5, 1.0)

var data: EnemyData
var kind := Kind.CHASER
var state := State.SPAWNING
var size_scale := 1.0
var is_boss := false
var damage := 5
var score_value := 100

var _speed := 40.0
var _accel := 200.0
var _windup := 0.5
var _knock_taken := 1.0
var _arrows := 1
var _state_time := 0.0
var _aim := Vector2.RIGHT
var _aim_locked := false
var _lunge_hit := false
var _shoot_timer := 0.0
var _strafe_sign := 1.0
var _strafe_timer := 0.0
var _overlay := Node2D.new()
var _rng := RandomNumberGenerator.new()


## Buat musuh dari EnemyData (lama) atau ArenaEnemyData (baru).
static func create(d: EnemyData, arena_node: BattleArena) -> ArenaEnemy:
	var e := ArenaEnemy.new()
	e.arena = arena_node
	e.setup(d)
	return e


func setup(d: EnemyData) -> void:
	data = d
	kind = Kind.ARCHER if d.telegraphs else Kind.CHASER
	var ad := d as ArenaEnemyData
	if ad != null:
		match ad.behavior:
			ArenaEnemyData.Behavior.CHASER: kind = Kind.CHASER
			ArenaEnemyData.Behavior.ARCHER: kind = Kind.ARCHER
		size_scale = maxf(ad.size_scale, 0.3)
		_knock_taken = maxf(ad.knockback_taken, 0.0)
		_arrows = maxi(ad.arrows_per_shot, 1)
		is_boss = ad.is_boss
	var speed_mult := ad.speed_mult if ad != null else 1.0
	var windup_mult := ad.windup_mult if ad != null else 1.0

	max_hp = maxi(int(round(d.max_hp * ArenaConfig.ENEMY_HP_SCALE)), 1)
	hp = max_hp
	damage = maxi(int(round(d.attack_damage * ArenaConfig.ENEMY_DAMAGE_SCALE)), 1)
	score_value = d.score
	if kind == Kind.CHASER:
		_speed = ArenaConfig.CHASER_SPEED * speed_mult
		_accel = ArenaConfig.CHASER_ACCEL
		_windup = ArenaConfig.CHASER_WINDUP * windup_mult
		radius = ArenaConfig.CHASER_RADIUS * size_scale
		ArenaArt.apply_kapak_poses(rig)
	else:
		_speed = ArenaConfig.ARCHER_SPEED * speed_mult
		_accel = ArenaConfig.ARCHER_ACCEL
		_windup = ArenaConfig.ARCHER_WINDUP * windup_mult
		radius = ArenaConfig.ARCHER_RADIUS * size_scale
		ArenaArt.apply_panah_poses(rig)


func _init() -> void:
	super._init()
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_SOLID
	add_child(_overlay)
	_overlay.z_index = 5
	_overlay.draw.connect(_draw_overlay)


func _ready() -> void:
	_rng.randomize()
	rig.scale = Vector2(size_scale, size_scale)
	_make_body_shape(radius, -9.0 * size_scale)
	_strafe_sign = 1.0 if _rng.randf() < 0.5 else -1.0
	# Tembakan pertama pemanah diacak supaya tidak semua menembak bersamaan.
	_shoot_timer = _rng.randf_range(0.8, ArenaConfig.ARCHER_SHOOT_INTERVAL)
	rig.play(&"idle")
	modulate.a = 0.0
	grant_invuln(SPAWN_TIME)
	if arena != null and is_instance_valid(arena):
		# Daftar sendiri: musuh yang dimunculkan lewat jalur mana pun (spawner,
		# event cerita, tes) otomatis bisa ditarget, dihitung, dan masuk HUD.
		arena.register_enemy(self)
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SPAWN, center(), Vector2.UP, size_scale)


## Pusat badan ikut membesar untuk musuh berukuran besar (bos).
func center() -> Vector2:
	return global_position + CENTER_OFFSET * size_scale


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	_state_time += dt
	var pl := _player()
	if pl != null:
		var to := pl.center() - center()
		if absf(to.x) > 2.0 and state != State.ATTACK:
			rig.facing_right = to.x > 0.0

	match state:
		State.SPAWNING:
			modulate.a = clampf(_state_time / SPAWN_TIME, 0.0, 1.0)
			velocity = Vector2.ZERO
			if _state_time >= SPAWN_TIME:
				modulate.a = 1.0
				_enter(State.MOVE)
		State.MOVE:
			if kind == Kind.CHASER:
				_chase(dt, pl)
			else:
				_position_archer(dt, pl)
		State.WINDUP:
			_process_windup(dt, pl)
		State.ATTACK:
			_process_attack(dt, pl)
		State.RECOVER:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			var recover := ArenaConfig.CHASER_RECOVER if kind == Kind.CHASER else 0.4
			if _state_time >= recover:
				_enter(State.MOVE)
	step_motion(dt, 6.0)
	_overlay.queue_redraw()


func _enter(s: State) -> void:
	state = s
	_state_time = 0.0
	match s:
		State.MOVE:
			rig.tint(Color.WHITE)
			rig.play(&"move")
		State.WINDUP:
			_aim_locked = false
			rig.play(&"windup")
		State.ATTACK:
			rig.tint(Color.WHITE)
			_lunge_hit = false
		State.RECOVER:
			rig.tint(Color.WHITE)


# ------------------------------------------------------------------ pengejar

func _chase(dt: float, pl: ArenaActor) -> void:
	if pl == null or not pl.is_alive():
		_drift(dt)
		return
	var to := pl.center() - center()
	var dist := to.length()
	var want := to.normalized() if dist > 0.1 else Vector2.ZERO
	want = (want + _separation() + _avoid_obstacles(want)).normalized()
	_steer(dt, want * _speed)
	if not rig.is_busy():
		rig.play(&"move")
	if dist <= ArenaConfig.CHASER_STRIKE_RANGE + pl.radius * 0.5 + radius * 0.5:
		_aim = want if want != Vector2.ZERO else Vector2.RIGHT
		_enter(State.WINDUP)


func _process_windup(dt: float, pl: ArenaActor) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * dt))
	var t := clampf(_state_time / maxf(_windup, 0.01), 0.0, 1.0)
	# Arah bidikan mengikuti Bara sampai AIM_LOCK_AT, lalu terkunci.
	if not _aim_locked and pl != null and pl.is_alive():
		var to := pl.center() - center()
		if to.length() > 0.5:
			_aim = to.normalized()
	if t >= AIM_LOCK_AT:
		_aim_locked = true
	var col := COLOR_WINDUP_CHASER if kind == Kind.CHASER else COLOR_WINDUP_ARCHER
	rig.tint(Color.WHITE.lerp(Color(1.0 + col.r, 1.0 + col.g * 0.5, 1.0 + col.b * 0.5), t * 0.7))
	if _state_time >= _windup:
		if kind == Kind.CHASER:
			_enter(State.ATTACK)
			velocity = _aim * ArenaConfig.CHASER_LUNGE_SPEED
			rig.facing_right = _aim.x >= 0.0
			rig.play(&"attack", 1.2)
		else:
			_shoot()
			_enter(State.RECOVER)


func _process_attack(_dt: float, pl: ArenaActor) -> void:
	velocity = _aim * ArenaConfig.CHASER_LUNGE_SPEED
	if not _lunge_hit and pl != null and pl.is_alive() and not pl.is_invulnerable():
		var reach := ArenaConfig.CHASER_HIT_RADIUS * size_scale + pl.radius
		if center().distance_to(pl.center()) <= reach:
			_lunge_hit = true
			if arena != null and is_instance_valid(arena):
				arena.on_enemy_melee_hit(self, damage, _aim, ArenaConfig.CHASER_KNOCKBACK)
	if _state_time >= ArenaConfig.CHASER_LUNGE_TIME:
		velocity *= 0.3
		_enter(State.RECOVER)


# ------------------------------------------------------------------ pemanah

func _position_archer(dt: float, pl: ArenaActor) -> void:
	if pl == null or not pl.is_alive():
		_drift(dt)
		return
	var to := pl.center() - center()
	var dist := to.length()
	var dir := to.normalized() if dist > 0.1 else Vector2.RIGHT
	var want := Vector2.ZERO
	if dist < ArenaConfig.ARCHER_RANGE_MIN:
		want = -dir                      # terlalu dekat: mundur
	elif dist > ArenaConfig.ARCHER_RANGE_MAX:
		want = dir                       # terlalu jauh: mendekat
	else:
		_strafe_timer -= dt
		if _strafe_timer <= 0.0:
			_strafe_timer = _rng.randf_range(1.2, 2.4)
			_strafe_sign = -_strafe_sign
		want = dir.orthogonal() * _strafe_sign * 0.7   # menyamping
	want = (want + _separation() + _avoid_obstacles(want)).normalized()
	_steer(dt, want * _speed)
	if not rig.is_busy():
		rig.play(&"move" if velocity.length() > 6.0 else &"idle")

	_shoot_timer -= dt
	if _shoot_timer <= 0.0 and dist <= ArenaConfig.ARCHER_RANGE_MAX + 50.0:
		_shoot_timer = ArenaConfig.ARCHER_SHOOT_INTERVAL * _rng.randf_range(0.85, 1.2)
		_aim = dir
		_enter(State.WINDUP)


func _shoot() -> void:
	rig.facing_right = _aim.x >= 0.0
	rig.play(&"attack", 1.3)
	if arena == null or not is_instance_valid(arena):
		return
	var spread := 0.22
	var first := -spread * (_arrows - 1) * 0.5
	var muzzle := center() + _aim * (10.0 * size_scale)
	for i in _arrows:
		var d := _aim.rotated(first + spread * i)
		ArenaProjectile.fire(arena.projectile_layer(), arena, muzzle, d, ArenaConfig.ARROW_SPEED,
			ArenaProjectile.Team.ENEMY, damage, ArenaConfig.ARROW_RADIUS, ArenaConfig.ARROW_KNOCKBACK)
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SHOT, muzzle, _aim)
	knock -= _aim * 30.0   # tolakan busur
	arena.on_enemy_shot(self)


# ------------------------------------------------------------------ gerak bersama

func _steer(dt: float, target_velocity: Vector2) -> void:
	velocity = velocity.move_toward(target_velocity, _accel * dt)


## Tanpa target: mengambang pelan berhenti.
func _drift(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * dt))
	if not rig.is_busy():
		rig.play(&"idle")


## Dorongan menjauh dari musuh lain supaya tidak menumpuk.
func _separation() -> Vector2:
	if arena == null or not is_instance_valid(arena):
		return Vector2.ZERO
	var push := Vector2.ZERO
	var reach := ArenaConfig.ENEMY_SEPARATION * size_scale
	for other: ArenaActor in arena.living_enemies():
		if other == self:
			continue
		var away := global_position - other.global_position
		var d := away.length()
		var limit := reach + other.radius
		if d < limit and d > 0.01:
			push += away / d * (1.0 - d / limit)
		elif d <= 0.01:
			push += Vector2.from_angle(_rng.randf() * TAU)
	return push * (ArenaConfig.ENEMY_SEPARATION_FORCE / maxf(_speed, 1.0))


## Belok di sekitar asteroid yang menghalangi arah tujuan.
func _avoid_obstacles(want: Vector2) -> Vector2:
	if arena == null or not is_instance_valid(arena) or want == Vector2.ZERO:
		return Vector2.ZERO
	var steer := Vector2.ZERO
	for ob: Dictionary in arena.obstacles():
		var c: Vector2 = ob["pos"]
		var to_ob := c - center()
		var d := to_ob.length()
		var clear := float(ob["radius"]) + radius + 14.0
		if d < clear and d > 0.01 and to_ob.dot(want) > 0.0:
			var side := to_ob.orthogonal().normalized()
			if side.dot(want) < 0.0:
				side = -side
			steer += side * (1.0 - d / clear) * 1.6
	return steer


func _player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.player_actor()


# ------------------------------------------------------------------ kena / mati

func _modify_knockback(force: float) -> float:
	# Saat menebas/ancang-ancang musuh lebih "berat" supaya tidak terlempar jauh.
	var heavy := 0.35 if state == State.WINDUP or state == State.ATTACK else 1.0
	return force * _knock_taken * heavy


func _on_hurt(_dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	rig.flash()
	rig.shake(1.6)
	# Pose kena pukul hanya saat bergerak; ancang-ancang tidak terganggu.
	if state == State.MOVE:
		rig.play(&"hurt", 1.4)
		velocity *= 0.3


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	rig.tint(Color.WHITE)
	rig.play(&"die")
	super._die()
	if arena != null and is_instance_valid(arena):
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.DEATH, center(), Vector2.UP, size_scale)
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)


# ------------------------------------------------------------------ gambar tanda

func _draw_overlay() -> void:
	if dead:
		return
	var c := CENTER_OFFSET * size_scale
	if state == State.WINDUP:
		var t := clampf(_state_time / maxf(_windup, 0.01), 0.0, 1.0)
		var col := COLOR_WINDUP_CHASER if kind == Kind.CHASER else COLOR_WINDUP_ARCHER
		var length := ArenaConfig.CHASER_LUNGE_SPEED * ArenaConfig.CHASER_LUNGE_TIME if kind == Kind.CHASER else 170.0
		var a := 0.25 + 0.6 * t
		if _aim_locked:
			a = 0.9 if int(_state_time * 30.0) % 2 == 0 else 0.5   # kedip = sudah terkunci
		var end := c + _aim * length
		_overlay.draw_line(c, end, Color(col.r, col.g, col.b, a * 0.4), 3.0)
		_overlay.draw_line(c, end, Color(col.r, col.g, col.b, a), 1.0)
		# "!" di atas kepala
		var head := c + Vector2(0.0, -20.0 * size_scale - 4.0)
		var bob := sin(_state_time * 30.0) * 0.6
		_overlay.draw_rect(Rect2(head + Vector2(-1.0, -6.0 + bob), Vector2(2.0, 5.0)), Color(1, 0.95, 0.3))
		_overlay.draw_rect(Rect2(head + Vector2(-1.0, 0.5 + bob), Vector2(2.0, 2.0)), Color(1, 0.95, 0.3))
	# Bar HP kecil (bukan bos; bos punya bar besar di HUD).
	if not is_boss and hp < max_hp and state != State.SPAWNING:
		var w := 18.0 * size_scale
		var top := Vector2(-w * 0.5, CENTER_OFFSET.y * size_scale * 2.0 - 4.0)
		_overlay.draw_rect(Rect2(top, Vector2(w, 2.0)), Color(0.05, 0.02, 0.05, 0.85))
		_overlay.draw_rect(Rect2(top, Vector2(w * float(hp) / float(max_hp), 2.0)), Color(1.0, 0.35, 0.3))
