class_name ArenaEnemy
extends ArenaActor
## Satu musuh di arena real-time. Perilakunya dipilih dari datanya:
##
##   HEALER (Dukun)   : tidak menyerang. Menempel ke kawanan, mendatangi kawan
##                      dengan HP (persen) terendah, lalu denyut menyembuhkan
##                      semua kawan di dalam lingkarannya.
##   TOMBAK           : berkeliling di sekitar Bara, lalu menyeruduk lurus ke
##                      titik TEBAKAN (posisi Bara + kecepatannya x waktu tempuh).
##   MBAH (Mbah Bagas): menjaga jarak. Kalau tidak perlu bergerak cukup lama,
##                      mengisi bola api yang membesar, lalu melepaskannya.
##
##   TIANG (Tiang Dunia): hampir diam, model 3D. Berdengung (garis merah menunjuk
##                      Bara, terkunci di tengah ancang-ancang) -> menyodok
##                      sepanjang garis (bahaya hanya sebentar) -> pulih.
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

enum Kind { CHASER, ARCHER, TIANG, HEALER, TOMBAK, MBAH }
enum State { SPAWNING, MOVE, WINDUP, ATTACK, RECOVER, DEAD }

const SPAWN_TIME := 0.6
## Ancang-ancang terkunci arahnya pada titik ini (0..1). Setelahnya pemain
## masih punya waktu untuk menghindar.
const AIM_LOCK_AT := 0.65
const COLOR_WINDUP_CHASER := Color(1.0, 0.35, 0.25)
const COLOR_WINDUP_ARCHER := Color(0.85, 0.5, 1.0)
const COLOR_HEAL := Color(0.45, 1.0, 0.35)
const COLOR_WINDUP_MBAH := Color(1.0, 0.6, 0.15)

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
var _tiang: TiangRig = null          ## rig 3D, hanya untuk Kind.TIANG
var _aim_dist := 1000.0              ## jarak ke Bara saat bidikan terakhir diperbarui
var _strike_hit := false
var _current_attack := &"attack"   ## animasi serangan Tiang yang sedang dimainkan

# --- angka per-musuh (diisi setup() dari ArenaConfig + penimpa ArenaEnemyData)
var heal_radius := ArenaConfig.HEALER_HEAL_RADIUS
var heal_percent := ArenaConfig.HEALER_HEAL_PERCENT
var heal_cooldown := ArenaConfig.HEALER_COOLDOWN
var prediction := ArenaConfig.TOMBAK_PREDICTION
var charge_duration := ArenaConfig.TOMBAK_CHARGE_TIME
var fireball_charge_time := ArenaConfig.MBAH_CHARGE_TIME
var calm_time := ArenaConfig.MBAH_CALM_TIME
var fireball_radius := ArenaConfig.MBAH_FIREBALL_RADIUS

# --- healer
## Kawan yang sedang didatangi (null = tidak ada yang perlu disembuhkan).
var heal_target: ArenaEnemy = null
var _heal_cd := 0.0

# --- Tombak
## Titik tebakan saat bidikan terkunci (untuk tanda "x" dan tes).
var predicted_point := Vector2.ZERO
var _vel_avg := Vector2.ZERO
var _last_player_pos := Vector2.INF
var _idle_timer := 0.0
## Lama serudukan yang sedang/akan dijalankan (dihitung saat bidikan terkunci).
var charge_time_actual := ArenaConfig.TOMBAK_CHARGE_TIME

