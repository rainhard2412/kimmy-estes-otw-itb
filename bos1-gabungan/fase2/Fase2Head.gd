class_name GFase2Head
extends GBossHead
## TIMIRA — Bos 1 Fase 2. Muncul tepat setelah "Good Boy" (fase 1) kalah,
## di arena yang sama. Kepala = satu-satunya bagian ber-HP, dan BERBEDA dari
## fase 1: TIDAK ADA LUMPUH (selalu bisa dilukai).
##
## Turunan GBossHead supaya HUD bos yang sudah bagus (GBossHud: bar HP berduri,
## nama, chip status) langsung bekerja tanpa diubah. Tapi SEMUA logika fase 1
## (balok, kreasi, lumpuh, rakit-ulang, anak bos) DIMATIKAN: _ready dan
## _physics_process ditulis ulang di sini.
##
## ALUR (lihat bos1-fase1/RENCANA_FASE2.md)
##   RISE      pose 01->02, bangkit dari reruntuhan fase 1 (kebal)
##   FIGHT_A   pose 01-07, Bentuk A (HP 100%-50%)
##   BREAK     pose 08, pecah di HP 50% (kebal)
##   REBIRTH   pose 09, bangkit jadi putih (kebal)
##   FIGHT_B   pose 10-16, Bentuk B (HP 50%-15%)
##   (desperate pose 17 saat HP < 15%: lebih cepat, hujan terus)
##   DIE       pose 18 terurai -> 19 ending berwarna -> MENANG
##
## Reaksi: flip-blink (muter jadi kepala di bawah + kedip pindah) saat ditekan,
## dan tersentak kesakitan (pose 06/15 -> 07/16) saat kena pukulan berat.

enum F2 { RISE, FIGHT_A, BREAK, REBIRTH, FIGHT_B, DIE }

signal form_changed(form_b: bool)
signal skill_started(skill: GFase2Skill)
signal minion_spawned(minion: GFase2Minion)

var f2_phase := F2.RISE
var brain2: GFase2Brain = null
var skill: GFase2Skill = null
var cubes: GFase2CubePool = null
var minions: Array[GFase2Minion] = []

var _f2_time := 0.0
var _form_b := false
var _desperate := false
var _flip_cd := GFase2Config.FLIP_COOLDOWN
var _flipping := false
var _stagger_left := 0.0
var _recent := 0.0
var _orbit_ang := 0.0
var _f2_rig: PoseAnimator = null
var _began := false


static func make_f2(arena_node: BattleArena, at: Vector2, rng_seed := 0) -> GFase2Head:
	var h := GFase2Head.new()
	h.arena = arena_node
	h.position = at
	if rng_seed != 0:
		h._rng.seed = rng_seed
	else:
		h._rng.randomize()
	return h


func _ready() -> void:
	# TIDAK memanggil super (GBossHead._ready memasang balok/otak fase 1).
	data = _name_card()
	is_boss = true
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	max_hp = GFase2Config.HP
	hp = max_hp
	damage = 0
	score_value = GFase2Config.SCORE
	radius = GFase2Art.HEAD_RADIUS
	collision_layer = 0
	collision_mask = 0

	_f2_rig = PoseAnimator.new()
	_f2_rig.texture_filter = GFase2Art.FILTER
	_f2_rig.enable_smoothing(0.08, 22.0)
	for key: StringName in GFase2Art.POSES:
		var loop := key in [&"a_idle", &"b_idle"]
		_f2_rig.add_pose(key, [GFase2Art.pose(key)], 2.0, loop,
			{"breathe": 0.02, "curve": "wave"})
	# Ganti rig bawaan ArenaActor dengan rig pose fase 2.
	remove_child(rig)
	rig.queue_free()
	rig = _f2_rig
	add_child(rig)
	rig.play(&"a_idle")

	cubes = GFase2CubePool.new(arena, self)
	brain2 = GFase2Brain.new(self, _rng.randi())
	_invuln = GFase2Config.RISE_TIME
	_set_f2(F2.RISE)
	GBossSfx.cue(arena, "f2_bos_bangkit")
	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)


