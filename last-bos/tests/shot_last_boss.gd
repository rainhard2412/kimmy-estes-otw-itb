extends Node
## Ambil foto layar Bos Terakhir pada momen-momen penting (untuk pemeriksaan
## mata, bukan aset game).
##   godot --path . res://last-bos/tests/ShotLastBoss.tscn
## Hasil: last-bos/tests/_shots/*.png

const ArenaScene := preload("res://last-bos/LastBossArena.tscn")

var arena: LastBossArena = null
var boss: LastBoss = null


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	arena = ArenaScene.instantiate()
	arena.rng_seed = 20261202
	arena.invincible = true
	arena.defeat_mode = LastBossArena.DefeatMode.RESPAWN
	add_child(arena)
	await get_tree().physics_frame
	boss = arena.boss

	await shoot("1_masuk", 0.7)
	await shoot("2_idle", 2.2)
	# Batu planet sedang terbang.
	boss._rock_left = 0.0
	await shoot("3_batu_planet", 0.45)

	# Skill MATA: partikel merah mengitari Amora lalu masuk ke mata, baru bola.
	await use(&"eye")
	await shoot("4_mata_ancang", LastBossConfig.SKILL_WINDUP + LastBossConfig.EYE_CHARGE_TIME * 0.5)
	await shoot("5_mata_bola", 1.0)
	await shoot("6_mata_mengejar", 1.4)
	# Buta: paksa supaya terlihat di foto.
	arena.blind_player(LastBossConfig.BLIND_TIME)
	await shoot("7_buta", 0.5)
	arena.clear_blind()
	await wait(1.0)

	# Skill PORTAL.
	await use(&"portal")
	arena.clear_blind()
	await shoot("8_portal_muncul", 1.0)
	arena.clear_blind()
	await shoot("9_portal_aktif", 1.2)
	# Tersedot: taruh Bara di portal terdekat.
	var p := nearest_portal()
	if p != null:
		arena.clear_blind()
		arena.capture_player(p.global_position, LastBossConfig.ROOT_TIME)
		await shoot("10_tersedot", 0.4)
		arena.release_player()
	await wait(3.0)

	# Skill PETIR: tanda, lalu sambaran.
	arena.clear_blind()
	await use(&"lightning")
	arena.clear_blind()
	await shoot("11a_petir_pratanda", LastBossConfig.SKILL_WINDUP + LastBossConfig.LIGHTNING_CHARGE_TIME * 0.5)
	await shoot("11_petir_tanda", LastBossConfig.LIGHTNING_CHARGE_TIME * 0.5 + 0.6)
	await shoot("12_petir_sambar", 0.45)
	await shoot("13_petir_lagi", 1.0)

	# Skill baru: LASER PAMUNGKAS (berputar).
	await use(&"sweep")
	await shoot("16_laser_isi", LastBossConfig.SKILL_WINDUP + LastBossConfig.TELEPORT_VANISH
		+ LastBossConfig.TELEPORT_GONE + LastBossConfig.TELEPORT_APPEAR + 0.6)
	await shoot("17_laser_putar", LastBossConfig.ULT_CHARGE + 0.5)

	# Skill baru: MATA RAKSASA.
	await use(&"bigeye")
	await shoot("18_mata_raksasa", LastBossConfig.SKILL_WINDUP + LastBossConfig.BIGEYE_OPEN + 0.5)
	await shoot("19_mata_kunci", LastBossConfig.BIGEYE_TRACK - 0.4)

	# LUBANG HITAM: Amora lenyap masuk lubang, lubang muncul (map tertekuk),
	# Amora muncul lagi, laser menembak (jumpscare).
	await use(&"blackhole")
	await shoot("20a_lubang_amora_lenyap", LastBossConfig.SKILL_WINDUP + LastBossConfig.BH_HIDE_TIME * 0.6)
	await shoot("20_lubang_bidik", LastBossConfig.BH_HIDE_TIME * 0.4 + LastBossConfig.BH_OPEN + 0.5)
	await shoot("20b_lubang_laser", 0.45)

	# SUPER NOVA: layar hitam-putih + indikator, lalu tiang naik & warna kembali.
	await wait_idle()
	await use(&"nova")
	await shoot("hard_0_nova_hitamputih", LastBossConfig.SKILL_WINDUP + LastBossConfig.NOVA_GRAY_IN + 0.5)
	await shoot("hard_1_nova_naik", LastBossConfig.NOVA_TELEGRAPH)

	# Teleport: tangkap momen lenyap & muncul.
	await wait_idle()
	boss.teleport_to(Vector2(480.0, 140.0))
	await shoot("21_teleport_lenyap", LastBossConfig.TELEPORT_VANISH * 0.6)
	await shoot("22_teleport_muncul", LastBossConfig.TELEPORT_GONE + LastBossConfig.TELEPORT_APPEAR * 0.4)

	# Marah (HP < 40%) -> langsung PLANET RAKSASA sebagai pembuka kemarahan.
	boss.hp = int(boss.max_hp * 0.3)
	await shoot("14_marah", 1.2)
	var planet := await wait_planet()
	await shoot_at_step("24_aura_kunci", planet, LastBossPlanet.Step.LOCK, 0.4)
	await shoot_at_step("25_aura_isi", planet, LastBossPlanet.Step.CHARGE, 0.55)
	await shoot_at_step("26_aura_ledak", planet, LastBossPlanet.Step.BLAST, 0.12)
	await shoot("26b_aura_gelombang", 0.25)

	# TANGAN CANGKANG A-CRADLE: Bara "parkir" di badan bos -> tangan menampar.
	# Bos dibekukan (tangan tetap berjalan sendiri) supaya tidak teleport / memakai
	# skill di tengah foto.
	await wait_idle()
	for h in arena.actors_layer().get_children():
		if h is LastBossHazard:
			(h as LastBossHazard).fizzle(0.01)
	boss.set_physics_process(false)
	var hands := boss.hands_node()
	if hands != null:
		var pl := arena.player_actor()
		# Tahan Bara menempel sampai tangan bangun.
		for i in 400:
			pl.global_position = boss.global_position + Vector2(10.0, 12.0)
			pl.velocity = Vector2.ZERO
			await get_tree().physics_frame
			if hands.is_awake():
				break
		await shoot("27_tangan_ancang", LastBossConfig.HAND_WAKE + 0.25)
		for i in 200:
			await get_tree().physics_frame
			if hands.is_dangerous():
				break
		await shoot("28_tangan_tampar", 0.08)
		await wait(1.5)
	boss.set_physics_process(true)

	# Tumbang -> FASE 3: wujud sejati bangkit, lalu Bara kabur.
	boss.hurt(9999, Vector2.DOWN, 0.0)
	await shoot("15_tumbang", 1.0)
	var cine := arena.defeat_cinematic
	if cine != null:
		await shoot_at_cine("29_fase3_bangkit", cine, AmoraDefeat.Step.PHASE3,
			AmoraDefeat.PHASE3_TIME * 0.85)
		await shoot_at_cine("29a_cutscene_gambar", cine, AmoraDefeat.Step.CUTSCENE, AmoraCutscene.SHOW_TIME * 0.9)
		await shoot("29b_cutscene_cahaya", AmoraCutscene.SHOW_TIME * 0.1 + AmoraCutscene.SPARK_TIME * 0.8)
		await shoot("29c_cutscene_membesar", AmoraCutscene.SPARK_TIME * 0.2 + AmoraCutscene.GROW_TIME * 0.5)
		await shoot_at_cine("30_bara_kabur", cine, AmoraDefeat.Step.FLEE, 0.6)
		# Lorong: foto tiap jenis serangan saat tanda bahaya & saat menyerang.
		var got := {}
		for i in 60 * 60:
			await get_tree().physics_frame
			if cine.step != AmoraDefeat.Step.FLEE or cine.chase == null:
				break
			for s in cine.chase.strikes():
				if not is_instance_valid(s):
					continue
				var kname: String = ["laser", "aura", "dinding", "baris", "catur"][s.kind]
				var key := "%s_%d" % [kname, s.step]
				if got.has(key):
					continue
				if s.step == LastBossChaseStrike.Step.TELEGRAPH and s._t > s.telegraph * 0.6:
					got[key] = true
					await shoot("32_lorong_%s_tanda" % kname, 0.0)
				elif s.step == LastBossChaseStrike.Step.STRIKE and s._t > 0.1:
					got[key] = true
					await shoot("33_lorong_%s_serang" % kname, 0.0)
		await shoot("31_fase3_lolos", 0.3)
	print("selesai")
	get_tree().quit()