# --- Mbah Bagas
## Lama Mbah sudah "tenang" (tidak perlu mundur/maju) — mengisi kalau penuh.
var calm := 0.0
## Bola api yang sedang diisi (null kalau tidak mengisi).
var fireball: MbahFireball = null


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
			ArenaEnemyData.Behavior.TIANG: kind = Kind.TIANG
			ArenaEnemyData.Behavior.HEALER: kind = Kind.HEALER
			ArenaEnemyData.Behavior.TOMBAK: kind = Kind.TOMBAK
			ArenaEnemyData.Behavior.MBAH: kind = Kind.MBAH
		size_scale = maxf(ad.size_scale, 0.3)
		_knock_taken = maxf(ad.knockback_taken, 0.0)
		_arrows = maxi(ad.arrows_per_shot, 1)
		is_boss = ad.is_boss
		heal_radius = ArenaEnemyData.pick(ad.heal_radius, heal_radius)
		heal_percent = ArenaEnemyData.pick(ad.heal_percent, heal_percent)
		heal_cooldown = ArenaEnemyData.pick(ad.heal_cooldown, heal_cooldown)
		prediction = ArenaEnemyData.pick(ad.prediction, prediction)
		charge_duration = ArenaEnemyData.pick(ad.charge_duration, charge_duration)
		fireball_charge_time = ArenaEnemyData.pick(ad.charge_time, fireball_charge_time)
		calm_time = ArenaEnemyData.pick(ad.calm_time, calm_time)
		fireball_radius = ArenaEnemyData.pick(ad.fireball_radius, fireball_radius)
	var speed_mult := ad.speed_mult if ad != null else 1.0
	var windup_mult := ad.windup_mult if ad != null else 1.0

	max_hp = maxi(int(round(d.max_hp * ArenaConfig.ENEMY_HP_SCALE)), 1)
	hp = max_hp
	damage = maxi(int(round(d.attack_damage * ArenaConfig.ENEMY_DAMAGE_SCALE)), 1)
	score_value = d.score
	# Angka tidak masuk akal (negatif) dijepit supaya tidak pernah macet/crash.
	heal_radius = maxf(heal_radius, 1.0)
	heal_percent = clampf(heal_percent, 0.0, 1.0)
	heal_cooldown = maxf(heal_cooldown, 0.1)
	prediction = maxf(prediction, 0.0)
	charge_duration = maxf(charge_duration, 0.05)
	fireball_charge_time = maxf(fireball_charge_time, 0.1)
	calm_time = maxf(calm_time, 0.0)
	fireball_radius = maxf(fireball_radius, 1.0)
	var heal_cast := ArenaConfig.HEALER_CAST_TIME
	if ad != null:
		heal_cast = ArenaEnemyData.pick(ad.heal_cast_time, heal_cast)
	if kind == Kind.HEALER:
		_speed = ArenaConfig.HEALER_SPEED * speed_mult
		_accel = ArenaConfig.HEALER_ACCEL
		_windup = maxf(heal_cast, 0.1) * windup_mult
		radius = ArenaConfig.HEALER_RADIUS * size_scale
		ArenaArt.apply_healer_poses(rig)
		_heal_cd = 0.8   # denyut pertama tidak langsung saat muncul
	elif kind == Kind.TOMBAK:
		_speed = ArenaConfig.TOMBAK_WANDER_SPEED * speed_mult
		_accel = ArenaConfig.TOMBAK_ACCEL
		_windup = ArenaConfig.TOMBAK_WINDUP * windup_mult
		radius = ArenaConfig.TOMBAK_RADIUS * size_scale
		ArenaArt.apply_tombak_poses(rig)
	elif kind == Kind.MBAH:
		_speed = ArenaConfig.MBAH_SPEED * speed_mult
		_accel = ArenaConfig.MBAH_ACCEL
		_windup = fireball_charge_time * windup_mult
		radius = ArenaConfig.MBAH_RADIUS * size_scale
		ArenaArt.apply_mbah_poses(rig)
	elif kind == Kind.TIANG:
		_speed = ArenaConfig.TIANG_SPEED * speed_mult
		_accel = ArenaConfig.TIANG_ACCEL
		# Lama ancang-ancang = lama animasi `windup` (dengung), bukan angka tebakan.
		_windup = maxf(_tiang_rig().pose_length(&"windup"), 0.3) * windup_mult
		radius = ArenaConfig.TIANG_RADIUS * size_scale
	elif kind == Kind.CHASER:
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