func _name_card() -> GBossData:
	var d := GBossData.new()
	d.display_name = "Anti-Sunyata"
	d.short_name = GFase2Config.BOSS_NAME
	d.max_hp = GFase2Config.HP
	d.attack_name = "Kotak Putih"
	d.attack_damage = GFase2Config.HANTAM_DAMAGE
	d.color = Color(0.9, 0.9, 1.0)
	d.score = GFase2Config.SCORE
	d.telegraphs = true
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.size_scale = 1.0
	d.knockback_taken = GFase2Config.KNOCKBACK_TAKEN
	d.is_boss = true
	return d


# ------------------------------------------------------------------ dibaca HUD & skill

func center() -> Vector2:
	return global_position


func is_form_b() -> bool:
	return _form_b


func is_desperate() -> bool:
	return _desperate


## HUD fase 1 memanggil ini; fase 2 tidak pernah lumpuh.
func is_paralyzed() -> bool:
	return false


func is_enraged() -> bool:
	return _form_b


func hp_ratio() -> float:
	return float(hp) / float(maxi(max_hp, 1))


func is_invulnerable() -> bool:
	return _flipping or f2_phase == F2.RISE or f2_phase == F2.BREAK \
		or f2_phase == F2.REBIRTH or f2_phase == F2.DIE or super_actor_invuln()


func super_actor_invuln() -> bool:
	return _invuln > 0.0


func pressure() -> float:
	return clampf(_recent / maxf(float(max_hp) * 0.05, 1.0), 0.0, 1.0)


func rng() -> RandomNumberGenerator:
	return _rng


func player_center() -> Vector2:
	var pl := player()
	return pl.center() if pl != null else global_position + Vector2(0, 40)


func living_minions() -> Array[GFase2Minion]:
	var out: Array[GFase2Minion] = []
	for m in minions:
		if is_instance_valid(m) and m.is_alive():
			out.append(m)
	return out


func play_pose(kind_name: StringName) -> void:
	var p := _pose_for(kind_name)
	if rig.current_pose != p or not rig.is_busy():
		rig.play(p)


# ------------------------------------------------------------------ dibaca GBossHud

## GBossHud memakai ini supaya bar HP menulis nama fase 2, bukan nama fase 1.
func hud_name() -> String:
	return GFase2Config.BOSS_NAME_B if _form_b else GFase2Config.BOSS_NAME


func hud_state_tag() -> String:
	if _desperate:
		return "  (NEKAT)"
	return ""


## Label skill yang sedang jalan (fase 2 tidak memakai `moves`).
func hud_move_labels() -> PackedStringArray:
	var out: PackedStringArray = []
	if skill != null and not skill.finished:
		out.append(skill.label)
	return out


## Terjemahkan "jenis" pose generik ke pose bentuk sekarang.
func _pose_for(kind_name: StringName) -> StringName:
	var b := _form_b
	match kind_name:
		&"idle": return &"b_idle" if b else &"a_idle"
		&"windup": return &"b_windup" if b else &"a_windup"
		&"strike": return &"b_strike" if b else &"a_strike"
		&"summon": return &"b_summon" if b else &"a_summon"
		&"hurt": return &"b_hurt" if b else &"a_hurt"
		&"stagger": return &"b_stagger" if b else &"a_stagger"
	return &"b_idle" if b else &"a_idle"


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if dead and f2_phase != F2.DIE:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_f2_time += dt
	_flip_cd = maxf(_flip_cd - dt, 0.0)
	_stagger_left = maxf(_stagger_left - dt, 0.0)
	_recent = maxf(_recent - dt * float(max_hp) * 0.05 / GFase2Config.PRESSURE_WINDOW, 0.0)
	_prune_minions()

	match f2_phase:
		F2.RISE:
			_tick_rise(dt)
		F2.FIGHT_A, F2.FIGHT_B:
			_tick_fight(dt)
		F2.BREAK:
			_tick_break(dt)
		F2.REBIRTH:
			_tick_rebirth(dt)
		F2.DIE:
			pass

	if not _flipping:
		global_position += (velocity + knock) * dt
	knock *= exp(-6.0 * dt)
	_clamp_inside()
	_keep_in_view()
	_overlay.queue_redraw()


func _set_f2(p: F2) -> void:
	f2_phase = p
	_f2_time = 0.0
	phase_changed.emit(F2.keys()[p])


