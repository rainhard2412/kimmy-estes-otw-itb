extends Node
## Tes otomatis Bos 1 Fase 1 (headless, tanpa jendela).
##   godot --headless --path . res://bos1-gabungan/fase1/tests/TestBoss.tscn
##
## Membuktikan aturan desain:
##   - bos masuk sebagai X, kebal, lalu pecah jadi 22 balok
##   - hanya kepala yang mengurangi HP bos; balok punya HP sendiri (3 pukulan)
##   - otak memilih berbagai kreasi sendiri (bukan satu pola)
##   - memecah semua balok satu kreasi -> lumpuh 10 detik, damage kepala naik
##   - setelah lumpuh: rakit ulang semua balok
##   - ANAK BOS: berputar 4 dtk lalu meluncur & meledak; maks 2 sekaligus;
##     dipecah lebih dulu = Bara aman; lebih sering lahir saat bos lumpuh
##   - bos bisa memakai DUA kreasi sekaligus, tanpa pasangan terlarang,
##     dan selalu menyisakan cadangan balok
##   - tameng memotong damage dari depan, tidak dari belakang
##   - HP kepala habis -> MENANG, battle_finished terkirim sekali
## Tes ini hanya membaca bos1-fase1/ dan battle-new/ — tidak mengubah apa pun.

const BossScene := preload("res://bos1-gabungan/fase1/BossArena.tscn")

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
	print("\n=== Aset ===")
	test_art()
	print("\n=== Masuk & pecah ===")
	await test_intro()
	print("\n=== Balok & kepala ===")
	await test_damage_rules()
	print("\n=== Otak memilih kreasi ===")
	await test_brain_variety()
	print("\n=== Dua kreasi sekaligus ===")
	await test_double_moves()
	await test_double_paralyze()
	print("\n=== Anak bos (peledak berjalan) ===")
	await test_child()
	await test_child_in_paralyze()
	print("\n=== Lumpuh 10 detik ===")
	await test_paralyze()
	print("\n=== Tameng ===")
	await test_shield()
	print("\n=== Menang ===")
	await test_win()
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


# ------------------------------------------------------------------ alat bantu

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Majukan simulasi `seconds` detik waktu dunia dengan mempercepat physics.
func sim(seconds: float) -> void:
	var n := int(ceil(seconds * Engine.physics_ticks_per_second))
	await frames(n)


func make_arena(seed_value := 1234) -> GBossArena:
	var a: GBossArena = BossScene.instantiate()
	a.rng_seed = seed_value
	a.obstacle_count = 0
	a.invincible = true
	a.pace = 0.05
	# Tes ini hanya fase 1: kalah = langsung menang (fase 2 diuji di bos1-fase2/tests).
	a.phase2_enabled = false
	add_child(a)
	await frames(2)
	return a


func kill_arena(a: GBossArena) -> void:
	if is_instance_valid(a):
		a.queue_free()
	await frames(2)


## Lewati masuk + pecah dengan cepat.
func skip_intro(a: GBossArena) -> void:
	var guard := 0
	while a.boss.phase != GBossHead.Phase.FIGHT and guard < 600:
		guard += 1
		await get_tree().physics_frame


func hit(e: ArenaActor, amount: int) -> int:
	e._invuln = 0.0
	return e.hurt(amount, Vector2.RIGHT, 0.0)


# ------------------------------------------------------------------ tes

func test_art() -> void:
	var x := GBossArt.x_frame()
	check(x["tex"] is Texture2D, "gambar X termuat")
	var h := GBossArt.head_frame(false)
	var hh := GBossArt.head_frame(true)
	check(h["tex"] is Texture2D and hh["tex"] is Texture2D, "kepala senyum & kepala kena damage termuat")
	for s: StringName in GBossArt.BLOCKS:
		var f := GBossArt.block_frame(s)
		check(f["tex"] is Texture2D, "balok '%s' termuat (%s px)" % [s, GBossArt.block_size(s)])
	check(GBossArt.BLOCK_SET.size() == GBossConfig.BLOCK_COUNT, "komposisi balok = %d" % GBossConfig.BLOCK_COUNT)
	# Pusat muka X jatuh di dalam potongan X dan dekat tengahnya.
	var px: Vector2 = x["pivot"]
	check(px.x > 0.0 and px.y > 0.0 and px.x < GBossArt.X_CROP.size.x and px.y < GBossArt.X_CROP.size.y,
		"pivot muka X ada di dalam gambar")


