extends Node
## Ambil foto layar Bos 1 Fase 1 pada beberapa momen penting.
##   godot --path . res://bos1-gabungan/fase1/tests/ShotBoss.tscn
## Hasil: bos1-fase1/tests/_shots/*.png   (hanya untuk pemeriksaan mata, bukan aset game)

const BossScene := preload("res://bos1-gabungan/fase1/BossArena.tscn")

var arena: GBossArena = null
var boss: GBossHead = null


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	arena = BossScene.instantiate()
	arena.rng_seed = 20261130
	add_child(arena)
	await get_tree().physics_frame
	boss = arena.boss

	await shoot("1_masuk", 0.6)
	await shoot("2_masuk_akhir", 1.6)
	await shoot("3_pecah", 1.2)
	await shoot("4_fight", 2.0)

	# Tunggu sampai ada kreasi aktif, lalu foto.
	for i in 400:
		await get_tree().physics_frame
		if boss.move != null:
			break
	await shoot("5_kreasi_%s" % (boss.move.id if boss.move else "none"), 0.5)

	for i in 600:
		await get_tree().physics_frame
		if boss.move != null and boss.move.id != &"shield" and boss.move.blocks.size() >= 3:
			break
	await shoot("6_kreasi2_%s" % (boss.move.id if boss.move else "none"), 0.3)

	# Dua kreasi sekaligus (foto 2 momen berbeda).
	for k in 2:
		for i in 1200:
			await get_tree().physics_frame
			if boss.moves.size() >= 2 and boss.moves[1].time > 0.4:
				break
		await shoot("6b_dobel_%d_%s+%s" % [k, boss.moves[0].id if boss.moves.size() > 0 else "-",
			boss.moves[1].id if boss.moves.size() > 1 else "-"], 0.0)
		for i in 120:
			await get_tree().physics_frame

	# Anak bos: foto saat berputar dan saat meluncur.
	boss._child_timer = 0.0
	for i in 600:
		await get_tree().physics_frame
		if not boss.living_children().is_empty():
			break
	var kid: GBossChild = boss.living_children()[0] if not boss.living_children().is_empty() else null
	if kid != null:
		for i in 300:
			await get_tree().physics_frame
			if kid.step == GBossChild.Step.SPIN and kid._step_time > 2.5:
				break
		await shoot("6c_anak_memutar", 0.0)
		for i in 400:
			await get_tree().physics_frame
			if not is_instance_valid(kid) or kid.step != GBossChild.Step.SPIN:
				break
		await shoot("6d_anak_meluncur", 0.15)
		for i in 400:
			await get_tree().physics_frame
			if not is_instance_valid(kid) or kid.step == GBossChild.Step.BOOM:
				break
		await shoot("6e_anak_meledak", 0.08)

	# Paksa lumpuh: hancurkan semua balok kreasi.
	if boss.move != null:
		for b in boss.move.blocks:
			if is_instance_valid(b):
				b.hurt(99, Vector2.UP, 0.0)
	await shoot("7_lumpuh", 0.4)
	await shoot("8_lumpuh_akhir", 3.0)
	await shoot("9_rakit_ulang", 8.0)
	print("selesai")
	get_tree().quit()


func shoot(name: String, wait: float) -> void:
	var n := int(ceil(wait * Engine.physics_ticks_per_second))
	for i in n:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://bos1-gabungan/fase1/tests/_shots/%s.png" % name)
	print("foto %s  fase=%s balok=%d hp=%d" % [name, boss.phase if boss else -1,
		boss.living_blocks().size() if boss else -1, boss.hp if boss else -1])
