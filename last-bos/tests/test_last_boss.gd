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

const ArenaScene := preload("res://last-bos/LastBossArena.tscn")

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
	print("\n=== Penyeimbangan: portal & mata tidak boleh sia-sia ===")
	test_balance_numbers()
	await test_portal_aimed()
	await test_portal_catches_idle()
	print("\n=== MARAH: spam skill + PLANET RAKSASA ===")
	await test_enrage_spam()
	await test_planet_kills_idle()
	await test_planet_escape_by_running()
	await test_planet_waves()
	await test_planet_dash_no_save()
	test_planet_guard_no_save()
	print("\n=== KESULITAN: LASER SUPER NOVA, KOMBO, BUTA + LAMBAT ===")
	test_nova_numbers()
	await test_nova_lanes_fair()
	await test_nova_pillars()
	await test_nova_hits_and_spares()
	await test_nova_dims_world()
	await test_nova_gray_spreads_and_tears()
	test_combo_numbers()
	await test_combo_runs_together()
	await test_combo_from_portal()
	await test_blind_harder()
	print("\n=== TANGAN CANGKANG A-CRADLE (penjaga jarak) ===")
	test_hands_numbers()
	await test_hands_ignore_quick_poke()
	await test_hands_punish_camping()
	await test_hands_knockback()
	await test_hands_block_teleport()
	print("\n=== Fase 3 Amora (wujud sejati -> Bara kabur) ===")
	test_chase_lanes_fair()
	test_chase_combo_fair()
	test_chase_cells_fair()
	test_chase_laser_dark()
	await test_defeat_cinematic()
	print("\n=== PILIH MODE kalah + UI pertarungan + glow hanya serangan ===")
	await test_mode_panel()
	await test_mode_respawn()
	await test_mode_restart()
	await test_battle_ui()
	await test_glow_only_attacks()
	test_hand_reach()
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


func make_arena(seed_value := 1234, mode := LastBossArena.DefeatMode.RESPAWN) -> LastBossArena:
	var a: LastBossArena = ArenaScene.instantiate()
	a.rng_seed = seed_value
	a.obstacle_count = 0
	a.invincible = true
	a.pace = 0.05
	# Lewati panel PILIH MODE (diuji sendiri di test_mode_panel).
	a.defeat_mode = mode
	add_child(a)
	await frames(2)
	# Kombo acak (40%) dimatikan supaya tes skill tunggal tetap pasti; kombo
	# diuji sendiri (test_combo_*).
	if a.boss != null:
		a.boss.force_combo = 0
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
	# Bola sisa dibuang dulu: bola sekarang lebih cepat dari Bara, jadi sisanya
	# langsung mengenai Bara yang diam lagi dan buta "kembali" sebelum dicek.
	a.boss.set_physics_process(false)
	for h in a.actors_layer().get_children():
		if h is LastBossEyeOrb:
			(h as LastBossEyeOrb).fizzle(0.01)
	await frames(2)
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
	# Bersihkan dulu: portal sungguhan mungkin sudah menyedot Bara secara acak.
	a.boss.set_physics_process(false)
	for h in a.actors_layer().get_children():
		if h is LastBossHazard:
			(h as LastBossHazard).fizzle(0.01)
	a.release_player()
	await sim(LastBossConfig.ROOT_IMMUNE + 0.2)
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
	# Jalankan lama; harusnya banyak skill berbeda terpakai (ada 6 macam). Tiap
	# siklus skill bisa ~14 dtk (sweep/petir panjang), jadi butuh waktu cukup
	# supaya undian acak sempat menyentuh banyak skill, bukan 2-3 saja.
	for i in 180:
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


## Jalankan sinematik fase 3 sampai selesai, sambil MENGGERAKKAN Bara menjauh
## saat tahap FLEE (fase kabur menunggu pemain berlari; kalau diam saja, dia
## menunggu sampai FLEE_TIME lalu Bara kabur sendiri — jauh lebih lama).
func run_cinematic(a: LastBossArena, limit := 6000) -> AmoraDefeat:
	var cine := a.defeat_cinematic
	for i in limit:
		await frames(1)
		if not is_instance_valid(cine):
			break
		if cine.step == AmoraDefeat.Step.FLEE:
			var pl := a.player_actor()
			var b := a.boss
			if pl != null and is_instance_valid(pl) and b != null and is_instance_valid(b):
				var away := (pl.center() - b.global_position).normalized()
				if away == Vector2.ZERO:
					away = Vector2.DOWN
				pl.global_position += away * ArenaConfig.PLAYER_MAX_SPEED * (1.0 / 60.0)
		if cine.step == AmoraDefeat.Step.DONE:
			break
	return cine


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
	check(cine_started[0], "fase 3 Amora dimulai saat HP bos habis")
	check(a.defeat_cinematic != null, "sinematik fase 3 dibuat")
	# Sinematik berjalan di waktu nyata; Bara digerakkan kabur saat tahap FLEE.
	await run_cinematic(a)
	for i in 300:
		await frames(1)
		if not got.is_empty():
			break
	check(not got.is_empty(), "battle_finished terkirim setelah sinematik")
	check(bool(got.get("won", false)), "menang saat HP bos habis")
	check(not a.is_player_blinded(), "buta dibersihkan saat bos mati")
	check(not a.is_player_rooted(), "root dibersihkan saat bos mati")
	await kill_arena(a)