func test_intro() -> void:
	var a := await make_arena()
	var b := a.boss
	check(b != null and is_instance_valid(b), "bos muncul")
	check(b.phase == GBossHead.Phase.ENTER, "fase awal = ENTER (X goyang masuk)")
	check(b.is_invulnerable(), "bos kebal selama masuk")
	check(hit(b, 50) == 0, "kepala tidak bisa dilukai selama masuk")
	check(b.living_blocks().is_empty(), "belum ada balok terpisah saat X masuk")
	var start_x := b.global_position.x
	var max_dx := 0.0
	for i in 60:
		await get_tree().physics_frame
		max_dx = maxf(max_dx, absf(b.global_position.x - start_x))
	check(max_dx > 3.0, "X bergoyang kiri-kanan saat masuk (%.1f px)" % max_dx)
	await skip_intro(a)
	check(b.phase == GBossHead.Phase.FIGHT, "X pecah lalu masuk FIGHT")
	check(b.living_blocks().size() == GBossConfig.BLOCK_COUNT, "X pecah jadi %d balok" % b.living_blocks().size())
	check(b.rig.visible, "kepala terpisah tampil setelah pecah")
	check(not b.is_invulnerable(), "kepala bisa dilukai setelah pecah")
	await kill_arena(a)


func test_damage_rules() -> void:
	var a := await make_arena()
	await skip_intro(a)
	var b := a.boss
	var blk: GBossBlock = b.living_blocks()[0]
	var hp0 := b.hp
	# 3 serangan dasar menghancurkan 1 balok.
	var hits := 0
	while blk.is_alive() and hits < 10:
		blk.assembling = 0.0
		hit(blk, ArenaConfig.ATTACK_DAMAGE)
		hits += 1
	check(not blk.is_alive(), "balok hancur")
	check(hits == 3, "balok hancur dengan 3 serangan dasar (%d)" % hits)
	check(b.hp == hp0, "memecah balok TIDAK mengurangi HP bos")
	await frames(2)
	check(b.living_blocks().size() == GBossConfig.BLOCK_COUNT - 1, "sisa balok %d" % b.living_blocks().size())
	# Ultimate besar tidak menghapus balok seketika.
	var blk2: GBossBlock = b.living_blocks()[0]
	blk2.assembling = 0.0
	hit(blk2, 80)
	check(blk2.is_alive(), "ultimate (80) tidak langsung menghancurkan balok (sisa %d HP)" % blk2.hp)
	# Kepala: satu-satunya yang mengurangi HP bos.
	b.guard_angle = NAN
	var dealt := hit(b, 10)
	check(dealt == 10 and b.hp == hp0 - 10, "kepala kena 10 damage")
	# Auto-aim Bara bisa menarget bos & balok (keduanya ArenaEnemy).
	var targets := a.living_enemies()
	check(targets.has(b), "kepala bisa ditarget auto-aim")
	check(targets.size() > 1, "balok bisa ditarget auto-aim (%d target)" % targets.size())
	check(a.enemies_remaining() == 0, "HUD tidak menulis 'musuh N' di pertarungan bos")
	await kill_arena(a)


