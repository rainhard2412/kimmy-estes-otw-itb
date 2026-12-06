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
##   CRADLE (A Cradle, bos): melayang MENGELILINGI Bara, kedua tangan selalu
##                      menghadapnya. Kepala tidak melukai, tangannya ya (sentuh =
##                      kena). Serangan: angkat tangan -> mencakar sambil
##                      melayang mengejar Bara sedikit lebih cepat dari Bara.
##
##   MANDATE (Mandate of Heaven, bos): tanpa badan tetap. Retakan muncul di
##                      dekat Bara, retak bertahap, lalu PECAH (yang masih di
##                      lingkarannya kena). Di tempat itu tampak lubang pecah
##                      dengan pupil menatap Bara — HANYA saat itu bisa dilukai —
##                      lalu memudar; retakan berikutnya di titik TEBAKAN gerak Bara.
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

enum Kind { CHASER, ARCHER, TIANG, HEALER, TOMBAK, MBAH, CRADLE, MANDATE }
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
var _current_attack := &"attack"   ## animasi serangan Tiang/Cradle yang sedang dimainkan
var _cradle: ACradleRig = null      ## rig tangan, hanya untuk Kind.CRADLE
var _attack_cd := 0.0               ## Cradle: sisa jeda sebelum boleh menyerang lagi
var _charge_star: CradleChargeStar = null   ## Cradle attack_2: bintang di sela telapak
var _shots_done := 0                ## Cradle attack_2: sudah menembak berapa kali
var _shot_fired := false            ## Cradle attack_2: tembakan siklus ini sudah lepas?
var _beam_dir := Vector2.RIGHT      ## Cradle attack_2: arah sinar yang DIKUNCI saat tembak
var _swarm_spawned := 0             ## Cradle attack_4: bintang yang sudah muncul
var _atk_count := 0                 ## Cradle: berapa serangan yang sudah dipilih (untuk cooldown)
var _sub_pending := false           ## Cradle: lemparan peluang sub_attack (sehabis serangan) kena?
var _sub_active := false            ## Cradle: animasi sub_attack sedang jalan
var _sub_spawned := 0               ## Cradle sub_attack: bintang yang sudah muncul
var _atk_last := {}                 ## Cradle: nama serangan -> nomor urut terakhir dipakai
var _swarm_total := 0               ## Cradle attack_4: target jumlah bintang serangan ini
var _swarm_stars: Array[CradleStar] = []   ## Cradle attack_4: bintang yang masih hidup
var _swarm_flew := false            ## Cradle attack_4: penanda star_fly_out sudah lewat?
var _swarm_snap_from := Vector2.ZERO  ## Cradle attack_4: titik awal melesat ke atas Bara
var _ring_turn := 0.0   ## Cradle attack_5: sudut ledakan pertama
var _laser: CradleLaser = null      ## Cradle attack_6: garis bidik + laser (satu node)
var _laser_side := -1.0             ## Cradle attack_6: +1 = kanan Bara, -1 = kiri. Dibalik tiap serangan, jadi yang pertama KANAN
var _laser_start := -1.0            ## Cradle attack_6: _state_time saat penanda start_shoot lewat
var _laser_snap_from := Vector2.ZERO
var _laser_snap_t := 0.0           ## waktu sejak attack_6 mulai (lintas WINDUP -> ATTACK)
var _laser_dir := Vector2.LEFT      ## arah bidik sekarang (juga arah hitscan)
var _laser_locked := Vector2.INF    ## titik bidik beku selama tell (INF = belum terkunci, masih mengikuti Bara)
var _laser_hold := false            ## true = baru menembak; tangan diam sampai jendela CHARGE_TIME berikutnya
var _ring_start := -1.0  ## Cradle attack_5: _state_time saat penanda start_shoot lewat (-1 = belum)
var _mandate: MandateRig = null     ## rig retakan, hanya untuk Kind.MANDATE
var _mandate_strikes := 0           ## Mandate: sudah pecah berapa kali (pertama = layar putih)
var _mandate_batch: MandateBatch = null   ## Mandate: rentetan retakan kecil yang sedang jalan
## Mandate: kecepatan ikut Bara pada rentetan tentakel (x kecepatan maks Bara).
var tentacle_follow_fast := ArenaConfig.MANDATE_TENTACLE_FOLLOW_FAST
var tentacle_follow_slow := ArenaConfig.MANDATE_TENTACLE_FOLLOW_SLOW
## Mandate: kekuatan tarikan retakan besar (px/detik di pusat) dan pusarannya.
var pull_force := ArenaConfig.MANDATE_PULL_SPEED
var _mandate_vortex: MandateVortex = null
var _mandate_age := 0.0             ## Mandate: detik sejak retakan besar ini muncul
var _mandate_batch_started := false ## Mandate: rentetan siklus ini sudah dimulai?
## Mandate FASE 2: null = masih fase 1. Dibuat saat HP habis pertama kali
## (lihat _die()); sejak itu ia yang mengurus tampilan & serangan bos.
var _mandate_p2: MandatePhase2 = null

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
			ArenaEnemyData.Behavior.CRADLE: kind = Kind.CRADLE
			ArenaEnemyData.Behavior.MANDATE: kind = Kind.MANDATE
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
		tentacle_follow_fast = ArenaEnemyData.pick(ad.tentacle_follow_fast, tentacle_follow_fast)
		tentacle_follow_slow = ArenaEnemyData.pick(ad.tentacle_follow_slow, tentacle_follow_slow)
		pull_force = ArenaEnemyData.pick(ad.pull_force, pull_force)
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
	elif kind == Kind.CRADLE:
		_speed = ArenaConfig.CRADLE_SPEED * speed_mult
		_accel = ArenaConfig.CRADLE_ACCEL
		# Lama mengangkat tangan = lama animasi `windup` (diatur di editor).
		_cradle_rig().body_scale = ArenaConfig.CRADLE_BODY_SCALE
		_windup = maxf(_cradle.pose_length(&"windup"), 0.2) * ArenaConfig.CRADLE_WINDUP_MULT * windup_mult
		radius = ArenaConfig.CRADLE_RADIUS * ArenaConfig.CRADLE_BODY_SCALE * size_scale
		_attack_cd = 1.0   # jangan langsung menyerang saat muncul
	elif kind == Kind.MANDATE:
		# Tidak bergerak sendiri: pindah dengan muncul di titik baru.
		_speed = 0.0
		_accel = 0.0
		radius = ArenaConfig.MANDATE_RADIUS * size_scale
		_mandate_rig()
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


## Rig Mandate of Heaven (retakan + lubang + pupil), menggantikan PoseAnimator bawaan.
func _mandate_rig() -> MandateRig:
	if _mandate == null:
		_mandate = MandateRig.new()
		remove_child(rig)
		rig.queue_free()
		rig = _mandate
		add_child(rig)
	return _mandate


## Rig A Cradle (scene ACradleModel.tscn), menggantikan PoseAnimator bawaan.
func _cradle_rig() -> ACradleRig:
	if _cradle == null:
		_cradle = ArenaArt.make_cradle_rig()
		remove_child(rig)
		rig.queue_free()
		rig = _cradle
		add_child(rig)
	return _cradle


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
	# A Cradle melayang menembus asteroid (badannya besar; terjepit asteroid
	# membuat pola serangnya rusak). Musuh lain tetap menabrak dinding/asteroid.
	if kind == Kind.CRADLE or kind == Kind.MANDATE:
		collision_mask = 0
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
		if kind != Kind.MANDATE:   # Mandate pindah ke dekat Bara dulu; retakannya = tanda muncul
			ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SPAWN, center(), Vector2.UP, size_scale)


