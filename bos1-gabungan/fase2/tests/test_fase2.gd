extends Node
## Tes otomatis Bos 1 Fase 2 "Timira" (headless, tanpa jendela).
##   godot --headless --path . res://bos1-gabungan/fase2/tests/TestFase2.tscn
##
## Membuktikan keputusan desain (bos1-fase1/RENCANA_FASE2.md):
##   - fase 1 kalah -> fase 2 bangkit di arena yang sama (tidak langsung menang)
##   - HP Bara diisi sebagian saat transisi
##   - 25 gambar + kotak putih termuat dari asset/FelixArea/bos1-fase2/
##   - TIDAK ADA LUMPUH: kepala selalu bisa dilukai saat bertarung
##   - kotak putih bisa dihancurkan Bara, tapi itu tidak membuat bos lumpuh
##   - maksimal 50 kotak putih hidup sekaligus (stok dibatasi)
##   - otak memakai semua skill (bukan satu pola), dan belajar
##   - pindah Bentuk A -> B di HP 50% (kebal selama transisi)
##   - flip-blink saat ditekan (kebal sesaat, pindah tempat)
##   - kroco lahir & bisa dibunuh; chimera hanya di Bentuk B
##   - HP 0 -> ending -> MENANG, battle_finished terkirim sekali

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
	print("\n=== Aset fase 2 ===")
	test_art()
	print("\n=== Transisi fase 1 -> fase 2 ===")
	await test_transition()
	print("\n=== Kepala selalu bisa dilukai (tanpa lumpuh) ===")
	await test_no_paralyze()
	print("\n=== Kotak putih ===")
	await test_cubes()
	print("\n=== Otak memilih skill ===")
	await test_skill_variety()
	print("\n=== Skill baru (kurungan, spiral, rudal) ===")
	await test_new_skills()
	print("\n=== Pindah ke Bentuk B ===")
	await test_form_b()
	print("\n=== Flip-blink saat ditekan ===")
	await test_flip()
	print("\n=== Kroco ===")
	await test_minions()
	await test_ambush()
	print("\n=== Menang ===")
	await test_win()
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


# ------------------------------------------------------------------ alat bantu

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func sim(seconds: float) -> void:
	await frames(int(ceil(seconds * Engine.physics_ticks_per_second)))


func make_arena(seed_value := 1234) -> GBossArena:
	var a: GBossArena = BossScene.instantiate()
	a.rng_seed = seed_value
	a.obstacle_count = 0
	a.invincible = true
	a.pace = 0.05
	add_child(a)
	await frames(2)
	return a


func kill_arena(a: GBossArena) -> void:
	if is_instance_valid(a):
		a.queue_free()
	await frames(2)


func hit(e: ArenaActor, amount: int) -> int:
	e._invuln = 0.0
	return e.hurt(amount, Vector2.RIGHT, 0.0)


## Lewati fase 1 sampai Timira bangkit & siap bertarung (FIGHT_A).
func to_phase2(a: GBossArena) -> GFase2Head:
	var guard := 0
	while a.boss.phase != GBossHead.Phase.FIGHT and guard < 600:
		guard += 1
		await get_tree().physics_frame
	# Bunuh kepala fase 1.
	a.boss.guard_angle = NAN
	hit(a.boss, 99999)
	guard = 0
	while a.boss2 == null and guard < 900:
		guard += 1
		await get_tree().physics_frame
	var b2 := a.boss2
	# Lewati bangkit (RISE) sampai mulai bertarung.
	guard = 0
	while b2 != null and b2.f2_phase == GFase2Head.F2.RISE and guard < 400:
		guard += 1
		await get_tree().physics_frame
	return b2


# ------------------------------------------------------------------ tes

func test_art() -> void:
	for key: StringName in GFase2Art.POSES:
		var f := GFase2Art.pose(key)
		check(f["tex"] is Texture2D, "pose '%s' termuat" % key)
	check(GFase2Art.cube()["tex"] is Texture2D, "gambar kotak putih termuat")
	for kind: StringName in GFase2Art.MINIONS:
		check(GFase2Art.minion(kind, &"idle")["tex"] is Texture2D, "kroco '%s' diam termuat" % kind)
		check(GFase2Art.minion(kind, &"attack")["tex"] is Texture2D, "kroco '%s' serang termuat" % kind)


