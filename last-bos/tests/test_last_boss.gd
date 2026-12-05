extends Node
## Tes otomatis Bos Terakhir "Sang Mata Seribu" (headless, tanpa jendela).
##   godot --headless --path . res://last-bos/tests/TestLastBoss.tscn
##
## Membuktikan:
##   - bos masuk (kebal) lalu bertarung; hanya bos yang punya HP
##   - serangan dasar: melempar batu planet saat idle
##   - skill MATA: banyak bola merah keluar & mengejar; kena = BUTA
##   - skill PORTAL: banyak portal muncul; tersedot = tidak bisa bergerak 2 dtk
##   - skill PETIR: pilar horizontal & vertikal, selalu ada celah aman,
##                  damage besar, kena hanya di jendela sambaran
##   - bos memakai ketiga skill (bukan satu pola)
##   - HP habis -> MENANG, battle_finished terkirim sekali, buta & root dibersihkan
## Tes ini hanya membaca last-bos/ dan battle-new/ — tidak mengubah apa pun.

const ArenaScene := preload("res://last-bos/LazstBossArena.tscn")

var failures := 0
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func _ready() -> void:
	await get_tree().physics_frame
	print("\n=== Aset & data ===")
	test_art()
	print("\n=== Masuk ===")
	await test_intro()
	print("\n=== Serangan dasar: batu planet ===")
	await test_rocks()
	print("\n=== Skill MATA (bola merah -> buta) ===")
	await test_eye()
	await test_blind_expiry()
	print("\n=== Skill PORTAL (tersedot -> terkunci 2 dtk) ===")
	await test_portal()
	print("\n=== Skill PETIR (pilar + celah aman + damage besar) ===")
	await test_lightning()
	await test_lightning_window()
	print("\n=== Variasi skill ===")
	await test_skill_variety()
	print("\n=== TELEPORT (gerak idle + menghindar) ===")
	await test_teleport()
	await test_dodge()
	print("\n=== Skill LASER PAMUNGKAS (berputar) ===")
	await test_sweep()
	await test_sweep_rotates()
	print("\n=== Skill MATA RAKSASA (harus dash) ===")
	await test_bigeye()
	await test_bigeye_locks()
	await test_bigeye_dash_escapes()
	print("\n=== Skill LUBANG HITAM (laser pink) ===")
	await test_blackhole()
	await test_blackhole_laser()
	print("\n=== Animasi kalah Amora (wujud Aeon) ===")
	await test_defeat_cinematic()
	print("\n=== Menang ===")
	await test_win()
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


# ------------------------------------------------------------------ alat bantu

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func sim(seconds: float) -> void:
	var n := int(ceil(seconds * Engine.physics_ticks_per_second))
	await frames(n)


func make_arena(seed_value := 1234) -> LastBossArena:
	var a: LastBossArena = ArenaScene.instantiate()
	a.rng_seed = seed_value
	a.obstacle_count = 0
	a.invincible = true
	a.pace = 0.05
	add_child(a)
	await frames(2)
	return a


func kill_arena(a: LastBossArena) -> void:
	if is_instance_valid(a):
		a.queue_free()
	await frames(2)


## Lewati masuk dengan cepat.
func enter_fight(a: LastBossArena) -> void:
	await sim(LastBossConfig.ENTER_TIME + 0.2)


func hazards_of(a: LastBossArena, klass: GDScript) -> Array:
	var out: Array = []
	var actors: Node = a.actors_layer()
	if actors == null:
		return out
	for c in actors.get_children():
		if is_instance_valid(c) and (c.get_script() == klass):
			out.append(c)
	return out


func count_class(a: LastBossArena, klass: GDScript) -> int:
	return hazards_of(a, klass).size()


# ------------------------------------------------------------------ tes

func test_art() -> void:
	check(LastBossArt.IDLE_SRC != null, "gambar idle ada")
	check(LastBossArt.EYE_SRC != null, "gambar mata ada")
	check(LastBossArt.PORTAL_SRC != null, "gambar portal ada")
	check(LastBossArt.LIGHTNING_SRC != null, "gambar petir ada")
	for which in [&"idle", &"eye", &"portal", &"lightning"]:
		var f := LastBossArt.frame(which)
		check(f.has("tex") and f["tex"] != null, "frame %s valid" % which)
	var d := LastBossData.make()
	check(d.is_boss, "data: is_boss")
	check(d.max_hp == LastBossConfig.HP, "data: HP = config")


