class_name GBossHead
extends ArenaEnemy
## GOOD BOY — Bos 1 Fase 1. Kepala senyum, satu-satunya bagian yang punya HP.
##
## Turunan ArenaEnemy supaya semua yang sudah jadi di battle-new/ langsung
## bekerja: auto-aim Bara, peluru, tendangan, ultimate drum, bar HP bos di HUD,
## skor, dan sinyal `died`.
##
## ALUR
##   ENTER    X utuh melayang masuk sambil goyang-goyang (kelihatan ramah)
##   SPLIT    X pecah: semua balok (BLOCK_COUNT) lepas dari lengannya, kepala tinggal sendiri
##   FIGHT    otak (GBossBrain) memilih KREASI dari baloknya sendiri
##   PARALYZE balok kreasi dipecah semua -> ambruk 10 detik, kepala terbuka
##   REBUILD  balok dirakit ulang (kebal sebentar), lalu FIGHT lagi
##   DEAD     HP kepala habis
##
## ANAK BOS: selain kreasi balok, bos melahirkan ANAK (GBossChild) — peledak
## berjalan yang berputar 4 detik lalu meluncur ke Bara. Maksimal 2 sekaligus,
## dan paling sering lahir saat bos LUMPUH (lihat GBossConfig.CHILD_*).
##
## KAPAN LUMPUH (keputusan desain bersama pemilik repo):
##   Semua balok yang sedang dipakai satu kreasi (yang bergaris kuning) hancur
##   oleh Bara -> lumpuh. Juga kalau seluruh balok bos habis. Balok yang rusak
##   TETAP rusak walau berpindah kreasi, jadi damage ke balok tidak pernah sia-sia.
##
## ATURAN YANG JANGAN DIBATALKAN
##   1. Balok tidak mengurangi HP bos. Memecahnya untuk MEMBUKA kepala.
##   2. Ancang-ancang kreasi tidak bisa dibatalkan pukulan (lihat GBossMove).
##   3. Tameng hanya memotong damage dari arahnya; mengitari = solusinya.
##   4. Balok tumbuh lagi pelan (BLOCK_REGROW_TIME), jadi pemain harus
##      memecah lebih cepat daripada bos menumbuhkannya.

signal phase_changed(phase_name: String)
signal paralyzed(seconds: float)
signal blocks_changed(alive: int, total: int)
signal move_started(move: GBossMove)
signal child_spawned(child: GBossChild)

enum Phase { ENTER, SPLIT, FIGHT, PARALYZE, REBUILD, DEAD }

const ENTER_TIME := 2.2
const SPLIT_TIME := 0.9

var phase := Phase.ENTER
var brain: GBossBrain = null
## Kreasi yang sedang dipakai (null = sedang berpikir / lumpuh). Kalau bos
## memakai dua kreasi sekaligus, ini yang PERTAMA (lihat `moves`).
var move: GBossMove = null
## Semua kreasi yang sedang jalan (maks. GBossConfig.MAX_MOVES).
var moves: Array[GBossMove] = []
## Arah tameng aktif (radian). NAN = tidak bertameng.
var guard_angle := NAN

## Semua balok hidup, dan yang sedang menganggur (cadangan).
var blocks: Array[GBossBlock] = []
var _spare: Array[GBossBlock] = []

var _phase_time := 0.0
var _paralyze_left := 0.0
var _regrow := 0.0
var _enraged := false
var _wobble := 0.0
var _recent_damage := 0.0
## Balok kreasi sekarang yang dipecah Bara (untuk aturan lumpuh).
var _move_broken := 0
## Kreasi mana saja yang baloknya dipecah Bara (kunci = GBossMove), supaya
## lumpuh hanya terjadi kalau PEMAIN yang menghancurkan formasi itu.
var _broken_by_player := {}
var _x_rig: PoseAnimator = null

## ANAK BOS (peledak berjalan) yang sedang hidup, dan hitung mundur lahir.
var children: Array[GBossChild] = []
var _child_timer := GBossConfig.CHILD_FIRST_DELAY