## Rig 3D Tiang. Dibuat sekali, menggantikan PoseAnimator bawaan ArenaActor.
func _tiang_rig() -> TiangRig:
	if _tiang == null:
		_tiang = ArenaArt.make_tiang_rig()
		remove_child(rig)
		rig.queue_free()
		rig = _tiang
		add_child(rig)
	return _tiang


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
	if kind == Kind.TOMBAK:
		_track_player_velocity(dt, pl)
	if pl != null:
		var to := pl.center() - center()
		# Tiang tidak menoleh kiri-kanan: seluruh modelnya diputar membidik.
		if absf(to.x) > 2.0 and state != State.ATTACK and kind != Kind.TIANG:
			rig.facing_right = to.x > 0.0

	match state:
		State.SPAWNING:
			modulate.a = clampf(_state_time / SPAWN_TIME, 0.0, 1.0)
			velocity = Vector2.ZERO
			if _state_time >= SPAWN_TIME:
				modulate.a = 1.0
				_enter(State.MOVE)
		State.MOVE:
			if kind == Kind.TIANG:
				_drift_tiang(dt, pl)
			elif kind == Kind.HEALER:
				_move_healer(dt, pl)
			elif kind == Kind.TOMBAK:
				_move_tombak(dt, pl)
			elif kind == Kind.MBAH:
				_move_mbah(dt, pl)
			elif kind == Kind.CHASER:
				_chase(dt, pl)
			else:
				_position_archer(dt, pl)
		State.WINDUP:
			if kind == Kind.HEALER:
				_process_heal_cast(dt)
			elif kind == Kind.MBAH:
				_process_fireball_charge(dt, pl)
			else:
				_process_windup(dt, pl)
		State.ATTACK:
			_process_attack(dt, pl)
		State.RECOVER:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			var recover := ArenaConfig.CHASER_RECOVER if kind == Kind.CHASER else 0.4
			if kind == Kind.TIANG:
				recover = ArenaConfig.TIANG_COOLDOWN
			elif kind == Kind.TOMBAK:
				recover = ArenaConfig.TOMBAK_RECOVER
			elif kind == Kind.MBAH:
				recover = ArenaConfig.MBAH_RECOVER
			elif kind == Kind.HEALER:
				recover = 0.35   # pose menyebar selesai, lalu bebas lagi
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
			if kind == Kind.TIANG:
				_current_attack = _pick_tiang_attack()   # dipilih sekarang supaya peringatan cocok
			rig.play(&"windup")
		State.ATTACK:
			rig.tint(Color.WHITE)
			_lunge_hit = false
			_strike_hit = false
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
	# Tombak membidik TITIK TEBAKAN, bukan posisi Bara sekarang.
	if not _aim_locked and pl != null and pl.is_alive():
		var goal := pl.center()
		if kind == Kind.TOMBAK:
			# Sisa ancang-ancang: Bara masih bergerak selama itu.
			var wait := maxf(_windup - _state_time, 0.0)
			predicted_point = predict_point(center(), pl.center(), _vel_avg,
				ArenaConfig.TOMBAK_CHARGE_SPEED, prediction, wait)
			goal = predicted_point
			# Panjang serudukan = secukupnya untuk sampai ke titik tebakan.
			var need := center().distance_to(predicted_point) / maxf(ArenaConfig.TOMBAK_CHARGE_SPEED, 1.0)
			charge_time_actual = clampf(need, charge_duration * 0.5, charge_duration * ArenaConfig.TOMBAK_CHARGE_STRETCH)
		var to := goal - center()
		if to.length() > 0.5:
			_aim = to.normalized()
	if t >= (ArenaConfig.TIANG_AIM_LOCK_AT if kind == Kind.TIANG else AIM_LOCK_AT):
		_aim_locked = true
	if kind == Kind.TIANG:
		_aim_tiang(dt, pl)
	var col := COLOR_WINDUP_ARCHER if kind == Kind.ARCHER else COLOR_WINDUP_CHASER
	rig.tint(Color.WHITE.lerp(Color(1.0 + col.r, 1.0 + col.g * 0.5, 1.0 + col.b * 0.5), t * 0.7))
	if _state_time >= _windup:
		if kind == Kind.TIANG:
			_enter(State.ATTACK)
			velocity = Vector2.ZERO
			rig.play(_current_attack)
		elif kind == Kind.TOMBAK:
			_enter(State.ATTACK)
			velocity = _aim * ArenaConfig.TOMBAK_CHARGE_SPEED
			rig.facing_right = _aim.x >= 0.0
			rig.play(&"attack")
		elif kind == Kind.CHASER:
			_enter(State.ATTACK)
			velocity = _aim * ArenaConfig.CHASER_LUNGE_SPEED
			rig.facing_right = _aim.x >= 0.0
			rig.play(&"attack", 1.2)
		else:
			_shoot()
			_enter(State.RECOVER)


func _process_attack(_dt: float, pl: ArenaActor) -> void:
	if kind == Kind.TIANG:
		_process_strike(pl)
		return
	if kind == Kind.TOMBAK:
		_process_charge(pl)
		return
	if kind == Kind.HEALER or kind == Kind.MBAH:
		velocity = velocity.lerp(Vector2.ZERO, 0.2)
		if _state_time >= 0.25:
			_enter(State.RECOVER)
		return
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