## Lorong: lajur selalu menyisakan jalan aman yang bisa dicapai Bara.
func test_chase_lanes_fair() -> void:
	var ch := LastBossChase.make(null, null, 77)
	ch._center_x = 480.0
	var n := LastBossConfig.LANES
	var span := ch.lane_x(n - 1) - ch.lane_x(0) + LastBossConfig.LANE_GAP
	check(span <= 320.0 - 40.0, "semua lajur muat di layar (%.0f px dari 320)" % span)
	var round_trip := true
	for i in n:
		if ch.lane_at(ch.lane_x(i)) != i:
			round_trip = false
	check(round_trip, "lane_at(lane_x(i)) == i untuk semua lajur")
	var fair := true
	for trial in 2000:
		ch.lane = trial % n
		var block: Array = ch._pick_lanes(1 + trial % 3)
		var safe := false
		for d in [-2, -1, 0, 1, 2]:
			var j: int = ch.lane + int(d)
			if j >= 0 and j < n and not block.has(j):
				safe = true
		if not safe or block.size() >= n:
			fair = false
	check(fair, "2000 pilihan acak: SELALU ada lajur aman dalam jangkauan Bara (+-2 lajur)")
	# Waktu pindah lajur lebih pendek dari tanda bahaya tercepat (masih sempat).
	check(LastBossConfig.LANE_SHIFT * 2.0 < LastBossConfig.LANE_TELEGRAPH_END,
		"pindah dua lajur (%.2f dtk) lebih cepat dari tanda bahaya tercepat (%.2f dtk)"
			% [LastBossConfig.LANE_SHIFT * 2.0, LastBossConfig.LANE_TELEGRAPH_END])
	ch.free()


## Semua tahap sinematik fase 3 berjalan: RISE -> GRIP -> PHASE3 -> FLEE -> PUTIH.
func test_defeat_cinematic() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Ukuran badan biasa diukur SEBELUM bos mati (RISE langsung membesarkannya).
	var base_scale := a.boss.rig.scale
	a.boss.hp = 1
	a.boss.hurt(999, Vector2.DOWN, 0.0)
	await sim(0.3)
	var cine := a.defeat_cinematic
	check(cine != null, "sinematik ada")
	if cine == null:
		await kill_arena(a)
		return
	check(cine.step == AmoraDefeat.Step.RISE, "mulai di tahap RISE (membesar + jadi galaksi)")
	# Tahap GRIP (tangan melingkari robot) sudah DIHAPUS; yang dicek: CUTSCENE.
	var saw_grip := false
	var saw_white := false
	var saw_phase3 := false
	var saw_flee := false
	var grew := false
	var phase3_scale := 0.0
	var saw_chase := false
	var flee_y0 := 0.0
	var flee_y1 := 0.0
	var off_lane := false
	var max_cam_gap := 0.0
	var hits := [0]
	var last_hp := [0]
	var attacks := [0]
	for i in 6000:
		await frames(1)
		if not is_instance_valid(cine):
			break
		if a.boss.rig.scale.length() > base_scale.length() * 1.5:
			grew = true
		if cine.step == AmoraDefeat.Step.VIDEO:
			saw_grip = true
		if cine.step == AmoraDefeat.Step.PHASE3:
			saw_phase3 = true
			phase3_scale = maxf(phase3_scale, a.boss.rig.scale.length() / base_scale.length())
		if cine.step == AmoraDefeat.Step.FLEE:
			var pl := a.player_actor()
			if not saw_flee:
				# Lorong harus BISA melukai: matikan kebal-tes arena.
				a.invincible = false
				flee_y0 = pl.global_position.y
				last_hp[0] = pl.hp
				if cine.chase != null:
					cine.chase.attack_started.connect(func(_l: Array) -> void: attacks[0] += 1)
			saw_flee = true
			if pl.hp < last_hp[0]:
				hits[0] += 1
			last_hp[0] = pl.hp
			if cine.chase != null and is_instance_valid(cine.chase):
				saw_chase = true
				var ch := cine.chase
				flee_y1 = pl.global_position.y
				# Bara selalu di satu lajur atau sedang pindah di antaranya.
				var lx := pl.global_position.x
				if lx < ch.lane_x(0) - 1.0 or lx > ch.lane_x(LastBossConfig.LANES - 1) + 1.0:
					off_lane = true
				var cam_dy := absf(a.camera().get_screen_center_position().y - pl.center().y)
				if ch.scrolled > 100.0:
					max_cam_gap = maxf(max_cam_gap, cam_dy)
		if cine.step == AmoraDefeat.Step.WHITE:
			saw_white = true
	check(grew, "Amora membesar (wujud Aeon mengintimidasi)")
	check(saw_grip or not ResourceLoader.exists(AmoraDefeat.VIDEO_PATH), "tahap VIDEO: animasi Amora masuk V3 diputar (atau dilewati kalau .ogv belum ada)")
	check(saw_phase3, "tahap PHASE3: wujud sejati bangkit")
	check(phase3_scale >= LastBossConfig.PHASE3_GROW * 0.9,
		"wujud fase 3 jauh lebih besar (%.1fx dari badan biasa)" % phase3_scale)
	check(saw_flee, "tahap FLEE: Bara kabur")
	check(saw_chase, "lorong kabur berlajur dibuat")
	var climbed := flee_y0 - flee_y1
	check(climbed > LastBossConfig.SCROLL_SPEED * LastBossConfig.FLEE_TIME * 0.8,
		"kamera & Bara NAIK menyusuri lorong (%.0f px)" % climbed)
	check(not off_lane, "Bara tidak pernah keluar dari lajur")
	check(max_cam_gap < 70.0, "kamera ikut naik, Bara tetap di layar (selisih maks %.0f px)" % max_cam_gap)
	check(attacks[0] >= 10, "Amora menembaki lorong (%d serangan)" % attacks[0])
	check(hits[0] >= 1 or a.chase_falls >= 1, "Bara yang DIAM di lorong terkena serangan (%d kali) — serangannya nyata" % hits[0])
	check(saw_white, "berpindah ke DIMENSI PUTIH (Bara tumbang %d kali tapi lorong tetap selesai)" % a.chase_falls)
	await kill_arena(a)