static func make(arena_node: BattleArena, at: Vector2, rng_seed := 0) -> GBossHead:
	var h := GBossHead.new()
	h.arena = arena_node
	h.position = at
	if rng_seed != 0:
		h._rng.seed = rng_seed
	else:
		h._rng.randomize()
	return h


func _ready() -> void:
	# Sengaja tidak memanggil ArenaEnemy._ready (itu memasang Kapak/Panah).
	data = GBossData.head()
	is_boss = true
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	max_hp = GBossConfig.HEAD_HP
	hp = max_hp
	damage = 0            # kepala tidak menyakiti lewat sentuhan; baloknya yang menyakiti
	score_value = GBossConfig.HEAD_SCORE
	radius = GBossArt.HEAD_RADIUS
	collision_layer = 0   # tabrakan diurus sendiri, bukan lewat fisika
	collision_mask = 0

	rig.texture_filter = GBossArt.FILTER
	rig.enable_smoothing(0.08, 22.0)
	var ok := GBossArt.head_frame(false)
	var ouch := GBossArt.head_frame(true)
	rig.add_pose(&"idle", [ok], 1.0 / 1.5, true, {"rise": 1.8, "breathe": 0.02, "curve": "wave"})
	rig.add_pose(&"move", [ok], 1.0 / 1.1, true, {"rise": 1.4, "breathe": 0.014, "curve": "wave"})
	rig.add_pose(&"windup", [ok], 1.0 / 0.5, true, {"shake": 0.7, "breathe": 0.03, "curve": "wave"})
	rig.add_pose(&"attack", [ok], 2.4, false, {"lunge": 4.0, "squash": 0.12, "curve": "punch", "pop": 0.1})
	rig.add_pose(&"hurt", [ouch], 3.0, false, {"recoil": 4.0, "shake": 1.2, "rot": -0.1, "blend": 0.04})
	rig.add_pose(&"dizzy", [ouch], 1.0 / 1.2, true, {"rot": 0.14, "rise": -1.5, "shake": 0.35, "curve": "wave"})
	rig.add_pose(&"die", [ouch], 1.1, false, {"rot": 0.6, "rise": -8.0, "shake": 1.6, "hold": true, "curve": "ease"})
	rig.scale = Vector2(GBossArt.HEAD_GROW, GBossArt.HEAD_GROW)
	rig.play(&"idle")
	rig.visible = false   # selama masuk, yang tampil adalah X utuh

	_x_rig = PoseAnimator.new()
	_x_rig.texture_filter = GBossArt.FILTER
	_x_rig.enable_smoothing(0.0, 14.0)
	_x_rig.add_pose(&"idle", [GBossArt.x_frame()], 1.0 / 0.8, true,
		{"rise": 3.0, "rot": 0.09, "breathe": 0.025, "curve": "wave"})
	add_child(_x_rig)
	_x_rig.play(&"idle")

	brain = GBossBrain.new(self, _rng.randi())
	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)
	_set_phase(Phase.ENTER)
	GBossSfx.cue(arena, "f1_bos_masuk_X")


## Pusat kepala = origin node (bukan kaki seperti karakter).
func center() -> Vector2:
	return global_position


func is_paralyzed() -> bool:
	return phase == Phase.PARALYZE


func is_enraged() -> bool:
	return _enraged


func paralyze_left() -> float:
	return _paralyze_left


func hp_ratio() -> float:
	return float(hp) / float(maxi(max_hp, 1))


func rng() -> RandomNumberGenerator:
	return _rng


func player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.player_actor()


func player_center() -> Vector2:
	var pl := player()
	return pl.center() if pl != null else global_position + Vector2(60.0, 0.0)


func living_blocks() -> Array[GBossBlock]:
	var out: Array[GBossBlock] = []
	for b in blocks:
		if is_instance_valid(b) and b.is_alive():
			out.append(b)
	return out


## Balok cadangan yang siap dipakai (bukan sedang dirakit / terkapar).
func spare_blocks() -> Array[GBossBlock]:
	var out: Array[GBossBlock] = []
	for b in _spare:
		if is_instance_valid(b) and b.is_alive() and not b.inert:
			out.append(b)
	return out