# ------------------------------------------------------------------ Tiang Dunia

## Melayang sangat pelan mendekati Bara. Mulai ancang-ancang kalau Bara masuk
## jangkauan sodokan; tidak perlu mendekat, garisnya panjang.
func _drift_tiang(dt: float, pl: ArenaActor) -> void:
	if pl == null or not pl.is_alive():
		_drift(dt)
		return
	var to := pl.center() - center()
	var dist := to.length()
	var want := to.normalized() if dist > 0.1 else Vector2.ZERO
	# Tetap menjaga jarak dari asteroid dan musuh lain, tapi nyaris diam.
	want = (want + _separation() + _avoid_obstacles(want)).normalized()
	_steer(dt, want * _speed)
	if not rig.is_busy():
		rig.play(&"idle")
	_tiang.relax(dt)   # belum membidik: pelan-pelan tegak lagi
	if dist <= ArenaConfig.TIANG_TRIGGER_RANGE:
		_aim = to.normalized()
		_enter(State.WINDUP)


## Putar model menuju `_aim`. Yang dikunci adalah SASARANNYA (`_aim` dan jarak
## `_aim_dist` berhenti diperbarui saat bidikan terkunci), bukan putarannya:
## model tetap berputar sampai tepat di sasaran terkunci. Kalau putarannya ikut
## dibekukan, Bara yang bergerak cepat tepat sebelum kunci membuat garis berhenti
## beberapa derajat dari arah yang dijanjikan.
func _aim_tiang(dt: float, pl: ArenaActor) -> void:
	if _tiang == null:
		return
	if not _aim_locked:
		_aim_dist = center().distance_to(pl.center()) if pl != null else 1000.0
	_tiang.aim(_aim, _aim_dist, dt)


## Sodokan: bahaya hanya selama jendela [TIANG_STRIKE_START, TIANG_STRIKE_END]
## (garis penuh). Setelah itu garisnya menyusut, jadi tidak lagi melukai.
## Bara kena sekali per sodokan.
func _process_strike(pl: ArenaActor) -> void:
	velocity = Vector2.ZERO
	var can_hit := not _strike_hit and pl != null and pl.is_alive() and not pl.is_invulnerable()
	if _tiang.attack_uses_marker(_current_attack):
		# Penanda %Hit yang di-keyframe: bahaya & bentuknya ditentukan animasi.
		if can_hit and _tiang.hit_touches(pl.center(), pl.radius):
			_strike_hit = true
			if arena != null and is_instance_valid(arena):
				arena.on_enemy_melee_hit(self, damage, (pl.center() - center()).normalized(), ArenaConfig.TIANG_KNOCKBACK)
	else:
		# Animasi `attack` lama tanpa penanda: garis serangan terukur.
		var in_window := _state_time >= ArenaConfig.TIANG_STRIKE_START and _state_time <= ArenaConfig.TIANG_STRIKE_END
		if in_window and can_hit and _tiang.beam_hits(pl.center(), pl.radius):
			_strike_hit = true
			if arena != null and is_instance_valid(arena):
				arena.on_enemy_melee_hit(self, damage, _tiang.beam_direction(), ArenaConfig.TIANG_KNOCKBACK)
	if _state_time >= _tiang.pose_length(_current_attack):
		_enter(State.RECOVER)


## Pilih animasi serangan untuk sisa HP sekarang (fase bos). Kalau animasinya
## belum dibuat, jatuh ke "attack". Tiang non-bos selalu "attack".
func _pick_tiang_attack() -> StringName:
	if not is_boss:
		return &"attack"
	var frac := float(hp) / float(maxi(max_hp, 1))
	var attacks: Array = []
	for phase in ArenaConfig.TIANG_BOSS_PHASES:
		if frac <= float(phase.get("below", 1.0)):
			attacks = phase.get("attacks", [])
	var pick := &"attack"
	if not attacks.is_empty():
		pick = StringName(attacks[_rng.randi() % attacks.size()])
	return pick if _tiang.has_pose(pick) else &"attack"


# ------------------------------------------------------------------ Dukun Penyembuh