func test_intro() -> void:
	var a := await make_arena()
	check(a.boss != null and is_instance_valid(a.boss), "bos lahir")
	check(a.boss.phase == LastBoss.Phase.ENTER, "mulai di fase ENTER")
	check(a.boss.is_invulnerable(), "kebal saat masuk")
	check(a.boss.hp == LastBossConfig.HP, "HP penuh")
	await enter_fight(a)
	check(a.boss.phase != LastBoss.Phase.ENTER, "keluar dari ENTER setelah masuk")
	check(not a.boss.is_invulnerable(), "tidak kebal lagi setelah masuk")
	check(a.state == BattleArena.State.FIGHT, "arena masuk fase FIGHT")
	await kill_arena(a)


func test_rocks() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Paksa idle & lempar batu beberapa kali.
	var seen := 0
	for i in 30:
		await sim(0.3)
		seen = maxi(seen, count_class(a, LastBossRock))
		if seen > 0:
			break
	check(seen > 0, "batu planet terlempar saat idle (terlihat %d)" % seen)
	await kill_arena(a)


func test_eye() -> void:
	var a := await make_arena()
	await enter_fight(a)
	check(not a.is_player_blinded(), "belum buta sebelum skill mata")

	var orbs := await force_skill(a, &"eye")
	check(orbs > 0, "bola mata merah keluar (terlihat %d)" % orbs)
	check(orbs >= 6, "keluar BANYAK sekaligus (terlihat %d)" % orbs)
	# Bara diam di tempat -> bola mengejar dan mengenainya -> BUTA.
	# Bola hidup lebih lama dari skillnya, jadi diamati beberapa detik lagi.
	for i in 60:
		await sim(0.1)
		if a.is_player_blinded():
			_saw_blind = true
			break
	check(_saw_blind, "bola merah mengejar & mengenai Bara yang diam -> BUTA")
	a.clear_blind()
	await frames(2)
	check(not a.is_player_blinded(), "buta bisa dibersihkan")
	await kill_arena(a)


