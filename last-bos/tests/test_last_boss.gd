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
	check(pillars > 0, "pilar petir muncul (puncak %d)" % pillars)
	check(_saw_horizontal and _saw_vertical, "ada pilar horizontal & vertikal")
	# Selalu ada celah: jarak antar pilar searah >= LIGHTNING_MIN_GAP, dan celah
	# itu lebih lebar dari Bara (radius 9) + lebar pilar, jadi pasti bisa dihindari.
	if _min_gap < INF:
		check(_min_gap >= LastBossConfig.LIGHTNING_MIN_GAP - 0.5,
			"jarak antar pilar searah >= %.0f px (terkecil %.1f)" % [LastBossConfig.LIGHTNING_MIN_GAP, _min_gap])
		var need := LastBossConfig.LIGHTNING_HALF_WIDTH * 2.0 + ArenaConfig.PLAYER_RADIUS * 2.0
		check(_min_gap > need, "celah aman (%.1f px) lebih lebar dari pilar+Bara (%.1f px)" % [_min_gap, need])
	else:
		check(false, "tidak terukur: tidak ada dua pilar searah bersamaan")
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
	check(bolt.covers(Vector2(100.0, 300.0)), "titik di garis = tertutup pilar")
	check(not bolt.covers(Vector2(100.0, 300.0 + LastBossConfig.LIGHTNING_HALF_WIDTH + 12.0)),
		"titik di luar pilar = aman")
	await sim(LastBossConfig.LIGHTNING_TELEGRAPH + 0.05)
	check(bolt.is_striking(), "berbahaya saat menyambar")
	var strike_total := LastBossConfig.LIGHTNING_STRIKE + LastBossConfig.LIGHTNING_FADE
	await sim(strike_total + 0.3)
	# Pilar membersihkan dirinya sendiri setelah sambaran selesai.
	check(not is_instance_valid(bolt) or not bolt.is_striking(),
		"tidak berbahaya lagi setelah sambaran (pilar hilang sendiri)")
	await kill_arena(a)


func test_skill_variety() -> void:
	var a := await make_arena()
	await enter_fight(a)
	# Jalankan lama; harusnya ketiga skill terpakai.
	for i in 60:
		await sim(1.0)
		var used := 0
		for k in a.boss.skill_counts:
			if int(a.boss.skill_counts[k]) > 0:
				used += 1
		if used >= 3:
			break
	var used := 0
	for k in a.boss.skill_counts:
		if int(a.boss.skill_counts[k]) > 0:
			used += 1
	check(used >= 3, "ketiga skill terpakai (%s)" % [a.boss.skill_counts])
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


# ------------------------------------------------------------------ pemaksa skill

var _saw_horizontal := false
var _saw_vertical := false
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
			# Kelompokkan pilar per arah; jarak antar pilar searah yang aktif bersamaan.
			var hs: Array[float] = []
			var vs: Array[float] = []
			for p in list:
				var l := p as LastBossLightning
				if l.age < l.telegraph:
					if l.horizontal:
						_saw_horizontal = true
						hs.append(l.coord)
					else:
						_saw_vertical = true
						vs.append(l.coord)
			for group in [hs, vs]:
				group.sort()
				for k in range(1, group.size()):
					_min_gap = minf(_min_gap, group[k] - group[k - 1])
		if a.boss.phase == LastBoss.Phase.IDLE and peak > 0:
			break
	return peak