## Kawan = musuh hidup lain yang bukan healer (healer tidak saling menyembuhkan,
## supaya dua healer tidak membuat pertarungan tanpa akhir).
func _allies() -> Array[ArenaEnemy]:
	var out: Array[ArenaEnemy] = []
	if arena == null or not is_instance_valid(arena):
		return out
	for e in arena.living_enemies():
		var ae := e as ArenaEnemy
		if ae != null and ae != self and ae.kind != Kind.HEALER and ae.state != State.SPAWNING:
			out.append(ae)
	return out


## Kawan terluka dengan HP (PERSEN) terendah, atau null kalau semua penuh.
func pick_heal_target() -> ArenaEnemy:
	var best: ArenaEnemy = null
	var best_frac := 1.0
	for a in _allies():
		if a.hp >= a.max_hp:
			continue
		var frac := float(a.hp) / float(maxi(a.max_hp, 1))
		if frac < best_frac:
			best_frac = frac
			best = a
	return best


## Kawan terluka di dalam lingkaran penyembuhan sekarang.
func allies_in_heal_range() -> Array[ArenaEnemy]:
	var out: Array[ArenaEnemy] = []
	for a in _allies():
		if a.hp < a.max_hp and a.center().distance_to(center()) <= heal_radius:
			out.append(a)
	return out


func _move_healer(dt: float, pl: ArenaActor) -> void:
	_heal_cd = maxf(_heal_cd - dt, 0.0)
	heal_target = pick_heal_target()
	var want := Vector2.ZERO
	if heal_target != null:
		var to := heal_target.center() - center()
		var d := to.length()
		if d > ArenaConfig.HEALER_FOLLOW_RANGE:
			want = to / maxf(d, 0.001)          # datangi kawan yang paling parah
		elif _heal_cd <= 0.0:
			_aim = to.normalized() if d > 0.5 else Vector2.RIGHT
			_enter(State.WINDUP)                # sudah dekat: rapal
			return
	else:
		# Tidak ada yang luka: diam di dekat kawanan (keputusan pemilik), tidak kabur.
		var allies := _allies()
		if not allies.is_empty():
			var mid := Vector2.ZERO
			for a in allies:
				mid += a.center()
			mid /= allies.size()
			var to_mid := mid - center()
			if to_mid.length() > ArenaConfig.HEALER_HUDDLE_RANGE:
				want = to_mid.normalized() * 0.6
	# Beri sedikit ruang dari Bara (bergeser, bukan kabur).
	if pl != null and pl.is_alive():
		var away := center() - pl.center()
		var dp := away.length()
		if dp < ArenaConfig.HEALER_PLAYER_SPACE and dp > 0.01:
			want += away / dp * (1.0 - dp / ArenaConfig.HEALER_PLAYER_SPACE)
	if want.length_squared() > 0.0001:
		want = (want + _separation() + _avoid_obstacles(want)).normalized() * minf(want.length(), 1.0)
	_steer(dt, want * _speed)
	if not rig.is_busy():
		rig.play(&"move" if velocity.length() > 6.0 else &"idle")


## Merapal: diam, aura membesar. Di akhir, satu denyut menyembuhkan semua kawan
## terluka di dalam lingkaran (masing-masing heal_percent dari max HP-nya).
func _process_heal_cast(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * dt))
	var t := clampf(_state_time / maxf(_windup, 0.01), 0.0, 1.0)
	rig.tint(Color.WHITE.lerp(Color(1.4, 2.0, 1.3), t * 0.6))
	if _state_time >= _windup:
		heal_pulse()
		_heal_cd = heal_cooldown
		_enter(State.ATTACK)
		rig.play(&"attack")


## Satu denyut penyembuhan. Publik supaya tes (dan event cerita) bisa memicunya.
## Mengembalikan total HP yang dipulihkan.
func heal_pulse() -> int:
	var total := 0
	for a in allies_in_heal_range():
		total += a.receive_heal(maxi(int(round(a.max_hp * heal_percent)), 1))
	if arena != null and is_instance_valid(arena):
		ArenaFx.ring(arena.fx_layer(), center(), heal_radius, COLOR_HEAL, 0.5)
	return total


## Disembuhkan healer. Tidak pernah melebihi max HP; musuh mati tidak bisa
## disembuhkan. Mengembalikan HP yang benar-benar pulih.
func receive_heal(amount: int) -> int:
	if not is_alive() or amount <= 0:
		return 0
	var healed := mini(amount, max_hp - hp)
	if healed <= 0:
		return 0
	hp += healed
	rig.flash(Color(1.4, 2.6, 1.4), 0.18)
	if arena != null and is_instance_valid(arena):
		ArenaFx.number(arena.fx_layer(), center() + Vector2(0.0, -10.0), "+%d" % healed, COLOR_HEAL)
	return healed


