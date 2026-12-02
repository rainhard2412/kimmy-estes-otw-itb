class_name LastBoss
extends ArenaEnemy
## SANG MATA SERIBU — Bos Terakhir. Turunan ArenaEnemy supaya semua yang sudah
## jadi di battle-new/ langsung bekerja: auto-aim Bara, peluru, tendangan,
## ultimate drum, bar HP bos, skor, sinyal `died`. battle-new/ tidak diubah.
##
## ALUR
##   ENTER  melayang masuk sambil memudar (kebal)
##   IDLE   melayang mengitari Bara, melempar BATU PLANET kecil (serangan dasar)
##   SKILL  memakai salah satu dari tiga skill besar, lalu kembali IDLE
##   DEAD   HP habis
##
## TIGA SKILL BESAR (dipilih acak-berbobot, tidak mengulang yang barusan):
##   MATA      bola merah banyak keluar dari mata di bahu -> mengejar Bara.
##             Kena = BUTA (layar gelap, hanya lingkaran kecil terlihat).
##   PORTAL    portal hitam muncul acak banyak -> Bara yang tersedot tidak bisa
##             bergerak 2 detik.
##   PETIR     pilar petir horizontal & vertikal beruntun -> harus pilih tempat
##             yang aman; kena = damage besar.
##
## ATURAN: ancang-ancang skill TIDAK bisa dibatalkan pukulan Bara (kalau bisa,
## spam serangan dasar membuat bos tidak pernah menyerang).

signal phase_changed(phase_name: String)
signal skill_started(skill_id: StringName)

enum Phase { ENTER, IDLE, SKILL, DEAD }

var phase := Phase.ENTER
var _phase_time := 0.0
var _wobble := 0.0
var _enraged := false

## Skill yang sedang jalan (StringName kosong = tidak ada).
var current_skill: StringName = &""
var _last_skill: StringName = &""
## Jeda idle sampai skill berikutnya.
var _idle_left := LastBossConfig.FIRST_IDLE
## Hitung mundur lempar batu saat idle.
var _rock_left := LastBossConfig.ROCK_INTERVAL

## Hazard milik bos yang masih hidup (untuk dibersihkan saat mati).
var _hazards: Array[LastBossHazard] = []

## Berapa kali tiap skill dipakai (statistik untuk tes/HUD).
var skill_counts := {&"eye": 0, &"portal": 0, &"lightning": 0}

## Coroutine skill yang sedang berjalan (dibatalkan saat mati).
var _skill_running := false


static func make(arena_node: BattleArena, at: Vector2, rng_seed := 0) -> LastBoss:
	var b := LastBoss.new()
	b.arena = arena_node
	b.position = at
	if rng_seed != 0:
		b._rng.seed = rng_seed
	else:
		b._rng.randomize()
	return b


func _ready() -> void:
	# Sengaja TIDAK memanggil ArenaEnemy._ready (itu memasang pose Kapak dll).
	data = LastBossData.make()
	is_boss = true
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	max_hp = LastBossConfig.HP
	hp = max_hp
	damage = 0            # sentuhan badan tidak menyakiti; serangannya yang menyakiti
	score_value = LastBossConfig.SCORE
	radius = LastBossArt.BODY_RADIUS
	collision_layer = 0   # tabrakan diurus sendiri
	collision_mask = 0

	rig.texture_filter = LastBossArt.FILTER
	rig.enable_smoothing(0.1, 20.0)
	var idle := LastBossArt.frame(&"idle")
	rig.add_pose(&"idle", [idle], 1.0 / 1.6, true, {"rise": 2.2, "breathe": 0.02, "curve": "wave"})
	rig.add_pose(&"move", [idle], 1.0 / 1.2, true, {"rise": 1.6, "breathe": 0.015, "curve": "wave"})
	rig.add_pose(&"eye", [LastBossArt.frame(&"eye")], 1.0 / 1.4, true,
		{"shake": 0.5, "breathe": 0.03, "curve": "wave"})
	rig.add_pose(&"portal", [LastBossArt.frame(&"portal")], 1.0 / 1.4, true,
		{"rise": 1.0, "breathe": 0.035, "curve": "wave"})
	rig.add_pose(&"lightning", [LastBossArt.frame(&"lightning")], 1.0 / 1.4, true,
		{"shake": 0.8, "breathe": 0.03, "curve": "wave"})
	rig.add_pose(&"windup", [idle], 1.0 / 0.5, true, {"shake": 0.9, "breathe": 0.03, "curve": "wave"})
	# Pose kalah = gambar idle yang bersih (shader galaksi bekerja di atasnya),
	# melayang megah, bukan ambruk berputar.
	rig.add_pose(&"die", [idle], 1.0 / 2.0, true,
		{"rise": 3.0, "breathe": 0.03, "curve": "wave"})
	rig.play(&"idle")

	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)
	_set_phase(Phase.ENTER)
	modulate.a = 0.0


