extends Node
## Stress-test Bos 1 Fase 2: jalan lama secara alami, cari error runtime,
## state macet, kotak/kroco bocor, dan skill yang tidak pernah selesai.
##   godot --headless --path . res://bos1-gabungan/fase2/tests/StressFase2.tscn

const BossScene := preload("res://bos1-gabungan/fase1/BossArena.tscn")

var problems: Array[String] = []


func bad(msg: String) -> void:
	problems.append(msg)
	printerr("  MASALAH: ", msg)


func _ready() -> void:
	await get_tree().physics_frame
	await run()
	print("\n=== SELESAI: %d masalah ===" % problems.size())
	for p in problems:
		print("  - ", p)
	get_tree().quit(1 if problems.size() else 0)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	var a: GBossArena = BossScene.instantiate()
	a.rng_seed = 20261205
	a.obstacle_count = 0
	a.invincible = true
	a.pace = 0.05
	add_child(a)
	await frames(2)

	# Ke fase 2.
	var guard := 0
	while a.boss.phase != GBossHead.Phase.FIGHT and guard < 600:
		guard += 1
		await get_tree().physics_frame
	a.boss.guard_angle = NAN
	a.boss._invuln = 0.0
	a.boss.hurt(99999, Vector2.RIGHT, 0.0)
	guard = 0
	while a.boss2 == null and guard < 900:
		guard += 1
		await get_tree().physics_frame
	var b2: GFase2Head = a.boss2
	if b2 == null:
		bad("fase 2 tidak muncul")
		return
	var pl: ArenaPlayer = a._player

	# Bertarung alami ~60 detik: Bara bergerak acak, kadang dipukul, HP dijaga.
	var skills_seen := {}
	var max_cubes := 0
	var max_minions := 0
	var stuck_skill := 0.0
	var last_skill: GFase2Skill = null
	var prev_hp := b2.hp
	var no_dmg_frames := 0

	for step in 3600:   # 60 dtk @ 60fps
		await get_tree().physics_frame
		if not is_instance_valid(b2) or not b2.is_alive():
			break
		# Bara bergerak muter + sesekali kena supaya "pressure" naik (uji flip).
		var t := step * 0.016
		pl.global_position = Vector2(480 + cos(t) * 90, 300 + sin(t * 1.3) * 60)
		if step % 40 == 0:
			b2._invuln = 0.0
			b2.hurt(18, Vector2.RIGHT, 0.0)   # pukulan sedang -> tekanan, kadang stagger
		# Catat.
		if b2.skill != null:
			skills_seen[b2.skill.id] = true
			if b2.skill == last_skill:
				stuck_skill += 0.016
				if stuck_skill > 12.0:
					bad("skill '%s' tidak selesai > 12 dtk (macet)" % b2.skill.id)
					b2.skill = null
					stuck_skill = 0.0
			else:
				stuck_skill = 0.0
				last_skill = b2.skill
		else:
			last_skill = null
			stuck_skill = 0.0
		max_cubes = maxi(max_cubes, b2.cubes.live_count())
		max_minions = maxi(max_minions, b2.living_minions().size())
		if b2.cubes.live_count() > GFase2Config.CUBE_MAX:
			bad("kotak hidup %d melebihi batas %d" % [b2.cubes.live_count(), GFase2Config.CUBE_MAX])
		if b2.living_minions().size() > GFase2Config.MINION_MAX:
			bad("kroco %d melebihi batas %d" % [b2.living_minions().size(), GFase2Config.MINION_MAX])
		# Jaga HP Bara biar tidak mati (kita menguji bos, bukan Bara).
		if pl.hp < 30:
			pl.hp = pl.max_hp

	print("  skill terlihat: %s" % [skills_seen.keys()])
	print("  kotak maks: %d  kroco maks: %d" % [max_cubes, max_minions])
	if skills_seen.size() < 4:
		bad("otak cuma pakai %d skill dalam 60 dtk" % skills_seen.size())

	# Kalau belum Bentuk B, paksa.
	if is_instance_valid(b2) and b2.is_alive() and not b2.is_form_b():
		b2.hp = int(GFase2Config.HP * GFase2Config.FORM_B_AT) - 1
		guard = 0
		while is_instance_valid(b2) and b2.f2_phase != GFase2Head.F2.FIGHT_B and guard < 400:
			guard += 1
			await get_tree().physics_frame
		if is_instance_valid(b2) and not b2.is_form_b():
			bad("tidak pindah ke Bentuk B")

	# Lanjut bertarung Bentuk B ~20 dtk + chimera.
	for step in 1200:
		await get_tree().physics_frame
		if not is_instance_valid(b2) or not b2.is_alive():
			break
		var t := step * 0.016
		pl.global_position = Vector2(480 + cos(t * 1.7) * 90, 300 + sin(t) * 60)
		if pl.hp < 30:
			pl.hp = pl.max_hp
		if b2.cubes.live_count() > GFase2Config.CUBE_MAX:
			bad("B: kotak %d > %d" % [b2.cubes.live_count(), GFase2Config.CUBE_MAX])

	# Matikan: cek kotak & kroco dibersihkan, menang terkirim.
	var done := {}
	a.battle_finished.connect(func(r): done.merge(r))
	if is_instance_valid(b2) and b2.is_alive():
		b2._invuln = 0.0
		b2.hurt(99999, Vector2.RIGHT, 0.0)
	guard = 0
	while done.is_empty() and guard < 1200:
		guard += 1
		await get_tree().physics_frame
	if done.is_empty():
		bad("battle_finished tidak terkirim setelah bos mati")
	await frames(10)
	var leftover := 0
	for e in a.living_enemies():
		leftover += 1
	if leftover > 0:
		bad("%d musuh tersisa setelah bos kalah (kotak/kroco bocor)" % leftover)
	a.queue_free()
	await frames(2)