## Tangan cangkang A-Cradle: dash-tusuk aman, "parkir" dihukum.
func test_hands_numbers() -> void:
	check(LastBossConfig.HAND_DWELL > ArenaConfig.SKILL1_DASH_TIME,
		"ambang menempel (%.2f dtk) lebih lama dari dash-tusuk Bara (%.2f dtk): masuk-tusuk-keluar tetap aman"
			% [LastBossConfig.HAND_DWELL, ArenaConfig.SKILL1_DASH_TIME])
	var push := LastBossConfig.HAND_KNOCKBACK / 7.0   # knock_drag bawaan step_motion
	check(push > LastBossConfig.HAND_RANGE,
		"tamparan melempar Bara (%.0f px) keluar dari jangkauan menempel (%.0f px)"
			% [push, LastBossConfig.HAND_RANGE])


func test_hands_ignore_quick_poke() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var h := a.boss.hands_node()
	check(h != null, "tangan cangkang A-Cradle terpasang di bos")
	if h == null:
		await kill_arena(a)
		return
	a.boss.set_physics_process(false)
	var pl := a.player_actor()
	var far := a.boss.global_position + Vector2(0.0, 300.0)
	pl.global_position = far
	await sim(0.3)
	# Masuk sebentar (seperti dash-tusuk), lalu keluar lagi.
	pl.global_position = a.boss.global_position + Vector2(10.0, 10.0)
	await sim(ArenaConfig.SKILL1_DASH_TIME)
	pl.global_position = far
	await sim(0.3)
	check(not h.is_awake(), "tusukan cepat lalu keluar TIDAK membangunkan tangan")
	await kill_arena(a)


func test_hands_punish_camping() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var h := a.boss.hands_node()
	if h == null:
		check(false, "tangan ada")
		await kill_arena(a)
		return
	a.boss.set_physics_process(false)
	var pl := a.player_actor()
	# Menempel terus di badan bos.
	var woke := false
	# Array, bukan bool: lambda GDScript menangkap bool sebagai SALINAN.
	var slapped := [false]
	h.slapped.connect(func(_at: Vector2) -> void: slapped[0] = true)
	for i in 120:
		pl.global_position = a.boss.global_position + Vector2(8.0, 8.0)
		pl.velocity = Vector2.ZERO
		await sim(0.05)
		if h.is_awake():
			woke = true
		if slapped[0]:
			break
	check(woke, "menempel lama MEMBANGUNKAN tangan")
	check(slapped[0], "tangan MENAMPAR Bara yang parkir di badan bos")
	await kill_arena(a)


## Tamparan benar-benar melempar Bara jauh dari bos.
func test_hands_knockback() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var h := a.boss.hands_node()
	if h == null:
		check(false, "tangan ada")
		await kill_arena(a)
		return
	a.boss.set_physics_process(false)
	a.invincible = false
	var pl := a.player_actor()
	var hp_before := pl.hp
	for i in 200:
		if not h.is_dangerous():
			pl.global_position = a.boss.global_position + Vector2(8.0, 8.0)
			pl.velocity = Vector2.ZERO
		await sim(0.03)
		if pl.hp < hp_before:
			break
	check(pl.hp < hp_before, "tamparan melukai Bara (%d -> %d)" % [hp_before, pl.hp])
	# Setelah kena, biarkan dorongan bekerja.
	await sim(0.4)
	var d := pl.center().distance_to(a.boss.global_position)
	check(d > LastBossConfig.HAND_RANGE,
		"Bara terlempar keluar dari badan bos (%.0f px > %.0f px)" % [d, LastBossConfig.HAND_RANGE])
	await kill_arena(a)


## Bos tidak teleport di tengah tamparan (tangan menempel di badannya).
func test_hands_block_teleport() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var h := a.boss.hands_node()
	if h == null:
		check(false, "tangan ada")
		await kill_arena(a)
		return
	a.boss.set_physics_process(false)
	var pl := a.player_actor()
	for i in 200:
		pl.global_position = a.boss.global_position + Vector2(8.0, 8.0)
		pl.velocity = Vector2.ZERO
		await sim(0.03)
		if h.is_awake():
			break
	check(h.is_awake(), "tangan bangun")
	check(not a.boss.teleport_to(Vector2(200.0, 120.0)),
		"bos TIDAK bisa teleport saat tangan sedang menampar")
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


# ------------------------------------------------------------------ penyeimbangan

## Angka dasar: skill yang dulu "sia-sia" sekarang mengalahkan JALAN Bara.
func test_balance_numbers() -> void:
	var walk := ArenaConfig.PLAYER_MAX_SPEED
	check(LastBossConfig.EYE_ORB_SPEED > walk,
		"bola mata (%.0f) lebih cepat dari jalan Bara (%.0f): lari lurus tersusul" % [LastBossConfig.EYE_ORB_SPEED, walk])
	check(LastBossConfig.EYE_ORB_TURN < 2.0, "belokan bola tumpul (%.1f rad/dtk): dash menyamping masih lolos" % LastBossConfig.EYE_ORB_TURN)
	check(LastBossConfig.PORTAL_PULL_SPEED > walk,
		"tarikan portal di tengah (%.0f) > jalan Bara: dekat tengah harus dash" % LastBossConfig.PORTAL_PULL_SPEED)
	var edge := LastBossConfig.PORTAL_PULL_SPEED * LastBossConfig.PORTAL_PULL_EDGE
	check(edge < walk, "tarikan di tepi (%.0f) < jalan Bara: reaksi cepat = lolos" % edge)
	check(LastBossConfig.PORTAL_MIN_PLAYER_DIST < LastBossConfig.PORTAL_PULL_RADIUS,
		"portal boleh lahir DI DALAM jangkauan sedotannya sendiri (%.0f < %.0f)" % [LastBossConfig.PORTAL_MIN_PLAYER_DIST, LastBossConfig.PORTAL_PULL_RADIUS])


## Portal yang dibidik muncul cukup dekat untuk menyedot, tapi tidak tepat di Bara.
func test_portal_aimed() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var pc := a.player_actor().center()
	var near := 0
	var too_close := 0
	for i in 40:
		var at: Vector2 = a.boss._pick_portal_spot([], true)
		var d := at.distance_to(pc)
		if d <= LastBossConfig.PORTAL_PULL_RADIUS:
			near += 1
		if d < LastBossConfig.PORTAL_MIN_PLAYER_DIST - 0.5:
			too_close += 1
	check(near >= 30, "portal dibidik lahir dalam jangkauan sedotan (%d dari 40)" % near)
	check(too_close == 0, "portal tidak pernah lahir tepat di atas Bara (%d terlalu dekat)" % too_close)
	await kill_arena(a)