## Pusat = origin node (bukan kaki seperti karakter).
func center() -> Vector2:
	return global_position


func rng() -> RandomNumberGenerator:
	return _rng


func hp_ratio() -> float:
	return float(hp) / float(maxi(max_hp, 1))


func is_enraged() -> bool:
	return _enraged


func is_casting() -> bool:
	return phase == Phase.SKILL


func player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.player_actor()


func player_center() -> Vector2:
	var pl := player()
	return pl.center() if pl != null and pl.is_alive() else global_position + Vector2(0.0, 80.0)


# ------------------------------------------------------------------ hazard

## Lahirkan hazard di layer actors arena, catat supaya bisa dibersihkan.
func _spawn_hazard(h: LastBossHazard) -> void:
	h.arena = arena
	h.boss = self
	_hazards.append(h)
	var layer: Node = null
	if arena != null and is_instance_valid(arena) and arena.has_method("actors_layer"):
		layer = arena.call("actors_layer")
	if layer == null and arena != null and is_instance_valid(arena):
		layer = arena.fx_layer()
	if layer != null:
		layer.add_child(h)
	elif get_parent() != null:
		get_parent().add_child(h)


func _prune_hazards() -> void:
	_hazards = _hazards.filter(func(h: Variant) -> bool:
		return is_instance_valid(h) and not (h as LastBossHazard).is_gone())


func _clear_hazards() -> void:
	for h in _hazards:
		if is_instance_valid(h):
			(h as LastBossHazard).fizzle(0.25)
	_hazards.clear()


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_phase_time += dt
	_wobble += dt
	_prune_hazards()
	_check_enrage()

	match phase:
		Phase.ENTER:
			_tick_enter(dt)
		Phase.IDLE:
			_tick_idle(dt)
		Phase.SKILL:
			_tick_skill(dt)

	global_position += velocity * dt
	_clamp_inside()
	_overlay.queue_redraw()


func _set_phase(p: Phase) -> void:
	phase = p
	_phase_time = 0.0
	phase_changed.emit(Phase.keys()[p])


func _clamp_inside() -> void:
	var size := ArenaConfig.ARENA_SIZE
	var mx := LastBossArt.HALF_EXTENT.x + 4.0
	var my := LastBossArt.HALF_EXTENT.y + 4.0
	var p := global_position
	if p.x < mx or p.x > size.x - mx:
		velocity.x = 0.0
	if p.y < my or p.y > size.y - my:
		velocity.y = 0.0
	p.x = clampf(p.x, mx, size.x - mx)
	p.y = clampf(p.y, my, size.y - my)
	global_position = p


func _check_enrage() -> void:
	if _enraged or hp_ratio() > LastBossConfig.ENRAGE_HP_RATIO:
		return
	_enraged = true
	rig.flash(Color(5.0, 2.0, 2.0), 0.35)
	if arena != null and is_instance_valid(arena):
		arena.sfx().ult()
		if arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "KEMARAHAN SERIBU MATA!")
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 6.0, 0.4)


# ------------------------------------------------------------------ ENTER

func _tick_enter(dt: float) -> void:
	modulate.a = clampf(_phase_time / LastBossConfig.ENTER_TIME, 0.0, 1.0)
	# Melayang turun pelan ke posisinya.
	velocity = Vector2(sin(_wobble * 1.2) * 10.0, 14.0 if _phase_time < LastBossConfig.ENTER_TIME * 0.7 else 0.0)
	grant_invuln(0.1)
	if _phase_time >= LastBossConfig.ENTER_TIME:
		modulate.a = 1.0
		velocity = Vector2.ZERO
		_set_phase(Phase.IDLE)
		_idle_left = LastBossConfig.FIRST_IDLE
		rig.play(&"idle")