## BOS HARUS SELALU KELIHATAN. Kamera mengikuti Bara (viewport 320x180), jadi
## bos yang melayang bebas di arena 960x540 bisa hilang dari layar — pemain lalu
## tidak bisa membaca ancang-ancangnya. Di sini posisinya dijepit supaya tetap
## di dalam pandangan kamera. (Masalah ini ada di fase 1, lihat CATATAN.md #4.)
func _keep_in_view() -> void:
	var pl := player()
	if pl == null or not pl.is_alive():
		return
	var pc := pl.center()
	var p := global_position
	p.x = clampf(p.x, pc.x - GFase2Config.KEEP_IN_VIEW_X, pc.x + GFase2Config.KEEP_IN_VIEW_X)
	p.y = clampf(p.y, pc.y - GFase2Config.KEEP_IN_VIEW_Y, pc.y + GFase2Config.KEEP_IN_VIEW_Y)
	if p.x != global_position.x:
		velocity.x = 0.0
	if p.y != global_position.y:
		velocity.y = 0.0
	global_position = p


# ------------------------------------------------------------------ RISE (bangkit dari fase 1)

func _tick_rise(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * dt))
	# 01 (meringkuk) -> 02 (bangkit, tangan terbuka) di paruh kedua.
	if _f2_time < GFase2Config.RISE_TIME * 0.5:
		play_pose(&"idle")
	elif rig.current_pose != &"a_rise":
		rig.play(&"a_rise")
	if _f2_time >= GFase2Config.RISE_TIME:
		_set_f2(F2.FIGHT_A)
		rig.play(&"a_idle")
		if arena != null and is_instance_valid(arena) and arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "ANTI-SUNYATA BANGKIT")


# ------------------------------------------------------------------ FIGHT (A & B sama kodenya)

func _tick_fight(dt: float) -> void:
	_check_form()
	_check_desperate()
	_tick_flip(dt)
	if _flipping:
		return

	if skill != null and skill.finished:
		if brain2 != null:
			brain2.note_skill_finished(skill)
		skill = null

	if skill == null:
		if _stagger_left > 0.0:
			# Tersentak kesakitan: diam lemas di tempat (pose 07/16), tidak
			# berpikir dan tidak mengitari Bara. Ini jendela serang untuk Bara.
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			return
		if brain2 != null:
			brain2.think(dt)
		_orbit(dt)
		if not rig.is_busy():
			play_pose(&"idle")
	else:
		skill.tick(dt)
		if skill.finished:
			if brain2 != null:
				brain2.note_skill_finished(skill)
			skill = null


func begin_skill(s: GFase2Skill) -> void:
	skill = s
	s.start()
	skill_started.emit(s)


## Melayang mengelilingi Bara saat berpikir.
func _orbit(dt: float) -> void:
	var pl := player()
	if pl == null or not pl.is_alive():
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * dt))
		return
	var to := pl.center() - global_position
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var spin := GFase2Config.ORBIT_SPIN_B if _form_b else GFase2Config.ORBIT_SPIN
	_orbit_ang += spin * dt
	var radial := clampf((dist - GFase2Config.ORBIT_RANGE) / 40.0, -1.0, 1.0)
	var want := dir.orthogonal() * sin(_orbit_ang) + dir * radial
	var speed := GFase2Config.MOVE_SPEED * (1.3 if _desperate else 1.0)
	velocity = velocity.move_toward(want.limit_length(1.0) * speed, GFase2Config.MOVE_ACCEL * dt)
	# CATATAN: `rig.facing_right` TIDAK diubah. Semua pose fase 2 digambar
	# menghadap DEPAN, dan pivotnya titik mata (tidak di tengah gambar) — kalau
	# dibalik, gambarnya ikut dicerminkan dan kepala melompat ke sisi lain tiap
	# bos berpindah sisi Bara.


# ------------------------------------------------------------------ pindah bentuk di HP 50%

func _check_form() -> void:
	if _form_b or f2_phase != F2.FIGHT_A:
		return
	if hp_ratio() <= GFase2Config.FORM_B_AT:
		_begin_break()


func _begin_break() -> void:
	_cancel_skill()
	_set_f2(F2.BREAK)
	velocity = Vector2.ZERO
	rig.play(&"break")
	if arena != null and is_instance_valid(arena):
		GBossSfx.cue(arena, "f2_transisi_pecah")
		GBossFx.shock(arena.fx_layer(), global_position, 80.0, Color(1, 1, 1))
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 6.0, 0.5)
		if arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "DIA PECAH...")


