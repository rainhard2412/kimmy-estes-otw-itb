class_name LastBoss
extends ArenaEnemy
## SANG MATA SERIBU — Bos Terakhir. Turunan ArenaEnemy supaya semua yang sudah
## jadi di battle-new/ langsung bekerja: auto-aim Bara, peluru, tendangan,
## ultimate drum, bar HP bos, skor, sinyal `died`. battle-new/ tidak diubah.
##
## ALUR
##   ENTER  melayang masuk sambil memudar (kebal)
##   IDLE   TELEPORT berpindah-pindah di atas Bara + melempar BATU PLANET kecil;
##          kalau peluru/tendangan Bara datang, bos bisa teleport MENGHINDAR
##          (paling sering sekali tiap DODGE_COOLDOWN detik)
##   SKILL  memakai salah satu skill besar, lalu kembali IDLE
##   DEAD   HP habis
##
## TELEPORT (gaya video RISE ASPIRANT): badan melar ke samping + bayangan
## merah/biru (blur), hilang sebentar (kebal), lalu muncul dengan ledakan bintang
## + bola cahaya putih yang memudar jadi badan.
##
## SKILL BESAR (dipilih acak-berbobot, tidak mengulang yang barusan):
##   MATA         bola merah banyak keluar dari mata di bahu -> mengejar Bara.
##                Kena = BUTA (layar gelap, hanya lingkaran kecil terlihat).
##   PORTAL       portal hitam muncul acak banyak -> Bara yang tersedot tidak bisa
##                bergerak 2 detik.
##   PETIR        sinar petir MIRING menyilang beruntun (inti putih + glow biru +
##                percikan bintang). Selalu ada titik aman dekat Bara.
##   LASER        bos teleport ke dekat Bara lalu menembakkan sinar RAKSASA yang
##                BERPUTAR mengelilinginya — Bara harus berlari memutari bos.
##   MATA RAKSASA mata memenuhi layar, bidik membuntuti Bara (lebih cepat dari
##                jalan), lalu terkunci sekejap dan meledak — harus DASH.
##   LUBANG HITAM lubang hitam berkorona menembakkan laser pink ke Bara, lalu
##                runtuh dan meledak putih.
##
## ATURAN: ancang-ancang skill TIDAK bisa dibatalkan pukulan Bara (kalau bisa,
## spam serangan dasar membuat bos tidak pernah menyerang).

signal phase_changed(phase_name: String)
signal skill_started(skill_id: StringName)
signal teleported(from: Vector2, to: Vector2, dodge: bool)

enum Phase { ENTER, IDLE, SKILL, DEAD }
enum Tp { NONE, VANISH, GONE, APPEAR }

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

## Tangan cangkang A-Cradle (penjaga jarak saat Bara menempel terlalu lama).
var hands: LastBossHands = null

## Berapa kali tiap skill dipakai (statistik untuk tes/HUD).
var skill_counts := {
	&"eye": 0, &"portal": 0, &"lightning": 0,
	&"sweep": 0, &"bigeye": 0, &"blackhole": 0,
	&"nova": 0, &"planet": 0,
}
## Skill KOMBO yang sedang berjalan paralel (&"" = tidak ada). Lihat
## LastBossConfig.COMBO_CHANCE: saat MATA/PORTAL dipakai, ada peluang skill lain
## keluar BERSAMAAN. Skill kombo tidak mengubah `phase`/`current_skill`, jadi
## bos tetap diam & bisa dilukai — hanya bahayanya bertambah.
var combo_skill: StringName = &""
## Berapa kali kombo terjadi (statistik tes/HUD).
var combo_count := 0
## PLANET RAKSASA menunggu dipakai (diisi saat bos baru marah). Skill ini TIDAK
## ada di undian SKILL_WEIGHTS: hanya keluar sekali, sebagai pembuka kemarahan.
var _planet_pending := false
## Statistik teleport (tes/HUD).
var teleport_count := 0
var dodge_count := 0

## Coroutine skill yang sedang berjalan (dibatalkan saat mati).
var _skill_running := false

# Teleport.
var tp_step := Tp.NONE
var _tp_t := 0.0
var _tp_from := Vector2.ZERO
var _tp_to := Vector2.ZERO
var _tp_dodge := false
## Hitung mundur teleport berikutnya saat idle.
var _hop_left := LastBossConfig.TELEPORT_IDLE_MAX
## Jeda sebelum boleh menghindar lagi.
var _dodge_cd := 0.0
var _rig_base_scale := Vector2.ONE

## Nomor gelombang petir (tes memeriksa titik aman per gelombang).
var _lightning_wave := 0
## Nomor gelombang nova (tes memeriksa celah aman per gelombang).
var _nova_wave := 0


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
	_rig_base_scale = rig.scale

	# Tangan cangkang A-Cradle: anak bos, jadi ikut berpindah & teleport.
	hands = LastBossHands.make(self)
	add_child(hands)

	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)
	_set_phase(Phase.ENTER)
	modulate.a = 0.0


## Tangan cangkang A-Cradle (penjaga jarak). Lihat CradleHands.gd.
func hands_node() -> LastBossHands:
	return hands if hands != null and is_instance_valid(hands) else null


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


func is_teleporting() -> bool:
	return tp_step != Tp.NONE


func dodge_cooldown_left() -> float:
	return _dodge_cd


func lightning_wave() -> int:
	return _lightning_wave


func player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.player_actor()


func player_center() -> Vector2:
	var pl := player()
	return pl.center() if pl != null and pl.is_alive() else global_position + Vector2(0.0, 80.0)


# ------------------------------------------------------------------ hazard

## Lahirkan hazard di layer actors arena, catat supaya bisa dibersihkan.
## Publik: hazard boleh melahirkan hazard lain (mis. serpihan mata raksasa).
func spawn_hazard(h: LastBossHazard) -> void:
	_spawn_hazard(h)