# ------------------------------------------------------------------ IDLE + lempar batu

func _tick_idle(dt: float) -> void:
	_drift_around_player(dt)
	if not rig.is_busy():
		rig.play(&"move")

	# Lempar batu planet beruntun.
	_rock_left -= dt
	if _rock_left <= 0.0:
		_rock_left = LastBossConfig.ROCK_INTERVAL_ENRAGED if _enraged else LastBossConfig.ROCK_INTERVAL
		_throw_rocks()

	_idle_left -= dt
	if _idle_left <= 0.0:
		_begin_skill()


func _drift_around_player(dt: float) -> void:
	var pl := player()
	if pl == null or not pl.is_alive():
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * dt))
		return
	var from := global_position - pl.center()
	var ang := from.angle() + LastBossConfig.ORBIT_SPIN * dt
	var want := pl.center() + Vector2.from_angle(ang) * LastBossConfig.ORBIT_RANGE
	# Bos melayang di atas layar (tidak menindih Bara).
	want.y = minf(want.y, pl.center().y - 40.0)
	want += Vector2(sin(_wobble * 1.1) * 8.0, cos(_wobble * 0.9) * 5.0)
	var target_vel := (want - global_position).limit_length(LastBossConfig.MOVE_SPEED)
	velocity = velocity.move_toward(target_vel, LastBossConfig.MOVE_ACCEL * dt)


func _throw_rocks() -> void:
	var count := LastBossConfig.ROCK_COUNT_ENRAGED if _enraged else LastBossConfig.ROCK_COUNT
	var from_left := _hand(LastBossArt.HAND_LEFT)
	var from_right := _hand(LastBossArt.HAND_RIGHT)
	var base := (player_center() - global_position).angle()
	var spread := LastBossConfig.ROCK_SPREAD
	for i in count:
		var frac := 0.0 if count <= 1 else float(i) / float(count - 1) - 0.5
		var ang := base + frac * spread
		var at := from_left if i % 2 == 0 else from_right
		var orb := LastBossRock.make(at, Vector2.from_angle(ang), LastBossConfig.ROCK_SPEED, i)
		_spawn_hazard(orb)
	rig.play(&"windup", 1.4)
	if arena != null and is_instance_valid(arena):
		arena.sfx().shot()


func _hand(point: Vector2) -> Vector2:
	# Titik tangan di gambar -> dunia (ikut arah hadap sprite).
	var off := LastBossArt.local(point)
	if not rig.facing_right:
		off.x = -off.x
	return global_position + off


# ------------------------------------------------------------------ SKILL

func _begin_skill(forced: StringName = &"") -> void:
	_set_phase(Phase.SKILL)
	velocity = Vector2.ZERO
	current_skill = forced if forced != &"" else _pick_skill()
	_last_skill = current_skill
	skill_counts[current_skill] = int(skill_counts.get(current_skill, 0)) + 1
	skill_started.emit(current_skill)
	_run_skill(current_skill)


## Paksa bos memakai skill `id` sekarang (&"eye", &"portal", &"lightning").
## Untuk tes / event cerita. Hanya dari IDLE; false kalau tidak bisa.
func use_skill(id: StringName) -> bool:
	if dead or phase != Phase.IDLE or not LastBossConfig.SKILL_WEIGHTS.has(id):
		return false
	_begin_skill(id)
	return true


func _pick_skill() -> StringName:
	var ids: Array = []
	var weights: Array = []
	for id: StringName in LastBossConfig.SKILL_WEIGHTS:
		var w := float(LastBossConfig.SKILL_WEIGHTS[id])
		if id == _last_skill:
			w *= 0.25   # jangan ulangi skill yang barusan
		ids.append(id)
		weights.append(w)
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := _rng.randf() * total
	for i in ids.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return ids[i]
	return ids[ids.size() - 1]


## Lama ancang-ancang skill sekarang.
func _windup_time() -> float:
	return LastBossConfig.SKILL_WINDUP_ENRAGED if _enraged else LastBossConfig.SKILL_WINDUP


func _tick_skill(_dt: float) -> void:
	# Gerak dihentikan; coroutine _run_skill yang menjalankan isinya.
	velocity = velocity.lerp(Vector2.ZERO, 0.2)