## Pengganti _player() milik ArenaEnemy (tidak dipakai, tapi biar jelas).
func pressure() -> float:
	return clampf(_recent_damage / maxf(float(max_hp) * 0.06, 1.0), 0.0, 1.0)


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	if _x_rig != null and is_instance_valid(_x_rig):
		_x_rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_phase_time += dt
	_wobble += dt
	_recent_damage = maxf(_recent_damage - dt * float(max_hp) * 0.06 / GBossConfig.PRESSURE_WINDOW, 0.0)
	_prune_blocks()

	# Anak bos lahir di fase bertarung DAN saat lumpuh (saat lumpuh lebih sering:
	# lumpuh tidak boleh jadi hadiah gratis).
	if phase == Phase.FIGHT or phase == Phase.PARALYZE or phase == Phase.REBUILD:
		_tick_children(dt)

	match phase:
		Phase.ENTER:
			_tick_enter(dt)
		Phase.SPLIT:
			_tick_split(dt)
		Phase.FIGHT:
			_tick_fight(dt)
		Phase.PARALYZE:
			_tick_paralyze(dt)
		Phase.REBUILD:
			_tick_rebuild(dt)

	# Kepala melayang bebas: tidak menabrak asteroid (bos besar yang terjepit
	# batu akan merusak bentuk kreasinya).
	global_position += (velocity + knock) * dt
	knock *= exp(-6.0 * dt)
	_clamp_inside()
	_overlay.queue_redraw()


func _clamp_inside() -> void:
	var size := ArenaConfig.ARENA_SIZE
	var m := radius + 8.0
	var p := global_position
	if p.x < m or p.x > size.x - m:
		velocity.x = 0.0
	if p.y < m + 14.0 or p.y > size.y - m:
		velocity.y = 0.0
	p.x = clampf(p.x, m, size.x - m)
	p.y = clampf(p.y, m + 14.0, size.y - m)
	global_position = p


func _set_phase(p: Phase) -> void:
	phase = p
	_phase_time = 0.0
	phase_changed.emit(Phase.keys()[p])


# ------------------------------------------------------------------ ENTER & SPLIT

func _tick_enter(_dt: float) -> void:
	# Goyang kiri-kanan sambil melayang masuk: kelihatan ramah dan lucu.
	var sway := sin(_wobble * TAU * 0.9)
	velocity = Vector2(sway * 34.0, cos(_wobble * TAU * 1.8) * 10.0 + 6.0)
	if _x_rig != null:
		_x_rig.lean = sway * 0.22
	if _phase_time >= ENTER_TIME:
		_begin_split()


func _begin_split() -> void:
	_set_phase(Phase.SPLIT)
	velocity = Vector2.ZERO
	if arena != null and is_instance_valid(arena):
		GBossSfx.cue(arena, "f1_bos_pecah")
		GBossFx.shock(arena.fx_layer(), global_position, 70.0)
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 3.0, 0.3)
	# Kepala muncul tepat di tempat muka X tadi (pivot keduanya disamakan).
	rig.visible = true
	rig.play(&"attack", 1.2)
	if _x_rig != null and is_instance_valid(_x_rig):
		var t := _x_rig.create_tween()
		t.tween_property(_x_rig, "modulate:a", 0.0, SPLIT_TIME * 0.6)
		t.tween_callback(_x_rig.queue_free)
	# Semua balok terlepas dari keempat lengan X, terlempar sedikit keluar.
	var arms := GBossArt.x_arm_offsets()
	for i in GBossConfig.BLOCK_COUNT:
		var shape_name: StringName = GBossArt.BLOCK_SET[i % GBossArt.BLOCK_SET.size()]
		var arm: Vector2 = arms[i % arms.size()]
		var along := 0.35 + 0.65 * float(i / arms.size()) / float(maxi(GBossConfig.BLOCK_COUNT / arms.size(), 1))
		var at := global_position + arm * along
		var b := _add_block(shape_name, at, arm.angle() + PI * 0.5, 0.0)
		b.target_position = global_position + arm * (along + 0.35)
	_emit_blocks()