func _spawn_hazard(h: LastBossHazard) -> void:
	h.arena = arena
	h.boss = self
	# Yang menyala di arena ini HANYA serangan (lihat LastBossBloom.gd): gambar
	# _draw serangan didorong sedikit di atas 1.0 supaya kena glow.
	var g := LastBossBloom.ATTACK_GLOW
	h.self_modulate = Color(g, g, g, 1.0)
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
	_dodge_cd = maxf(_dodge_cd - dt, 0.0)
	_prune_hazards()
	_check_enrage()
	_tick_teleport(dt)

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
	global_position = _clamped(global_position)
	var size := ArenaConfig.ARENA_SIZE
	var mx := LastBossArt.HALF_EXTENT.x + 4.0
	var my := LastBossArt.HALF_EXTENT.y + 4.0
	if global_position.x <= mx or global_position.x >= size.x - mx:
		velocity.x = 0.0
	if global_position.y <= my or global_position.y >= size.y - my:
		velocity.y = 0.0


func _clamped(p: Vector2) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	var mx := LastBossArt.HALF_EXTENT.x + 4.0
	var my := LastBossArt.HALF_EXTENT.y + 4.0
	return Vector2(clampf(p.x, mx, size.x - mx), clampf(p.y, my, size.y - my))


func _check_enrage() -> void:
	if _enraged or hp_ratio() > LastBossConfig.ENRAGE_HP_RATIO:
		return
	_enraged = true
	# Pembuka kemarahan: planet raksasa dipakai di kesempatan pertama (kalau
	# sedang memakai skill lain, menunggu skill itu selesai).
	_planet_pending = true
	_idle_left = minf(_idle_left, 0.4)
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
		_hop_left = _hop_gap()
		rig.play(&"idle")


# ------------------------------------------------------------------ TELEPORT

## Mulai teleport ke `to`. false kalau sedang teleport / mati / tangan sedang
## menampar (tangan menempel di badan bos: kalau bos melompat di tengah
## tamparan, tangannya ikut melompat dan tamparan meleset tanpa alasan).
func teleport_to(to: Vector2, dodge := false) -> bool:
	if dead or tp_step != Tp.NONE:
		return false
	if hands != null and is_instance_valid(hands) and hands.is_awake():
		return false
	_tp_from = global_position
	_tp_to = _clamped(to)
	_tp_dodge = dodge
	tp_step = Tp.VANISH
	_tp_t = 0.0
	velocity = Vector2.ZERO
	if arena != null and is_instance_valid(arena):
		LastBossFx.teleport_vanish(arena.fx_layer(), self)
		arena.sfx().dash()
	return true


## Tunggu sampai teleport selesai. false kalau bos mati selama itu.
func _await_teleport() -> bool:
	while tp_step != Tp.NONE:
		if dead or not is_inside_tree():
			return false
		await get_tree().physics_frame
	return not dead and is_inside_tree()


func _tick_teleport(dt: float) -> void:
	if tp_step == Tp.NONE:
		return
	_tp_t += dt
	match tp_step:
		Tp.VANISH:
			# Badan melar ke samping & memudar (blur salinan diurus LastBossFx).
			var k := clampf(_tp_t / LastBossConfig.TELEPORT_VANISH, 0.0, 1.0)
			rig.scale = _rig_base_scale * Vector2(lerpf(1.0, 2.0, k), lerpf(1.0, 0.55, k))
			rig.modulate = Color(1.0 + k * 2.0, 1.0 + k, 1.0 + k * 2.0, 1.0 - k)
			if _tp_t >= LastBossConfig.TELEPORT_VANISH:
				tp_step = Tp.GONE
				_tp_t = 0.0
				rig.modulate.a = 0.0
				if arena != null and is_instance_valid(arena):
					LastBossFx.teleport_mark(arena.fx_layer(), _tp_to)
		Tp.GONE:
			if _tp_t >= LastBossConfig.TELEPORT_GONE:
				tp_step = Tp.APPEAR
				_tp_t = 0.0
				global_position = _tp_to
				rig.scale = _rig_base_scale * Vector2(0.45, 1.5)
				if arena != null and is_instance_valid(arena):
					LastBossFx.teleport_appear(arena.fx_layer(), _tp_to)
					arena.sfx().spawn()
					if arena.has_method("shake_screen"):
						arena.call("shake_screen", 1.5, 0.12)
		Tp.APPEAR:
			# Bola cahaya -> badan: dari putih terang ke warna asli, skala pulih.
			var k := ease(clampf(_tp_t / LastBossConfig.TELEPORT_APPEAR, 0.0, 1.0), 0.5)
			rig.scale = _rig_base_scale * Vector2(lerpf(0.45, 1.0, k), lerpf(1.5, 1.0, k))
			var glow := 3.0 * (1.0 - k)
			rig.modulate = Color(1.0 + glow, 1.0 + glow, 1.0 + glow, k)
			if _tp_t >= LastBossConfig.TELEPORT_APPEAR:
				_end_teleport()
				teleport_count += 1
				if _tp_dodge:
					dodge_count += 1
				teleported.emit(_tp_from, _tp_to, _tp_dodge)


func _end_teleport() -> void:
	tp_step = Tp.NONE
	_tp_t = 0.0
	rig.scale = _rig_base_scale
	rig.modulate = Color.WHITE


## Titik tujuan teleport: di atas Bara, cukup jauh dari posisi sekarang.
func _pick_hop_spot() -> Vector2:
	var pc := player_center()
	var best := _clamped(pc + Vector2(0.0, -LastBossConfig.TELEPORT_NEAR))
	var best_d := -1.0
	for _try in 12:
		# Setengah lingkaran atas (bos selalu di atas Bara, tidak menindih).
		var ang := _rng.randf_range(-PI + 0.35, -0.35)
		var dist := _rng.randf_range(LastBossConfig.TELEPORT_NEAR, LastBossConfig.TELEPORT_FAR)
		var at := _clamped(pc + Vector2.from_angle(ang) * dist)
		if at.y > pc.y - 30.0:
			continue
		var hop := at.distance_to(global_position)
		if hop >= LastBossConfig.TELEPORT_MIN_HOP:
			return at
		if hop > best_d:
			best_d = hop
			best = at
	return best