## Jalankan satu skill sampai selesai, lalu kembali ke IDLE. Dijalankan sebagai
## coroutine (await) supaya mudah menyusun urutan; semua await memeriksa `dead`.
func _run_skill(id: StringName) -> void:
	_skill_running = true
	var banner := ""
	var pose: StringName = &"windup"
	match id:
		&"eye":
			banner = "JURUS SERIBU MATA!"
			pose = &"eye"
		&"portal":
			banner = "PORTAL KEGELAPAN!"
			pose = &"portal"
		&"lightning":
			banner = "PILAR PETIR!"
			pose = &"lightning"
	if arena != null and is_instance_valid(arena) and arena.has_method("show_boss_banner"):
		arena.call("show_boss_banner", banner)
	rig.play(pose)
	# Ancang-ancang (tidak bisa dibatalkan).
	if not await _hold(_windup_time()):
		return
	match id:
		&"eye":
			await _cast_eye()
		&"portal":
			await _cast_portal()
		&"lightning":
			await _cast_lightning()
	_skill_running = false
	if dead or not is_inside_tree():
		return
	current_skill = &""
	_set_phase(Phase.IDLE)
	_idle_left = _idle_gap()
	_rock_left = 0.5
	rig.play(&"move")


func _idle_gap() -> float:
	var g := _rng.randf_range(LastBossConfig.IDLE_MIN, LastBossConfig.IDLE_MAX)
	if _enraged:
		g *= LastBossConfig.IDLE_ENRAGED_MULT
	return g


## Tunggu `seconds` waktu dunia; false kalau bos mati / keluar tree selama itu.
func _hold(seconds: float) -> bool:
	var left := maxf(seconds, 0.0)
	while left > 0.0:
		if dead or not is_inside_tree():
			return false
		await get_tree().physics_frame
		left -= world_delta(get_physics_process_delta_time())
	return not dead and is_inside_tree()


# ------------------------------------------------------------------ skill: MATA

func _cast_eye() -> void:
	var count := LastBossConfig.EYE_ORBS_ENRAGED if _enraged else LastBossConfig.EYE_ORBS
	var speed := LastBossConfig.EYE_ORB_SPEED_ENRAGED if _enraged else LastBossConfig.EYE_ORB_SPEED
	var eye := _hand(LastBossArt.EYE_POINT)
	for i in count:
		if dead or not is_inside_tree():
			return
		# Menyembur ke segala arah, sedikit condong ke Bara.
		var base := (player_center() - eye).angle()
		var ang := base + _rng.randf_range(-PI, PI) * 0.8
		var orb := LastBossEyeOrb.make(eye, Vector2.from_angle(ang), speed)
		_spawn_hazard(orb)
		if arena != null and is_instance_valid(arena):
			arena.sfx().shot()
			LastBossFx.eye_flash(arena.fx_layer(), eye)
		eye = _hand(LastBossArt.EYE_POINT)
		if not await _hold(LastBossConfig.EYE_LAUNCH_GAP):
			return
	await _hold(LastBossConfig.EYE_AFTER)


# ------------------------------------------------------------------ skill: PORTAL

func _cast_portal() -> void:
	var count := LastBossConfig.PORTAL_COUNT_ENRAGED if _enraged else LastBossConfig.PORTAL_COUNT
	var placed: Array[Vector2] = []
	for i in count:
		if dead or not is_inside_tree():
			return
		var at := _pick_portal_spot(placed)
		placed.append(at)
		var p := LastBossPortal.make(at)
		_spawn_hazard(p)
		if arena != null and is_instance_valid(arena):
			arena.sfx().spawn()
		if not await _hold(LastBossConfig.PORTAL_SPAWN_GAP):
			return
	# Tunggu portal selesai aktif.
	await _hold(LastBossConfig.PORTAL_OPEN_TIME + LastBossConfig.PORTAL_ACTIVE_TIME
		+ LastBossConfig.PORTAL_CLOSE_TIME + LastBossConfig.PORTAL_AFTER)


func _pick_portal_spot(placed: Array[Vector2]) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	var margin := 40.0
	var pc := player_center()
	var best := Vector2(_rng.randf_range(margin, size.x - margin), _rng.randf_range(margin, size.y - margin))
	for _try in 14:
		var at := Vector2(_rng.randf_range(margin, size.x - margin), _rng.randf_range(margin, size.y - margin))
		if at.distance_to(pc) < LastBossConfig.PORTAL_MIN_PLAYER_DIST:
			continue
		var clash := false
		for q in placed:
			if at.distance_to(q) < LastBossConfig.PORTAL_MIN_GAP:
				clash = true
				break
		if not clash:
			return at
		best = at
	return best