func test_brain_variety() -> void:
	var a := await make_arena(777)
	await skip_intro(a)
	var b := a.boss
	var pl: ArenaPlayer = a.player_actor()
	var seen := {}
	var hits_on_player := 0
	var hp_before := pl.hp
	a.invincible = false
	pl.max_hp = 99999
	pl.hp = 99999
	# Bara bergerak memutar (seperti pemain sungguhan) selama ~70 detik dunia.
	for i in 60 * 70:
		pl.velocity = Vector2.from_angle(i * 0.012) * 70.0
		if b.move != null:
			seen[b.move.id] = int(seen.get(b.move.id, 0)) + 1
		if b.phase == GBossHead.Phase.PARALYZE:
			break
		# Jangan biarkan bos lumpuh karena hal lain di tes ini.
		await get_tree().physics_frame
	var kinds := seen.keys()
	print("     kreasi terlihat: ", kinds)
	print("     statistik otak : ", b.brain.stats())
	check(kinds.size() >= 4, "otak memakai >= 4 kreasi berbeda (%d)" % kinds.size())
	hits_on_player = hp_before - pl.hp
	check(pl.damage_taken > 0, "kreasi bos benar-benar mengenai Bara (%d damage)" % pl.damage_taken)
	var total_used := 0
	for k in b.brain.stats():
		total_used += int(b.brain.stats()[k]["used"])
	check(total_used >= 8, "bos memakai %d kreasi dalam 70 detik (agresif)" % total_used)
	await kill_arena(a)


func test_double_moves() -> void:
	var a := await make_arena(777)
	await skip_intro(a)
	var b := a.boss
	var pl: ArenaPlayer = a.player_actor()
	pl.max_hp = 99999
	pl.hp = 99999
	var pairs := {}
	var max_running := 0
	var bad_pair := ""
	var min_spare_when_double := 999
	var double_frames := 0
	for i in 60 * 60:
		pl.velocity = Vector2.from_angle(i * 0.012) * 70.0
		var live: Array = []
		for m in b.moves:
			if not m.finished:
				live.append(m)
		max_running = maxi(max_running, live.size())
		if live.size() >= 2:
			double_frames += 1
			var ids := [String(live[0].id), String(live[1].id)]
			ids.sort()
			pairs["%s+%s" % ids] = true
			var c0: Array = GBossConfig.MOVE_CONFLICTS.get(live[0].id, [])
			var c1: Array = GBossConfig.MOVE_CONFLICTS.get(live[1].id, [])
			if live[1].id in c0 or live[0].id in c1 or live[0].id == live[1].id:
				bad_pair = "%s+%s" % ids
			# Diukur sesaat setelah kreasi kedua mengambil baloknya.
			if live[1].time < 0.05:
				min_spare_when_double = mini(min_spare_when_double, b.spare_blocks().size())
		if b.phase == GBossHead.Phase.PARALYZE:
			break
		await get_tree().physics_frame
	print("     pasangan terlihat: ", pairs.keys())
	check(max_running == 2, "bos menjalankan 2 kreasi bersamaan (maks %d)" % max_running)
	check(max_running <= GBossConfig.MAX_MOVES, "tidak lebih dari MAX_MOVES (%d)" % GBossConfig.MAX_MOVES)
	check(pairs.size() >= 2, "lebih dari satu macam pasangan (%d)" % pairs.size())
	check(bad_pair == "", "tidak ada pasangan terlarang (%s)" % (bad_pair if bad_pair != "" else "aman"))
	check(double_frames < 60 * 60 * 0.8, "tidak SELALU dobel: ada jeda bernapas (%d%% waktu)" % int(100.0 * double_frames / (60 * 60)))
	check(min_spare_when_double >= GBossConfig.SECOND_MOVE_SPARE or min_spare_when_double == 999,
		"kreasi kedua menyisakan cadangan >= %d (sisa %d)" % [GBossConfig.SECOND_MOVE_SPARE, min_spare_when_double])
	await kill_arena(a)