func _hop_gap() -> float:
	var g := _rng.randf_range(LastBossConfig.TELEPORT_IDLE_MIN, LastBossConfig.TELEPORT_IDLE_MAX)
	if _enraged:
		g *= LastBossConfig.TELEPORT_IDLE_ENRAGED_MULT
	return g


## Peluru Bara yang mendekat, atau Bara yang sedang menerjang (skill 1)?
func _threat_incoming() -> bool:
	if arena == null or not is_instance_valid(arena):
		return false
	var layer := arena.projectile_layer()
	if layer != null:
		for c in layer.get_children():
			var p := c as ArenaProjectile
			if p == null or p.team != ArenaProjectile.Team.PLAYER:
				continue
			var to_me := global_position - p.global_position
			if to_me.length() > LastBossConfig.DODGE_SENSE + radius:
				continue
			if p.velocity.dot(to_me) > 0.0:
				return true
	var pl := player() as ArenaPlayer
	if pl != null and pl.is_alive() and pl.state == ArenaPlayer.State.SKILL1:
		if pl.center().distance_to(global_position) < 70.0 and pl.velocity.dot(global_position - pl.center()) > 0.0:
			return true
	return false


## Peluru yang mengejar bos melepas bidikannya (kalau tidak, menghindar sia-sia).
func _shake_off_homing() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var layer := arena.projectile_layer()
	if layer == null:
		return
	for c in layer.get_children():
		var p := c as ArenaProjectile
		if p != null and p.homing_target == self:
			p.homing_target = null


func _try_dodge() -> bool:
	if _dodge_cd > 0.0 or tp_step != Tp.NONE or not _threat_incoming():
		return false
	if not teleport_to(_pick_hop_spot(), true):
		return false
	_dodge_cd = LastBossConfig.DODGE_COOLDOWN
	_hop_left = _hop_gap()
	_shake_off_homing()
	return true


# ------------------------------------------------------------------ IDLE + lempar batu

func _tick_idle(dt: float) -> void:
	# Jeda menuju skill berikutnya tetap berjalan SELAMA teleport. Kalau tidak,
	# tiap teleport (~0.9 dtk, dan bos selalu teleport sehabis skill) menambah
	# jeda diam-diam, dan "spam" saat marah tidak pernah terasa.
	_idle_left -= dt
	if tp_step != Tp.NONE:
		velocity = Vector2.ZERO
		return
	_try_dodge()
	if tp_step != Tp.NONE:
		return
	# Planet raksasa menunggu: langsung dipakai, tidak menunggu jeda idle.
	if _planet_pending:
		_planet_pending = false
		_begin_skill(&"planet")
		return
	_hover(dt)
	if not rig.is_busy():
		rig.play(&"move")

	# Berpindah dengan teleport (gantinya melayang pelan).
	_hop_left -= dt
	if _hop_left <= 0.0:
		_hop_left = _hop_gap()
		teleport_to(_pick_hop_spot())
		return

	# Lempar batu planet beruntun.
	_rock_left -= dt
	if _rock_left <= 0.0:
		_rock_left = LastBossConfig.ROCK_INTERVAL_ENRAGED if _enraged else LastBossConfig.ROCK_INTERVAL
		_throw_rocks()

	if _idle_left <= 0.0:
		_begin_skill()


## Melayang pelan di tempat di antara teleport (napas, bukan berjalan).
func _hover(dt: float) -> void:
	var want := Vector2(sin(_wobble * 1.1) * 9.0, cos(_wobble * 0.9) * 6.0)
	velocity = velocity.move_toward(want, LastBossConfig.MOVE_ACCEL * dt)


func _throw_rocks() -> void:
	var count := LastBossConfig.ROCK_COUNT_ENRAGED if _enraged else LastBossConfig.ROCK_COUNT
	_throw_rock_fan(count, LastBossConfig.ROCK_SPREAD)


func _throw_rock_fan(count: int, spread: float) -> void:
	var from_left := _hand(LastBossArt.HAND_LEFT)
	var from_right := _hand(LastBossArt.HAND_RIGHT)
	var base := (player_center() - global_position).angle()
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


## Paksa bos memakai skill `id` sekarang (lihat LastBossConfig.SKILL_WEIGHTS,
## plus &"planet"). Untuk tes / event cerita. Hanya dari IDLE dan tidak sedang
## teleport.
func use_skill(id: StringName) -> bool:
	if dead or phase != Phase.IDLE or tp_step != Tp.NONE:
		return false
	if not LastBossConfig.SKILL_WEIGHTS.has(id) and id != &"planet":
		return false
	_begin_skill(id)
	return true


func _pick_skill() -> StringName:
	var ids: Array = []
	var weights: Array = []
	var repeat := LastBossConfig.SKILL_REPEAT_PENALTY_ENRAGED if _enraged else LastBossConfig.SKILL_REPEAT_PENALTY
	for id: StringName in LastBossConfig.SKILL_WEIGHTS:
		var w := float(LastBossConfig.SKILL_WEIGHTS[id])
		if id == _last_skill:
			w *= repeat   # skill yang barusan ditekan (lebih longgar saat marah)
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


## Pose badan per skill. Nama skill TIDAK lagi ditampilkan (skill tanpa nama,
## permintaan pemilik 5 Des 2026 sesi 4) — yang memberi tahu pemain adalah
## ABA-ABA / LOADING tiap skill, lihat `_prelude`.
const SKILL_POSE := {
	&"eye": &"eye",
	&"portal": &"portal",
	&"lightning": &"lightning",
	&"sweep": &"lightning",
	&"bigeye": &"eye",
	&"blackhole": &"portal",
	&"nova": &"lightning",
	&"planet": &"portal",
}