# ------------------------------------------------------------------ skill: PETIR

func _cast_lightning() -> void:
	var waves := LastBossConfig.LIGHTNING_WAVES_ENRAGED if _enraged else LastBossConfig.LIGHTNING_WAVES
	var per := LastBossConfig.LIGHTNING_PER_WAVE_ENRAGED if _enraged else LastBossConfig.LIGHTNING_PER_WAVE
	var gap := LastBossConfig.LIGHTNING_WAVE_GAP_ENRAGED if _enraged else LastBossConfig.LIGHTNING_WAVE_GAP
	var size := ArenaConfig.ARENA_SIZE
	for w in waves:
		if dead or not is_inside_tree():
			return
		var horizontal := (w % 2 == 0)
		var span := size.y if horizontal else size.x
		var pc := player_center()
		var player_coord := pc.y if horizontal else pc.x
		var coords: Array[float] = []
		# Satu pilar mengarah ke Bara sekarang (pemain harus BERGERAK), sisanya acak
		# dengan jarak aman supaya selalu ada celah.
		coords.append(player_coord)
		var guard := 0
		while coords.size() < per and guard < 40:
			guard += 1
			var c := _rng.randf_range(20.0, span - 20.0)
			var ok := true
			for e in coords:
				if absf(e - c) < LastBossConfig.LIGHTNING_MIN_GAP:
					ok = false
					break
			if ok:
				coords.append(c)
		for c in coords:
			var bolt := LastBossLightning.make(horizontal, c, LastBossConfig.LIGHTNING_TELEGRAPH)
			_spawn_hazard(bolt)
		if arena != null and is_instance_valid(arena):
			arena.sfx().tick()
		if not await _hold(gap):
			return
	await _hold(LastBossConfig.LIGHTNING_TELEGRAPH + LastBossConfig.LIGHTNING_STRIKE
		+ LastBossConfig.LIGHTNING_FADE + 0.2)


# ------------------------------------------------------------------ damage ke bos

func is_invulnerable() -> bool:
	return phase == Phase.ENTER or super.is_invulnerable()


func _modify_knockback(force: float) -> float:
	return force * LastBossConfig.KNOCKBACK_TAKEN


func _on_hurt(_dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	rig.flash()
	rig.shake(1.5)


func hit_player(dmg: int, dir: Vector2, knockback: float) -> int:
	if arena == null or not is_instance_valid(arena) or dmg <= 0:
		return 0
	var pl := player()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return 0
	var before := pl.hp
	arena.on_enemy_projectile_hit(dmg, dir, knockback)
	return maxi(before - pl.hp, 0)


func _die() -> void:
	if dead:
		return
	velocity = Vector2.ZERO
	state = State.DEAD
	phase = Phase.DEAD
	current_skill = &""
	_skill_running = false
	rig.play(&"die")
	dead = true
	collision_layer = 0
	collision_mask = 0
	died.emit(self)
	phase_changed.emit("DEAD")
	_clear_hazards()
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		LastBossFx.collapse(arena.fx_layer(), global_position)
	var la := arena as LastBossArena
	if la != null:
		la.clear_blind()
		la.release_player()
	# Catatan: bos TIDAK langsung memudar di sini. Animasi kalah Amora (wujud
	# Aeon) dijalankan oleh LastBossArena, yang perlu bos tetap terlihat untuk
	# membesar & berubah jadi galaksi. Fade diurus sinematik itu.


# ------------------------------------------------------------------ tanda ancang-ancang di atas kepala

func _draw_overlay() -> void:
	if dead:
		return
	if phase == Phase.SKILL and _phase_time < _windup_time() and current_skill != &"":
		var t := clampf(_phase_time / maxf(_windup_time(), 0.01), 0.0, 1.0)
		var col := Color(0.85, 0.4, 1.0)
		match current_skill:
			&"eye":
				col = Color(1.0, 0.2, 0.2)
			&"lightning":
				col = Color(0.5, 1.0, 1.0)
		LastBossFx.windup_mark(_overlay, Vector2(0.0, -LastBossArt.HALF_EXTENT.y - 6.0), t, col)