## Memecah SATU kreasi dari dua yang jalan tetap membuat lumpuh, dan kreasi
## lainnya ikut dibatalkan.
func test_double_paralyze() -> void:
	var a := await make_arena(4242)
	await skip_intro(a)
	var b := a.boss
	var sword: GBossMove = (load("res://bos1-gabungan/fase1/moves/SwordMove.gd") as Script).new()
	sword.setup(b)
	sword.id = &"sword"
	b.begin_move(sword)
	var thr: GBossMove = (load("res://bos1-gabungan/fase1/moves/ThrowMove.gd") as Script).new()
	thr.setup(b)
	thr.id = &"throw"
	b.begin_move(thr)
	check(b.moves.size() == 2, "paksa 2 kreasi: pedang + bumerang")
	for blk in sword.live_blocks():
		blk.assembling = 0.0
		while blk.is_alive():
			hit(blk, 9)
	await frames(3)
	check(b.phase == GBossHead.Phase.PARALYZE, "pecah pedang saja -> lumpuh walau bumerang masih jalan")
	check(b.moves.is_empty(), "kreasi kedua ikut dibatalkan saat lumpuh")
	await kill_arena(a)


## Anak bos: aset 3 frame, alur putar->meluncur->meledak, maksimal 2, damage
## besar kalau sampai, dan TIDAK melukai kalau dipecah lebih dulu.
func test_child() -> void:
	for which: StringName in [&"idle", &"dash", &"boom"]:
		var f := GBossArt.child_frame(which)
		check(f["tex"] is Texture2D, "frame anak '%s' termuat" % which)
	check(is_equal_approx(GBossConfig.CHILD_SPIN_TIME, 4.0), "waktu memutar 4 detik (%.1f)" % GBossConfig.CHILD_SPIN_TIME)
	check(GBossConfig.CHILD_MAX == 2, "maksimal %d anak bersamaan" % GBossConfig.CHILD_MAX)

	var a := await make_arena(2468)
	await skip_intro(a)
	var b := a.boss
	var pl: ArenaPlayer = a.player_actor()
	pl.max_hp = 99999
	pl.hp = 99999
	a.invincible = false

	# --- satu anak, dari lahir sampai meledak
	b._child_timer = 0.0
	var guard := 0
	while b.living_children().is_empty() and guard < 600:
		guard += 1
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
	check(not b.living_children().is_empty(), "bos melahirkan anak")
	var c: GBossChild = b.living_children()[0]
	check(c.is_invulnerable(), "anak kebal sesaat saat lahir")
	var born_dist := c.global_position.distance_to(pl.center())
	check(born_dist >= GBossConfig.CHILD_MIN_PLAYER_DIST - 3.0 and born_dist <= GBossConfig.CHILD_MAX_PLAYER_DIST + 3.0,
		"anak lahir pada jarak aman & terlihat di layar (%.0f px)" % born_dist)

	guard = 0
	while c.step != GBossChild.Step.SPIN and guard < 300:
		guard += 1
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
	check(c.step == GBossChild.Step.SPIN, "anak menghadap Bara lalu BERPUTAR")
	check(not c.is_invulnerable(), "saat berputar anak bisa dilukai")
	check(c in a.living_enemies(), "saat berputar anak jadi target auto-aim")
	var spin_t := 0.0
	var moved := 0.0
	var start_pos := c.global_position
	while c.step == GBossChild.Step.SPIN and spin_t < 6.0:
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
		spin_t += get_physics_process_delta_time()
		moved = maxf(moved, c.global_position.distance_to(start_pos))
	check(absf(spin_t - GBossConfig.CHILD_SPIN_TIME) < 0.4, "berputar %.1f detik" % spin_t)
	check(moved < 12.0, "saat berputar anak hampir diam (%.0f px) -> mudah ditembak" % moved)
	check(c.step == GBossChild.Step.DASH, "selesai berputar -> MELUNCUR")

	await frames(4)
	check(c.velocity.length() > ArenaConfig.PLAYER_MAX_SPEED,
		"meluncur (%.0f) lebih cepat dari Bara (%.0f)" % [c.velocity.length(), ArenaConfig.PLAYER_MAX_SPEED])
	var hp_before := pl.hp
	guard = 0
	while c.step == GBossChild.Step.DASH and guard < 400:
		guard += 1
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
	check(c.step == GBossChild.Step.BOOM, "anak meledak di akhir luncuran")
	await frames(3)
	var dealt: int = hp_before - pl.hp
	check(dealt >= GBossConfig.CHILD_BOOM_DAMAGE, "ledakan melukai Bara besar (%d)" % dealt)
	check(dealt > ArenaConfig.ATTACK_DAMAGE * 2, "damage ledakan > 2x serangan dasar Bara")

	# --- dipecah lebih dulu: Bara TIDAK kena damage
	b._child_timer = 0.0
	guard = 0
	while b.living_children().is_empty() and guard < 600:
		guard += 1
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
	var c2: GBossChild = b.living_children()[0]
	guard = 0
	while c2.step == GBossChild.Step.SPAWN and guard < 120:
		guard += 1
		await get_tree().physics_frame
	var hp2 := pl.hp
	var score_before: int = a.score
	var boss_hp_before := b.hp
	guard = 0
	while c2.is_alive() and guard < 50:
		guard += 1
		hit(c2, 9)
	await frames(6)
	check(pl.hp == hp2, "anak dipecah sebelum tiba: Bara TIDAK kena damage")
	check(a.score > score_before, "memecah anak memberi skor (+%d)" % (a.score - score_before))
	check(b.hp == boss_hp_before, "memecah anak TIDAK mengurangi HP bos")

	# --- batas 2 sekaligus
	var max_seen := 0
	for i in 60 * 30:
		pl.velocity = Vector2.from_angle(i * 0.02) * 60.0
		max_seen = maxi(max_seen, b.living_children().size())
		await get_tree().physics_frame
	check(max_seen <= GBossConfig.CHILD_MAX, "tidak pernah lebih dari %d anak (maks %d)" % [GBossConfig.CHILD_MAX, max_seen])
	check(max_seen >= 1, "anak muncul berulang kali tanpa dipaksa")
	check(GBossConfig.CHILD_SPAWN_PARALYZED_MAX < GBossConfig.CHILD_SPAWN_MIN,
		"saat lumpuh anak lahir lebih sering (%.1f-%.1f vs %.1f-%.1f dtk)" % [
			GBossConfig.CHILD_SPAWN_PARALYZED_MIN, GBossConfig.CHILD_SPAWN_PARALYZED_MAX,
			GBossConfig.CHILD_SPAWN_MIN, GBossConfig.CHILD_SPAWN_MAX])
	await kill_arena(a)