## Bara yang DIAM di tepi jangkauan portal tertangkap (dulu tidak mungkin).
func test_portal_catches_idle() -> void:
	var a := await make_arena()
	await enter_fight(a)
	a.boss.set_physics_process(false)
	var pl := a.player_actor()
	var p := LastBossPortal.make(pl.center() + Vector2(LastBossConfig.PORTAL_MIN_PLAYER_DIST, 0.0))
	p.arena = a
	p.boss = a.boss
	a.actors_layer().add_child(p)
	var caught := false
	for i in 50:
		await sim(0.1)
		if a.is_player_rooted():
			caught = true
			break
	check(caught, "Bara yang diam di dekat portal TERSEDOT (portal tidak lagi sia-sia)")
	await kill_arena(a)


# ------------------------------------------------------------------ marah + planet

func test_enrage_spam() -> void:
	var a := await make_arena()
	await enter_fight(a)
	check(LastBossConfig.IDLE_MAX * LastBossConfig.IDLE_ENRAGED_MULT < 1.6,
		"jeda antar skill saat marah pendek (maks %.1f dtk): spam" % (LastBossConfig.IDLE_MAX * LastBossConfig.IDLE_ENRAGED_MULT))
	var b := a.boss
	b.hp = int(b.max_hp * LastBossConfig.ENRAGE_HP_RATIO) - 1
	var saw_planet := false
	for i in 100:
		await sim(0.1)
		if b.current_skill == &"planet":
			saw_planet = true
			break
	check(b.is_enraged(), "bos marah di bawah %d%% HP" % int(LastBossConfig.ENRAGE_HP_RATIO * 100))
	check(saw_planet, "PLANET RAKSASA keluar sebagai pembuka kemarahan")
	# Biarkan pertarungan berjalan: planet hanya sekali, skill lain menyusul cepat.
	await sim(16.0)
	check(int(b.skill_counts[&"planet"]) == 1, "planet raksasa hanya SEKALI (dipakai %d)" % int(b.skill_counts[&"planet"]))
	# "Spam" = jeda IDLE antar skill pendek (skillnya sendiri bisa lama, mis.
	# petir 8 gelombang ~7 dtk, jadi yang diukur jedanya, bukan jumlah skill).
	var longest_idle := 0.0
	var idle_t := 0.0
	var gaps := 0
	var was_idle := false
	for i in 400:
		await sim(0.05)
		var idle := b.phase == LastBoss.Phase.IDLE
		if idle:
			idle_t += 0.05
		elif was_idle:
			longest_idle = maxf(longest_idle, idle_t)
			gaps += 1
			idle_t = 0.0
		was_idle = idle
	check(gaps >= 2, "saat marah bos terus memakai skill (%d jeda terukur)" % gaps)
	check(longest_idle < 2.0, "jeda idle terlama saat marah %.1f dtk (< 2 dtk = spam)" % longest_idle)
	await kill_arena(a)


## Hitung berapa kali Bara tumbang. Mode cerita (GameState.story_mode) membuat
## Reyhan langsung membangkitkan Bara, jadi is_alive() setelahnya tidak bisa
## dipakai — yang dicek adalah sinyal `died`.
var _deaths := 0


func _count_death(_actor: ArenaActor) -> void:
	_deaths += 1


## Arena yang BISA melukai Bara (tes lain memakai invincible), bos dibekukan.
func make_lethal_arena() -> LastBossArena:
	var a := await make_arena()
	a.invincible = false
	await enter_fight(a)
	a.boss.set_physics_process(false)
	for h in a.actors_layer().get_children():
		if h is LastBossHazard:
			(h as LastBossHazard).fizzle(0.01)
	await frames(2)
	_deaths = 0
	a.player_actor().died.connect(_count_death)
	return a


func spawn_planet(a: LastBossArena, at: Vector2) -> LastBossPlanet:
	var p := LastBossPlanet.make(at, 0)
	p.arena = a
	p.boss = a.boss
	a.actors_layer().add_child(p)
	return p


func wait_blast(p: LastBossPlanet) -> void:
	for i in 80:
		await sim(0.1)
		if not is_instance_valid(p) or p.has_blasted():
			break
	await frames(3)


func test_planet_kills_idle() -> void:
	var a := await make_lethal_arena()
	var pl := a.player_actor()
	var p := spawn_planet(a, pl.center())
	await wait_blast(p)
	check(_deaths >= 1, "Bara yang DIAM di bawah planet raksasa TUMBANG")
	await kill_arena(a)


## Penyeimbangan 5 Des 2026: JALAN saja dari pusat TIDAK cukup lagi (dulu cukup =
## terlalu mudah). Harus DASH keluar. Bara jalan + satu dash = selamat.
func test_planet_escape_by_running() -> void:
	var a := await make_lethal_arena()
	var pl := a.player_actor()
	var p := spawn_planet(a, pl.center())
	for i in 60:
		await sim(0.05)
		if p.is_locked():
			break
	var lock_at := p.target
	var walk_only := lock_at.x - ArenaConfig.PLAYER_MAX_SPEED * LastBossConfig.PLANET_LOCK
	check(lock_at.x - walk_only < LastBossConfig.PLANET_KILL_RADIUS,
		"JALAN saja selama waktu terkunci (%.0f px) TIDAK cukup keluar zona mati (%.0f px): harus dash"
			% [lock_at.x - walk_only, LastBossConfig.PLANET_KILL_RADIUS])
	# Jalan + satu dash di awal (330 px/dtk x 0,26 dtk).
	var t := 0.0
	var dash_left := ArenaConfig.SKILL1_DASH_TIME
	while is_instance_valid(p) and not p.has_blasted() and t < 5.0:
		var step := 1.0 / float(Engine.physics_ticks_per_second)
		var spd := ArenaConfig.SKILL1_DASH_SPEED if dash_left > 0.0 else ArenaConfig.PLAYER_MAX_SPEED
		dash_left -= step
		pl.global_position += Vector2(-1.0, 0.0) * spd * step
		await get_tree().physics_frame
		t += step
	await frames(3)
	var d := pl.center().distance_to(lock_at)
	check(d > LastBossConfig.PLANET_KILL_RADIUS,
		"jalan + DASH keluar zona mematikan (%.0f > %.0f px)" % [d, LastBossConfig.PLANET_KILL_RADIUS])
	check(_deaths == 0, "Bara yang DASH menjauh SELAMAT dari ledakan inti (HP %d)" % pl.hp)
	await kill_arena(a)