func _tick_split(_dt: float) -> void:
	velocity = Vector2.ZERO
	if _phase_time > SPLIT_TIME * 0.4:
		_hold_spare_blocks()
	if _phase_time >= SPLIT_TIME:
		_set_phase(Phase.FIGHT)


# ------------------------------------------------------------------ FIGHT

func _tick_fight(dt: float) -> void:
	_check_enrage()
	_tick_regrow(dt)

	_drop_finished_moves()
	# Otak berpikir terus: saat kosong untuk kreasi pertama, saat satu kreasi
	# jalan untuk kreasi kedua (otak sendiri yang menahan diri, lihat GBossBrain).
	if moves.size() < GBossConfig.MAX_MOVES:
		brain.think(dt)
	for m in moves.duplicate():
		if m.finished:
			continue
		m.tick(dt)
		if m.finished:
			continue
		if m.needs_blocks() and m.blocks_left() <= 0:
			# Semua balok kreasi ini habis.
			var broke_by_player := int(_broken_by_player.get(m, 0)) > 0
			m.cancel()
			_end_move(m)
			if broke_by_player:
				_enter_paralyze()
				return
	_drop_finished_moves()
	if moves.is_empty():
		_drift_around_player(dt)
		if not rig.is_busy():
			rig.play(&"move")
	else:
		# Ancang-ancang: kepala bergetar (bukan pose kena pukul).
		if not rig.is_busy():
			rig.play(&"windup")

	_hold_spare_blocks()
	if living_blocks().is_empty():
		_enter_paralyze()


## Apakah kreasi ini boleh dimulai bersama yang sedang jalan?
## (Pasangan terlarang ada di GBossConfig.MOVE_CONFLICTS.)
func can_run_with_current(move_id: StringName) -> bool:
	if moves.size() >= GBossConfig.MAX_MOVES:
		return false
	for m in moves:
		if m.finished:
			continue
		if m.id == move_id:
			return false   # dua pedang sekaligus = membingungkan, bukan kreasi
		var a: Array = GBossConfig.MOVE_CONFLICTS.get(m.id, [])
		var b: Array = GBossConfig.MOVE_CONFLICTS.get(move_id, [])
		if move_id in a or m.id in b:
			return false
	return true


## Ada kreasi aktif yang sedang menggerakkan kepala? (Gasing & tameng.)
func head_is_driven() -> bool:
	for m in moves:
		if not m.finished and (m.id == &"saw" or m.id == &"shield"):
			return true
	return false


func begin_move(m: GBossMove) -> void:
	var want := maxi(m.blocks_wanted(), m.blocks_needed())
	# Kreasi kedua tidak boleh menghabiskan cadangan.
	if not moves.is_empty():
		var spare_now := spare_blocks().size()
		want = mini(want, maxi(spare_now - GBossConfig.SECOND_MOVE_SPARE, m.blocks_needed()))
	var got := take_blocks(want, player_center())
	m.start(got)
	moves.append(m)
	move = moves[0]
	_broken_by_player[m] = 0
	_move_broken = 0
	rig.play(&"attack", 1.4)
	move_started.emit(m)


func _drop_finished_moves() -> void:
	for m in moves.duplicate():
		if m.finished:
			_end_move(m)


func _end_move(m: GBossMove = null) -> void:
	if m == null:
		m = move
	if m == null or not moves.has(m):
		return
	moves.erase(m)
	_broken_by_player.erase(m)
	move = moves[0] if not moves.is_empty() else null
	if m.id == &"shield":
		guard_angle = NAN
	if brain != null:
		brain.note_move_finished(m)


## Batalkan SEMUA kreasi (lumpuh / mati).
func _cancel_all_moves() -> void:
	for m in moves.duplicate():
		m.cancel()
		_end_move(m)
	moves.clear()
	move = null
	guard_angle = NAN