## Mandate hanya bisa dilukai saat lubang pecahnya tampak (retakan = belum ada badan).
## Fase 2: kapan pun gambarnya ada, kecuali selama ganti dimensi.
func is_invulnerable() -> bool:
	if kind == Kind.MANDATE:
		if _mandate_p2 != null:
			if not _mandate_p2.is_hittable():
				return true
		elif _mandate == null or not _mandate.is_shatter_shown():
			return true
	return super.is_invulnerable()


## Pusat badan ikut membesar untuk musuh berukuran besar (bos).
## Mandate fase 2: pusat = gambar fase 2 (yang bergerak sendiri). Saat edgeball
## ada dua bola; dikembalikan yang TERDEKAT ke Bara, supaya semua jalur serangan
## Bara (peluru, tebas, ultimate) bisa mengenai bola mana pun tanpa diubah.
func center() -> Vector2:
	if _mandate_p2 != null and is_instance_valid(_mandate_p2):
		return _mandate_p2.nearest_hit_point(_nearest_ref())
	return global_position + CENTER_OFFSET * size_scale


## Titik acuan "terdekat": posisi Bara (untuk memilih bola edgeball).
func _nearest_ref() -> Vector2:
	var pl := _player()
	if pl != null and is_instance_valid(pl):
		return pl.center()
	return global_position


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	_state_time += dt
	var pl := _player()
	if kind == Kind.TOMBAK or kind == Kind.MANDATE:
		_track_player_velocity(dt, pl)
	elif kind == Kind.CRADLE:
		_track_player_velocity(dt, pl, ArenaConfig.CRADLE_LASER_VELOCITY_WINDOW)
	if pl != null:
		var to := pl.center() - center()
		# Tiang tidak menoleh kiri-kanan: seluruh modelnya diputar membidik.
		if absf(to.x) > 2.0 and state != State.ATTACK and kind != Kind.TIANG and kind != Kind.CRADLE:
			rig.facing_right = to.x > 0.0

	# STUN: AI berhenti total (waktu state juga, jadi ancang-ancang tidak
	# "selesai sendiri" selama pingsan). Dorongan serangan masih jalan.
	if is_stunned() and state != State.SPAWNING:
		_state_time -= dt
		velocity = Vector2.ZERO
		step_motion(dt, 6.0)
		_overlay.queue_redraw()
		return

	if kind == Kind.MANDATE:
		_process_mandate(dt, pl)
		step_motion(dt, 6.0)
		return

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
			elif kind == Kind.CRADLE:
				_orbit_cradle(dt, pl)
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
			elif kind == Kind.CRADLE:
				_process_cradle_windup(dt, pl)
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
			elif kind == Kind.CRADLE:
				recover = 0.3    # jeda sebenarnya = _attack_cd, sambil berputar lagi
				_aim_cradle(dt, pl)
			if _state_time >= recover:
				_enter(State.MOVE)
	if kind == Kind.CRADLE and state != State.SPAWNING:
		_cradle_contact(pl)
		# attack_6 boleh keluar arena; dindingnya menyala lagi begitu Cradle
		# sudah masuk sendiri (mengitari Bara), supaya tidak tersentak kembali.
		if free_of_walls and state != State.WINDUP and state != State.ATTACK and is_inside_arena():
			free_of_walls = false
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
			if kind == Kind.CRADLE:
				# Serangan dipilih SEBELUM ancang-ancang: tiap serangan punya
				# animasi ancang-ancangnya sendiri (attack_2 memakai
				# attack_2_windup; attack_4 tidak pakai, 1,6 detik pertamanya
				# sudah jadi ancang-ancang).
				_current_attack = _pick_cradle_attack()
				_reset_cradle_attack()
				if _current_attack == &"attack_6":
					_laser_side = -_laser_side   # bergantian sisi tiap attack_6 (yang batal pun dihitung)
				rig.play(_cradle_windup_pose())
				_windup = maxf(rig.pose_length(_cradle_windup_pose()), 0.2) \
					* ArenaConfig.CRADLE_WINDUP_MULT
			else:
				rig.play(&"windup")
		State.ATTACK:
			rig.tint(Color.WHITE)
			_lunge_hit = false
			_strike_hit = false
		State.RECOVER:
			rig.tint(Color.WHITE)
			if kind == Kind.CRADLE:   # serangan baru selesai: lempar peluang sub_attack
				_sub_pending = _rng.randf() < ArenaConfig.CRADLE_SUB_ATTACK_CHANCE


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
	if kind == Kind.CRADLE:
		match _current_attack:
			&"attack_2": _process_cradle_beams(_dt, pl)
			&"attack_4": _process_cradle_swarm(_dt, pl)
			&"attack_5": _process_cradle_rings(_dt, pl)
			&"attack_6": _process_cradle_lasers(_dt, pl)
			_: _process_claw(_dt, pl)
		return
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


# ------------------------------------------------------------------ A Cradle

## Melayang mengelilingi Bara pada jarak CRADLE_ORBIT_RANGE (arah putar sesekali
## berganti), tangannya terus menghadap Bara. Menyerang kalau jedanya habis dan
## Bara cukup dekat.
func _orbit_cradle(dt: float, pl: ArenaActor) -> void:
	if pl == null or not pl.is_alive():
		_drift(dt)
		return
	_attack_cd -= dt
	_strafe_timer -= dt
	if _sub_pending and not _sub_active \
			and _attack_cd <= ArenaConfig.CRADLE_COOLDOWN * (1.0 - ArenaConfig.CRADLE_SUB_ATTACK_AT):
		_sub_pending = false
		if _cradle.has_pose(&"sub_attack"):
			_sub_active = true
			_sub_spawned = 0
			rig.play(&"sub_attack")
	if _strafe_timer <= 0.0:
		_strafe_timer = _rng.randf_range(ArenaConfig.CRADLE_TURN_EVERY.x, ArenaConfig.CRADLE_TURN_EVERY.y)
		_strafe_sign = -_strafe_sign
	var to := pl.center() - center()
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	# Menyamping (mengitari) + koreksi jarak supaya tetap di lingkaran.
	# Koreksi jarak dibuat lebih kuat dari gerak menyamping, supaya setelah
	# mencakar (yang membuatnya menempel) ia benar-benar menjauh lagi.
	# Selama sub_attack lingkarannya dilebarkan: sapuan tangan harus mengenai
	# Bara dari jauh, bukan lewat percuma saat Bara di pelukan / di atas tangan.
	var ring := ArenaConfig.CRADLE_SUB_STANDOFF if _sub_active else ArenaConfig.CRADLE_ORBIT_RANGE
	var radial := clampf((dist - ring) / 40.0, -1.0, 1.0)
	var want := dir.orthogonal() * _strafe_sign + dir * radial * 2.0
	# Tanpa _avoid_obstacles: Cradle menembus asteroid, jadi tidak perlu memutar.
	want = (want.normalized() + _separation()).limit_length(1.0)
	if _sub_active:
		# Kabur cepat ke lingkaran sub_attack lalu BERHENTI di situ: lajunya
		# menyusut (dan berbalik kalau kebablasan), percepatannya CRADLE_FLEE_ACCEL
		# supaya mengerem cukup kuat — _steer (CRADLE_ACCEL) jauh terlalu lambat.
		var push := clampf((ring - dist) / 40.0, -1.0, 1.0)
		velocity = velocity.move_toward(-dir * ArenaConfig.CRADLE_FLEE_SPEED * push, ArenaConfig.CRADLE_FLEE_ACCEL * dt)
	else:
		_steer(dt, want * _speed)
	_aim_cradle(dt, pl)
	if _sub_active:
		_process_sub_attack()
	# Mencakar hanya dari jarak yang pantas: tidak boleh langsung mencakar lagi
	# dari posisi menempel sehabis cakaran sebelumnya. Sub_attack yang sedang
	# jalan dituntaskan dulu.
	if not _sub_active and _attack_cd <= 0.0 and dist <= ArenaConfig.CRADLE_TRIGGER_RANGE \
			and dist >= ArenaConfig.CRADLE_ORBIT_RANGE * ArenaConfig.CRADLE_ATTACK_MIN_RANGE:
		_enter(State.WINDUP)