## Buta hilang sendiri setelah BLIND_TIME. Diuji di arena tanpa bos, karena
## kalau bos masih hidup dia bisa menembak bola lagi dan buta DIPERPANJANG
## (itu memang desainnya — lihat BLIND_EXTRA).
func test_blind_expiry() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Bekukan bos (jangan dibunuh: kematian membuat arena _over, dan blind_player
	# tidak berbuat apa-apa setelah _over). Bola yang sudah ada dibersihkan.
	a.boss.set_physics_process(false)
	for h in a.actors_layer().get_children():
		if h is LastBossEyeOrb:
			(h as LastBossEyeOrb).fizzle(0.01)
	await frames(2)
	a.clear_blind()
	await frames(2)
	a.blind_player(LastBossConfig.BLIND_TIME)
	check(a.is_player_blinded(), "buta aktif setelah dipicu")
	await sim(LastBossConfig.BLIND_TIME * 0.5)
	check(a.is_player_blinded(), "masih buta di tengah durasi")
	await sim(LastBossConfig.BLIND_TIME * 0.5 + 0.5)
	check(not a.is_player_blinded(), "buta hilang sendiri setelah %.0f dtk" % LastBossConfig.BLIND_TIME)
	# Kena lagi saat buta = diperpanjang, tapi tidak lebih dari BLIND_MAX.
	a.blind_player(LastBossConfig.BLIND_TIME)
	for i in 20:
		a.blind_player(LastBossConfig.BLIND_TIME)
	check(a._blind.left() <= LastBossConfig.BLIND_MAX + 0.01,
		"buta tidak pernah lebih dari %.0f dtk (sekarang %.1f)" % [LastBossConfig.BLIND_MAX, a._blind.left()])
	await kill_arena(a)


func test_portal() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var portals := await force_skill(a, &"portal")
	check(portals > 0, "portal hitam muncul banyak (puncak %d)" % portals)
	check(portals >= 3, "muncul beberapa sekaligus, bukan satu (puncak %d)" % portals)
	# Tersedot: taruh Bara tepat di tengah salah satu portal yang terbuka.
	var pl := a.player_actor()
	check(not a.is_player_rooted(), "belum terkunci")
	var ok := a.capture_player(pl.center(), LastBossConfig.ROOT_TIME)
	check(ok, "Bara bisa tersedot")
	check(a.is_player_rooted(), "terkunci setelah tersedot")
	var held := pl.global_position
	await sim(0.5)
	check(pl.global_position.distance_to(held) < 2.0, "tidak bisa bergerak saat tersedot")
	check(a.is_player_rooted(), "masih terkunci sebelum 2 dtk")
	await sim(LastBossConfig.ROOT_TIME)
	check(not a.is_player_rooted(), "lepas setelah %.0f dtk" % LastBossConfig.ROOT_TIME)
	check(pl.is_physics_processing(), "fisika Bara nyala lagi setelah lepas")
	check(not a.capture_player(pl.center(), 2.0), "kebal sedotan sebentar setelah lepas")
	await kill_arena(a)


func test_lightning() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var pillars := await force_skill(a, &"lightning")
	check(pillars > 0, "sinar petir muncul (puncak %d)" % pillars)
	check(_saw_diagonal, "ada sinar MIRING (bukan cuma mendatar/tegak)")
	# Pola "berani": tiap gelombang DIJAMIN ada titik aman dekat Bara. Diuji
	# langsung lewat perencana gelombang (deterministik dengan rng bos).
	var all_safe := true
	for trial in 200:
		var per: int = LastBossConfig.LIGHTNING_PER_WAVE_ENRAGED
		var pc := Vector2(a._rng.randf_range(80.0, 880.0), a._rng.randf_range(80.0, 460.0))
		var beams := a.boss.plan_lightning_wave(pc, per)
		if not LastBoss.safe_spot_exists(beams, pc):
			all_safe = false
			break
	check(all_safe, "tiap gelombang punya titik aman dalam %.0f px dari Bara" % LastBossConfig.LIGHTNING_SAFE_RADIUS)
	# Damage besar: 3 kali kena = Bara (HP 60) tumbang.
	check(LastBossConfig.LIGHTNING_DAMAGE * 3 >= ArenaConfig.PLAYER_MAX_HP,
		"damage petir besar (%d x3 >= HP Bara %d)" % [LastBossConfig.LIGHTNING_DAMAGE, ArenaConfig.PLAYER_MAX_HP])
	await kill_arena(a)


## Pilar hanya berbahaya di jendela sambaran, bukan selama tanda.
func test_lightning_window() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var bolt := LastBossLightning.make(true, 300.0)
	bolt.arena = a
	bolt.boss = a.boss
	a.actors_layer().add_child(bolt)
	await frames(2)
	check(not bolt.is_striking(), "belum berbahaya selama tanda")
	check(bolt.covers(Vector2(100.0, 300.0)), "titik di garis = tertutup sinar")
	check(not bolt.covers(Vector2(100.0, 300.0 + LastBossConfig.LIGHTNING_HALF_WIDTH + 12.0)),
		"titik di luar sinar = aman")
	await sim(LastBossConfig.LIGHTNING_TELEGRAPH + 0.05)
	check(bolt.is_striking(), "berbahaya saat menyambar")
	var strike_total := LastBossConfig.LIGHTNING_STRIKE + LastBossConfig.LIGHTNING_FADE
	await sim(strike_total + 0.3)
	# Pilar membersihkan dirinya sendiri setelah sambaran selesai.
	check(not is_instance_valid(bolt) or not bolt.is_striking(),
		"tidak berbahaya lagi setelah sambaran (sinar hilang sendiri)")
	await kill_arena(a)


func test_skill_variety() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Jalankan lama; harusnya banyak skill berbeda terpakai (ada 6 macam).
	for i in 90:
		await sim(1.0)
		var used := 0
		for k in a.boss.skill_counts:
			if int(a.boss.skill_counts[k]) > 0:
				used += 1
		if used >= 5:
			break
	var used := 0
	for k in a.boss.skill_counts:
		if int(a.boss.skill_counts[k]) > 0:
			used += 1
	check(used >= 4, "banyak skill terpakai, bukan satu pola (%d dari 6: %s)" % [used, a.boss.skill_counts])
	await kill_arena(a)


func test_win() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var got := {}
	a.battle_finished.connect(func(r: Dictionary) -> void: got.merge(r, true), CONNECT_ONE_SHOT)
	var cine_started := [false]
	a.defeat_started.connect(func() -> void: cine_started[0] = true, CONNECT_ONE_SHOT)
	# Bunuh bos langsung.
	a.boss.hp = 1
	a.boss.hurt(999, Vector2.DOWN, 0.0)
	await sim(0.5)
	check(cine_started[0], "animasi kalah Amora dimulai saat HP bos habis")
	check(a.defeat_cinematic != null, "sinematik kalah dibuat")
	# Sinematik berjalan di waktu nyata (~10 dtk); tunggu sampai battle_finished.
	for i in 900:
		await frames(1)
		if not got.is_empty():
			break
	check(not got.is_empty(), "battle_finished terkirim setelah sinematik")
	check(bool(got.get("won", false)), "menang saat HP bos habis")
	check(not a.is_player_blinded(), "buta dibersihkan saat bos mati")
	check(not a.is_player_rooted(), "root dibersihkan saat bos mati")
	await kill_arena(a)


## Semua tahap sinematik kalah berjalan sampai DIMENSI PUTIH.
func test_defeat_cinematic() -> void:
	var a := await make_arena()
	await enter_fight(a)
	a.boss.hp = 1
	a.boss.hurt(999, Vector2.DOWN, 0.0)
	await sim(0.3)
	var cine := a.defeat_cinematic
	check(cine != null, "sinematik ada")
	if cine == null:
		await kill_arena(a)
		return
	check(cine.step == AmoraDefeat.Step.RISE, "mulai di tahap RISE (membesar + jadi galaksi)")
	# Tunggu sampai tahap GRIP (tangan + rubik).
	var saw_grip := false
	var saw_white := false
	var base_scale := a.boss.rig.scale
	var grew := false
	for i in 900:
		await frames(1)
		if not is_instance_valid(cine):
			break
		if a.boss.rig.scale.length() > base_scale.length() * 1.5:
			grew = true
		if cine.step == AmoraDefeat.Step.GRIP:
			saw_grip = true
		if cine.step == AmoraDefeat.Step.WHITE:
			saw_white = true
	check(grew, "Amora membesar (wujud Aeon mengintimidasi)")
	check(saw_grip, "tahap GRIP: tangan raksasa + rubik mengelilingi robot")
	check(saw_white, "berpindah ke DIMENSI PUTIH")
	await kill_arena(a)


func test_teleport() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Saat idle, bos berpindah dengan teleport (gantinya melayang pelan).
	var before := a.boss.teleport_count
	var hopped := false
	for i in 80:
		await sim(0.1)
		if a.boss.teleport_count > before:
			hopped = true
			break
	check(hopped, "bos teleport berpindah saat idle (jumlah %d)" % a.boss.teleport_count)
	# Selama lenyap, bos kebal (peluru menembus).
	for i in 60:
		if not a.boss.is_teleporting() and a.boss.phase == LastBoss.Phase.IDLE:
			break
		await sim(0.1)
	var ok := a.boss.teleport_to(Vector2(480.0, 120.0))
	check(ok, "teleport bisa dipicu")
	await sim(LastBossConfig.TELEPORT_VANISH * 0.5)
	check(a.boss.is_teleporting(), "sedang teleport")
	check(a.boss.is_invulnerable(), "kebal selama lenyap teleport")
	var hp0 := a.boss.hp
	a.boss.hurt(50, Vector2.DOWN, 0.0)
	check(a.boss.hp == hp0, "tidak bisa dilukai saat lenyap")
	# Sampai muncul penuh lagi.
	for i in 60:
		await sim(0.05)
		if not a.boss.is_teleporting():
			break
	check(not a.boss.is_teleporting(), "teleport selesai")
	check(a.boss.global_position.distance_to(Vector2(480.0, 120.0)) < 60.0,
		"bos benar-benar pindah ke titik tujuan")
	await kill_arena(a)


func test_dodge() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Tembakkan peluru Bara TEPAT ke arah bos: bos harus teleport menghindar.
	var saw_dodge := false
	for shot in 20:
		if a.boss.is_teleporting() or a.boss.phase != LastBoss.Phase.IDLE:
			await sim(0.2)
			continue
		var bpos := a.boss.center()
		var from := bpos + Vector2(0.0, 28.0)
		ArenaProjectile.fire(a.projectile_layer(), a, from, (bpos - from).normalized(), 150.0,
			ArenaProjectile.Team.PLAYER, 3, 3.0, 50.0)
		for i in 8:
			await sim(0.05)
			if a.boss.dodge_count > 0:
				saw_dodge = true
				break
		if saw_dodge:
			break
	check(saw_dodge, "bos teleport MENGHINDAR dari peluru Bara (jumlah %d)" % a.boss.dodge_count)
	# Setelah menghindar ada jeda: tidak boleh menghindar terus-menerus.
	check(a.boss.dodge_cooldown_left() > 0.0, "ada jeda sebelum boleh menghindar lagi")
	check(LastBossConfig.DODGE_COOLDOWN >= 2.0, "jeda menghindar cukup lama (%.1f dtk) supaya bos tetap bisa dilukai"
		% LastBossConfig.DODGE_COOLDOWN)
	await kill_arena(a)


func test_sweep() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var beams := await force_skill_class(a, &"sweep", LastBossSweep)
	check(beams > 0, "laser pamungkas muncul (puncak %d)" % beams)
	await kill_arena(a)


func test_sweep_rotates() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Buat sinar langsung supaya bisa diamati dari awal (putaran penuh searah jam).
	var s := LastBossSweep.make(Vector2(480.0, 270.0), 0.0, 1.0, TAU, LastBossConfig.ULT_OMEGA)
	s.arena = a
	s.boss = a.boss
	a.actors_layer().add_child(s)
	await frames(2)
	check(not s.is_sweeping(), "belum berbahaya selama mengumpulkan tenaga")
	var a0 := s.current_angle()
	await sim(LastBossConfig.ULT_CHARGE + 0.1)
	check(s.is_sweeping(), "berbahaya saat berputar")
	await sim(0.6)
	var moved := absf(angle_diff(s.current_angle(), a0)) > 0.3
	check(moved, "sinar BERPUTAR mengelilingi bos (bukan diam)")
	# Adil: Bara (95) di jarak aman lebih cepat memutar daripada sinar.
	var r_safe := ArenaConfig.PLAYER_MAX_SPEED / LastBossConfig.ULT_OMEGA_ENRAGED
	check(r_safe > LastBossConfig.ULT_CORE_RADIUS + 20.0,
		"ada jarak di mana Bara bisa berlari mengungguli putaran (r<%.0f px)" % r_safe)
	await kill_arena(a)


func test_bigeye() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var eyes := await force_skill_class(a, &"bigeye", LastBossBigEye)
	check(eyes > 0, "mata raksasa muncul")
	await kill_arena(a)


func test_bigeye_locks() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var e := LastBossBigEye.make(Vector2(480.0, 270.0), 2, LastBossConfig.BIGEYE_TRACK)
	e.arena = a
	e.boss = a.boss
	a.actors_layer().add_child(e)
	await frames(2)
	check(not e.is_locked(), "belum mengunci saat kelopak membuka")
	# Bidik membuntuti Bara, lalu mengunci dan meledak.
	var locked := false
	for i in 80:
		await sim(0.05)
		if not is_instance_valid(e):
			break
		if e.is_locked():
			locked = true
			break
	check(locked, "mata mengunci bidik lalu meledak")
	# Bidik LEBIH CEPAT dari jalan Bara: lari lurus tidak lepas, harus DASH.
	check(LastBossConfig.BIGEYE_TRACK_SPEED > ArenaConfig.PLAYER_MAX_SPEED,
		"bidik (%.0f) lebih cepat dari jalan Bara (%.0f): jalan biasa tidak lepas"
		% [LastBossConfig.BIGEYE_TRACK_SPEED, ArenaConfig.PLAYER_MAX_SPEED])
	# Dash (DASH_SPEED) cukup untuk keluar radius ledakan dalam jendela terkunci.
	var dash_reach := ArenaConfig.DASH_SPEED * minf(LastBossConfig.BIGEYE_LOCK, ArenaConfig.DASH_INVULN)
	check(dash_reach > LastBossConfig.BIGEYE_BLAST_RADIUS,
		"dash menjangkau %.0f px > radius ledakan %.0f px (dash = lolos)"
		% [dash_reach, LastBossConfig.BIGEYE_BLAST_RADIUS])
	# Jalan biasa TIDAK cukup keluar dalam jendela terkunci (jadi harus dash).
	var walk_reach := ArenaConfig.PLAYER_MAX_SPEED * LastBossConfig.BIGEYE_LOCK
	check(walk_reach < LastBossConfig.BIGEYE_BLAST_RADIUS,
		"jalan hanya %.0f px < radius %.0f px dalam waktu terkunci (jalan = kena)"
		% [walk_reach, LastBossConfig.BIGEYE_BLAST_RADIUS])
	await kill_arena(a)


func test_bigeye_dash_escapes() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Saat Bara kebal (seperti dash), bidik berhenti mengikuti -> bisa dilepas.
	var e := LastBossBigEye.make(Vector2(480.0, 270.0), 1, 1.0)
	e.arena = a
	e.boss = a.boss
	a.actors_layer().add_child(e)
	var pl := a.player_actor()
	pl.global_position = Vector2(480.0, 300.0)
	# Tunggu mata mulai membuntuti.
	for i in 30:
		await sim(0.03)
		if e.step == LastBossBigEye.Step.TRACK:
			break
	await sim(0.1)
	var aim0 := e.aim_point()
	# Bara "dash": kebal + pindah jauh. Bidik tidak boleh ikut.
	pl.grant_invuln(0.5)
	pl.global_position = Vector2(700.0, 300.0)
	await sim(0.25)
	var followed := e.aim_point().distance_to(aim0)
	check(followed < 30.0, "bidik kehilangan jejak saat Bara dash (geser %.0f px)" % followed)
	await kill_arena(a)


func test_blackhole() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var holes := await force_skill_class(a, &"blackhole", LastBossBlackHole)
	check(holes > 0, "lubang hitam muncul (puncak %d)" % holes)
	await kill_arena(a)


func test_blackhole_laser() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var h := LastBossBlackHole.make(Vector2(480.0, 200.0), 2, 0.0)
	h.arena = a
	h.boss = a.boss
	a.actors_layer().add_child(h)
	await frames(2)
	# Menembak laser lalu runtuh & meledak.
	var fired := false
	var blasted := false
	for i in 120:
		await sim(0.05)
		if not is_instance_valid(h):
			break
		if h.is_firing():
			fired = true
		if h.is_blasting():
			blasted = true
	check(fired, "lubang hitam menembakkan laser pink")
	check(blasted, "lubang hitam runtuh lalu meledak")
	# Tarikan lebih lemah dari Bara: tidak terjebak.
	check(LastBossConfig.BH_PULL_SPEED < ArenaConfig.PLAYER_MAX_SPEED,
		"tarikan (%.0f) lebih lemah dari Bara (%.0f): bisa lari keluar"
		% [LastBossConfig.BH_PULL_SPEED, ArenaConfig.PLAYER_MAX_SPEED])
	await kill_arena(a)


func angle_diff(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


# ------------------------------------------------------------------ pemaksa skill

var _saw_horizontal := false
var _saw_vertical := false
var _saw_diagonal := false
var _saw_blind := false
var _saw_root := false
var _min_gap := INF

## Paksa bos memakai skill `id`, ikuti sampai selesai, kumpulkan pengamatan.
## Mengembalikan jumlah hazard terbanyak yang terlihat selama skill itu.
func force_skill(a: LastBossArena, id: StringName) -> int:
	var klass: GDScript = LastBossEyeOrb
	if id == &"portal":
		klass = LastBossPortal
	elif id == &"lightning":
		klass = LastBossLightning
	_saw_horizontal = false
	_saw_vertical = false
	_saw_diagonal = false
	_saw_blind = false
	_saw_root = false
	_min_gap = INF
	var peak := 0
	# Tunggu sampai bos idle (mungkin sedang skill lain), lalu paksa.
	for i in 80:
		if a.boss.use_skill(id):
			break
		await sim(0.2)
	for j in 120:
		await sim(0.1)
		var list := hazards_of(a, klass)
		peak = maxi(peak, list.size())
		if a.is_player_blinded():
			_saw_blind = true
		if a.is_player_rooted():
			_saw_root = true
		if id == &"lightning":
			for p in list:
				var l := p as LastBossLightning
				var s := absf(sin(l.beam_angle))
				var c := absf(cos(l.beam_angle))
				if s < 0.08:
					_saw_horizontal = true
				elif c < 0.08:
					_saw_vertical = true
				else:
					_saw_diagonal = true
		if a.boss.phase == LastBoss.Phase.IDLE and peak > 0:
			break
	return peak


## Paksa skill `id` dan kembalikan jumlah terbanyak hazard kelas `klass`.
func force_skill_class(a: LastBossArena, id: StringName, klass: GDScript) -> int:
	var peak := 0
	var started := false
	for i in 120:
		if a.boss.use_skill(id):
			started = true
			break
		await sim(0.1)
	if not started:
		return 0
	for j in 150:
		await sim(0.1)
		peak = maxi(peak, hazards_of(a, klass).size())
		if a.boss.phase == LastBoss.Phase.IDLE and peak > 0:
			break
	return peak