func test_transition() -> void:
	var a := await make_arena(7)
	var pl := a._player
	# Lukai Bara dulu supaya efek "isi sebagian" terlihat.
	pl.hp = 20
	var before := pl.hp
	var b2 := await to_phase2(a)
	check(b2 != null and is_instance_valid(b2), "Timira bangkit setelah fase 1 kalah")
	check(not a.boss.is_alive(), "kepala fase 1 sudah mati")
	check(pl.hp > before, "HP Bara diisi sebagian saat transisi (%d -> %d)" % [before, pl.hp])
	check(b2.hp == GFase2Config.HP, "HP fase 2 penuh di awal (%d)" % b2.hp)
	check(not b2.is_form_b(), "mulai sebagai Bentuk A")
	await kill_arena(a)


func test_no_paralyze() -> void:
	var a := await make_arena(11)
	var b2 := await to_phase2(a)
	check(not b2.is_paralyzed(), "fase 2 tidak pernah lumpuh")
	await sim(1.0)
	var before := b2.hp
	# Kepala bisa dilukai kapan saja (bukan hanya saat lumpuh seperti fase 1).
	var dealt := 0
	for i in 5:
		dealt += hit(b2, 10)
		await frames(3)
	check(dealt > 0 and b2.hp < before, "kepala bisa dilukai saat bertarung (masuk %d)" % dealt)
	await kill_arena(a)


func test_cubes() -> void:
	var a := await make_arena(5)
	var b2 := await to_phase2(a)
	var pool := b2.cubes
	# Minta jauh lebih dari batas: harus dijepit ke CUBE_MAX.
	var made := pool.take(80, Vector2(480, 270))
	check(pool.live_count() <= GFase2Config.CUBE_MAX,
		"kotak hidup tidak melebihi %d (ada %d)" % [GFase2Config.CUBE_MAX, pool.live_count()])
	check(pool.room() == 0, "stok penuh: tidak ada ruang untuk kotak baru")
	# Hancurkan satu kotak: stok bertambah ruang, bos TIDAK lumpuh.
	# Damage per pukulan dibatasi CUBE_MAX_HIT, jadi butuh beberapa pukulan
	# (ultimate tidak menghapus semua kotak sekaligus).
	var target: GFase2Cube = made[0]
	var one := hit(target, 999)
	check(one <= GFase2Config.CUBE_MAX_HIT, "damage ke kotak dibatasi %d per pukulan (masuk %d)" % [GFase2Config.CUBE_MAX_HIT, one])
	for i in 4:
		if target.is_alive():
			hit(target, 999)
	await frames(3)
	check(not target.is_alive(), "kotak putih bisa dihancurkan Bara")
	check(not b2.is_paralyzed(), "menghancurkan kotak TIDAK membuat bos lumpuh")
	check(pool.room() >= 1, "stok punya ruang lagi setelah kotak hancur")
	pool.clear_all()
	await frames(3)
	check(pool.live_count() == 0, "clear_all mengosongkan stok")
	await kill_arena(a)


func test_skill_variety() -> void:
	var a := await make_arena(99)
	var b2 := await to_phase2(a)
	var seen := {}
	var guard := 0
	while seen.size() < 3 and guard < 60:
		guard += 1
		await sim(1.0)
		if b2.skill != null:
			seen[b2.skill.id] = true
	check(seen.size() >= 3, "otak memakai beberapa skill berbeda (%d: %s)" % [seen.size(), seen.keys()])
	await kill_arena(a)


## Jalankan tiap skill baru langsung lewat otak, pastikan selesai tanpa error.
func test_new_skills() -> void:
	var a := await make_arena(31)
	var b2 := await to_phase2(a)
	for id in ["kurungan", "spiral", "rudal"]:
		if b2.skill != null and not b2.skill.finished:
			b2.skill.cancel()
			b2.skill = null
		var s: GFase2Skill = b2.brain2._make(StringName(id))
		check(s != null, "skill '%s' bisa dibuat" % id)
		if s == null:
			continue
		b2.begin_skill(s)
		var guard := 0
		while b2.skill != null and not b2.skill.finished and guard < 400:
			guard += 1
			await get_tree().physics_frame
		check(guard < 400, "skill '%s' selesai (tidak macet)" % id)
		check(b2.cubes.live_count() <= GFase2Config.CUBE_MAX, "'%s': kotak <= %d" % [id, GFase2Config.CUBE_MAX])
	await kill_arena(a)