# ------------------------------------------------------------------ Tombak

## TITIK TEBAKAN: di mana Bara akan berada saat ujung tombak sampai, kalau Bara
## terus bergerak dengan kecepatan sekarang.
##   accuracy = TOMBAK_PREDICTION: 0 = posisi sekarang, 1 = tebakan penuh,
##              > 1 = kelebihan memimpin.
##   delay    = detik sebelum serudukan benar-benar MULAI (sisa ancang-ancang).
##              Tanpa ini tebakan selalu kurang jauh: Bara masih berjalan selama
##              Tombak menurunkan tombaknya.
## Jarak ke titik tebakan ikut mengubah waktu tempuh, jadi dihitung dua kali
## (sekali lagi memakai hasil pertama) — sudah cukup dekat.
## Fungsi murni (static) supaya bisa dites tanpa arena.
static func predict_point(from: Vector2, target: Vector2, target_velocity: Vector2,
		projectile_speed: float, accuracy: float, delay := 0.0) -> Vector2:
	if projectile_speed <= 0.0 or accuracy <= 0.0:
		return target
	var wait := maxf(delay, 0.0)
	var guess := target
	for i in 2:
		var travel := wait + from.distance_to(guess) / projectile_speed
		var lead := target_velocity * travel * accuracy
		if lead.length() > ArenaConfig.TOMBAK_PREDICTION_MAX_LEAD:
			lead = lead.normalized() * ArenaConfig.TOMBAK_PREDICTION_MAX_LEAD
		guess = target + lead
	return guess


## Kecepatan Bara dirata-rata (TOMBAK_VELOCITY_WINDOW) — dibaca dari perubahan
## posisinya, jadi dash, dorongan, dan geser semua ikut terhitung.
func _track_player_velocity(dt: float, pl: ArenaActor) -> void:
	if pl == null or dt <= 0.0:
		return
	var p := pl.center()
	if _last_player_pos != Vector2.INF:
		var v := (p - _last_player_pos) / dt
		var k := 1.0 - exp(-dt / maxf(ArenaConfig.TOMBAK_VELOCITY_WINDOW, 0.01))
		_vel_avg = _vel_avg.lerp(v, k)
	_last_player_pos = p


## Berkeliling di sekitar Bara pada jarak nyaman; menyeruduk kalau sudah cukup
## lama berkeliling dan Bara dalam jangkauan.
func _move_tombak(dt: float, pl: ArenaActor) -> void:
	_idle_timer += dt
	if pl == null or not pl.is_alive():
		_drift(dt)
		return
	var to := pl.center() - center()
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var want := Vector2.ZERO
	var ring := ArenaConfig.TOMBAK_WANDER_RANGE
	if dist > ring + 25.0:
		want = dir * 0.8
	elif dist < ring - 25.0:
		want = -dir * 0.8
	_strafe_timer -= dt
	if _strafe_timer <= 0.0:
		_strafe_timer = _rng.randf_range(1.0, 2.2)
		_strafe_sign = -_strafe_sign
	want += dir.orthogonal() * _strafe_sign * 0.7     # memutar
	want = (want + _separation() + _avoid_obstacles(want)).normalized()
	_steer(dt, want * _speed)
	if not rig.is_busy():
		rig.play(&"move" if velocity.length() > 6.0 else &"idle")
	# Jangkauan serudukan terpanjang; menyeruduk dari lebih jauh = pasti kurang.
	var reach := ArenaConfig.TOMBAK_CHARGE_SPEED * charge_duration * ArenaConfig.TOMBAK_CHARGE_STRETCH
	if _idle_timer >= ArenaConfig.TOMBAK_IDLE_TIME and dist <= minf(ArenaConfig.TOMBAK_TRIGGER_RANGE, reach):
		_idle_timer = 0.0
		_enter(State.WINDUP)