## SUB-ATTACK (animasi `sub_attack`, dimainkan di tengah jeda sehabis serangan).
## Begitu animasi melewati penanda `start_spawn_star`, bintang besar keluar dari
## ujung jari tangan KANAN tiap INTERVAL selama SPAWN_TIME. Arah tengahnya =
## arah bidikan lengan SAAT ITU; sudutnya menyapu dari satu sisi kipas ke sisi
## lain (searah ayunan tangan di animasi). Laju tiap bintang naik eksponensial.
func _process_sub_attack() -> void:
	if not _cradle.is_busy():
		_sub_active = false
		rig.play(&"idle")
		return
	var mark := _cradle.marker_time(&"sub_attack", &"start_spawn_star")
	var at := _cradle.anim_position()
	if mark < 0.0 or at < mark or arena == null or not is_instance_valid(arena):
		return
	var every := maxf(ArenaConfig.CRADLE_SUB_STAR_INTERVAL, 0.005)
	var total := maxi(int(ArenaConfig.CRADLE_SUB_SPAWN_TIME / every), 1)
	var due := mini(int((at - mark) / every) + 1, total)
	var half := deg_to_rad(ArenaConfig.CRADLE_SUB_FAN_DEGREES) * 0.5
	while _sub_spawned < due:
		var t := 0.5 if total <= 1 else float(_sub_spawned) / float(total - 1)
		# +sudut = ke sisi kiri tangan (-x lokal), tempat ayunan tangan mulai.
		var dir := _cradle.aim_direction().rotated(lerpf(half, -half, t))
		var st := CradleStar.fire(arena.projectile_layer(), arena, _cradle.fingertip(false), dir,
			ArenaConfig.CRADLE_SUB_STAR_SPEED, false, ArenaConfig.CRADLE_SUB_STAR_RADIUS)
		st.max_life = ArenaConfig.CRADLE_SUB_STAR_LIFE
		st.release_ramp(ArenaConfig.CRADLE_SUB_STAR_ACCEL, ArenaConfig.CRADLE_SUB_STAR_MAX_SPEED)
		st.play_spawn_sfx()
		_swarm_stars.append(st)
		_sub_spawned += 1


## Ancang-ancang: melambat, tangan tetap membidik Bara. Serangan sudah dipilih
## di _enter(WINDUP), jadi animasi yang jalan sudah milik serangan itu.
func _process_cradle_windup(dt: float, pl: ArenaActor) -> void:
	if _current_attack == &"attack_6":
		_laser_track(dt, pl)   # kunci posisi & garis bidik sejak awal ancang-ancang
		_laser.tell(0.0)
		_laser.advance(dt)
	else:
		var away := center() - pl.center() if pl != null and pl.is_alive() else Vector2.ZERO
		if _current_attack == &"attack" and away != Vector2.ZERO \
				and away.length() < ArenaConfig.CRADLE_FLEE_RANGE:
			# Bara menempel di kepala (tangan tidak sampai): menjauh cepat.
			velocity = velocity.move_toward(away.normalized() * ArenaConfig.CRADLE_FLEE_SPEED,
				ArenaConfig.CRADLE_FLEE_ACCEL * dt)
		else:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * dt))
		_aim_cradle(dt, pl)
	if _cradle_windup_pose() == &"" or _state_time >= _windup:
		_enter(State.ATTACK)
		rig.play(_cradle_attack_pose(), _cradle_attack_speed())
		if _current_attack == &"attack_4":
			_swarm_snap_from = center()   # titik awal melesat ke atas Bara


## Kecepatan putar animasi serangan. attack_2: satu siklus `attack_2_shoot`
## = satu tembakan, jadi dipercepat/diperlambat supaya siklusnya sama dengan
## CRADLE_BEAM_SHOT_INTERVAL (0 = kecepatan asli animasinya). attack_6 sama:
## satu siklus `attack_6_shoot` = CRADLE_LASER_INTERVAL, jadi penanda
## `start_shoot` lewat tepat sekali per tembakan.
func _cradle_attack_speed() -> float:
	if _current_attack == &"attack_2" and ArenaConfig.CRADLE_BEAM_SHOT_INTERVAL > 0.0:
		var cycle := _cradle.pose_length(&"attack_2_shoot")
		if cycle > 0.0:
			return cycle / ArenaConfig.CRADLE_BEAM_SHOT_INTERVAL
	if _current_attack == &"attack_6":
		var cycle := _cradle.pose_length(&"attack_6_shoot")
		if cycle > 0.0:
			return cycle / maxf(ArenaConfig.CRADLE_LASER_INTERVAL, 0.01)
	return 1.0


## Animasi ancang-ancang untuk serangan yang dipilih. &"" = tanpa ancang-ancang
## (attack_4: awal animasinya sendiri sudah jadi ancang-ancang).
func _cradle_windup_pose() -> StringName:
	match _current_attack:
		&"attack_2":
			return &"attack_2_windup" if _cradle.has_pose(&"attack_2_windup") else &"windup"
		&"attack_6":
			return &"attack_6_windup" if _cradle.has_pose(&"attack_6_windup") else &"windup"
		&"attack_4", &"attack_5":
			return &""   # ancang-ancangnya sudah ada di awal animasinya sendiri
		_:
			return &"windup"


## Animasi yang dimainkan saat SERANGAN berjalan. Nama serangan di
## CRADLE_ATTACKS tidak selalu sama dengan nama animasinya: attack_2 menembak
## dengan animasi berulang `attack_2_shoot` (satu siklus = satu tembakan).
func _cradle_attack_pose() -> StringName:
	return _cradle_pose_for(_current_attack)


static func _cradle_pose_for(attack: StringName) -> StringName:
	match attack:
		&"attack_2":
			return &"attack_2_shoot"
		&"attack_6":
			return &"attack_6_shoot"
		_:
			return attack


## Bersihkan sisa-sisa serangan sebelumnya sebelum serangan baru dimulai.
func _reset_cradle_attack() -> void:
	_sub_pending = false
	_sub_active = false
	_shots_done = 0
	_shot_fired = false
	_swarm_spawned = 0
	_swarm_flew = false
	_ring_start = -1.0
	_laser_start = -1.0
	_laser_locked = Vector2.INF
	_laser_hold = false
	_laser_snap_t = 0.0
	_laser_snap_from = center()
	_drop_laser()
	_swarm_total = _rng.randi_range(ArenaConfig.CRADLE_SWARM_COUNT.x, ArenaConfig.CRADLE_SWARM_COUNT.y)
	_swarm_stars.assign(_swarm_stars.filter(func(st): return is_instance_valid(st)))   # buang bintang yang sudah lenyap
	_drop_charge_star()


func _drop_charge_star() -> void:
	if _charge_star != null and is_instance_valid(_charge_star):
		_charge_star.queue_free()
	_charge_star = null


# --- attack_2: empat sinar bintang (hitscan) ---