func _tick_break(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * dt))
	if _f2_time >= GFase2Config.BREAK_TIME:
		_set_f2(F2.REBIRTH)
		_form_b = true
		rig.play(&"rebirth")
		data.display_name = "Anti-Sunyata (2nd Form)"
		form_changed.emit(true)
		GBossSfx.cue(arena, "f2_transisi_bangkit_putih")
		if arena != null and is_instance_valid(arena):
			GBossFx.shock(arena.fx_layer(), global_position, 100.0, Color(0.8, 0.5, 1.0))
			if arena.has_method("show_boss_banner"):
				arena.call("show_boss_banner", "...ANTI-SUNYATA BANGKIT (2ND FORM)")


func _tick_rebirth(dt: float) -> void:
	velocity = velocity.lerp(Vector2(0, -6.0), 1.0 - exp(-4.0 * dt))
	if _f2_time >= GFase2Config.REBIRTH_TIME:
		_set_f2(F2.FIGHT_B)
		rig.play(&"b_idle")


func _check_desperate() -> void:
	if _desperate or not _form_b:
		return
	if hp_ratio() <= GFase2Config.DESPERATE_AT:
		_desperate = true
		if arena != null and is_instance_valid(arena):
			GBossFx.shock(arena.fx_layer(), global_position, 90.0, Color(1, 0.3, 0.3))
			if arena.has_method("show_boss_banner"):
				arena.call("show_boss_banner", "NEKAT!")


# ------------------------------------------------------------------ flip-blink (reaksi saat ditekan)

func _tick_flip(dt: float) -> void:
	if _flipping:
		return
	if _flip_cd <= 0.0 and pressure() >= GFase2Config.FLIP_PRESSURE and skill == null:
		_do_flip()


func _do_flip() -> void:
	_flipping = true
	_flip_cd = GFase2Config.FLIP_COOLDOWN_B if _form_b else GFase2Config.FLIP_COOLDOWN
	_cancel_skill()
	velocity = Vector2.ZERO
	_recent = 0.0
	GBossSfx.cue(arena, "f2_flip_blink")
	if arena != null and is_instance_valid(arena):
		GBossFx.shock(arena.fx_layer(), global_position, 40.0, Color(1, 1, 1, 0.9))
		if arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "MENGHILANG")
	# Muter jadi kepala di bawah sambil kedip menghilang.
	var half := GFase2Config.FLIP_TIME * 0.5
	var t := create_tween()
	t.tween_property(rig, "rotation", PI, half).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(self, "modulate:a", 0.0, half)
	t.tween_callback(_flip_teleport)
	t.tween_property(self, "modulate:a", 1.0, half)
	t.parallel().tween_property(rig, "rotation", 0.0, half).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_flip_done)


func _flip_teleport() -> void:
	var pl := player()
	var pc := pl.center() if pl != null else global_position
	# Jarak flip dibatasi kotak pandangan kamera: kalau tidak, _keep_in_view()
	# langsung menarik bos kembali di frame yang sama dan flip terasa batal.
	var lim := minf(GFase2Config.FLIP_DIST_MAX,
		minf(GFase2Config.KEEP_IN_VIEW_X, GFase2Config.KEEP_IN_VIEW_Y) - 6.0)
	var lo := minf(GFase2Config.FLIP_DIST_MIN, lim - 10.0)
	var r := _rng.randf_range(lo, lim)
	var best := global_position
	var best_d := -1.0
	for i in 12:
		var ang := _rng.randf() * TAU
		var at := pc + Vector2.from_angle(ang) * r
		at.x = clampf(at.x, radius + 20.0, ArenaConfig.ARENA_SIZE.x - radius - 20.0)
		at.y = clampf(at.y, radius + 30.0, ArenaConfig.ARENA_SIZE.y - radius - 20.0)
		# Harus tetap di dalam kotak pandangan, kalau tidak bos muncul di luar layar.
		at.x = clampf(at.x, pc.x - GFase2Config.KEEP_IN_VIEW_X + 4.0, pc.x + GFase2Config.KEEP_IN_VIEW_X - 4.0)
		at.y = clampf(at.y, pc.y - GFase2Config.KEEP_IN_VIEW_Y + 4.0, pc.y + GFase2Config.KEEP_IN_VIEW_Y - 4.0)
		var d := at.distance_to(pc)
		if d > best_d:
			best_d = d
			best = at
		if d >= lo:
			global_position = at
			return
	global_position = best   # arena terlalu sempit: ambil yang terjauh