## Menyeruduk: lurus ke arah terkunci, kena sekali.
func _process_charge(pl: ArenaActor) -> void:
	velocity = _aim * ArenaConfig.TOMBAK_CHARGE_SPEED
	if not _lunge_hit and pl != null and pl.is_alive() and not pl.is_invulnerable():
		var reach := ArenaConfig.TOMBAK_HIT_RADIUS * size_scale + pl.radius
		if center().distance_to(pl.center()) <= reach:
			_lunge_hit = true
			if arena != null and is_instance_valid(arena):
				arena.on_enemy_melee_hit(self, damage, _aim, ArenaConfig.TOMBAK_KNOCKBACK)
	if _state_time >= charge_time_actual:
		velocity *= 0.25
		_idle_timer = 0.0
		_enter(State.RECOVER)


# ------------------------------------------------------------------ Mbah Bagas

## Jaga jarak. "Tenang" = Bara di antara MBAH_RANGE_MIN dan MBAH_RANGE_MAX, jadi
## dia tidak perlu mundur atau maju. Tenang cukup lama -> mulai mengisi.
func _move_mbah(dt: float, pl: ArenaActor) -> void:
	if pl == null or not pl.is_alive():
		calm = 0.0
		_drift(dt)
		return
	var to := pl.center() - center()
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var want := Vector2.ZERO
	var speed := _speed
	if dist < ArenaConfig.MBAH_RANGE_MIN:
		want = -dir                                   # terlalu dekat: mundur!
		speed *= ArenaConfig.MBAH_RETREAT_SPEED_MULT
		calm = 0.0
	elif dist > ArenaConfig.MBAH_RANGE_MAX:
		want = dir * 0.8                              # terlalu jauh: mendekat
		calm = 0.0
	else:
		calm += dt                                    # tidak perlu bergerak
	want += _wall_push() + _separation()
	if want.length_squared() > 0.0001:
		want = (want + _avoid_obstacles(want)).normalized()
	_steer(dt, want * speed)
	if not rig.is_busy():
		rig.play(&"move" if velocity.length() > 6.0 else &"idle")
	if calm >= calm_time:
		calm = 0.0
		_start_fireball()


## Dorong menjauh dari dinding arena supaya Mbah tidak mundur sampai terpojok.
func _wall_push() -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	var p := global_position
	var m := 60.0
	var push := Vector2.ZERO
	if p.x < m: push.x += (m - p.x) / m
	if p.x > size.x - m: push.x -= (p.x - (size.x - m)) / m
	if p.y < m: push.y += (m - p.y) / m
	if p.y > size.y - m: push.y -= (p.y - (size.y - m)) / m
	return push


func _staff_tip() -> Vector2:
	# Ujung tongkat ada di depan badan, setinggi dada (gambar menghadap kanan).
	var dir := 1.0 if rig.facing_right else -1.0
	return Vector2(14.0 * dir, -24.0) * size_scale


func _start_fireball() -> void:
	_drop_fireball()
	fireball = MbahFireball.new()
	fireball.duration = fireball_charge_time
	fireball.full_radius = fireball_radius
	fireball.position = _staff_tip()
	add_child(fireball)
	_enter(State.WINDUP)


## Mengisi: bola membesar. Masih boleh mundur pelan; kalau Bara terlalu dekat,
## pengisian batal (bola padam) dan dia kembali menjaga jarak.
func _process_fireball_charge(dt: float, pl: ArenaActor) -> void:
	if fireball == null or not is_instance_valid(fireball):
		_enter(State.MOVE)
		return
	var want := Vector2.ZERO
	if pl != null and pl.is_alive():
		var to := pl.center() - center()
		var dist := to.length()
		if ArenaConfig.MBAH_CHARGE_BREAK_RANGE > 0.0 and dist < ArenaConfig.MBAH_CHARGE_BREAK_RANGE:
			_drop_fireball()
			_enter(State.MOVE)
			return
		if dist < ArenaConfig.MBAH_RANGE_MIN:
			want = -to / maxf(dist, 0.001)
		if absf(to.x) > 2.0:
			rig.facing_right = to.x > 0.0
	want += _wall_push()
	_steer(dt, want.limit_length(1.0) * _speed * ArenaConfig.MBAH_CHARGE_MOVE_MULT)
	fireball.position = _staff_tip()
	rig.tint(Color.WHITE.lerp(Color(1.8, 1.4, 1.0), fireball.progress * 0.5))
	if fireball.advance(dt):
		_release_fireball(pl)