## Satu siklus `attack_2_shoot` = satu tembakan. Bintang terbentuk di sela
## telapak sampai penanda `fire_star` lewat, lalu ditembak sebagai sinar lurus.
## Bidikan MENEMPEL pada Bara sampai detik tembak, lalu dikunci untuk tembakan itu.
func _process_cradle_beams(dt: float, pl: ArenaActor) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))   # berhenti di tempat
	var fire_at := _cradle.marker_time(&"attack_2_shoot", &"fire_star")
	var cycle := maxf(_cradle.pose_length(&"attack_2_shoot"), 0.01)
	if fire_at < 0.0:
		fire_at = cycle * 0.5   # animasi belum punya penanda: tembak di tengah siklus
	var at := _cradle.anim_position()
	if at < 0.0:
		at = 0.0

	# Sebelum tembak: terus membidik Bara (bidikan baru dikunci saat lepas).
	if not _shot_fired:
		_aim_cradle(dt, pl)
		if _charge_star == null or not is_instance_valid(_charge_star):
			_charge_star = CradleChargeStar.new()
			var layer: Node = arena.fx_layer() if arena != null and is_instance_valid(arena) else self
			layer.add_child(_charge_star)
		_charge_star.global_position = _cradle.palms_midpoint()
		_charge_star.advance(dt, at / maxf(fire_at, 0.01))
		if at >= fire_at:
			_fire_cradle_beam(pl)
	# Siklus animasi berulang (loop): begitu waktunya kembali ke awal, siapkan
	# tembakan berikutnya.
	elif at < fire_at:
		_shot_fired = false

	if _shots_done >= ArenaConfig.CRADLE_BEAM_SHOTS:
		_attack_cd = ArenaConfig.CRADLE_COOLDOWN
		_drop_charge_star()
		_enter(State.RECOVER)
		rig.play(&"idle")


## Lepas satu sinar: arah dikunci sekarang, kena-tidaknya dihitung SEKALI.
func _fire_cradle_beam(pl: ArenaActor) -> void:
	_shot_fired = true
	_shots_done += 1
	_drop_charge_star()
	var from := _cradle.fingertip(false)
	var dir := Vector2.from_angle(_cradle.get_node("%Aim").global_rotation + PI * 0.5)
	if pl != null and pl.is_alive():
		var to_pl := pl.center() - from
		if to_pl.length_squared() > 0.0001:
			dir = to_pl.normalized()
	_beam_dir = dir
	if arena == null or not is_instance_valid(arena):
		return
	CradleBeam.spawn(arena.projectile_layer(), from, dir,
		ArenaConfig.CRADLE_BEAM_HALF_WIDTH, ArenaConfig.CRADLE_BEAM_LINGER)
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SHOT, from, dir, 1.2)
	arena.on_enemy_shot(self)
	# Hitscan: satu uji garis, saat ini saja. Asteroid tidak menghalangi.
	if pl != null and pl.is_alive() and not pl.is_invulnerable() \
			and CradleBeam.hits(from, dir, ArenaConfig.CRADLE_BEAM_HALF_WIDTH,
				pl.center(), pl.radius, ArenaConfig.CRADLE_HIT_GRACE):
		arena.on_enemy_melee_hit(self, ArenaConfig.CRADLE_BEAM_DAMAGE, dir, ArenaConfig.CRADLE_BEAM_KNOCKBACK)


# --- attack_4: gerombolan bintang ---