## Saat bos LUMPUH, anak tetap lahir (dan lebih sering) supaya lumpuh tidak gratis.
func test_child_in_paralyze() -> void:
	var a := await make_arena(1357)
	await skip_intro(a)
	var b := a.boss
	var pl: ArenaPlayer = a.player_actor()
	pl.max_hp = 99999
	pl.hp = 99999
	var born := {"n": 0}
	b.child_spawned.connect(func(_c: GBossChild) -> void: born["n"] = int(born["n"]) + 1)
	b._enter_paralyze()
	check(b.phase == GBossHead.Phase.PARALYZE, "bos dipaksa lumpuh")
	var t := 0.0
	while b.phase == GBossHead.Phase.PARALYZE and t < 10.5:
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	check(int(born["n"]) >= 2, "selama 10 dtk lumpuh, %d anak lahir (lumpuh tidak gratis)" % born["n"])
	await kill_arena(a)


func test_paralyze() -> void:
	var a := await make_arena(4321)
	await skip_intro(a)
	var b := a.boss
	# Tunggu bos memulai kreasi.
	var guard := 0
	while b.move == null and guard < 600:
		guard += 1
		await get_tree().physics_frame
	check(b.move != null, "bos memulai kreasi (%s)" % (b.move.id if b.move != null else &"-"))
	var formation := b.move.live_blocks()
	check(formation.size() >= 2, "kreasi memakai %d balok" % formation.size())
	check(formation[0].in_formation, "balok kreasi diberi garis tepi (in_formation)")
	# Pecahkan SEMUA balok kreasi itu.
	for blk in formation:
		blk.assembling = 0.0
		while blk.is_alive():
			hit(blk, 9)
	await frames(3)
	check(b.phase == GBossHead.Phase.PARALYZE, "semua balok kreasi hancur -> bos LUMPUH")
	check(is_equal_approx(b.paralyze_left(), GBossConfig.PARALYZE_TIME) or b.paralyze_left() > 9.8,
		"lumpuh %.1f detik" % b.paralyze_left())
	check(b.move == null, "kreasi dibatalkan saat lumpuh")
	# Balok tersisa terkapar & bukan target auto-aim.
	var targets := a.living_enemies()
	var any_block := false
	for t in targets:
		if t is GBossBlock:
			any_block = true
	check(not any_block, "saat lumpuh, auto-aim hanya membidik kepala")
	# Damage kepala naik saat lumpuh.
	var hp0 := b.hp
	var dealt := hit(b, 10)
	check(dealt == int(round(10 * GBossConfig.PARALYZE_DAMAGE_MULT)), "damage saat lumpuh x%.1f (%d)" % [GBossConfig.PARALYZE_DAMAGE_MULT, dealt])
	check(b.hp == hp0 - dealt, "HP kepala turun saat lumpuh")
	# Tunggu 10 detik: bos merakit ulang 14 balok.
	var t0 := 0.0
	while b.phase == GBossHead.Phase.PARALYZE and t0 < 12.0:
		await get_tree().physics_frame
		t0 += get_physics_process_delta_time()
	check(absf(t0 - GBossConfig.PARALYZE_TIME) < 0.3, "lumpuh berlangsung %.2f detik" % t0)
	check(b.phase == GBossHead.Phase.REBUILD, "setelah lumpuh: merakit ulang")
	check(b.living_blocks().size() == GBossConfig.BLOCK_COUNT, "balok kembali %d" % b.living_blocks().size())
	await sim(GBossConfig.REBUILD_TIME + 0.2)
	check(b.phase == GBossHead.Phase.FIGHT, "kembali bertarung setelah rakit ulang")
	await kill_arena(a)