## Foto saat sinematik sampai di tahap `step`, plus jeda setelahnya.
func shoot_at_cine(shot_name: String, cine: AmoraDefeat, step: int, after: float) -> void:
	for i in 2400:
		if not is_instance_valid(cine) or cine.step >= step:
			break
		await get_tree().physics_frame
	await shoot(shot_name, after)


## Tunggu planet raksasa muncul di arena.
func wait_planet() -> LastBossPlanet:
	for i in 1200:
		for c in arena.actors_layer().get_children():
			if c is LastBossPlanet:
				return c as LastBossPlanet
		await get_tree().physics_frame
	return null


## Foto tepat saat hazard sampai di tahap `step`, plus jeda kecil setelahnya.
## Lebih tahan perubahan angka daripada menjumlahkan durasi sendiri.
func shoot_at_step(shot_name: String, h: LastBossPlanet, step: int, after: float) -> void:
	for i in 1200:
		if not is_instance_valid(h):
			break
		if h.step >= step:
			break
		await get_tree().physics_frame
	await shoot(shot_name, after)


func wait(seconds: float) -> void:
	var n := int(ceil(seconds * Engine.physics_ticks_per_second))
	for i in n:
		await get_tree().physics_frame


## Paksa bos memakai skill `id` (tunggu sampai dia idle).
func use(id: StringName) -> void:
	for i in 1200:
		if boss.use_skill(id):
			return
		await get_tree().physics_frame


## Tunggu sampai bos idle dan tidak sedang teleport.
func wait_idle() -> void:
	for i in 1200:
		if boss.phase == LastBoss.Phase.IDLE and not boss.is_teleporting():
			return
		await get_tree().physics_frame


func nearest_portal() -> LastBossPortal:
	var best: LastBossPortal = null
	var bd := INF
	var pl := arena.player_actor()
	for c in arena.actors_layer().get_children():
		var p := c as LastBossPortal
		if p == null or not p.is_open():
			continue
		var d: float = p.global_position.distance_to(pl.center())
		if d < bd:
			bd = d
			best = p
	return best


func shoot(shot_name: String, wait_seconds: float) -> void:
	await wait(wait_seconds)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://last-bos/tests/_shots/%s.png" % shot_name)
	print("foto %s  fase=%s skill=%s hp=%d" % [shot_name,
		boss.phase if boss else -1, boss.current_skill if boss else "-", boss.hp if boss else -1])