## Gelombang susulan memuai keluar setelah ledakan inti.
func test_planet_waves() -> void:
	var a := await make_lethal_arena()
	var pl := a.player_actor()
	# Bara berdiri di zona luar (selamat dari inti, tapi di jalur gelombang).
	# Aura MENGIKUTI Bara selama membidik, jadi Bara dipindah setelah terkunci.
	var p := spawn_planet(a, pl.center())
	for i in 80:
		await sim(0.05)
		if p.is_locked():
			break
	pl.global_position += Vector2(LastBossConfig.PLANET_KILL_RADIUS + 30.0, 0.0)
	var hp_before := pl.hp
	var saw_wave := false
	for i in 200:
		pl.velocity = Vector2.ZERO
		await sim(0.05)
		if not is_instance_valid(p):
			break
		if p.wave_radius() > 0.0:
			saw_wave = true
		if p.waves_done() >= LastBossConfig.PLANET_WAVES:
			break
	check(saw_wave, "gelombang susulan memuai keluar setelah ledakan")
	check(_deaths == 0, "Bara di zona luar TIDAK mati (gelombang tidak mematikan)")
	check(pl.hp < hp_before, "berdiri diam di zona luar tetap terluka (%d -> %d)" % [hp_before, pl.hp])
	await kill_arena(a)


## Dash (kebal sesaat) di pusat TIDAK menyelamatkan: yang menyelamatkan JARAK.
func test_planet_dash_no_save() -> void:
	var a := await make_lethal_arena()
	var pl := a.player_actor()
	var p := spawn_planet(a, pl.center())
	for i in 100:
		await sim(0.05)
		if is_instance_valid(p) and p.step == LastBossPlanet.Step.CHARGE \
				and p._t > LastBossConfig.PLANET_FALL - 0.2:
			break
	pl.grant_invuln(0.6)
	await wait_blast(p)
	check(_deaths >= 1, "kebal dash di pusat ledakan TIDAK menyelamatkan (harus menjauh)")
	await kill_arena(a)


## Guard (tangkis) di pusat juga TIDAK menyelamatkan.
func test_planet_guard_no_save() -> void:
	var dealt := int(round(LastBossConfig.PLANET_KILL_DAMAGE * ArenaConfig.GUARD_DAMAGE_TAKEN))
	check(dealt >= ArenaConfig.PLAYER_MAX_HP,
		"guard di zona mematikan tetap tumbang (%d damage >= HP %d)" % [dealt, ArenaConfig.PLAYER_MAX_HP])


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


# ------------------------------------------------------------------ kesulitan 5 Des 2026: nova, kombo, buta

## LASER SUPER NOVA: tiang raksasa dari lantai ke langit, SANGAT lebar,
## menembus dash, tapi selalu ada celah aman yang terjangkau.
func test_nova_numbers() -> void:
	check(LastBossConfig.NOVA_HALF_WIDTH >= 40.0,
		"tiang nova SANGAT BESAR (%.0f px lebar, layar 320 px)" % (LastBossConfig.NOVA_HALF_WIDTH * 2.0))
	var walk := ArenaConfig.PLAYER_MAX_SPEED * LastBossConfig.NOVA_TELEGRAPH
	check(walk > LastBossConfig.NOVA_SAFE_REACH,
		"celah terjauh (%.0f px) bisa dicapai dengan JALAN selama tanda (%.0f px)"
			% [LastBossConfig.NOVA_SAFE_REACH, walk])
	check(LastBossConfig.NOVA_SAFE_GAP > ArenaConfig.PLAYER_RADIUS * 2.0,
		"celah aman lebih lebar dari badan Bara (%.0f > %.0f px)"
			% [LastBossConfig.NOVA_SAFE_GAP, ArenaConfig.PLAYER_RADIUS * 2.0])


## Jalur diacak TAPI selalu menyisakan celah aman terjangkau (200 undian).
func test_nova_lanes_fair() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var worst := 0.0
	var bad := 0
	for i in 200:
		var px := a.boss.rng().randf_range(20.0, ArenaConfig.ARENA_SIZE.x - 20.0)
		var lanes := a.boss.plan_nova_lanes(px, LastBossConfig.NOVA_PILLARS_ENRAGED)
		var safe := LastBoss.nova_safe_spot(lanes, px)
		if safe == INF:
			bad += 1
		else:
			worst = maxf(worst, absf(safe - px))
	check(bad == 0, "200 undian jalur nova: SEMUA punya celah aman (%d gagal)" % bad)
	check(worst <= LastBossConfig.NOVA_SAFE_REACH + 0.01,
		"celah terjauh dari Bara %.0f px (<= %.0f px, terjangkau dengan jalan)"
			% [worst, LastBossConfig.NOVA_SAFE_REACH])
	await kill_arena(a)


## Tiang nova benar-benar meletus, melukai yang berdiri di jalurnya, dan
## TIDAK melukai yang berdiri di celah. Langit juga menggelap.
func test_nova_pillars() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var peak := await force_skill_class(a, &"nova", LastBossNova)
	check(peak > 0, "tiang LASER SUPER NOVA muncul (puncak %d)" % peak)
	check(peak >= 2, "beberapa tiang sekaligus (puncak %d)" % peak)
	await kill_arena(a)