## Cradle mengunci posisi di ATAS Bara dan mengikutinya sampai animasi selesai.
## Bintang muncul di ujung jari antara penanda star_start_spawn dan star_fly_out,
## lalu semuanya menyebar ke samping Cradle.
func _process_cradle_swarm(dt: float, pl: ArenaActor) -> void:
	_hover_above(dt, pl)
	_aim_cradle(dt, pl)
	var t0 := _cradle.marker_time(&"attack_4", &"star_start_spawn")
	var t1 := _cradle.marker_time(&"attack_4", &"star_fly_out")
	var total_len := maxf(_cradle.pose_length(&"attack_4"), 0.01)
	if t0 < 0.0 or t1 < 0.0 or t1 <= t0:
		t0 = total_len * 0.8                     # animasi belum punya penanda
		t1 = total_len * 0.95
	var at := _cradle.anim_position()
	if at < 0.0:
		at = _state_time

	# Muncul bertahap: jumlahnya dibagi rata sepanjang jendela penanda, jadi
	# memindahkan penanda di editor otomatis mengubah lajunya.
	if at >= t0 and _swarm_spawned < _swarm_total:
		var frac := clampf((at - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
		var want := int(ceil(frac * float(_swarm_total)))
		while _swarm_spawned < want and _swarm_spawned < _swarm_total:
			_spawn_swarm_star()

	if not _swarm_flew and at >= t1:
		_swarm_flew = true
		while _swarm_spawned < _swarm_total:   # sisa yang belum muncul: keluar sekarang
			_spawn_swarm_star()
		_release_swarm()

	if at >= total_len or _state_time >= total_len:
		if not _swarm_flew:
			_swarm_flew = true
			_release_swarm()
		_attack_cd = ArenaConfig.CRADLE_COOLDOWN
		_enter(State.RECOVER)
		rig.play(&"idle")


## Cradle SELALU di atas Bara selama attack_4: titik tujuannya = X Bara, dan
## CRADLE_SWARM_HOVER_ABOVE px di atasnya. Begitu serangan mulai ia melesat ke
## sana dalam CRADLE_SWARM_HOVER_SNAP_TIME detik (dari _swarm_snap_from), lalu
## posisinya DIKUNCI langsung ke titik itu tiap frame — tanpa percepatan, jadi
## tidak pernah tertinggal walau Bara bergerak cepat atau dash.
func _hover_above(_dt: float, pl: ArenaActor) -> void:
	velocity = Vector2.ZERO
	knock = Vector2.ZERO   # dorongan pukulan tidak boleh menggesernya dari atas Bara
	if pl == null or not pl.is_alive():
		return
	var goal := pl.center() - Vector2(0.0, ArenaConfig.CRADLE_SWARM_HOVER_ABOVE)
	goal.y = maxf(goal.y, radius + 24.0)   # jangan menembus dinding atas arena
	var snap := ArenaConfig.CRADLE_SWARM_HOVER_SNAP_TIME
	var k := 1.0 if snap <= 0.0 else clampf(_state_time / snap, 0.0, 1.0)
	var at := _swarm_snap_from.lerp(goal, k)
	# center() = global_position + offset badan; kunci lewat global_position.
	global_position = at - (center() - global_position)


## Satu bintang muncul di ujung jari telunjuk kanan, menempel dulu (diam).
## Arah terbangnya: KIPAS RADIAL ke kiri & kanan Cradle (tegak lurus arah
## bidiknya), menyebar CRADLE_SWARM_SPREAD_DEGREES ke depan/belakang. Bintang
## bergantian sisi, dan sudutnya dibagi rata sepanjang kipas supaya gerombolan
## tampak merekah rapi, bukan menumpuk di satu garis.
func _spawn_swarm_star() -> void:
	_swarm_spawned += 1
	if arena == null or not is_instance_valid(arena):
		return
	var aim_dir := Vector2.from_angle(_cradle.get_node("%Aim").global_rotation + PI * 0.5)
	var side := 1.0 if _swarm_spawned % 2 == 0 else -1.0
	var base := aim_dir.orthogonal() * side          # lurus ke samping
	# Urutan di sisinya (0,1,2,...) -> posisi di kipas, -1 .. +1.
	var per_side := maxi(int(ceil(float(_swarm_total) / 2.0)), 1)
	var idx := (_swarm_spawned - 1) / 2
	var t := 0.0 if per_side <= 1 else (float(idx) / float(per_side - 1)) * 2.0 - 1.0
	var spread := deg_to_rad(ArenaConfig.CRADLE_SWARM_SPREAD_DEGREES)
	var out := base.rotated(t * spread)
	var speed := _rng.randf_range(ArenaConfig.CRADLE_SWARM_OUT_SPEED.x, ArenaConfig.CRADLE_SWARM_OUT_SPEED.y)
	var st := CradleStar.fire(arena.projectile_layer(), arena, _cradle.fingertip(false), out, speed)
	st.hold()    # diam di ujung jari sampai star_fly_out
	st.play_spawn_sfx()
	_swarm_stars.append(st)


## Penanda star_fly_out lewat: semua bintang mulai terbang. Daftarnya TIDAK
## dikosongkan: bintang yang sudah terbang tetap tercatat supaya ikut lenyap
## kalau Cradle mati (sesuai desain), meski serangannya sudah selesai.
func _release_swarm() -> void:
	for st in _swarm_stars:
		# Hanya yang masih menempel di jari: bintang lama yang sudah terbang
		# (mis. ledakan lurus) jangan diulang ke fase mengejar.
		if st != null and is_instance_valid(st) and st.is_held():
			st.release()
	if arena != null and is_instance_valid(arena):
		arena.on_enemy_shot(self)
		_head_burst()


## Ledakan kedua attack_4: lingkaran penuh bintang dari atas kepala, terbang
## bersamaan dengan gerombolan pertama. Terbang LURUS (tidak melambat/mengejar).
func _head_burst() -> void:
	var n := ArenaConfig.CRADLE_HEAD_BURST_COUNT
	if n <= 0 or _cradle == null:
		return
	# tiap ledakan diputar acak supaya celahnya pindah
	_star_ring(_cradle.head_point(ArenaConfig.CRADLE_HEAD_BURST_CENTER), n,
		ArenaConfig.CRADLE_HEAD_BURST_SPEED, _rng.randf() * TAU)


## Satu lingkaran penuh `n` bintang lurus (tidak mengejar) dari `from`, bintang
## pertama di sudut `turn`. Dipakai ledakan kepala attack_4 & rentetan attack_5.
func _star_ring(from: Vector2, n: int, speed: float, turn: float, burst_sfx := false, life := 0.0) -> void:
	if burst_sfx:
		CradleStar.play_burst_sfx(arena.projectile_layer())
	for i in n:
		var dir := Vector2.from_angle(turn + TAU * float(i) / float(n))
		var st := CradleStar.fire(arena.projectile_layer(), arena, from, dir, speed, not burst_sfx)
		if life > 0.0:
			st.max_life = life
		st.release(true)
		_swarm_stars.append(st)


# --- attack_6: empat laser dengan bidikan prediktif ---

## Buang garis bidik/laser kalau masih ada.
func _drop_laser() -> void:
	if _laser != null and is_instance_valid(_laser):
		_laser.queue_free()
	_laser = null


## Titik bidik: Bara + tebakan gerak VERTIKALNYA (kecepatan rata-rata x
## LEAD_TIME). Cradle sejajar tinggi Bara, jadi tebakan mendatar hampir tidak
## mengubah sudut — cukup yang vertikal, sesuai desain.
func _laser_aim_point(pl: ArenaActor) -> Vector2:
	# Terkunci selama tell: titik beku dipakai sampai tembakan lepas.
	if _laser_locked != Vector2.INF:
		return _laser_locked
	return _laser_predict(pl)


## Tebakan posisi Bara saat tembakan: posisi + kecepatan x TELL_TIME. Garis
## bidik SELALU menunjuk ke sini (jadi ia ikut miring saat Bara bergerak), lalu
## membeku di titik ini saat tell mulai. Bara yang lurus terus -> kena; yang
## belok setelah garis membeku -> lolos.
func _laser_predict(pl: ArenaActor) -> Vector2:
	if pl == null or not pl.is_alive():
		return center() + Vector2(-_laser_side, 0.0) * 100.0
	var lead := ArenaConfig.CRADLE_LASER_TELL_TIME * ArenaConfig.CRADLE_LASER_LEAD_SCALE
	return pl.center() + _vel_avg * lead


## Mengunci posisi di SAMPING Bara (setinggi Bara), sisinya sudah dipilih saat
## serangan dimulai. Sengaja TIDAK dijepit ke dalam arena: boleh keluar layar.
func _hover_beside(dt: float, pl: ArenaActor) -> void:
	velocity = Vector2.ZERO
	knock = Vector2.ZERO
	free_of_walls = true   # boleh keluar layar: posisi di samping Bara yang utama
	_laser_snap_t += dt
	if pl == null or not pl.is_alive():
		return
	var goal := pl.center() + Vector2(_laser_side * ArenaConfig.CRADLE_LASER_SIDE_DISTANCE, 0.0)
	var snap := ArenaConfig.CRADLE_LASER_SNAP_TIME
	var k := 1.0 if snap <= 0.0 else clampf(_laser_snap_t / snap, 0.0, 1.0)
	var at := _laser_snap_from.lerp(goal, k)
	global_position = at - (center() - global_position)


## Tiap frame attack_6 (ancang-ancang DAN menembak): kunci posisi di samping
## Bara, bidik titik tebakan, dan taruh garis bidik di ujung jari. Kembalikan
## pangkal sinar (ujung jari kanan, dunia).
func _laser_track(dt: float, pl: ArenaActor) -> Vector2:
	if _laser_locked != Vector2.INF:
		# Selama tell Cradle DIAM: kalau ia tetap mengikuti tinggi Bara, garis
		# yang "beku" ikut terbawa Bara dan tebakannya tidak pernah kena.
		velocity = Vector2.ZERO
		knock = Vector2.ZERO
	else:
		_hover_beside(dt, pl)
	var aim_pt := _laser_aim_point(pl)
	var origin := _cradle.aim_pivot()
	var ray := aim_pt - origin
	# Tangan BERPUTAR HALUS ke titik bidik (CRADLE_LASER_TURN_SPEED), lalu garis
	# laser dibaca DARI tangan itu. Jadi garis & cakar selalu searah persis dan
	# sama-sama berbelok perlahan, tidak pernah melompat. Selama tell (terkunci)
	# tangan TIDAK diputar sama sekali: garis membeku persis di tempatnya saat
	# itu — dan yang ditembak nanti persis garis itu.
	# Tangan juga DIAM setelah menembak (_laser_hold) sampai mulai mengisi lagi:
	# tangan yang bergerak membidik harus berarti "tembakan berikutnya datang".
	if _laser_locked == Vector2.INF and not _laser_hold:
		_cradle.aim(ray, dt, ArenaConfig.CRADLE_LASER_TURN_SPEED)
	_laser_dir = _cradle.aim_direction()
	# Lengan A Cradle lebih panjang dari jarak serangan ini, jadi kukunya bisa
	# MELEWATI Bara. Kalau itu terjadi, pangkal sinar ditarik kembali ke sisi
	# Cradle — kalau tidak, Bara berada di BELAKANG pangkal dan tidak pernah kena.
	var along := (_cradle.fingertip(false) - origin).dot(_laser_dir)
	var limit := maxf(ray.length() - radius - 24.0, 0.0)
	var from := origin + _laser_dir * clampf(along, 0.0, limit)
	if _laser == null or not is_instance_valid(_laser):
		_laser = CradleLaser.new()
		_laser.half_width = ArenaConfig.CRADLE_LASER_HALF_WIDTH
		_laser.rest_half_width = ArenaConfig.CRADLE_LASER_REST_HALF_WIDTH
		_laser.linger = ArenaConfig.CRADLE_LASER_LINGER
		_laser.ripple_wavelength_px = ArenaConfig.CRADLE_LASER_RIPPLE_WAVELENGTH
		var layer: Node = arena.projectile_layer() if arena != null and is_instance_valid(arena) else self
		layer.add_child(_laser)
	_laser.aim_at(from, _laser_dir)
	return from


## attack_6: Cradle mengunci posisi di samping Bara, memegang garis bidik yang
## terus menebak gerak Bara, lalu menembak CRADLE_LASER_SHOTS kali. Tembakan
## pertama saat animasi melewati penanda `start_shoot`, sisanya tiap INTERVAL.
func _process_cradle_lasers(dt: float, pl: ArenaActor) -> void:
	# Mulai mengisi lagi (tangan membidik) CHARGE_TIME sebelum tembakan berikutnya.
	if _laser_hold and _laser_start >= 0.0 and _shots_done < ArenaConfig.CRADLE_LASER_SHOTS:
		var charge := maxf(ArenaConfig.CRADLE_LASER_CHARGE_TIME, ArenaConfig.CRADLE_LASER_TELL_TIME)
		var due := ArenaConfig.CRADLE_LASER_TELL_TIME 			+ maxf(ArenaConfig.CRADLE_LASER_INTERVAL, 0.01) * float(_shots_done)
		if _state_time - _laser_start >= due - charge:
			_laser_hold = false
	var from := _laser_track(dt, pl)

	# Tembakan pertama TEPAT di penanda start_shoot, jadi tell-nya mulai
	# TELL_TIME sebelum penanda (supaya tembakan pertama juga diperingatkan).
	var tell := ArenaConfig.CRADLE_LASER_TELL_TIME
	if _laser_start < 0.0:
		var mark := _cradle.marker_time(&"attack_6_shoot", &"start_shoot")
		# Animasinya diputar pada kecepatan `spd`, jadi detik animasi != detik dunia.
		var spd := _cradle_attack_speed()
		if mark < 0.0 or _cradle.anim_position() >= mark - tell * spd \
				or _state_time >= _cradle.pose_length(&"attack_6_shoot") / spd:
			_laser_start = _state_time
		else:
			_laser.tell(0.0)
			_laser.advance(dt)
			return

	var t := _state_time - _laser_start
	var every := maxf(ArenaConfig.CRADLE_LASER_INTERVAL, 0.01)
	if _shots_done < ArenaConfig.CRADLE_LASER_SHOTS:
		var next_at := tell + every * float(_shots_done)
		if t >= next_at:
			_fire_cradle_laser(pl, from)
		else:
			# Melebar selama TELL_TIME terakhir; saat tell MULAI garisnya membeku
			# di tebakan yang SUDAH ditunjuknya (tidak melompat).
			var left := next_at - t
			if left <= tell:
				if _laser_locked == Vector2.INF:
					# Beku di arah yang SEDANG ditunjuk (bukan melompat ke tebakan).
					var pivot := _cradle.aim_pivot()
					var reach := maxf((_laser_predict(pl) - pivot).length(), 1.0)
					_laser_locked = pivot + _cradle.aim_direction() * reach
				_laser.tell(1.0 - left / tell)
			else:
				_laser.tell(0.0)
	_laser.advance(dt)

	# Selesai setelah laser terakhir surut.
	if _shots_done >= ArenaConfig.CRADLE_LASER_SHOTS \
			and t >= tell + every * float(_shots_done - 1) + ArenaConfig.CRADLE_LASER_LINGER:
		_attack_cd = ArenaConfig.CRADLE_COOLDOWN
		_drop_laser()
		_enter(State.RECOVER)
		rig.play(&"idle")


## Satu tembakan laser: hitscan, diuji SEKALI pada arah bidik saat ini.
func _fire_cradle_laser(pl: ArenaActor, from: Vector2) -> void:
	_shots_done += 1
	_laser.fire()
	if arena == null or not is_instance_valid(arena):
		return
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SHOT, from, _laser_dir, 1.2)
	arena.on_enemy_shot(self)
	# Menembus dodge: dash TIDAK menyelamatkan (hanya kebal setelah kena pukul).
	if pl is ArenaPlayer and pl.is_alive() and not (pl as ArenaPlayer).is_hurt_invulnerable() \
			and CradleBeam.hits(from, _laser_dir, ArenaConfig.CRADLE_LASER_HALF_WIDTH,
				pl.center(), pl.radius, ArenaConfig.CRADLE_HIT_GRACE):
		arena.on_enemy_piercing_hit(self, ArenaConfig.CRADLE_LASER_DAMAGE, _laser_dir,
			ArenaConfig.CRADLE_LASER_KNOCKBACK)
	var arena_rect := Rect2(Vector2.ZERO, ArenaConfig.ARENA_SIZE)
	for i in ArenaConfig.CRADLE_LASER_STAR_COUNT:
		var at := from + _laser_dir * (ArenaConfig.CRADLE_LASER_STAR_START + ArenaConfig.CRADLE_LASER_STAR_SPACING * i)
		if not arena_rect.has_point(at):
			continue
		var st := CradleStar.fire(arena.projectile_layer(), arena, at, _laser_dir,
			ArenaConfig.CRADLE_LASER_STAR_SPEED, true, ArenaConfig.CRADLE_LASER_STAR_RADIUS)
		st.max_life = ArenaConfig.CRADLE_LASER_STAR_LIFE
		st.release_homing()
		_swarm_stars.append(st)
	_laser_locked = Vector2.INF   # buka kunci...
	_laser_hold = true            # ...tapi tangan diam dulu sampai mulai mengisi lagi
	# Cradle tadi diam; kembali ke tinggi Bara dengan melesat lagi (tidak teleport).
	_laser_snap_from = center()
	_laser_snap_t = 0.0


## attack_5: RENTETAN ledakan melingkar dari kepala. Tiap ledakan diputar
## setengah celah dari sebelumnya, jadi bintangnya menutup celah ledakan lalu
## (berselang-seling). Cradle diam di tempat selama menembak.
func _process_cradle_rings(dt: float, _pl: ArenaActor) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	var n := maxi(ArenaConfig.CRADLE_RING_COUNT, 1)
	var every := maxf(ArenaConfig.CRADLE_RING_INTERVAL, 0.01)
	# Mulai menembak saat animasi melewati penanda start_shoot (bagian sebelum
	# penanda = ancang-ancang). Tanpa penanda: langsung menembak.
	if _ring_start < 0.0:
		var mark := _cradle.marker_time(&"attack_5", &"start_shoot")
		if mark < 0.0 or _cradle.anim_position() >= mark or _state_time >= _cradle.pose_length(&"attack_5"):
			_ring_start = _state_time
		else:
			return
	var t := _state_time - _ring_start
	while _shots_done < ArenaConfig.CRADLE_RING_BURSTS and t >= every * float(_shots_done):
		if _shots_done == 0:
			_ring_turn = _rng.randf() * TAU   # ledakan pertama acak, sisanya berselang
		var step := deg_to_rad(ArenaConfig.CRADLE_RING_ROTATION) if ArenaConfig.CRADLE_RING_ROTATION >= 0.0 else PI / float(n)
		var turn := _ring_turn + step * float(_shots_done)
		_star_ring(_cradle.head_point(ArenaConfig.CRADLE_RING_CENTER), n, ArenaConfig.CRADLE_RING_SPEED, turn, true, ArenaConfig.CRADLE_RING_LIFE)
		_shots_done += 1
		# Tanpa arena.on_enemy_shot(): bunyi tembak prosedural diganti play_burst_sfx.
	if _shots_done >= ArenaConfig.CRADLE_RING_BURSTS and t >= every * float(_shots_done):
		_attack_cd = ArenaConfig.CRADLE_COOLDOWN
		_enter(State.RECOVER)
		rig.play(&"idle")


## Mencakar sambil melayang MENGEJAR Bara, sedikit lebih cepat dari Bara.
func _process_claw(dt: float, pl: ArenaActor) -> void:
	if pl != null and pl.is_alive():
		var dir := (pl.center() - center()).normalized()
		_steer(dt * 4.0, dir * ArenaConfig.PLAYER_MAX_SPEED * ArenaConfig.CRADLE_CLAW_SPEED_MULT)
		_aim_cradle(dt, pl)
	if _state_time >= ArenaConfig.CRADLE_CLAW_TIME:
		_attack_cd = ArenaConfig.CRADLE_COOLDOWN
		_enter(State.RECOVER)
		rig.play(&"idle")


## Tangan HANYA melukai saat serangan cakar (`attack`, yang pertama); serangan
## lain tangannya cuma hiasan. Bara kebal sesaat setelah kena, jadi satu
## sentuhan tidak menguras HP tiap frame.
func _cradle_contact(pl: ArenaActor) -> void:
	if pl == null or not pl.is_alive() or pl.is_invulnerable() or _cradle == null:
		return
	if _current_attack != &"attack" or state != State.ATTACK:   # windup: tangan belum melukai
		return
	if _cradle.hands_touch(pl.center(), pl.radius) and arena != null and is_instance_valid(arena):
		arena.on_enemy_melee_hit(self, damage, (pl.center() - center()).normalized(), ArenaConfig.CRADLE_KNOCKBACK)


func _aim_cradle(dt: float, pl: ArenaActor) -> void:
	if _cradle != null and pl != null and pl.is_alive():
		_cradle.aim(pl.center() - _cradle.global_position, dt)


## Berapa serangan lagi yang harus dipakai Cradle sebelum `attack` boleh dipakai
## lagi: default CRADLE_ATTACK_COOLDOWN, atau angka khusus di CRADLE_ATTACK_COOLDOWN_OVERRIDE.
func _attack_cooldown(attack: StringName) -> int:
	return int(ArenaConfig.CRADLE_ATTACK_COOLDOWN_OVERRIDE.get(String(attack), ArenaConfig.CRADLE_ATTACK_COOLDOWN))


func _pick_cradle_attack() -> StringName:
	var list: Array = ArenaConfig.CRADLE_ATTACKS
	var pick := &"attack"
	if not list.is_empty():
		# Siap kalau belum pernah dipakai, atau sudah ada >= cooldown serangan LAIN
		# sejak terakhir dipakai (_atk_count - terakhir - 1).
		var ready: Array = []
		for a in list:
			var last: int = _atk_last.get(StringName(a), -1000000)
			if _atk_count - last - 1 >= _attack_cooldown(StringName(a)):
				ready.append(a)
		if ready.is_empty():
			# Cooldown disetel terlalu besar untuk jumlah serangan: ambil yang
			# paling lama tidak dipakai, supaya bos tidak pernah macet.
			var oldest: int = 1 << 60
			for a in list:
				var last: int = _atk_last.get(StringName(a), -1000000)
				if last < oldest:
					oldest = last
					ready = [a]
		pick = StringName(ready[_rng.randi() % ready.size()])
	# Dicek lewat nama ANIMASI-nya: serangan yang animasinya belum dibuat
	# otomatis jatuh ke cakaran, jadi menulis nama baru di CRADLE_ATTACKS tidak
	# pernah membuat bos macet.
	if not _cradle.has_pose(_cradle_pose_for(pick)):
		pick = &"attack"
	_atk_last[pick] = _atk_count
	_atk_count += 1
	return pick


# ------------------------------------------------------------------ Mandate of Heaven

## Satu siklus = state musuh biasa, supaya HUD / tes / stun tetap paham:
##   SPAWNING : pindah ke dekat Bara (acak), retakan frame 1 (pertama kali saja)
##   MOVE     : pindah ke titik TEBAKAN, retakan frame 1 (siklus berikutnya)
##   WINDUP   : retak 1->3, TAHAN, 3->6, TAHAN
##   ATTACK   : pecah sekali (uji kena), lubang + pupil tampak (bisa dilukai).
##              MANDATE_BATCH_DELAY kemudian satu rentetan retakan kecil (laser /
##              tentakel) muncul di sekitar Bara; mata tetap sampai rentetan selesai
##   RECOVER  : memudar; habis itu MOVE lagi
func _process_mandate(dt: float, pl: ArenaActor) -> void:
	velocity = Vector2.ZERO
	# Fase 2: MandatePhase2 mengambil alih seluruh tampilan & serangan.
	if _mandate_p2 != null and is_instance_valid(_mandate_p2):
		radius = _mandate_p2.current_radius()
		_mandate_p2.advance(dt, pl)
		return
	_mandate_pull(dt, pl)
	match state:
		State.SPAWNING:
			if _state_time <= dt:   # frame pertama: pindah sebelum mulai tampak
				_mandate_place(_mandate_first_point(pl))
			modulate.a = clampf(_state_time / SPAWN_TIME, 0.0, 1.0)
			if _state_time >= SPAWN_TIME:
				modulate.a = 1.0
				_enter(State.WINDUP)
		State.MOVE:
			_mandate_place(_mandate_predict_point(pl))
			modulate.a = 1.0
			_enter(State.WINDUP)
		State.WINDUP:
			_mandate.show_crack(_mandate_crack_frame(_state_time))
			if _state_time >= _mandate_windup_time():
				_mandate_strike(pl)
				_enter(State.ATTACK)
		State.ATTACK:
			if pl != null:
				_mandate.look_at_point(pl.center(), dt)
			if not _mandate_batch_started and _state_time >= ArenaConfig.MANDATE_BATCH_DELAY:
				_mandate_batch_started = true
				_mandate_batch = MandateBatch.start(arena, self, mandate_pick_batch(_rng.randf()), pl, _rng)
			if _mandate_batch != null and is_instance_valid(_mandate_batch) 					and _mandate_batch.advance(dt, pl):
				_mandate_batch = null
			# Mata menunggu sampai rentetan selesai (minimal MANDATE_SHATTER_TIME).
			if _state_time >= ArenaConfig.MANDATE_SHATTER_TIME and _mandate_batch_started 					and _mandate_batch == null:
				_enter(State.RECOVER)
		State.RECOVER:
			if pl != null:
				_mandate.look_at_point(pl.center(), dt)
			var fade := maxf(ArenaConfig.MANDATE_FADE_TIME, 0.01)
			modulate.a = 1.0 - clampf(_state_time / fade, 0.0, 1.0)
			if _state_time >= fade:
				_enter(State.MOVE)


## Lama retakan dari muncul sampai pecah.
static func _mandate_windup_time() -> float:
	var step := ArenaConfig.MANDATE_CRACK_FRAME_TIME
	return step * 2.0 + ArenaConfig.MANDATE_CRACK_HOLD_3 + step * 3.0 + ArenaConfig.MANDATE_CRACK_HOLD_6


## Frame retakan (0..5) pada detik `t` sejak retakan muncul.
static func _mandate_crack_frame(t: float) -> int:
	var step := maxf(ArenaConfig.MANDATE_CRACK_FRAME_TIME, 0.001)
	if t < step * 2.0:
		return int(t / step)              # frame 1, 2
	t -= step * 2.0
	if t < ArenaConfig.MANDATE_CRACK_HOLD_3:
		return 2                          # tahan frame 3
	t -= ArenaConfig.MANDATE_CRACK_HOLD_3
	return mini(3 + int(t / step), 5)     # frame 4, 5, lalu tahan frame 6


## Pindahkan Mandate sehingga center() = `at`, dan tampilkan retakan baru
## (bunyi retak diputar tiap retakan muncul, termasuk yang pertama).
func _mandate_place(at: Vector2) -> void:
	global_position = at - CENTER_OFFSET * size_scale
	_mandate.show_crack(0)
	_mandate_age = 0.0
	if _mandate_vortex != null and is_instance_valid(_mandate_vortex):
		_mandate_vortex.kill()   # pusaran lama (kalau masih ada) dibuang
	_mandate_vortex = MandateVortex.start(arena, center())
	_mandate_sfx(ArenaConfig.MANDATE_SFX_CRACK, ArenaConfig.MANDATE_SFX_CRACK_DB)


## Tarikan ke pusat retakan selama retakan terbentuk (SPAWNING + WINDUP, sampai
## pecah). Lewat `knock` (dorongan yang meluruh) supaya tabrakan asteroid tetap
## berlaku dan dash/jalan bisa melawannya. Kecepatan di pusat = pull_force,
## melemah linear ke 0 di MANDATE_PULL_RADIUS, dan menguat selama PULL_RAMP.
func _mandate_pull(dt: float, pl: ArenaActor) -> void:
	_mandate_age += dt
	if (state != State.SPAWNING and state != State.WINDUP) or pl == null or not pl.is_alive():
		return
	var accel := mandate_pull_accel(pl.center().distance_to(center()), _mandate_age, pull_force)
	if accel <= 0.0:
		return
	pl.knock += (center() - pl.center()).normalized() * accel * dt


## Percepatan dorongan (px/s^2) pada jarak `dist` dari pusat, `age` detik sejak
## retakan muncul. `knock` meluruh eksponensial (drag 7/s) ke kecepatan akhir
## ~ accel / 7, jadi accel = kecepatan yang diinginkan x 7. Murni, bisa diuji.
static func mandate_pull_accel(dist: float, age: float, force: float) -> float:
	var reach := ArenaConfig.MANDATE_PULL_RADIUS
	if dist >= reach or dist < 1.0:
		return 0.0   # di luar jangkauan, atau tepat di pusat (arah tak tentu)
	var falloff := 1.0 - dist / reach
	var ramp := clampf(age / maxf(ArenaConfig.MANDATE_PULL_RAMP, 0.01), 0.0, 1.0)
	return force * 7.0 * falloff * ramp


func _mandate_sfx(stream: AudioStream, db: float) -> void:
	if arena != null and is_instance_valid(arena):
		MandateBatch.play_sfx(arena.fx_layer(), stream, db)


## Jenis rentetan retakan kecil: tiap rentetan acak laser / tentakel (tidak lagi
## digerbang HP). `roll` 0..1. Murni, supaya bisa diuji.
static func mandate_pick_batch(roll: float) -> MandateBatch.Kind:
	if roll < ArenaConfig.MANDATE_TENTACLE_CHANCE:
		return MandateBatch.Kind.TENTACLE
	return MandateBatch.Kind.LASER


## HP habis pertama kali: siklus fase 1 dibuang, fase 2 dimulai dengan HP penuh.
func _mandate_enter_phase2() -> void:
	hp = max_hp
	_statuses.clear()
	# Sisa fase 1 dibersihkan: rentetan retakan kecil, pusaran, dan rig retakan.
	if _mandate_batch != null and is_instance_valid(_mandate_batch):
		_mandate_batch.queue_free()
	_mandate_batch = null
	if _mandate_vortex != null and is_instance_valid(_mandate_vortex):
		_mandate_vortex.kill()
	_mandate_vortex = null
	if _mandate != null and is_instance_valid(_mandate):
		_mandate.visible = false
	modulate.a = 1.0
	state = State.ATTACK   # bukan WINDUP/RECOVER: fase 2 punya langkahnya sendiri
	_state_time = 0.0
	_mandate_p2 = MandatePhase2.start(arena, self)
	damaged.emit(self, 0)   # HUD menggambar bar bos lagi dari HP penuh


## Retakan pertama: titik acak di dekat Bara.
func _mandate_first_point(pl: ArenaActor) -> Vector2:
	if pl == null:
		return _mandate_clamp(center())
	var off := Vector2.from_angle(_rng.randf() * TAU) \
		* _rng.randf_range(ArenaConfig.MANDATE_FIRST_OFFSET_MIN, ArenaConfig.MANDATE_FIRST_OFFSET_MAX)
	return _mandate_clamp(pl.center() + off)


## Retakan berikutnya: ke mana Bara akan berada, dari kecepatannya (rata-rata).
func _mandate_predict_point(pl: ArenaActor) -> Vector2:
	if pl == null:
		return _mandate_clamp(center())
	var lead := _vel_avg * ArenaConfig.MANDATE_PREDICT_TIME
	return _mandate_clamp(pl.center() + lead.limit_length(ArenaConfig.MANDATE_PREDICT_MAX_LEAD))


static func _mandate_clamp(p: Vector2) -> Vector2:
	var m := ArenaConfig.MANDATE_EDGE_MARGIN
	return p.clamp(Vector2(m, m), ArenaConfig.ARENA_SIZE - Vector2(m, m))


## Pecah: uji kena SEKALI (lingkaran retakan), lalu efeknya. Pertama kali layar
## putih, berikutnya kaca pecah. Menembus dash, seperti laser Cradle: yang
## menyelamatkan hanya keluar dari lingkaran.
func _mandate_strike(pl: ArenaActor) -> void:
	_mandate_strikes += 1
	_mandate_batch_started = false
	if _mandate_vortex != null and is_instance_valid(_mandate_vortex):
		_mandate_vortex.kill()   # pecah: pemancar & SEMUA partikel dibuang seketika
	_mandate_vortex = null
	_mandate.show_shatter()
	_mandate_sfx(ArenaConfig.MANDATE_SFX_TP, ArenaConfig.MANDATE_SFX_TP_DB)
	if arena == null or not is_instance_valid(arena):
		return
	if _mandate_strikes == 1:
		arena.white_out(ArenaConfig.MANDATE_WHITE_HOLD, ArenaConfig.MANDATE_WHITE_FADE)
	else:
		MandateGlass.burst(arena, center())
	if pl is ArenaPlayer and pl.is_alive() and not (pl as ArenaPlayer).is_hurt_invulnerable() \
			and mandate_hits(center(), pl.center(), pl.radius):
		var away := pl.center() - center()
		arena.on_enemy_piercing_hit(self, damage,
			away.normalized() if away.length_squared() > 0.01 else Vector2.UP,
			ArenaConfig.MANDATE_KNOCKBACK)


## true kalau badan (lingkaran radius `r` di `target`) menyentuh lingkaran retakan.
static func mandate_hits(crack: Vector2, target: Vector2, r: float) -> bool:
	return crack.distance_to(target) <= ArenaConfig.MANDATE_STRIKE_RADIUS + r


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
func _track_player_velocity(dt: float, pl: ArenaActor, window := ArenaConfig.TOMBAK_VELOCITY_WINDOW) -> void:
	if pl == null or dt <= 0.0:
		return
	var p := pl.center()
	if _last_player_pos != Vector2.INF:
		var v := (p - _last_player_pos) / dt
		var k := 1.0 - exp(-dt / maxf(window, 0.01))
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

## Bos hanya kebal status STUN. SLOW (termasuk beku 0.0), knockback, dan cara
## lain yang ditulis senjata sendiri tetap kena.
func _resists_status(kind: int) -> bool:
	return is_boss and kind == Status.STUN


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
	# Mandate of Heaven TIDAK mati saat HP pertama habis: ia pecah ke fase 2
	# dengan HP penuh lagi (bar bos terisi ulang di layar). Fase 2 yang habis = mati.
	if kind == Kind.MANDATE and _mandate_p2 == null and not dead:
		_mandate_enter_phase2()
		return
	if _mandate_p2 != null and is_instance_valid(_mandate_p2):
		_mandate_p2.shut_down()
	if _mandate_batch != null and is_instance_valid(_mandate_batch):
		_mandate_batch.queue_free()   # retakan kecil lenyap bersama bosnya
	if _mandate_vortex != null and is_instance_valid(_mandate_vortex):
		_mandate_vortex.kill()
	_mandate_vortex = null
	_mandate_batch = null
	_drop_fireball()
	_drop_charge_star()
	_drop_laser()
	for st in _swarm_stars:   # bintang yang belum lepas ikut hilang bersama Cradle
		if st != null and is_instance_valid(st):
			st.queue_free()
	_swarm_stars.clear()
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
	elif state == State.WINDUP and (kind == Kind.MBAH or kind == Kind.CRADLE or kind == Kind.MANDATE):
		pass   # bola api / tangan terangkat / retakan sudah jadi tanda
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