## Jalankan satu skill sampai selesai, lalu kembali ke IDLE. Dijalankan sebagai
## coroutine (await) supaya mudah menyusun urutan; semua await memeriksa `dead`.
##
## SKILL TANPA NAMA (5 Des 2026 sesi 4, pemilik): tidak ada lagi banner nama skill
## ("JURUS SERIBU MATA!" dst). Pemain membaca skill dari ABA-ABA / LOADING-nya
## (`_prelude`), bukan dari teks. Chip kecil di HUD tetap ada.
func _run_skill(id: StringName) -> void:
	_skill_running = true
	rig.play(SKILL_POSE.get(id, &"windup"))
	# Ancang-ancang (tidak bisa dibatalkan).
	if not await _hold(_windup_time()):
		return
	# ABA-ABA / LOADING khas skill ini (partikel ke mata, Amora masuk lubang,
	# kilat pratanda, layar hitam-putih...). Tidak bisa dibatalkan.
	if not await _prelude(id):
		return
	# KOMBO: MATA / PORTAL bisa memanggil skill lain BERSAMAAN.
	var partner := _roll_combo(id)
	if partner != &"":
		_run_combo(partner, id)
	await _cast(id)
	# Tunggu kombo ikut selesai sebelum kembali idle (bos tetap diam selama itu).
	while combo_skill != &"" and not dead and is_inside_tree():
		await get_tree().physics_frame
	_skill_running = false
	if dead or not is_inside_tree():
		return
	current_skill = &""
	_set_phase(Phase.IDLE)
	_idle_left = _idle_gap()
	_rock_left = 0.5
	# Selesai skill: segera berpindah (terasa seperti bos "mengatur ulang posisi").
	_hop_left = 0.35
	rig.play(&"move")


## ABA-ABA / LOADING khas tiap skill, dijalankan SEBELUM bahayanya keluar
## (permintaan pemilik 5 Des 2026 sesi 4: "tiap skill ada loading-nya dulu").
## false kalau bos mati selama aba-aba. LASER & MATA RAKSASA tidak diubah
## (pemilik: "samakan saja seperti sebelumnya"), jadi tidak punya prelude khusus.
func _prelude(id: StringName) -> bool:
	match id:
		&"eye":
			return await _prelude_eye()
		&"blackhole":
			return await _prelude_blackhole()
		&"lightning":
			return await _prelude_lightning()
		&"nova":
			return await _prelude_nova()
	return not dead and is_inside_tree()


## MATA: partikel merah berputar mengelilingi Amora lalu TERHISAP ke matanya.
func _prelude_eye() -> bool:
	var eye := _hand(LastBossArt.EYE_POINT)
	if arena != null and is_instance_valid(arena):
		LastBossFx.eye_charge(arena.fx_layer(), self, eye,
			LastBossConfig.EYE_CHARGE_PARTICLES, LastBossConfig.EYE_CHARGE_RADIUS,
			LastBossConfig.EYE_CHARGE_TIME)
		arena.sfx().tick()
	return await _hold(LastBossConfig.EYE_CHARGE_TIME)


## LUBANG HITAM: Amora LENYAP seperti tersedot masuk ke lubang hitam. Dia tetap
## tersembunyi (kebal) sementara lubang-lubang muncul dengan aba-abanya, lalu
## MUNCUL LAGI tepat saat lubang terbuka (lihat _cast_blackhole -> _reveal).
func _prelude_blackhole() -> bool:
	_hide_into_hole()
	return await _hold(LastBossConfig.BH_HIDE_TIME)


## Sedang bersembunyi di dalam lubang hitam (kebal, tidak terlihat)?
var _hidden := false
## Tween menyusut/memulih badan saat bersembunyi (dibatalkan kalau bos mati:
## kalau tidak, tween masih menulis rig.scale setelah _die memulihkannya).
var _hide_tween: Tween = null


func is_hidden() -> bool:
	return _hidden


func _kill_hide_tween() -> void:
	if _hide_tween != null and _hide_tween.is_valid():
		_hide_tween.kill()
	_hide_tween = null


func _hide_into_hole() -> void:
	if _hidden:
		return
	_hidden = true
	if arena != null and is_instance_valid(arena):
		LastBossFx.teleport_vanish(arena.fx_layer(), self)
		LastBossFx.suck_in(arena.fx_layer(), global_position)
		arena.sfx().dash()
	# Badan menyusut ke titik pusat (tersedot), lalu hilang.
	_kill_hide_tween()
	_hide_tween = create_tween()
	_hide_tween.set_parallel(true)
	_hide_tween.tween_property(rig, "scale", _rig_base_scale * 0.05, LastBossConfig.BH_HIDE_TIME)
	_hide_tween.tween_property(rig, "modulate:a", 0.0, LastBossConfig.BH_HIDE_TIME)


## Amora muncul lagi dari lubang hitam (dengan letupan cahaya teleport).
func _reveal() -> void:
	if not _hidden:
		return
	_hidden = false
	_kill_hide_tween()
	rig.scale = _rig_base_scale * Vector2(0.45, 1.5)
	if arena != null and is_instance_valid(arena):
		LastBossFx.teleport_appear(arena.fx_layer(), global_position)
		arena.sfx().spawn()
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 2.5, 0.2)
	_hide_tween = create_tween()
	_hide_tween.set_parallel(true)
	_hide_tween.tween_property(rig, "scale", _rig_base_scale, LastBossConfig.TELEPORT_APPEAR)
	_hide_tween.tween_property(rig, "modulate", Color.WHITE, LastBossConfig.TELEPORT_APPEAR)


## PETIR: kilat-kilat kecil menyambar di sekitar Bara sebagai pratanda.
func _prelude_lightning() -> bool:
	if arena != null and is_instance_valid(arena):
		LastBossFx.lightning_charge(arena.fx_layer(), player_center(),
			LastBossConfig.LIGHTNING_CHARGE_SPARKS, LastBossConfig.LIGHTNING_CHARGE_TIME)
		arena.sfx().tick()
	return await _hold(LastBossConfig.LIGHTNING_CHARGE_TIME)