func test_nova_hits_and_spares() -> void:
	var a := await make_lethal_arena()
	var pl := a.player_actor()
	# Di dalam jalur -> kena.
	var n := LastBossNova.make(pl.center().x, 0.25, 1)
	n.arena = a
	n.boss = a.boss
	a.actors_layer().add_child(n)
	var hp_before := pl.hp
	pl.grant_invuln(5.0)   # dash/kebal TIDAK boleh menyelamatkan
	for i in 80:
		await sim(0.05)
		if not is_instance_valid(n) or pl.hp < hp_before:
			break
	check(pl.hp < hp_before, "tiang nova melukai Bara di jalurnya MESKIPUN kebal/dash (%d -> %d)" % [hp_before, pl.hp])
	await frames(3)
	# Di celah -> aman.
	pl.hp = pl.max_hp
	var safe_x := pl.center().x + LastBossConfig.NOVA_HALF_WIDTH + LastBossConfig.NOVA_SAFE_GAP
	var n2 := LastBossNova.make(pl.center().x, 0.25, 2)
	n2.arena = a
	n2.boss = a.boss
	a.actors_layer().add_child(n2)
	pl.global_position.x = safe_x
	var hp2 := pl.hp
	for i in 80:
		pl.global_position.x = safe_x
		await sim(0.05)
		if not is_instance_valid(n2):
			break
	check(pl.hp == hp2, "Bara yang berdiri di CELAH tidak terluka (HP %d)" % pl.hp)
	await kill_arena(a)


func test_nova_dims_world() -> void:
	var a := await make_arena()
	await enter_fight(a)
	check(a.world_dim() <= 0.01, "langit normal sebelum nova")
	for i in 120:
		if a.boss.use_skill(&"nova"):
			break
		await sim(0.1)
	var dim := 0.0
	for i in 60:
		await sim(0.1)
		dim = maxf(dim, a.world_dim())
		if dim > 0.1:
			break
	check(dim > 0.1, "langit MENGGELAP saat LASER SUPER NOVA (%.2f)" % dim)
	await kill_arena(a)


## Hitam-putih MENYEBAR bundar dari tengah, menutupi UI, dan tiap tiang
## MENYOBEK layar dulu sebelum meletus (permintaan pemilik 6 Des 2026).
func test_nova_gray_spreads_and_tears() -> void:
	check(LastBossConfig.NOVA_TEAR_TIME < LastBossConfig.NOVA_TELEGRAPH_ENRAGED * 0.9,
		"sobekan mulai SETELAH tanda terbaca (%.2f < %.2f dtk)"
			% [LastBossConfig.NOVA_TEAR_TIME, LastBossConfig.NOVA_TELEGRAPH_ENRAGED])
	var a := await make_arena()
	await enter_fight(a)
	check(a.screen_fx.TOP_LAYER > a.ui_layer().layer, "hitam-putih DI ATAS HUD (UI ikut hitam-putih)")
	a.set_gray(1.0, 4.0, 0.5)
	await frames(2)
	var s0 := a.screen_fx.gray_spread()
	check(s0 < 0.3, "hitam-putih mulai dari TENGAH, belum penuh (%.2f)" % s0)
	await sim(0.7)
	check(a.screen_fx.gray_spread() >= 0.99, "lingkaran hitam-putih menyebar ke SELURUH layar")
	var n := LastBossNova.make(400.0, 1.0, 3)
	n.arena = a
	n.boss = a.boss
	n.last_wave = true
	a.actors_layer().add_child(n)
	await sim(0.3)
	check(n.tear_open() <= 0.0, "belum robek di awal tanda")
	var saw_tear := false
	var torn_before_rise := false
	for i in 60:
		await sim(0.02)
		if not is_instance_valid(n):
			break
		if a.screen_fx.tear_count() > 0:
			saw_tear = true
		if n.step == LastBossNova.Step.TELEGRAPH and n.tear_open() > 0.5:
			torn_before_rise = true
		if n.step != LastBossNova.Step.TELEGRAPH:
			break
	check(saw_tear, "tiang MENYOBEK layar hitam-putih")
	check(torn_before_rise, "sobekan terbuka SEBELUM ledakannya muncul")
	await sim(1.0)
	check(a.gray_amount() < 0.05, "warna kembali setelah tiang gelombang terakhir meletus")
	await kill_arena(a)


## KOMBO: MATA & PORTAL punya peluang memanggil skill lain BERSAMAAN.
func test_combo_numbers() -> void:
	check(absf(LastBossConfig.COMBO_CHANCE - 0.4) < 0.001,
		"peluang kombo 40%% (sekarang %.0f%%)" % (LastBossConfig.COMBO_CHANCE * 100.0))
	check(LastBossConfig.COMBO_TRIGGERS.has(&"eye") and LastBossConfig.COMBO_TRIGGERS.has(&"portal"),
		"pemicu kombo = JURUS MATA dan PORTAL")
	for s: StringName in LastBossConfig.COMBO_POOL:
		check(s != &"sweep" and s != &"planet",
			"kombo tidak memakai skill yang memindahkan bos (%s)" % s)
	check(not LastBossConfig.COMBO_POOL.has(&"nova"),
		"SUPER NOVA hanya keluar SENDIRIAN (tidak bisa disummon mata/portal)")


## force_combo = 1 -> skill kedua benar-benar berjalan bersamaan.
func test_combo_runs_together() -> void:
	var a := await make_arena()
	await enter_fight(a)
	a.boss.force_combo = 1
	var saw := &""
	for i in 120:
		if a.boss.use_skill(&"eye"):
			break
		await sim(0.1)
	for i in 120:
		await sim(0.05)
		if a.boss.combo_skill != &"":
			saw = a.boss.combo_skill
			break
	check(saw != &"", "kombo berjalan bersamaan dengan JURUS MATA (partner: %s)" % saw)
	check(a.boss.current_skill == &"eye", "skill utama tetap JURUS MATA (kombo tidak mengambil alih)")
	check(a.boss.combo_count >= 1, "kombo tercatat (%d)" % a.boss.combo_count)
	# Portal juga memicu.
	a.boss.combo_skill = &""
	await kill_arena(a)


