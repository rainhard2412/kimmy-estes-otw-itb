class_name GBossChild
extends ArenaEnemy
## ANAK GOOD BOY — peledak berjalan. Turunan ArenaEnemy supaya semua serangan
## Bara yang sudah ada (peluru auto-aim, tendangan, ultimate drum) langsung
## bisa mengenainya, tanpa mengubah battle-new/ sama sekali.
##
## ALUR
##   SPAWN  terlempar keluar dari kepala, kebal sebentar, mengecil->membesar
##   AIM    MENGHADAP Bara (hidungnya memutar perlahan ke arah Bara)
##   SPIN   BERPUTAR di tempat 4 detik, makin cepat. INI jendela terbaik
##          untuk menghancurkannya (dia diam, dan garis sasarannya terlihat)
##   DASH   MELUNCUR kencang ke Bara (auto-aim: masih bisa berbelok sedikit)
##   BOOM   meledak: kalau Bara dalam radius -> damage BESAR
##
## Dihancurkan sebelum BOOM = Bara aman (ledakannya tidak melukai).
## Semua angka ada di GBossConfig (CHILD_*). Tidak ada aset baru: 3 frame
## gambar milik pemilik repo + efek digambar lewat kode (GBossFx/ArenaFx).

enum Step { SPAWN, AIM, SPIN, DASH, BOOM }

## Anak ini selesai (meledak sendiri = `hit_player` true, atau dipecah / lenyap).
signal exploded(child: GBossChild, real: bool)

var boss: GBossHead = null
var step := Step.SPAWN

var _step_time := 0.0
var _dir := Vector2.RIGHT
var _spin := 0.0
var _boomed := false
## true = sudah dipecah Bara (ledakannya tidak melukai Bara).
var _killed_by_player := false
var _overlay2 := Node2D.new()
## Putaran tubuh (radian). Dipasang ke rig.rotation tiap frame; PoseAnimator
## hanya memutar pivot DI DALAM rig, jadi keduanya tidak saling menimpa.
var _body_rot := 0.0


static func make(head: GBossHead, arena_node: BattleArena, at: Vector2) -> GBossChild:
	var c := GBossChild.new()
	c.boss = head
	c.arena = arena_node
	c.position = at
	return c


func _ready() -> void:
	# Sengaja TIDAK memanggil ArenaEnemy._ready (itu memasang pose Kapak,
	# badan fisika, dan efek muncul milik musuh biasa).
	is_boss = false
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	max_hp = GBossConfig.CHILD_HP
	hp = max_hp
	damage = 0            # menyakiti lewat ledakan, bukan sentuhan
	score_value = GBossConfig.CHILD_SCORE
	radius = GBossArt.CHILD_RADIUS
	collision_layer = 0   # tembus asteroid & Bara; tabrakan dihitung sendiri
	collision_mask = 0

	rig.texture_filter = GBossArt.FILTER
	rig.enable_smoothing(0.06, 24.0)
	var idle := GBossArt.child_frame(&"idle")
	var dash := GBossArt.child_frame(&"dash")
	var boom := GBossArt.child_frame(&"boom")
	# 3 frame, dibuat hidup lewat juice PoseAnimator (bukan frame tambahan).
	rig.add_pose(&"idle", [idle], 1.0 / 1.2, true, {"rise": 1.6, "breathe": 0.05, "curve": "wave"})
	rig.add_pose(&"aim", [idle], 1.0 / 0.8, true, {"breathe": 0.07, "shake": 0.3, "curve": "wave"})
	rig.add_pose(&"spin", [idle], 1.0, true, {"breathe": 0.09, "shake": 0.5})
	rig.add_pose(&"dash", [dash], 1.0, true, {"shake": 0.6, "squash": 0.08})
	rig.add_pose(&"boom", [boom], 1.0 / maxf(GBossConfig.CHILD_BOOM_TIME, 0.01), false,
		{"pop": 0.45, "shake": 2.2, "hold": true})
	rig.play(&"idle")
	rig.scale = Vector2(0.2, 0.2)

	_overlay2.z_index = 3
	_overlay2.draw.connect(_draw_overlay2)
	add_child(_overlay2)

	_invuln = GBossConfig.CHILD_SPAWN_TIME
	_go(Step.SPAWN)
	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)
		GBossSfx.cue(arena, "f1_anak_lahir")


## Pusat = origin node (bukan kaki seperti karakter).
func center() -> Vector2:
	return global_position


func is_dangerous() -> bool:
	return step == Step.DASH