## Balok cadangan mengitari kepala pelan: kelihatan seperti "bahan" yang siap
## dipakai, dan sekaligus pelindung kepala yang bisa dipecah lebih awal.
func _hold_spare_blocks() -> void:
	var list := spare_blocks()
	var n := list.size()
	for i in n:
		var b: GBossBlock = list[i]
		if b.is_flying():
			continue
		var ang := _wobble * 0.9 + TAU * float(i) / float(maxi(n, 1))
		var r := 31.0 + 4.0 * sin(_wobble * 1.7 + i)
		b.target_position = global_position + Vector2.from_angle(ang) * r
		b.target_rotation = ang + PI * 0.5
		b.follow_rate = 6.0
		b.max_speed = GBossConfig.BLOCK_MAX_SPEED
		b.hostile = false


func _drift_around_player(dt: float) -> void:
	var pl := player()
	if pl == null or not pl.is_alive():
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * dt))
		return
	var from := global_position - pl.center()
	var ang := from.angle() + GBossConfig.ORBIT_SPIN * dt
	var want := pl.center() + Vector2.from_angle(ang) * GBossConfig.ORBIT_RANGE
	want += Vector2(sin(_wobble * 1.4) * 10.0, cos(_wobble * 1.1) * 7.0)
	var target_vel := (want - global_position).limit_length(GBossConfig.MOVE_SPEED)
	velocity = velocity.move_toward(target_vel, GBossConfig.MOVE_ACCEL * dt)


func _check_enrage() -> void:
	if _enraged or hp_ratio() > GBossConfig.ENRAGE_HP_RATIO:
		return
	_enraged = true
	rig.flash(Color(5.0, 2.5, 2.5), 0.3)
	if arena != null and is_instance_valid(arena):
		GBossSfx.cue(arena, "f1_bos_marah_raung")
		GBossSfx.cue(arena, "f1_bos_ultimate", 1.0, -4.0)
		GBossFx.shock(arena.fx_layer(), global_position, 90.0, Color(1.0, 0.4, 0.3))
		if arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "SENYUMNYA PALSU!")
	# Marah: langsung melengkapi baloknya sekali.
	_regrow = 0.0
	while living_blocks().size() < GBossConfig.BLOCK_COUNT:
		_grow_one_block()


func _tick_regrow(dt: float) -> void:
	if living_blocks().size() >= GBossConfig.BLOCK_COUNT:
		_regrow = 0.0
		return
	_regrow += dt
	var period := GBossConfig.BLOCK_REGROW_TIME_ENRAGED if _enraged else GBossConfig.BLOCK_REGROW_TIME
	if _regrow >= period:
		_regrow = 0.0
		_grow_one_block()


## Tumbuhkan satu balok, bentuknya yang paling kurang dari komposisi ideal.
func _grow_one_block() -> void:
	var have := {}
	for b in living_blocks():
		have[b.block_shape] = int(have.get(b.block_shape, 0)) + 1
	var want := {}
	for s: StringName in GBossArt.BLOCK_SET:
		want[s] = int(want.get(s, 0)) + 1
	var pick: StringName = GBossArt.BLOCK_SET[0]
	var best_lack := -99
	for s: StringName in want:
		var lack := int(want[s]) - int(have.get(s, 0))
		if lack > best_lack:
			best_lack = lack
			pick = s
	var ang := _rng.randf() * TAU
	_add_block(pick, global_position + Vector2.from_angle(ang) * 22.0, ang, GBossConfig.BLOCK_ASSEMBLE_TIME)
	_emit_blocks()


func _add_block(shape_name: StringName, at: Vector2, rot: float, assemble: float) -> GBossBlock:
	var b := GBossBlock.make(shape_name, self, arena, at, rot, assemble)
	b.destroyed_by_player.connect(_on_block_broken)
	b.died.connect(_on_block_died)
	blocks.append(b)
	_spare.append(b)
	if arena != null and is_instance_valid(arena) and arena.has_method("actors_layer"):
		(arena.call("actors_layer") as Node).add_child(b)
	elif get_parent() != null:
		get_parent().add_child(b)
	return b


func _on_block_broken(b: GBossBlock) -> void:
	rig.shake(1.0)
	GBossSfx.cue(arena, "f1_balok_pecah", randf_range(0.9, 1.15))
	for m in moves:
		if b in m.blocks:
			_broken_by_player[m] = int(_broken_by_player.get(m, 0)) + 1
			_move_broken += 1
	if brain != null:
		brain.note_block_lost()