## SUPER NOVA: layar player menjadi HITAM-PUTIH dulu — menyebar BUNDAR dari tengah
## layar sampai menutupi seluruh layar & UI. Hitam-putih memudar nanti saat tiang
## gelombang terakhir NAIK (di SuperNova._erupt).
func _prelude_nova() -> bool:
	var la := arena as LastBossArena
	if la != null:
		la.set_gray(LastBossConfig.NOVA_GRAY_AMOUNT, LastBossConfig.NOVA_GRAY_AMOUNT / maxf(LastBossConfig.NOVA_GRAY_IN, 0.05),
			LastBossConfig.NOVA_GRAY_SPREAD)
	return await _hold(LastBossConfig.NOVA_GRAY_IN)


## Isi satu skill (tanpa ancang-ancang / pose / kembali idle).
func _cast(id: StringName) -> void:
	match id:
		&"eye":
			await _cast_eye()
		&"portal":
			await _cast_portal()
		&"lightning":
			await _cast_lightning()
		&"sweep":
			await _cast_sweep()
		&"bigeye":
			await _cast_bigeye()
		&"blackhole":
			await _cast_blackhole()
		&"nova":
			await _cast_nova()
		&"planet":
			await _cast_planet()


## Undi skill kombo untuk skill `id`. &"" = tidak ada kombo.
## `force_combo` (tes): >= 0 memaksa hasil undian (1 = pasti, 0 = tidak).
var force_combo := -1
func _roll_combo(id: StringName) -> StringName:
	if not LastBossConfig.COMBO_TRIGGERS.has(id):
		return &""
	var chance := LastBossConfig.COMBO_CHANCE_ENRAGED if _enraged else LastBossConfig.COMBO_CHANCE
	var hit := _rng.randf() < chance
	if force_combo >= 0:
		hit = force_combo == 1
	if not hit:
		return &""
	var pool: Array[StringName] = []
	for s: StringName in LastBossConfig.COMBO_POOL:
		if s != id:
			pool.append(s)
	if pool.is_empty():
		return &""
	return pool[_rng.randi() % pool.size()]


## Jalankan skill kombo paralel. Tidak menyentuh phase/current_skill/pose.
## Tanpa banner nama (skill tanpa nama); chip HUD menyebut keduanya.
func _run_combo(partner: StringName, _main: StringName) -> void:
	combo_skill = partner
	combo_count += 1
	skill_counts[partner] = int(skill_counts.get(partner, 0)) + 1
	skill_started.emit(partner)
	await _cast(partner)
	combo_skill = &""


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


## Tunggu sampai hazard `h` hilang (atau batas waktu). false kalau bos mati.
func _hold_until_gone(h: LastBossHazard, limit: float) -> bool:
	var left := limit
	while left > 0.0 and is_instance_valid(h) and not h.is_gone():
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
	var aimed := LastBossConfig.PORTAL_AIMED_ENRAGED if _enraged else LastBossConfig.PORTAL_AIMED
	var placed: Array[Vector2] = []
	for i in count:
		if dead or not is_inside_tree():
			return
		# Beberapa portal pertama DIBIDIK ke dekat Bara (mengancam), sisanya
		# tersebar di sekitarnya (menutup jalan kabur).
		var at := _pick_portal_spot(placed, i < aimed)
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


## Titik portal. `aim` = dibidik dekat Bara (dalam PORTAL_AIM_DIST_MAX), kalau
## tidak = tersebar di sekitar Bara (PORTAL_SCATTER). Keduanya tetap menjaga
## PORTAL_MIN_PLAYER_DIST supaya Bara tidak langsung berada di tengah portal.
func _pick_portal_spot(placed: Array[Vector2], aim := false) -> Vector2:
	var pc := player_center()
	var margin := 40.0
	var near := LastBossConfig.PORTAL_MIN_PLAYER_DIST
	var far := LastBossConfig.PORTAL_AIM_DIST_MAX if aim else LastBossConfig.PORTAL_SCATTER
	var best := _clamped_pt(pc + Vector2(near, 0.0), margin)
	for _try in 20:
		var ang := _rng.randf() * TAU
		var at := _clamped_pt(pc + Vector2.from_angle(ang) * _rng.randf_range(near, far), margin)
		# Clamp bisa menggeser titik terlalu dekat ke Bara (di sudut arena).
		if at.distance_to(pc) < near:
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


# ------------------------------------------------------------------ skill: PETIR (jaring sinar miring)

func _cast_lightning() -> void:
	var waves := LastBossConfig.LIGHTNING_WAVES_ENRAGED if _enraged else LastBossConfig.LIGHTNING_WAVES
	var per := LastBossConfig.LIGHTNING_PER_WAVE_ENRAGED if _enraged else LastBossConfig.LIGHTNING_PER_WAVE
	var gap := LastBossConfig.LIGHTNING_WAVE_GAP_ENRAGED if _enraged else LastBossConfig.LIGHTNING_WAVE_GAP
	for w in waves:
		if dead or not is_inside_tree():
			return
		_lightning_wave += 1
		var beams := plan_lightning_wave(player_center(), per)
		for i in beams.size():
			var b: Dictionary = beams[i]
			var bolt := LastBossLightning.make_beam(b["point"], b["angle"], LastBossConfig.LIGHTNING_TELEGRAPH)
			bolt.set_meta("wave", _lightning_wave)
			_spawn_hazard(bolt)
			if i < beams.size() - 1 and LastBossConfig.LIGHTNING_STAGGER > 0.0:
				if not await _hold(LastBossConfig.LIGHTNING_STAGGER):
					return
		if arena != null and is_instance_valid(arena):
			arena.sfx().tick()
		if not await _hold(gap):
			return
	await _hold(LastBossConfig.LIGHTNING_TELEGRAPH + LastBossConfig.LIGHTNING_STRIKE
		+ LastBossConfig.LIGHTNING_FADE + 0.2)