## Kroco ambush: lahir dekat Bara dan langsung menyerang (tidak diam dulu).
func test_ambush() -> void:
	var a := await make_arena(63)
	var b2 := await to_phase2(a)
	var pc := b2.player_center()
	b2.spawn_minion(&"banteng", pc + Vector2(GFase2Config.MINION_AMBUSH_DIST, 0), true)
	await frames(3)
	var m: GFase2Minion = b2.living_minions()[0]
	check(m.ambush, "kroco ambush ditandai")
	# Setelah muncul (SPAWN ~0.4s), ambush langsung WINDUP, bukan IDLE.
	var guard := 0
	while m.step == GFase2Minion.Step.SPAWN and guard < 60:
		guard += 1
		await get_tree().physics_frame
	check(m.step == GFase2Minion.Step.WINDUP, "ambush langsung ancang-ancang (bukan diam)")
	await kill_arena(a)


func test_form_b() -> void:
	var a := await make_arena(21)
	var b2 := await to_phase2(a)
	check(not b2.is_form_b(), "masih Bentuk A sebelum HP 50%")
	# Turunkan HP ke tepat di atas 50% lalu lewati ambang.
	b2.hp = int(GFase2Config.HP * GFase2Config.FORM_B_AT) - 1
	var guard := 0
	while b2.f2_phase != GFase2Head.F2.BREAK and b2.f2_phase != GFase2Head.F2.REBIRTH \
			and not b2.is_form_b() and guard < 120:
		guard += 1
		await frames(2)
	check(b2.is_invulnerable(), "bos kebal selama transisi pecah/bangkit")
	# Lewati transisi.
	guard = 0
	while b2.f2_phase != GFase2Head.F2.FIGHT_B and guard < 400:
		guard += 1
		await get_tree().physics_frame
	check(b2.is_form_b(), "jadi Bentuk B setelah HP 50%")
	check(b2.f2_phase == GFase2Head.F2.FIGHT_B, "masuk fase bertarung Bentuk B")
	await kill_arena(a)


func test_flip() -> void:
	var a := await make_arena(33)
	var b2 := await to_phase2(a)
	await sim(0.5)
	var before := b2.global_position
	# Paksa "tertekan": banyak damage dalam waktu singkat.
	b2._flip_cd = 0.0
	for i in 20:
		hit(b2, 3)
	# Tunggu sampai flip terpicu.
	var flipped := false
	var guard := 0
	while guard < 60:
		guard += 1
		if b2._flipping:
			flipped = true
			check(b2.is_invulnerable(), "bos kebal selama flip-blink")
			break
		await get_tree().physics_frame
	check(flipped, "bos flip-blink saat ditekan")
	# Tunggu selesai + pindah tempat.
	guard = 0
	while b2._flipping and guard < 60:
		guard += 1
		await get_tree().physics_frame
	check(b2.global_position.distance_to(before) > 10.0, "flip memindahkan bos ke tempat lain")
	await kill_arena(a)


func test_minions() -> void:
	var a := await make_arena(44)
	var b2 := await to_phase2(a)
	b2.spawn_minion(&"banteng", Vector2(300, 270))
	b2.spawn_minion(&"gurita", Vector2(600, 270))
	await frames(5)
	check(b2.living_minions().size() == 2, "kroco lahir (2)")
	var m: GFase2Minion = b2.living_minions()[0]
	hit(m, 999)
	await frames(3)
	check(not m.is_alive(), "kroco bisa dibunuh Bara")
	# Chimera hanya di Bentuk B: cek daftar jenis.
	check(&"chimera" in GFase2Config.MINION_TYPES_B and not (&"chimera" in GFase2Config.MINION_TYPES_A),
		"chimera hanya muncul di Bentuk B")
	await kill_arena(a)


func test_win() -> void:
	var a := await make_arena(77)
	var done := {}
	a.battle_finished.connect(func(r: Dictionary) -> void:
		check(done.is_empty(), "battle_finished terkirim sekali")
		done.merge(r))
	var b2 := await to_phase2(a)
	hit(b2, 99999)
	check(not b2.is_alive(), "HP fase 2 habis -> bos mati")
	var guard := 0
	while done.is_empty() and guard < 1200:
		guard += 1
		await get_tree().physics_frame
	check(bool(done.get("won", false)), "pertarungan dimenangkan di fase 2")
	check(int(done.get("score", 0)) >= GFase2Config.SCORE, "skor fase 2 masuk (%d)" % done.get("score", 0))
	await kill_arena(a)
