class_name GFase2Minion
extends ArenaEnemy
## KROCO Timira: banteng, gurita, chimera. Satu kelas, tiga perilaku —
## masing-masing cuma punya 2 gambar (diam + menyerang), digambar pemilik repo.
##
## Turunan ArenaEnemy supaya semua serangan Bara langsung bisa mengenainya.
##
## PERILAKU
##   banteng  diam di tempat -> ancang-ancang (garis merah) -> MENYERUDUK lurus
##            kencang -> pulih. Tidak berbelok saat menyeruduk: bisa dihindari.
##   gurita   melayang pelan mengikuti Bara -> ancang-ancang -> MENYAMBAR area
##            di sekitarnya (lingkaran) -> pulih.
##   chimera  (hanya Bentuk B) diam -> ancang-ancang -> MELOMPAT ke 3 arah
##            berbeda berurutan, salah satunya ke Bara.
##
## Mati = skor untuk Bara. Bos kalah = semua kroco ikut lenyap (fizzle).

enum Step { SPAWN, IDLE, WINDUP, ATTACK, RECOVER }

var kind_name: StringName = &"banteng"
## true = lahir dekat Bara dan LANGSUNG menyerang (tidak menunggu jeda diam).
var ambush := false
var boss: Node = null
var step := Step.SPAWN

var _step_t := 0.0
var _dir := Vector2.RIGHT
var _hit_done := false
var _lunge := 0
var _overlay2 := Node2D.new()
var _minion_cd := 0.0


static func make(kind_id: StringName, owner_boss: Node, arena_node: BattleArena, at: Vector2) -> GFase2Minion:
	var m := GFase2Minion.new()
	m.kind_name = kind_id
	m.boss = owner_boss
	m.arena = arena_node
	m.position = at
	return m


func _ready() -> void:
	# Sengaja TIDAK memanggil ArenaEnemy._ready.
	is_boss = false
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	match kind_name:
		&"banteng":
			max_hp = GFase2Config.BANTENG_HP
			score_value = GFase2Config.BANTENG_SCORE
		&"gurita":
			max_hp = GFase2Config.GURITA_HP
			score_value = GFase2Config.GURITA_SCORE
		_:
			max_hp = GFase2Config.CHIMERA_HP
			score_value = GFase2Config.CHIMERA_SCORE
	hp = max_hp
	damage = 0
	radius = GFase2Art.minion_radius(kind_name)
	collision_layer = 0
	collision_mask = 0

	rig.texture_filter = GFase2Art.FILTER
	rig.enable_smoothing(0.07, 22.0)
	var idle := GFase2Art.minion(kind_name, &"idle")
	var atk := GFase2Art.minion(kind_name, &"attack")
	rig.add_pose(&"idle", [idle], 1.0 / 1.2, true, {"rise": 1.4, "breathe": 0.04, "curve": "wave"})
	rig.add_pose(&"windup", [idle], 1.0 / 0.6, true, {"shake": 0.8, "breathe": 0.06, "curve": "wave"})
	rig.add_pose(&"attack", [atk], 1.0, true, {"shake": 0.5, "squash": 0.09, "lunge": 3.0})
	rig.add_pose(&"hurt", [idle], 3.0, false, {"recoil": 3.0, "shake": 1.2, "blend": 0.04})
	rig.add_pose(&"die", [atk], 1.1, false, {"rot": 0.5, "rise": -5.0, "hold": true, "curve": "ease"})
	rig.play(&"idle")
	rig.scale = Vector2(0.25, 0.25)

	_overlay2.z_index = 3
	_overlay2.draw.connect(_draw_overlay2)
	add_child(_overlay2)

	_invuln = 0.4
	_go(Step.SPAWN)
	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)
		GBossSfx.cue(arena, "f2_kroco_lahir")
		GBossFx.shock(arena.fx_layer(), global_position, 16.0, Color(0.8, 0.5, 1.0, 0.9))


func center() -> Vector2:
	return global_position


func is_targetable() -> bool:
	return is_alive() and step != Step.SPAWN