func _flip_done() -> void:
	_flipping = false
	rig.rotation = 0.0
	modulate.a = 1.0
	if brain2 != null:
		brain2.after_flip()


# ------------------------------------------------------------------ kroco

## `ambush` = kroco ini lahir dekat Bara dan LANGSUNG menyerang (tanpa jeda diam).
func spawn_minion(kind_id: StringName, at: Vector2, ambush := false) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var m := GFase2Minion.make(kind_id, self, arena, at)
	m.ambush = ambush
	minions.append(m)
	var layer: Node = arena.call("actors_layer") if arena.has_method("actors_layer") else arena
	layer.add_child(m)
	minion_spawned.emit(m)


func _prune_minions() -> void:
	var keep: Array[GFase2Minion] = []
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			keep.append(m)
	minions = keep


func _fizzle_minions() -> void:
	for m in minions:
		if is_instance_valid(m) and m.is_alive():
			m.fizzle()
	minions.clear()


# ------------------------------------------------------------------ damage ke kepala

func _modify_damage(amount: int) -> int:
	var out := float(amount)
	if _stagger_left > 0.0:
		out *= GFase2Config.STAGGER_DAMAGE_MULT
	return maxi(int(round(out)), 1)


func _modify_knockback(force: float) -> float:
	return force * GFase2Config.KNOCKBACK_TAKEN


func _on_hurt(dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	_recent += float(dealt)
	rig.flash()
	rig.shake(1.8)
	if brain2 != null:
		brain2.note_damage(dealt)
	# Pukulan berat (mis. ultimate): tersentak kesakitan sesaat (pose 06/15 -> 07/16).
	if dealt >= GFase2Config.STAGGER_DAMAGE and f2_phase in [F2.FIGHT_A, F2.FIGHT_B]:
		_stagger()
	elif skill == null and f2_phase in [F2.FIGHT_A, F2.FIGHT_B]:
		play_pose(&"hurt")


func _stagger() -> void:
	_stagger_left = GFase2Config.STAGGER_TIME
	GBossSfx.cue(arena, "f2_bos_tersentak")
	_cancel_skill()
	play_pose(&"hurt")
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_callback(func(): if _stagger_left > 0.0: play_pose(&"stagger"))
	if arena != null and is_instance_valid(arena):
		GBossFx.collapse(arena.fx_layer(), global_position)


func _cancel_skill() -> void:
	if skill != null and not skill.finished:
		skill.cancel()
	skill = null


# ------------------------------------------------------------------ mati -> ending

func _die() -> void:
	if dead:
		return
	_cancel_skill()
	_fizzle_minions()
	if cubes != null:
		cubes.clear_all()
	velocity = Vector2.ZERO
	state = State.DEAD
	dead = true
	collision_layer = 0
	collision_mask = 0
	_set_f2(F2.DIE)
	GBossSfx.cue(arena, "f2_bos_mati")
	# 18 terurai -> 19 ending berwarna.
	rig.play(&"dissolve")
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		GBossFx.collapse(arena.fx_layer(), global_position)
		GBossFx.shock(arena.fx_layer(), global_position, 120.0, Color(1, 1, 1))
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_callback(func(): rig.play(&"ending"))
	t.tween_interval(1.3)
	t.tween_callback(func():
		died.emit(self)
		phase_changed.emit("DEAD"))


## Lukai Bara satu jalur (efek/bunyi/kebal ikut arena). Dipakai skill & kroco.
func hit_player(dmg: int, dir: Vector2, knockback: float) -> int:
	if arena == null or not is_instance_valid(arena) or dmg <= 0:
		return 0
	var pl := player()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return 0
	var before := pl.hp
	arena.on_enemy_projectile_hit(dmg, dir, knockback)
	var dealt := maxi(before - pl.hp, 0)
	if dealt > 0 and brain2 != null:
		brain2.note_player_hit()
	return dealt


# ------------------------------------------------------------------ tanda serangan (overlay kepala)

func _draw_overlay() -> void:
	if dead and f2_phase != F2.DIE:
		return
	if skill != null and not skill.finished:
		skill.draw_telegraph(_overlay)