func _on_block_died(actor: ArenaActor) -> void:
	var b := actor as GBossBlock
	if b == null:
		return
	blocks.erase(b)
	_spare.erase(b)
	for m in moves:
		m.on_block_lost(b)
	_emit_blocks()


func _prune_blocks() -> void:
	blocks = blocks.filter(func(b: Variant) -> bool: return is_instance_valid(b) and (b as GBossBlock).is_alive())
	_spare = _spare.filter(func(b: Variant) -> bool: return is_instance_valid(b) and (b as GBossBlock).is_alive())


func _emit_blocks() -> void:
	blocks_changed.emit(living_blocks().size(), GBossConfig.BLOCK_COUNT)


## Kreasi meminjam `count` balok cadangan (terdekat ke `near` dulu). Bos yang
## pintar memakai balok yang masih UTUH lebih dulu, sisanya yang rusak.
func take_blocks(count: int, near := Vector2.INF) -> Array[GBossBlock]:
	var pool := spare_blocks()
	var anchor := near if near != Vector2.INF else global_position
	pool.sort_custom(func(a: GBossBlock, b: GBossBlock) -> bool:
		if a.hp != b.hp:
			return a.hp > b.hp
		return a.global_position.distance_squared_to(anchor) < b.global_position.distance_squared_to(anchor))
	var out: Array[GBossBlock] = []
	for b in pool:
		if out.size() >= count:
			break
		if b.is_flying():
			continue
		out.append(b)
		_spare.erase(b)
	return out


## Balok yang masih hidup kembali jadi cadangan.
func return_blocks(list: Array) -> void:
	for item in list:
		var b := item as GBossBlock
		if b == null or not is_instance_valid(b) or not b.is_alive():
			continue
		b.hostile = false
		b.in_formation = false
		b.touch_damage = 0
		b.follow_rate = GBossConfig.BLOCK_FOLLOW_RATE
		b.max_speed = GBossConfig.BLOCK_MAX_SPEED
		if b.has_meta("thrown"):
			b.remove_meta("thrown")
		if not _spare.has(b):
			_spare.append(b)


# ------------------------------------------------------------------ anak bos (peledak)

## Hidup anak bos yang masih ada.
func living_children() -> Array[GBossChild]:
	var out: Array[GBossChild] = []
	for c in children:
		if is_instance_valid(c) and c.is_alive():
			out.append(c)
	return out


func _tick_children(dt: float) -> void:
	children = children.filter(func(c: Variant) -> bool: return is_instance_valid(c))
	_child_timer -= dt
	if _child_timer > 0.0:
		return
	if living_children().size() >= GBossConfig.CHILD_MAX:
		# Sudah penuh: coba lagi sebentar (tidak menumpuk utang kelahiran).
		_child_timer = 0.6
		return
	_spawn_child()
	_child_timer = _next_child_gap()


## Jeda sampai anak berikutnya. Jauh lebih pendek saat bos lumpuh.
func _next_child_gap() -> float:
	var lo := GBossConfig.CHILD_SPAWN_MIN
	var hi := GBossConfig.CHILD_SPAWN_MAX
	if phase == Phase.PARALYZE:
		lo = GBossConfig.CHILD_SPAWN_PARALYZED_MIN
		hi = GBossConfig.CHILD_SPAWN_PARALYZED_MAX
	var g := _rng.randf_range(lo, hi)
	if _enraged:
		g *= GBossConfig.CHILD_SPAWN_ENRAGED_MULT
	return g