func test_shield() -> void:
	var a := await make_arena(99)
	await skip_intro(a)
	var b := a.boss
	var pl: ArenaPlayer = a.player_actor()
	# Paksa kreasi tameng.
	var scr: Script = load("res://bos1-gabungan/fase1/moves/ShieldMove.gd")
	var m: GBossMove = scr.new()
	m.setup(b)
	b.begin_move(m)
	pl.global_position = b.global_position + Vector2(80.0, 15.0)   # di depan (kanan)
	await sim(0.5)
	check(not is_nan(b.guard_angle), "tameng aktif")
	var front := hit(b, 20)
	check(front <= 4, "tembak dari DEPAN tameng: damage dipotong (%d dari 20)" % front)
	# Pindah ke belakang dengan cepat (lebih cepat dari putaran tameng).
	pl.global_position = b.global_position + Vector2(-80.0, 15.0)
	await frames(1)
	var back := hit(b, 20)
	check(back == 20, "tembak dari BELAKANG: damage utuh (%d)" % back)
	await kill_arena(a)


func test_win() -> void:
	var a := await make_arena(55)
	var done := {}
	a.battle_finished.connect(func(r: Dictionary) -> void:
		check(done.is_empty(), "battle_finished terkirim sekali")
		done.merge(r))
	await skip_intro(a)
	var b := a.boss
	b.guard_angle = NAN
	hit(b, 99999)
	check(not b.is_alive(), "HP kepala habis -> bos mati")
	var guard := 0
	while done.is_empty() and guard < 900:
		guard += 1
		await get_tree().physics_frame
	check(bool(done.get("won", false)), "pertarungan dimenangkan")
	check(int(done.get("score", 0)) >= GBossConfig.HEAD_SCORE, "skor bos masuk (%d)" % done.get("score", 0))
	await frames(10)
	var leftover := 0
	for e in a.living_enemies():
		leftover += 1
	check(leftover == 0, "semua balok runtuh saat bos kalah")
	await kill_arena(a)