## Rencana satu gelombang petir: `count` sinar {point, angle}. Satu SELALU lewat
## posisi Bara (harus bergerak). Sinar lain lewat titik acak di dekat Bara dengan
## sudut tersebar supaya membentuk jaring menyilang. Pola "berani": sinar boleh
## menyilang bebas, tapi selalu ada titik aman dalam LIGHTNING_SAFE_RADIUS dari
## Bara; kalau tidak ada, sinar acak terakhir dibuang dan diacak ulang.
func plan_lightning_wave(pc: Vector2, count: int) -> Array:
	var base := _rng.randf() * PI
	for attempt in 8:
		var beams: Array = []
		beams.append({"point": pc, "angle": base})
		for i in range(1, count):
			var ang := base + PI * float(i) / float(count) + _rng.randf_range(-0.25, 0.25)
			var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(15.0, LastBossConfig.LIGHTNING_SCATTER)
			beams.append({"point": pc + off, "angle": ang})
		if safe_spot_exists(beams, pc):
			return beams
		count = maxi(count - (1 if attempt % 2 == 1 else 0), 1)
		base = _rng.randf() * PI
	return [{"point": pc, "angle": base}]


## Apakah ada titik dalam LIGHTNING_SAFE_RADIUS dari `pc` yang tidak tersentuh
## satu pun sinar (dengan jarak cadangan seukuran Bara)?
static func safe_spot_exists(beams: Array, pc: Vector2) -> bool:
	var need := LastBossConfig.LIGHTNING_HALF_WIDTH + ArenaConfig.PLAYER_RADIUS + 2.0
	var r := LastBossConfig.LIGHTNING_SAFE_RADIUS
	var size := ArenaConfig.ARENA_SIZE
	var rings := 5
	var spokes := 16
	for ri in range(1, rings + 1):
		var rr := r * float(ri) / float(rings)
		for si in spokes:
			var p := pc + Vector2.from_angle(TAU * float(si) / float(spokes)) * rr
			if p.x < 12.0 or p.y < 12.0 or p.x > size.x - 12.0 or p.y > size.y - 12.0:
				continue
			var clear := true
			for b: Dictionary in beams:
				var d := Vector2.from_angle(float(b["angle"]))
				var rel := p - (b["point"] as Vector2)
				if absf(rel.x * d.y - rel.y * d.x) <= need:
					clear = false
					break
			if clear:
				return true
	return false


# ------------------------------------------------------------------ skill: LASER PAMUNGKAS (sinar raksasa berputar)

func _cast_sweep() -> void:
	# Bos teleport ke dekat Bara, menjauh dari tepi arena supaya Bara punya
	# ruang untuk BERLARI MEMUTARI bos.
	if not await _move_for_ult():
		return
	var count := LastBossConfig.ULT_BEAMS_ENRAGED if _enraged else LastBossConfig.ULT_BEAMS
	var turn := LastBossConfig.ULT_TURN_ENRAGED if _enraged else LastBossConfig.ULT_TURN
	var omega := LastBossConfig.ULT_OMEGA_ENRAGED if _enraged else LastBossConfig.ULT_OMEGA
	# Arah putaran acak; sinar mulai sedikit DI BELAKANG Bara supaya dia harus
	# segera berlari searah putaran (bukan langsung tersapu).
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var to_player := (player_center() - global_position).angle()
	var start := to_player - dir * LastBossConfig.ULT_START_LEAD
	var beams: Array[LastBossSweep] = []
	for i in count:
		# Beberapa sinar = tersebar rata (2 sinar = berlawanan 180 derajat).
		var ang := start + TAU * float(i) / float(count)
		var b := LastBossSweep.make(global_position, ang, dir, turn, omega)
		_spawn_hazard(b)
		beams.append(b)
	if arena != null and is_instance_valid(arena):
		arena.sfx().tick()
	# Sinar keluar dari badan bos: ikut kalau bos bergeser sedikit.
	var limit := LastBossConfig.ULT_CHARGE + turn / maxf(omega, 0.01) + 1.2
	var t := 0.0
	while t < limit:
		if dead or not is_inside_tree():
			return
		var alive := false
		for b in beams:
			if is_instance_valid(b) and not b.is_gone():
				b.set_origin(global_position)
				alive = true
		if not alive:
			break
		await get_tree().physics_frame
		t += world_delta(get_physics_process_delta_time())
	await _hold(LastBossConfig.SWEEP_AFTER)


## Pindahkan bos ke tempat yang enak untuk laser berputar: dekat Bara tapi jauh
## dari tepi arena. false kalau bos mati.
func _move_for_ult() -> bool:
	var size := ArenaConfig.ARENA_SIZE
	var m := LastBossConfig.ULT_EDGE_MARGIN
	var pc := player_center()
	var want := Vector2(
		clampf(pc.x, m, size.x - m),
		clampf(pc.y - LastBossConfig.ULT_BOSS_DIST, m, size.y - m))
	if global_position.distance_to(want) > 20.0:
		teleport_to(want)
		return await _await_teleport()
	return not dead and is_inside_tree()


# ------------------------------------------------------------------ skill: MATA RAKSASA

func _cast_bigeye() -> void:
	var stares := LastBossConfig.BIGEYE_STARES_ENRAGED if _enraged else LastBossConfig.BIGEYE_STARES
	var track := LastBossConfig.BIGEYE_TRACK_ENRAGED if _enraged else LastBossConfig.BIGEYE_TRACK
	var at := player_center()
	if arena != null and is_instance_valid(arena) and arena.camera() != null:
		at = arena.camera().get_screen_center_position()
	var eye := LastBossBigEye.make(at, stares, track)
	_spawn_hazard(eye)
	if arena != null and is_instance_valid(arena):
		arena.sfx().ult()
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 3.0, 0.3)
	var per_stare := track + LastBossConfig.BIGEYE_LOCK + 0.3
	var limit := LastBossConfig.BIGEYE_OPEN + per_stare * float(stares) + LastBossConfig.BIGEYE_CLOSE + 1.0
	await _hold_until_gone(eye, limit)