func _spawn_child() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	# Lahir di antara kepala dan Bara, pada jarak yang dijaga: cukup jauh supaya
	# pemain punya waktu bereaksi, tapi cukup dekat supaya anak TERLIHAT DI LAYAR
	# selama dia berputar (itu satu-satunya jendela untuk menghancurkannya).
	var pc := player_center()
	var to_boss := global_position - pc
	var base := to_boss.normalized() if to_boss.length() > 1.0 else Vector2.from_angle(_rng.randf() * TAU)
	var at := Vector2.ZERO
	for i in 10:
		var ang := base.angle() + _rng.randf_range(-0.9, 0.9)
		var dist := _rng.randf_range(GBossConfig.CHILD_MIN_PLAYER_DIST, GBossConfig.CHILD_MAX_PLAYER_DIST)
		at = pc + Vector2.from_angle(ang) * dist
		at.x = clampf(at.x, 12.0, ArenaConfig.ARENA_SIZE.x - 12.0)
		at.y = clampf(at.y, 12.0, ArenaConfig.ARENA_SIZE.y - 12.0)
		# Clamp tepi arena bisa menarik titiknya terlalu dekat ke Bara.
		if at.distance_to(pc) >= GBossConfig.CHILD_MIN_PLAYER_DIST - 2.0:
			break
	var c := GBossChild.make(self, arena, at)
	c.died.connect(_on_child_died)
	children.append(c)
	if arena.has_method("actors_layer"):
		(arena.call("actors_layer") as Node).add_child(c)
	elif get_parent() != null:
		get_parent().add_child(c)
	# Terlempar sedikit menjauh dari kepala (terlihat seperti dilepaskan bos).
	var push := at - global_position
	c.velocity = (push.normalized() if push.length() > 1.0 else base) * 70.0
	GBossFx.shock(arena.fx_layer(), at, 14.0, Color(0.7, 1.0, 0.6, 0.9))
	child_spawned.emit(c)


func _on_child_died(_actor: ArenaActor) -> void:
	rig.shake(0.8)


## Semua anak lenyap (bos kalah).
func _fizzle_children() -> void:
	for c in children:
		if is_instance_valid(c) and c.is_alive():
			c.fizzle()
	children.clear()


# ------------------------------------------------------------------ PARALYZE & REBUILD

func _enter_paralyze() -> void:
	if phase == Phase.PARALYZE or phase == Phase.DEAD:
		return
	_cancel_all_moves()
	_set_phase(Phase.PARALYZE)
	_paralyze_left = GBossConfig.PARALYZE_TIME
	velocity = Vector2.ZERO
	rig.play(&"dizzy")
	# Balok yang tersisa ikut ambruk: jatuh di sekitar kepala, tidak bisa
	# melindungi, dan bukan target auto-aim (supaya peluru Bara ke kepala).
	for b in living_blocks():
		var drop := global_position + Vector2(_rng.randf_range(-44.0, 44.0), _rng.randf_range(18.0, 40.0))
		b.go_inert(drop)
	if arena != null and is_instance_valid(arena):
		GBossFx.collapse(arena.fx_layer(), global_position)
		GBossSfx.cue(arena, "f1_bos_lumpuh")
		if arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "KREASINYA HANCUR! SERANG KEPALANYA!")
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 5.0, 0.35)
	paralyzed.emit(GBossConfig.PARALYZE_TIME)
	if brain != null:
		brain.note_paralyzed()


func _tick_paralyze(dt: float) -> void:
	_paralyze_left = maxf(_paralyze_left - dt, 0.0)
	# Terkapar: melayang turun pelan sambil goyang lemah.
	velocity = velocity.lerp(Vector2(sin(_wobble * 2.0) * 6.0, 8.0 if _phase_time < 1.2 else 0.0),
		1.0 - exp(-2.0 * dt))
	if _paralyze_left <= 0.0:
		_begin_rebuild()


func _begin_rebuild() -> void:
	_set_phase(Phase.REBUILD)
	rig.play(&"attack", 0.9)
	if arena != null and is_instance_valid(arena):
		GBossSfx.cue(arena, "f1_bos_rakit_ulang")
		GBossFx.shock(arena.fx_layer(), global_position, 60.0, Color(0.6, 0.9, 1.0))
		if arena.has_method("show_boss_banner"):
			arena.call("show_boss_banner", "DIA MERAKIT ULANG!")
	# Balok yang terkapar bangkit lagi; sisanya dibuat baru sampai BLOCK_COUNT.
	var n := 0
	for b in living_blocks():
		b.reassemble(GBossConfig.REBUILD_TIME * _rng.randf_range(0.6, 1.0))
		n += 1
	while n < GBossConfig.BLOCK_COUNT:
		var shape_name: StringName = GBossArt.BLOCK_SET[n % GBossArt.BLOCK_SET.size()]
		var ang := TAU * float(n) / float(GBossConfig.BLOCK_COUNT)
		_add_block(shape_name, global_position + Vector2.from_angle(ang) * 12.0, ang,
			GBossConfig.REBUILD_TIME * _rng.randf_range(0.6, 1.0))
		n += 1
	_emit_blocks()