func test_combo_from_portal() -> void:
	var a := await make_arena()
	await enter_fight(a)
	a.boss.force_combo = 1
	for i in 200:
		if a.boss.use_skill(&"portal"):
			break
		await sim(0.1)
	var saw := false
	for i in 150:
		await sim(0.05)
		if a.boss.combo_skill != &"":
			saw = true
			break
	check(saw, "PORTAL juga bisa memanggil skill lain bersamaan")
	# force_combo = 0 -> tidak pernah kombo.
	a.boss.force_combo = 0
	await kill_arena(a)


## BUTA lebih gelap + efek LAMBAT.
func test_blind_harder() -> void:
	check(LastBossConfig.BLIND_RADIUS < 26.0,
		"lubang pandangan lebih kecil (%.0f < 26 px)" % LastBossConfig.BLIND_RADIUS)
	check(LastBossConfig.BLIND_DARKNESS >= 1.0, "di luar lubang HITAM TOTAL")
	check(LastBossConfig.BLIND_INNER_DIM > 0.0, "lubang pandangan pun ikut diredupkan")
	check(LastBossConfig.BLIND_SLOW_MULT < 1.0, "kena bola mata = LAMBAT (x%.2f)" % LastBossConfig.BLIND_SLOW_MULT)
	var a := await make_arena()
	await enter_fight(a)
	a.boss.set_physics_process(false)
	for h in a.actors_layer().get_children():
		if h is LastBossEyeOrb:
			(h as LastBossEyeOrb).fizzle(0.01)
	await frames(2)
	a.clear_blind()
	await frames(2)
	var pl := a.player_actor()
	check(is_equal_approx(pl.move_speed_mult(), 1.0), "kecepatan normal sebelum kena")
	a.blind_player(LastBossConfig.BLIND_TIME)
	check(a.is_player_slowed(), "kena bola mata -> status LAMBAT aktif")
	check(pl.move_speed_mult() < 1.0, "gerak Bara benar-benar melambat (x%.2f)" % pl.move_speed_mult())
	await sim(LastBossConfig.BLIND_SLOW_TIME + 0.4)
	check(not a.is_player_slowed(), "lambat hilang sendiri setelah %.1f dtk" % LastBossConfig.BLIND_SLOW_TIME)
	await kill_arena(a)