func is_dangerous() -> bool:
	return step == Step.ATTACK


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_step_t += dt
	_minion_cd = maxf(_minion_cd - dt, 0.0)

	match step:
		Step.SPAWN:
			var t := clampf(_step_t / 0.4, 0.0, 1.0)
			rig.scale = Vector2.ONE * lerpf(0.25, 1.0, ease(t, 0.35))
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * dt))
			if t >= 1.0:
				rig.scale = Vector2.ONE
				if ambush:
					# Ambush: langsung ancang-ancang ke Bara (tetap ada tanda
					# serangan, jadi masih bisa dihindari — tapi cepat).
					_dir = _to_player()
					_go(Step.WINDUP)
				else:
					_go(Step.IDLE)
		Step.IDLE:
			_tick_idle(dt)
		Step.WINDUP:
			_tick_windup(dt)
		Step.ATTACK:
			_tick_attack(dt)
		Step.RECOVER:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * dt))
			if _step_t >= _recover_time():
				_go(Step.IDLE)

	var to := _to_player()
	if step != Step.ATTACK and absf(to.x) > 0.1:
		rig.facing_right = to.x > 0.0
	global_position += (velocity + knock) * dt
	knock *= exp(-7.0 * dt)
	_clamp_inside()
	_overlay2.queue_redraw()


func _clamp_inside() -> void:
	var s := ArenaConfig.ARENA_SIZE
	var m := radius + 2.0
	var p := global_position
	p.x = clampf(p.x, m, s.x - m)
	p.y = clampf(p.y, m + 14.0, s.y - m)
	# Banteng yang menabrak dinding saat menyeruduk berhenti (tidak memantul).
	if step == Step.ATTACK and kind_name == &"banteng" and p != global_position:
		_go(Step.RECOVER)
	global_position = p


func _go(s: Step) -> void:
	step = s
	_step_t = 0.0
	match s:
		Step.IDLE:
			rig.play(&"idle")
		Step.WINDUP:
			rig.play(&"windup")
			_hit_done = false
			_lunge = 0
			if arena != null and is_instance_valid(arena):
				GBossSfx.cue(arena, "f2_barisan_tik", 1.3, -2.0)
		Step.ATTACK:
			rig.play(&"attack")
			if arena != null and is_instance_valid(arena):
				GBossSfx.cue(arena, _attack_cue())
		Step.RECOVER:
			rig.play(&"idle")


func _idle_time() -> float:
	match kind_name:
		&"banteng": return GFase2Config.BANTENG_IDLE
		&"gurita": return GFase2Config.GURITA_ATTACK_EVERY
		_: return GFase2Config.CHIMERA_IDLE


func _windup_time() -> float:
	match kind_name:
		&"banteng": return GFase2Config.BANTENG_WINDUP
		&"gurita": return GFase2Config.GURITA_WINDUP
		_: return GFase2Config.CHIMERA_WINDUP


func _recover_time() -> float:
	match kind_name:
		&"banteng": return GFase2Config.BANTENG_RECOVER
		&"gurita": return GFase2Config.GURITA_RECOVER
		_: return GFase2Config.CHIMERA_RECOVER


# ------------------------------------------------------------------ langkah

func _tick_idle(dt: float) -> void:
	if kind_name == &"gurita":
		# Melayang pelan mengikuti Bara.
		var want := _to_player() * GFase2Config.GURITA_FOLLOW_SPEED
		velocity = velocity.move_toward(want, 150.0 * dt)
	else:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	if _step_t >= _idle_time() and _minion_cd <= 0.0:
		_dir = _to_player()
		_go(Step.WINDUP)