func _release_fireball(pl: ArenaActor) -> void:
	var from := global_position + _staff_tip()
	var dir := Vector2.RIGHT if rig.facing_right else Vector2.LEFT
	if pl != null and pl.is_alive():
		dir = (pl.center() - from).normalized()
	var r := fireball.current_radius()
	_drop_fireball()
	_aim = dir
	rig.facing_right = dir.x >= 0.0
	_enter(State.ATTACK)
	rig.play(&"attack")
	if arena == null or not is_instance_valid(arena):
		return
	ArenaProjectile.fire(arena.projectile_layer(), arena, from, dir, ArenaConfig.MBAH_FIREBALL_SPEED,
		ArenaProjectile.Team.ENEMY, damage, r, ArenaConfig.MBAH_FIREBALL_KNOCKBACK, ArenaArt.fireball_texture())
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SHOT, from, dir, 1.4)
	knock -= dir * 40.0
	arena.on_enemy_shot(self)


func _drop_fireball() -> void:
	if fireball != null and is_instance_valid(fireball):
		fireball.queue_free()
	fireball = null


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
	_drop_fireball()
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
	if state == State.WINDUP and kind == Kind.TIANG and _tiang != null:
		_draw_tiang_warning()
	elif kind == Kind.HEALER:
		_draw_heal_circle()
	elif state == State.WINDUP and kind == Kind.MBAH:
		pass   # bola apinya sendiri sudah jadi tanda
	elif state == State.WINDUP:
		var t := clampf(_state_time / maxf(_windup, 0.01), 0.0, 1.0)
		var col := COLOR_WINDUP_ARCHER if kind == Kind.ARCHER else COLOR_WINDUP_CHASER
		var length := ArenaConfig.CHASER_LUNGE_SPEED * ArenaConfig.CHASER_LUNGE_TIME if kind == Kind.CHASER else 170.0
		if kind == Kind.TOMBAK:
			length = ArenaConfig.TOMBAK_CHARGE_SPEED * charge_time_actual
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


## Peringatan sodokan: segi empat merah transparan persis di daerah yang akan
## terkena (bentuk garis = bentuk `beam_polygon`), makin pekat menjelang
## sodokan, berkedip begitu bidikan terkunci.
func _draw_tiang_warning() -> void:
	var t := clampf(_state_time / maxf(_windup, 0.01), 0.0, 1.0)
	var a := 0.12 + 0.28 * t
	if _aim_locked:
		a = 0.55 if int(_state_time * 30.0) % 2 == 0 else 0.3
	if _tiang.attack_uses_marker(_current_attack):
		# Lingkaran di tempat penanda %Hit saat ini akan berada tidak bisa
		# diketahui sebelum animasi jalan, jadi tandai pusat model saja.
		_overlay.draw_circle(CENTER_OFFSET * size_scale, _tiang.hit_circle()["radius"] + 6.0,
			Color(1.0, 0.25, 0.2, a * 0.5))
		return
	var poly := _tiang.beam_polygon()
	var local := PackedVector2Array()
	for p in poly:
		local.append(p - global_position)
	_overlay.draw_colored_polygon(local, Color(1.0, 0.25, 0.2, a))
	_overlay.draw_polyline(PackedVector2Array([local[0], local[1], local[2], local[3], local[0]]),
		Color(1.0, 0.5, 0.4, minf(a + 0.3, 1.0)), 1.0)


## Lingkaran penyembuhan healer: samar saat diam, terang saat merapal, supaya
## pemain bisa belajar seberapa luas jangkauannya.
func _draw_heal_circle() -> void:
	var c := CENTER_OFFSET * size_scale
	var a := 0.10
	if state == State.WINDUP:
		var t := clampf(_state_time / maxf(_windup, 0.01), 0.0, 1.0)
		a = 0.25 + 0.45 * t
		_overlay.draw_circle(c, heal_radius, Color(COLOR_HEAL.r, COLOR_HEAL.g, COLOR_HEAL.b, 0.06 + 0.1 * t))
	_overlay.draw_arc(c, heal_radius, 0.0, TAU, 48, Color(COLOR_HEAL.r, COLOR_HEAL.g, COLOR_HEAL.b, a), 1.0)
	if heal_target != null and is_instance_valid(heal_target) and heal_target.is_alive() and state == State.MOVE:
		var to := heal_target.center() - global_position
		_overlay.draw_dashed_line(c, to, Color(COLOR_HEAL.r, COLOR_HEAL.g, COLOR_HEAL.b, 0.35), 1.0, 3.0)