func angle_diff(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


# ------------------------------------------------------------------ pilih mode / UI / glow / tangan

## Panel PILIH MODE muncul dulu, dunia beku, bos belum lahir; memilih = mulai.
func test_mode_panel() -> void:
	var a := await make_arena(1234, LastBossArena.DefeatMode.ASK)
	await sim(0.5)
	check(a.mode_panel != null and is_instance_valid(a.mode_panel),
		"panel PILIH MODE muncul sebelum bertarung")
	check(a.boss == null, "bos belum lahir sebelum mode dipilih")
	check(a.time_scale == 0.0, "dunia beku selama panel terbuka")
	if a.mode_panel != null:
		a.mode_panel._pick(0)   # ULANG DARI AWAL
	await frames(3)
	check(a.defeat_mode == LastBossArena.DefeatMode.RESTART, "kartu 1 = ULANG DARI AWAL")
	check(a.boss != null and is_instance_valid(a.boss), "setelah memilih, bos lahir & pertarungan mulai")
	check(not a.paused, "dunia berjalan lagi setelah memilih")
	await kill_arena(a)


func _kill_player(a: LastBossArena) -> void:
	var pl := a.player_actor() as ArenaPlayer
	pl.hurt(9999, Vector2.DOWN, 0.0)


## TETAP BANGKIT: Bara tumbang -> bangkit, HP bos TIDAK pulih, pertarungan lanjut.
func test_mode_respawn() -> void:
	var a := await make_arena(1234, LastBossArena.DefeatMode.RESPAWN)
	a.invincible = false
	await enter_fight(a)
	a.boss.set_physics_process(false)
	a.boss.hp = 600
	_kill_player(a)
	await sim(2.0)
	var pl := a.player_actor()
	check(pl.is_alive() and pl.hp == pl.max_hp, "TETAP BANGKIT: Bara bangkit dengan HP penuh")
	check(a.boss.hp == 600, "TETAP BANGKIT: HP Amora tidak pulih (%d)" % a.boss.hp)
	check(a.state == BattleArena.State.FIGHT, "TETAP BANGKIT: pertarungan jalan terus")
	check(a.respawns == 1, "tercatat 1 kali bangkit")
	await kill_arena(a)


## ULANG DARI AWAL: Bara tumbang -> KALAH, lalu Amora baru dengan HP PENUH.
func test_mode_restart() -> void:
	var a := await make_arena(1234, LastBossArena.DefeatMode.RESTART)
	a.invincible = false
	var finished := [false]
	a.battle_finished.connect(func(_r: Dictionary) -> void: finished[0] = true)
	await enter_fight(a)
	var old_boss := a.boss
	old_boss.hp = 300
	_kill_player(a)
	await frames(3)
	check(a.state == BattleArena.State.LOSE, "ULANG DARI AWAL: Bara tumbang = layar KALAH")
	await sim(LastBossArena.RESTART_DELAY * a.pace + 0.5)
	await enter_fight(a)
	check(a.restarts == 1, "pertarungan diulang sekali")
	check(a.boss != null and is_instance_valid(a.boss) and a.boss != old_boss, "Amora baru lahir")
	check(a.boss != null and a.boss.hp == a.boss.max_hp, "Amora mulai lagi dengan HP PENUH")
	var pl := a.player_actor()
	check(pl.is_alive() and pl.hp == pl.max_hp, "Bara mulai lagi dengan HP penuh")
	check(pl.global_position.distance_to(LastBossArena.PLAYER_START) < 30.0, "Bara kembali ke titik awal")
	check(a.state == BattleArena.State.FIGHT, "bertarung lagi")
	check(not finished[0], "battle_finished TIDAK dikirim saat mengulang (pemanggil tetap menunggu)")
	check(not is_instance_valid(old_boss) or old_boss.is_queued_for_deletion(), "bos lama dibuang")
	await kill_arena(a)


## UI pertarungan sama dengan pertarungan awal: turunan BossHud, HUD lama tersembunyi.
func test_battle_ui() -> void:
	var a := await make_arena()
	await enter_fight(a)
	var hud: LastBossHud = null
	var old: ArenaHud = null
	for c in a.ui_layer().get_children():
		if c is LastBossHud:
			hud = c
		elif c is ArenaHud:
			old = c
	check(hud != null and hud is BossHud, "HUD bos terakhir = BossHud (UI sama dengan pertarungan awal)")
	check(old != null and not old.visible, "HUD lama battle-new disembunyikan")
	check(hud != null and hud.last_boss == a.boss, "bar HP membaca Amora")
	a.boss.use_skill(&"eye")
	await sim(0.3)
	check(hud != null and hud._move_labels().size() == 1 and hud._move_labels()[0] == "JURUS MATA",
		"nama skill Amora tampil di HUD")
	await kill_arena(a)


## Yang menyala hanya serangan: badan Bara & Amora dijepit, ambang glow 1.0.
func test_glow_only_attacks() -> void:
	var a := await make_arena()
	await enter_fight(a)
	check(LastBossBloom.GLOW_THRESHOLD >= 1.0, "ambang glow >= 1.0 (sprite biasa tidak menyala)")
	check(LastBossBloom.GLOW_BLOOM == 0.0, "glow_bloom 0 (kalau tidak, seluruh layar ikut berpendar)")
	check(LastBossShade.is_no_glow(a.player_actor().rig.sprite()), "badan Bara tidak menyala")
	check(LastBossShade.is_no_glow(a.boss.rig.sprite()), "badan Amora tidak menyala")
	a.boss.use_skill(&"eye")
	var bright := false
	for i in 40:
		await sim(0.1)
		for h in hazards_of(a, LastBossEyeOrb):
			if (h as CanvasItem).self_modulate.r > 1.0:
				bright = true
		if bright:
			break
	check(bright, "serangan bos tetap menyala (self_modulate > 1)")
	await kill_arena(a)


## Tangan A-Cradle menjangkau lebih jauh, tapi dash-tusuk tetap aman.
func test_hand_reach() -> void:
	check(LastBossConfig.HAND_RANGE > 46.0, "jangkauan menempel lebih jauh dari dulu (%.0f > 46 px)" % LastBossConfig.HAND_RANGE)
	var reach := LastBossConfig.HAND_READY_DIST + LastBossConfig.HAND_PULL + LastBossConfig.HAND_HIT_RADIUS
	check(reach > 66.0 + 26.0, "jangkauan tamparan lebih jauh dari dulu (%.0f > 92 px)" % reach)
	check(LastBossConfig.HAND_ARM_SEGMENT * 2.0 >= LastBossConfig.HAND_READY_DIST + LastBossConfig.HAND_PULL,
		"lengan cukup panjang untuk telapak di jangkauan terjauh")
	check(LastBossConfig.HAND_KNOCKBACK / 7.0 > LastBossConfig.HAND_RANGE,
		"tamparan masih melempar Bara keluar jangkauan")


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

## KOMBO (laser tegak + pita mendatar): selalu ada petak aman dalam jangkauan Bara.
func test_chase_combo_fair() -> void:
	var ch := LastBossChase.make(null, null, 91)
	var fair := true
	for trial in 3000:
		var l := trial % LastBossConfig.LANES
		var r := (trial / LastBossConfig.LANES) % LastBossConfig.ROWS
		var plan: Dictionary = ch.plan_combo(l, r)
		if not LastBossChase.combo_safe_exists(l, r, plan["lanes"], plan["rows"]):
			fair = false
	check(fair, "3000 kombo acak: SELALU ada petak aman (lajur & baris kosong) dalam jangkauan")
	ch.free()


## PAPAN CATUR: satu langkah lurus ke petak tetangga SELALU pindah paritas
## (aman), dan di tiap petak ada tetangga lurus yang valid.
func test_chase_cells_fair() -> void:
	var ok := true
	for parity in 2:
		for l in LastBossConfig.LANES:
			for r in LastBossConfig.ROWS:
				var danger := (l + r) % 2 == parity
				if not danger:
					continue
				var has_safe_step := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nl: int = l + d.x
					var nr: int = r + d.y
					if nl < 0 or nl >= LastBossConfig.LANES or nr < 0 or nr >= LastBossConfig.ROWS:
						continue
					if (nl + nr) % 2 != parity:
						has_safe_step = true
				if not has_safe_step:
					ok = false
	check(ok, "papan catur: dari petak bahaya mana pun ada SATU langkah ke petak aman")
	check(LastBossConfig.LANE_SHIFT < LastBossConfig.LANE_TELEGRAPH_END + 0.2,
		"satu langkah (%.2f dtk) muat dalam tanda papan catur (%.2f dtk)"
			% [LastBossConfig.LANE_SHIFT, LastBossConfig.LANE_TELEGRAPH_END + 0.2])


## Laser lorong HITAM: memakai shader gelap (blend_mix), bukan aditif.
func test_chase_laser_dark() -> void:
	var beam := LastBossShade.laser(100.0, 40.0, 2, true)
	var sh := (beam.material as ShaderMaterial).shader
	check(sh != null and sh.resource_path.ends_with("amora_laser_dark.gdshader"),
		"laser lorong memakai shader hitam")
	check(sh != null and sh.code.find("render_mode blend_mix") >= 0 and sh.code.find("render_mode blend_add") < 0,
		"laser hitam memakai blend_mix, bukan aditif (hitam tak bisa digambar aditif)")
	beam.free()