func _tick_windup(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
	var t := clampf(_step_t / maxf(_windup_time(), 0.01), 0.0, 1.0)
	if t < GFase2Config.AIM_LOCK_AT:
		_dir = _to_player()
	if _step_t >= _windup_time():
		_go(Step.ATTACK)
		if kind_name == &"banteng":
			velocity = _dir * GFase2Config.BANTENG_SPEED
			rig.facing_right = _dir.x >= 0.0
		elif kind_name == &"chimera":
			velocity = _dir * GFase2Config.CHIMERA_LUNGE_SPEED


func _tick_attack(dt: float) -> void:
	match kind_name:
		&"banteng":
			velocity = _dir * GFase2Config.BANTENG_SPEED
			if not _hit_done and _touching(GFase2Config.BANTENG_HIT_RADIUS):
				_hit_done = true
				_hurt_player(GFase2Config.BANTENG_DAMAGE, _dir, GFase2Config.BANTENG_KNOCKBACK)
			if _step_t >= GFase2Config.BANTENG_CHARGE_TIME:
				velocity *= 0.25
				_go(Step.RECOVER)
		&"gurita":
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			if not _hit_done and _touching(GFase2Config.GURITA_RADIUS):
				_hit_done = true
				var d := _to_player()
				_hurt_player(GFase2Config.GURITA_DAMAGE, d, GFase2Config.GURITA_KNOCKBACK)
			if _step_t >= GFase2Config.GURITA_LASH_TIME:
				if arena != null and is_instance_valid(arena):
					GBossFx.shock(arena.fx_layer(), global_position, GFase2Config.GURITA_RADIUS,
						Color(0.7, 0.5, 1.0))
				_go(Step.RECOVER)
		_:
			# Chimera: 3 lompatan berurutan ke arah berbeda.
			velocity = _dir * GFase2Config.CHIMERA_LUNGE_SPEED
			if not _hit_done and _touching(radius + 4.0):
				_hit_done = true
				_hurt_player(GFase2Config.CHIMERA_DAMAGE, _dir, GFase2Config.CHIMERA_KNOCKBACK)
			if _step_t >= GFase2Config.CHIMERA_LUNGE_TIME:
				_lunge += 1
				if _lunge >= 3:
					velocity *= 0.2
					_go(Step.RECOVER)
				else:
					_step_t = 0.0
					_hit_done = false
					# Lompatan berikutnya: ke Bara, atau menyerong (3 kepala).
					var base := _to_player()
					_dir = base.rotated(randf_range(-0.9, 0.9)) if _lunge == 1 else base
					velocity = _dir * GFase2Config.CHIMERA_LUNGE_SPEED


func _touching(r: float) -> bool:
	var pl := _player_actor()
	if pl == null:
		return false
	return pl.center().distance_to(global_position) <= r + pl.radius


func _hurt_player(dmg: int, dir: Vector2, kb: float) -> void:
	if boss != null and is_instance_valid(boss) and boss.has_method("hit_player"):
		boss.call("hit_player", dmg, dir, kb)
	elif arena != null and is_instance_valid(arena):
		arena.on_enemy_projectile_hit(dmg, dir, kb)


func _player_actor() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	var pl := arena.player_actor()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return null
	return pl


func _to_player() -> Vector2:
	var pl: ArenaActor = arena.player_actor() if arena != null and is_instance_valid(arena) else null
	if pl == null:
		return _dir
	var to := pl.center() - global_position
	return to.normalized() if to.length() > 0.5 else _dir


# ------------------------------------------------------------------ kena / mati

func _modify_knockback(force: float) -> float:
	return force * (0.15 if step == Step.ATTACK else 0.5)


func _on_hurt(_dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	rig.flash()
	rig.shake(1.4)
	if step == Step.IDLE:
		rig.play(&"hurt", 1.4)


func _die() -> void:
	if dead:
		return
	state = State.DEAD
	velocity = Vector2.ZERO
	rig.play(&"die")
	super._die()
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.DEATH, global_position, Vector2.UP, 0.9)
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)


## Lenyap tanpa skor (bos kalah).
func fizzle() -> void:
	if dead:
		return
	dead = true
	hp = 0
	state = State.DEAD
	set_physics_process(false)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)


# ------------------------------------------------------------------ tanda serangan

func _draw_overlay2() -> void:
	if dead or step != Step.WINDUP:
		return
	var t := clampf(_step_t / maxf(_windup_time(), 0.01), 0.0, 1.0)
	var locked := t >= GFase2Config.AIM_LOCK_AT
	match kind_name:
		&"banteng":
			var len_px := GFase2Config.BANTENG_SPEED * GFase2Config.BANTENG_CHARGE_TIME
			GBossFx.line(_overlay2, Vector2.ZERO, _dir * len_px, GBossFx.COLOR_MELEE, t, locked)
		&"gurita":
			GBossFx.circle(_overlay2, Vector2.ZERO, GFase2Config.GURITA_RADIUS,
				GBossFx.COLOR_AREA, t, locked, t)
		_:
			var reach := GFase2Config.CHIMERA_LUNGE_SPEED * GFase2Config.CHIMERA_LUNGE_TIME
			GBossFx.line(_overlay2, Vector2.ZERO, _dir * reach, GBossFx.COLOR_MELEE, t, locked)
	GBossFx.bang(_overlay2, Vector2(0.0, -radius - 8.0), _step_t)


## Bunyi serangan sesuai jenis kroco.
func _attack_cue() -> String:
	match kind_name:
		&"gurita": return "f2_kroco_gurita"
		&"chimera": return "f2_kroco_chimera"
		_: return "f2_kroco_banteng_seruduk"