# ------------------------------------------------------------------ skill: LUBANG HITAM (laser pink)

func _cast_blackhole() -> void:
	var count := LastBossConfig.BH_COUNT_ENRAGED if _enraged else LastBossConfig.BH_COUNT
	var shots := LastBossConfig.BH_SHOTS_ENRAGED if _enraged else LastBossConfig.BH_SHOTS
	var placed: Array[Vector2] = []
	var holes: Array[LastBossBlackHole] = []
	for i in count:
		if dead or not is_inside_tree():
			return
		var at := _pick_blackhole_spot(placed)
		placed.append(at)
		# Tiap lubang mulai sedikit terlambat -> laser menembak BERGANTIAN.
		var delay := float(i) * (LastBossConfig.BH_AIM * 0.55)
		var h := LastBossBlackHole.make(at, shots, delay)
		_spawn_hazard(h)
		holes.append(h)
		if arena != null and is_instance_valid(arena):
			arena.sfx().spawn()
			LastBossFx.teleport_mark(arena.fx_layer(), at)
		if not await _hold(LastBossConfig.BH_SPAWN_GAP):
			_reveal()
			return
	# Lubang sudah terbuka (aba-abanya muncul): Amora MUNCUL LAGI dari kehampaan.
	_reveal()
	# Tunggu semua lubang meledak & hilang.
	var per := LastBossConfig.BH_AIM + LastBossConfig.BH_FIRE + LastBossConfig.BH_SHOT_GAP
	var limit := LastBossConfig.BH_OPEN + per * float(shots) + LastBossConfig.BH_COLLAPSE \
		+ float(count) * LastBossConfig.BH_AIM + 2.0
	for h in holes:
		if not await _hold_until_gone(h, limit):
			return
	await _hold(0.4)


func _pick_blackhole_spot(placed: Array[Vector2]) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	var pc := player_center()
	var margin := 30.0
	var best := _clamped_pt(pc + Vector2(LastBossConfig.BH_DIST_MIN, 0.0), margin)
	for _try in 20:
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(LastBossConfig.BH_DIST_MIN, LastBossConfig.BH_DIST_MAX)
		var at := pc + Vector2.from_angle(ang) * dist
		if at.x < margin or at.y < margin or at.x > size.x - margin or at.y > size.y - margin:
			continue
		var clash := false
		for q in placed:
			if at.distance_to(q) < LastBossConfig.BH_MIN_GAP:
				clash = true
				break
		if not clash:
			return at
		best = at
	return best


func _clamped_pt(p: Vector2, margin: float) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	return Vector2(clampf(p.x, margin, size.x - margin), clampf(p.y, margin, size.y - margin))


# ------------------------------------------------------------------ skill: PLANET RAKSASA (sekali, pembuka marah)

# ------------------------------------------------------------------ skill: LASER SUPER NOVA (tiang raksasa lantai -> langit)

func _cast_nova() -> void:
	var waves := LastBossConfig.NOVA_WAVES_ENRAGED if _enraged else LastBossConfig.NOVA_WAVES
	var count := LastBossConfig.NOVA_PILLARS_ENRAGED if _enraged else LastBossConfig.NOVA_PILLARS
	var gap := LastBossConfig.NOVA_WAVE_GAP_ENRAGED if _enraged else LastBossConfig.NOVA_WAVE_GAP
	var warn := LastBossConfig.NOVA_TELEGRAPH_ENRAGED if _enraged else LastBossConfig.NOVA_TELEGRAPH
	var la := arena as LastBossArena
	if la != null:
		la.dim_world(LastBossConfig.NOVA_DIM, 0.35)
	var last: Array[LastBossNova] = []
	for w in waves:
		if dead or not is_inside_tree():
			break
		_nova_wave += 1
		last.clear()
		for x: float in plan_nova_lanes(player_center().x, count):
			var n := LastBossNova.make(x, warn, _rng.randi())
			n.set_meta("wave", _nova_wave)
			n.last_wave = w == waves - 1
			_spawn_hazard(n)
			last.append(n)
		if arena != null and is_instance_valid(arena):
			arena.sfx().tick()
		if not await _hold(gap):
			break
	# Tunggu gelombang terakhir selesai.
	var limit := warn + LastBossConfig.NOVA_RISE + LastBossConfig.NOVA_HOLD + LastBossConfig.NOVA_FADE + 1.0
	for n: Variant in last:
		if not is_instance_valid(n):
			continue
		if not await _hold_until_gone(n as LastBossNova, limit):
			break
	if la != null and is_instance_valid(la):
		la.dim_world(0.0, 0.5)
		# Pengaman: kalau tidak ada tiang yang sempat meletus (bos mati saat
		# aba-aba), hitam-putihnya tetap harus hilang.
		la.set_gray(0.0, 4.0)


## Rencana satu gelombang nova: `count` posisi x tiang. Diacak, tapi SELALU
## ada celah selebar NOVA_SAFE_GAP yang tidak lebih jauh dari NOVA_SAFE_REACH
## dari `px` (posisi x Bara). Satu tiang diusahakan menimpa Bara (harus pindah).
func plan_nova_lanes(px: float, count: int) -> Array[float]:
	var size := ArenaConfig.ARENA_SIZE
	var hw := LastBossConfig.NOVA_HALF_WIDTH
	for attempt in 30:
		var lanes: Array[float] = []
		# Tiang pertama dekat Bara (memaksa bergerak), sisanya acak di sekitarnya.
		lanes.append(clampf(px + _rng.randf_range(-hw * 0.6, hw * 0.6), hw, size.x - hw))
		for i in range(1, count):
			var x := px + _rng.randf_range(-hw * 5.0, hw * 5.0)
			lanes.append(clampf(x, hw, size.x - hw))
		if nova_safe_spot(lanes, px) != INF:
			return lanes
		count = maxi(count - (1 if attempt % 4 == 3 else 0), 1)
	# Cadangan: satu tiang saja, DI SAMPING Bara ke arah tengah arena, jadi
	# tempat Bara berdiri sendiri sudah celah aman.
	var need := hw + LastBossConfig.NOVA_SAFE_GAP * 0.5 + 4.0
	var side := 1.0 if px < size.x * 0.5 else -1.0
	var fallback: Array[float] = [clampf(px + side * need, hw, size.x - hw)]
	return fallback