func _tick_rebuild(dt: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * dt))
	_hold_spare_blocks()
	if _phase_time >= GBossConfig.REBUILD_TIME:
		_set_phase(Phase.FIGHT)
		rig.play(&"move")


# ------------------------------------------------------------------ damage ke kepala

func is_invulnerable() -> bool:
	return phase == Phase.ENTER or phase == Phase.SPLIT or super.is_invulnerable()


## Damage masuk: dikali saat lumpuh, dipotong kalau dari arah tameng.
func _modify_damage(amount: int) -> int:
	var out := float(amount)
	if is_paralyzed():
		out *= GBossConfig.PARALYZE_DAMAGE_MULT
	elif not is_nan(guard_angle):
		var pl := player()
		if pl != null:
			var from := (pl.center() - global_position).angle()
			if absf(angle_difference(from, guard_angle)) <= GBossConfig.GUARDED_HALF_ANGLE:
				out *= GBossConfig.GUARDED_DAMAGE_MULT
	return maxi(int(round(out)), 1)


func _modify_knockback(force: float) -> float:
	return force * GBossConfig.HEAD_KNOCKBACK_TAKEN


func _on_hurt(dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	_recent_damage += float(dealt)
	rig.flash()
	rig.shake(1.8)
	# Muka kena damage (mata X) hanya saat tidak sedang ancang-ancang; kalau
	# tidak, spam serangan dasar terlihat seperti membatalkan serangannya.
	if moves.is_empty() or is_paralyzed():
		rig.play(&"hurt", 1.5)
	if brain != null:
		brain.note_damage(dealt)


## Satu jalur untuk melukai Bara (efek, bunyi, guard, kebal semuanya ikut arena).
func hit_player(dmg: int, dir: Vector2, knockback: float) -> int:
	if arena == null or not is_instance_valid(arena) or dmg <= 0:
		return 0
	var pl := player()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return 0
	var before := pl.hp
	arena.on_enemy_projectile_hit(dmg, dir, knockback)
	var dealt := maxi(before - pl.hp, 0)
	if dealt > 0 and brain != null:
		brain.note_player_hit()
	return dealt


func _die() -> void:
	if dead:
		return
	_cancel_all_moves()
	velocity = Vector2.ZERO
	state = State.DEAD
	phase = Phase.DEAD
	rig.play(&"die")
	GBossSfx.cue(arena, "f1_bos_mati")
	# super dari ArenaActor: memasang dead + mengirim `died` (skor, menang).
	dead = true
	collision_layer = 0
	collision_mask = 0
	died.emit(self)
	phase_changed.emit("DEAD")
	for b in living_blocks():
		b.crumble()
	_fizzle_children()
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		GBossFx.collapse(arena.fx_layer(), global_position)
		GBossFx.shock(arena.fx_layer(), global_position, 120.0, Color(1.0, 0.9, 0.5))
	var t := create_tween()
	t.tween_interval(0.8)
	t.tween_property(self, "modulate:a", 0.0, 0.6)


# ------------------------------------------------------------------ tanda di atas kepala

func _draw_overlay() -> void:
	if dead:
		return
	for m in moves:
		m.draw_telegraph(_overlay)
	if is_paralyzed():
		GBossFx.dizzy(_overlay, Vector2(0.0, -radius - 8.0), _wobble)
		GBossFx.countdown(_overlay, Vector2.ZERO, radius + 7.0, _paralyze_left / GBossConfig.PARALYZE_TIME)
	elif phase == Phase.REBUILD:
		GBossFx.countdown(_overlay, Vector2.ZERO, radius + 7.0,
			1.0 - _phase_time / maxf(GBossConfig.REBUILD_TIME, 0.01), GBossFx.COLOR_SHIELD)