## Bisa ditarget auto-aim Bara? Tidak selama muncul (kebal) & sesudah meledak.
func is_targetable() -> bool:
	return is_alive() and step != Step.SPAWN and step != Step.BOOM


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_step_time += dt

	match step:
		Step.SPAWN:
			_tick_spawn(dt)
		Step.AIM:
			_tick_aim(dt)
		Step.SPIN:
			_tick_spin(dt)
		Step.DASH:
			_tick_dash(dt)
		Step.BOOM:
			_tick_boom(dt)

	if step != Step.BOOM:
		rig.rotation = _body_rot
	else:
		rig.rotation = 0.0   # frame BOOM tegak, supaya tulisan "BOOM" terbaca
	global_position += (velocity + knock) * dt
	knock *= exp(-7.0 * dt)
	_clamp_inside()
	_overlay2.queue_redraw()


func _clamp_inside() -> void:
	var size := ArenaConfig.ARENA_SIZE
	var m := radius + 2.0
	var p := global_position
	p.x = clampf(p.x, m, size.x - m)
	p.y = clampf(p.y, m, size.y - m)
	# Menabrak tepi arena saat meluncur = meledak (tidak memantul aneh).
	if step == Step.DASH and p != global_position:
		_explode()
	global_position = p


func _go(s: Step) -> void:
	step = s
	_step_time = 0.0
	match s:
		Step.AIM:
			rig.play(&"aim")
		Step.SPIN:
			rig.play(&"spin")
			if arena != null and is_instance_valid(arena):
				GBossSfx.cue(arena, "f1_anak_muter_tik")
		Step.DASH:
			rig.play(&"dash")
			if arena != null and is_instance_valid(arena):
				GBossSfx.cue(arena, "f1_anak_meluncur")
		Step.BOOM:
			rig.play(&"boom")


# ------------------------------------------------------------------ langkah

## Terlempar keluar dari kepala sambil membesar.
func _tick_spawn(dt: float) -> void:
	var t := clampf(_step_time / maxf(GBossConfig.CHILD_SPAWN_TIME, 0.01), 0.0, 1.0)
	rig.scale = Vector2.ONE * lerpf(0.2, 1.0, ease(t, 0.35))
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * dt))
	if t >= 1.0:
		rig.scale = Vector2.ONE
		_go(Step.AIM)


## Menghadap Bara dulu: hidungnya memutar ke arah pemain.
func _tick_aim(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	var want := _to_player()
	_dir = _dir.slerp(want, clampf(8.0 * dt, 0.0, 1.0)) if _dir.dot(want) > -0.99 else want
	_body_rot = _dir.angle() - GBossArt.CHILD_DASH_ART_ANGLE
	if _step_time >= 0.5:
		_go(Step.SPIN)


## BERPUTAR 4 detik, makin cepat. Jendela terbaik untuk menghancurkannya.
func _tick_spin(dt: float) -> void:
	var t := clampf(_step_time / maxf(GBossConfig.CHILD_SPIN_TIME, 0.01), 0.0, 1.0)
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	# Putaran dipercepat: pemain bisa "merasakan" dia akan meluncur.
	_spin += lerpf(GBossConfig.CHILD_SPIN_START, GBossConfig.CHILD_SPIN_END, t * t) * dt
	_body_rot = _spin
	# Arah luncur dikunci di akhir putaran (seperti AIM_LOCK_AT kreasi lain).
	if t < GBossConfig.AIM_LOCK_AT:
		_dir = _to_player()
	if t >= 1.0:
		_dir = _to_player() if _dir.length() < 0.1 else _dir
		_go(Step.DASH)


## MELUNCUR ke Bara. Masih bisa berbelok (auto-aim), tapi tidak tajam.
func _tick_dash(dt: float) -> void:
	var want := _to_player()
	var turn := GBossConfig.CHILD_DASH_TURN * dt
	var diff := angle_difference(_dir.angle(), want.angle())
	_dir = Vector2.from_angle(_dir.angle() + clampf(diff, -turn, turn))
	velocity = _dir * GBossConfig.CHILD_DASH_SPEED
	_body_rot = _dir.angle() - GBossArt.CHILD_DASH_ART_ANGLE
	# Jejak api kecil di belakang (digambar kode, bukan aset).
	if arena != null and is_instance_valid(arena) and _step_time > 0.05:
		if randf() < 0.3:
			GBossFx.shock(arena.fx_layer(), global_position - _dir * 6.0, 5.0,
				Color(1.0, 0.55, 0.25, 0.8))
	var pl := _target_player()
	if pl != null and pl.center().distance_to(global_position) <= GBossConfig.CHILD_TRIGGER_RADIUS + pl.radius:
		_explode()
		return
	if _step_time >= GBossConfig.CHILD_DASH_MAX_TIME:
		_explode()


func _tick_boom(_dt: float) -> void:
	velocity = Vector2.ZERO


# ------------------------------------------------------------------ ledakan

## Sampai ke Bara (atau kehabisan waktu luncur): MELEDAK dan melukai.
## Tidak lewat `died`, jadi tidak memberi skor (Bara gagal menghancurkannya).
func _explode() -> void:
	if _boomed or dead:
		return
	_boomed = true
	_boom_fx(true)
	var pl := _target_player()
	if pl != null and pl.center().distance_to(global_position) <= GBossConfig.CHILD_BOOM_RADIUS + pl.radius:
		var dir := pl.center() - global_position
		dir = dir.normalized() if dir.length() > 0.1 else Vector2.RIGHT
		# Satu jalur lewat kepala supaya efek, bunyi, guard & kebal ikut arena.
		if boss != null and is_instance_valid(boss):
			boss.hit_player(GBossConfig.CHILD_BOOM_DAMAGE, dir, GBossConfig.CHILD_BOOM_KNOCKBACK)
		elif arena != null and is_instance_valid(arena):
			arena.on_enemy_projectile_hit(GBossConfig.CHILD_BOOM_DAMAGE, dir, GBossConfig.CHILD_BOOM_KNOCKBACK)
	# Keluar dari daftar musuh arena tanpa skor: tandai mati tanpa `died`.
	dead = true
	hp = 0
	state = State.DEAD
	exploded.emit(self, true)
	_vanish()


## Frame BOOM + gelombang + guncangan. `real` = ledakan sungguhan (oranye,
## guncangan besar); false = dipecah Bara (biru, kecil, tidak melukai).
func _boom_fx(real: bool) -> void:
	_go(Step.BOOM)
	rig.scale = Vector2.ONE * (1.25 if real else 0.85)
	if arena == null or not is_instance_valid(arena):
		return
	GBossSfx.cue(arena, "f1_anak_meledak", 1.0 if real else 1.25)
	GBossFx.shock(arena.fx_layer(), global_position,
		GBossConfig.CHILD_BOOM_RADIUS if real else GBossConfig.CHILD_BOOM_RADIUS * 0.5,
		Color(1.0, 0.6, 0.2) if real else Color(0.6, 0.85, 1.0))
	if real:
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.DEATH, global_position, Vector2.UP, 1.6)
	if arena.has_method("shake_screen"):
		arena.call("shake_screen", 6.0 if real else 2.0, 0.3 if real else 0.15)