## Posisi x celah aman terdekat dari `px` (INF kalau tidak ada dalam jangkauan).
## Celah = titik yang jaraknya ke tiap tiang > NOVA_HALF_WIDTH + NOVA_SAFE_GAP/2,
## jadi ada ruang bersih selebar NOVA_SAFE_GAP untuk berdiri.
static func nova_safe_spot(lanes: Array, px: float) -> float:
	var size := ArenaConfig.ARENA_SIZE
	var hw := LastBossConfig.NOVA_HALF_WIDTH
	var need := hw + LastBossConfig.NOVA_SAFE_GAP * 0.5
	var reach := LastBossConfig.NOVA_SAFE_REACH
	var best := INF
	var step := 4.0
	var x := maxf(px - reach, 14.0)
	while x <= minf(px + reach, size.x - 14.0):
		var clear := true
		for l in lanes:
			if absf(x - float(l)) <= need:
				clear = false
				break
		if clear and absf(x - px) < absf(best - px):
			best = x
		x += step
	return best


func _cast_planet() -> void:
	var planet := LastBossPlanet.make(player_center(), _rng.randi())
	_spawn_hazard(planet)
	if arena != null and is_instance_valid(arena):
		arena.sfx().ult()
		if arena.has_method("shake_screen"):
			arena.call("shake_screen", 5.0, 0.5)
	var limit := LastBossConfig.PLANET_AIM + LastBossConfig.PLANET_LOCK + LastBossConfig.PLANET_FALL \
		+ float(LastBossConfig.PLANET_WAVES) * (LastBossConfig.PLANET_WAVE_GAP + LastBossConfig.PLANET_WAVE_SWEEP) \
		+ LastBossConfig.PLANET_AFTER + 1.5
	await _hold_until_gone(planet, limit)


# ------------------------------------------------------------------ damage ke bos

func is_invulnerable() -> bool:
	if phase == Phase.ENTER:
		return true
	# Saat lenyap & belum muncul, bos tidak bisa dikenai (peluru menembus).
	if tp_step == Tp.VANISH or tp_step == Tp.GONE:
		return true
	# Bersembunyi di dalam lubang hitam: tidak ada badan untuk dikenai.
	if _hidden:
		return true
	return super.is_invulnerable()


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
	# Mati di tengah teleport: badan langsung utuh lagi (sinematik butuh badan).
	if tp_step != Tp.NONE:
		if tp_step == Tp.GONE:
			global_position = _tp_to
		_end_teleport()
	# Mati saat bersembunyi di lubang hitam: badan juga harus utuh lagi.
	if _hidden:
		_hidden = false
		_kill_hide_tween()
		rig.scale = _rig_base_scale
		rig.modulate = Color.WHITE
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


# ------------------------------------------------------------------ overlay: tanda ancang-ancang + bola cahaya teleport

const WINDUP_COLOR := {
	&"eye": Color(1.0, 0.2, 0.2),
	&"lightning": Color(0.5, 1.0, 1.0),
	&"sweep": Color(0.8, 0.6, 1.0),
	&"bigeye": Color(1.0, 0.35, 0.45),
	&"blackhole": Color(1.0, 0.4, 0.85),
	&"nova": Color(1.0, 0.6, 1.0),
	&"planet": Color(1.0, 0.3, 0.15),
}


func _draw_overlay() -> void:
	if dead:
		return
	_draw_teleport_light()
	if tp_step != Tp.NONE:
		return
	if phase == Phase.SKILL and _phase_time < _windup_time() and current_skill != &"":
		var t := clampf(_phase_time / maxf(_windup_time(), 0.01), 0.0, 1.0)
		var col: Color = WINDUP_COLOR.get(current_skill, Color(0.85, 0.4, 1.0))
		LastBossFx.windup_mark(_overlay, Vector2(0.0, -LastBossArt.HALF_EXTENT.y - 6.0), t, col)


## Bola cahaya putih di titik tujuan: muncul di akhir GONE, mekar saat APPEAR
## lalu memudar saat badan terbentuk (seperti di video referensi).
func _draw_teleport_light() -> void:
	if tp_step != Tp.GONE and tp_step != Tp.APPEAR:
		return
	var at := _tp_to - global_position
	var r := 0.0
	var a := 0.0
	if tp_step == Tp.GONE:
		var k := clampf(_tp_t / maxf(LastBossConfig.TELEPORT_GONE, 0.01), 0.0, 1.0)
		# Titik cahaya kecil yang berdenyut makin besar.
		r = lerpf(2.0, 14.0, k * k)
		a = 0.35 + 0.5 * k
		# Kilau garis menyilang (bintang 4 sudut) di tujuan.
		var s := 6.0 + 14.0 * k
		_overlay.draw_line(at + Vector2(-s, 0.0), at + Vector2(s, 0.0), Color(1.0, 0.9, 1.0, a), 1.0)
		_overlay.draw_line(at + Vector2(0.0, -s), at + Vector2(0.0, s), Color(1.0, 0.9, 1.0, a), 1.0)
	else:
		var k := clampf(_tp_t / maxf(LastBossConfig.TELEPORT_APPEAR, 0.01), 0.0, 1.0)
		r = lerpf(30.0, 52.0, k)
		a = 0.75 * (1.0 - k)
	_overlay.draw_circle(at, r * 1.35, Color(0.95, 0.7, 1.0, a * 0.25))
	_overlay.draw_circle(at, r, Color(1.0, 1.0, 1.0, a * 0.6))
	_overlay.draw_circle(at, r * 0.45, Color(1.0, 1.0, 1.0, a))