## Frame BOOM tampil sebentar, lalu menghilang.
func _vanish() -> void:
	set_physics_process(false)
	_overlay2.visible = false
	var t := create_tween()
	t.tween_interval(GBossConfig.CHILD_BOOM_TIME * 0.7)
	t.tween_property(self, "modulate:a", 0.0, GBossConfig.CHILD_BOOM_TIME * 0.3)
	t.tween_callback(queue_free)


func _on_hurt(_dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	rig.flash()
	rig.shake(1.4)


func _modify_knockback(force: float) -> float:
	# Saat meluncur dia nyaris tidak tergoyang: tendangan tidak membatalkan luncuran.
	return force * (0.1 if step == Step.DASH else 0.45)


## Dipecah Bara: meledak kecil TANPA melukai pemain (hadiah karena berhasil).
## `died` terkirim -> arena menambah skor, kepala menghitung anaknya berkurang.
func _die() -> void:
	if dead:
		return
	dead = true
	hp = 0
	state = State.DEAD
	_boomed = true
	_killed_by_player = true
	died.emit(self)
	exploded.emit(self, false)
	_boom_fx(false)
	_vanish()


## Lenyap tanpa skor (bos kalah: anaknya ikut hilang).
func fizzle() -> void:
	if dead:
		return
	dead = true
	hp = 0
	state = State.DEAD
	exploded.emit(self, false)
	_vanish()


# ------------------------------------------------------------------ tanda

## Garis sasaran saat berputar + lingkaran bahaya saat meluncur. Digambar
## lewat kode (GBossFx), persis seperti tanda serangan kreasi bos.
func _draw_overlay2() -> void:
	if dead or step == Step.BOOM:
		return
	if step == Step.SPIN:
		var t := clampf(_step_time / maxf(GBossConfig.CHILD_SPIN_TIME, 0.01), 0.0, 1.0)
		var locked := t >= GBossConfig.AIM_LOCK_AT
		# Garis ke arah luncuran: makin tegas mendekati saat meluncur.
		GBossFx.line(_overlay2, Vector2.ZERO, _dir * 48.0, GBossFx.COLOR_MELEE, t, locked)
		# Lingkaran hitung mundur di sekitar tubuhnya.
		GBossFx.countdown(_overlay2, Vector2.ZERO, radius + 5.0, 1.0 - t, GBossFx.COLOR_MELEE)
	elif step == Step.DASH:
		GBossFx.circle(_overlay2, Vector2.ZERO, GBossConfig.CHILD_BOOM_RADIUS * 0.5,
			GBossFx.COLOR_MELEE, 1.0, true)


# ------------------------------------------------------------------ alat bantu

func _target_player() -> ArenaActor:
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
