extends Node
## Foto layar kesulitan 5 Des 2026 (pemeriksaan mata, dev-only):
## LASER SUPER NOVA, kombo skill, buta + lambat, aura kiamat + gelombang susulan.
##   godot --path . res://last-bos/tests/ShotLastBossHard.tscn
## Hasil: last-bos/tests/_shots/hard_*.png

const ArenaScene := preload("res://last-bos/LastBossArena.tscn")

var arena: LastBossArena = null
var boss: LastBoss = null


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	arena = ArenaScene.instantiate()
	arena.rng_seed = 20261205
	arena.invincible = true
	arena.defeat_mode = LastBossArena.DefeatMode.RESPAWN
	add_child(arena)
	await wait(LastBossConfig.ENTER_TIME + 0.5)
	boss = arena.boss
	boss.force_combo = 0

	# LASER SUPER NOVA.
	await use(&"nova")
	await shoot("hard_1_nova_tanda", LastBossConfig.SKILL_WINDUP + 0.7)
	await shoot("hard_2_nova_meletus", LastBossConfig.NOVA_TELEGRAPH - 0.55)
	await shoot("hard_3_nova_penuh", 0.25)
	await wait_idle()

	# KOMBO: mata + skill lain.
	boss.force_combo = 1
	await use(&"eye")
	await shoot("hard_4_kombo", LastBossConfig.SKILL_WINDUP + 1.0)
	await wait(1.0)
	await shoot("hard_5_kombo_lagi", 0.0)
	boss.force_combo = 0
	await wait_idle()
	arena.clear_blind()

	# BUTA + LAMBAT.
	arena.blind_player(LastBossConfig.BLIND_TIME)
	await shoot("hard_6_buta", 0.5)
	arena.clear_blind()
	await wait(1.0)

	# AURA KIAMAT + gelombang susulan.
	boss.hp = int(boss.max_hp * LastBossConfig.ENRAGE_HP_RATIO) - 1
	var p: LastBossPlanet = null
	for i in 600:
		await get_tree().physics_frame
		for c in arena.actors_layer().get_children():
			if c is LastBossPlanet:
				p = c
		if p != null:
			break
	if p != null:
		for c in arena.actors_layer().get_children():
			if c is LastBossEyeOrb:
				(c as LastBossEyeOrb).fizzle(0.01)
		arena.clear_blind()
		await shoot("hard_7_aura_bidik", 0.6)
		while is_instance_valid(p) and p.step != LastBossPlanet.Step.WAVES:
			arena.clear_blind()
			await get_tree().physics_frame
		for i in 60:
			await get_tree().physics_frame
			if not is_instance_valid(p) or p.wave_radius() > LastBossConfig.PLANET_KILL_RADIUS:
				break
		await shoot("hard_8_aura_gelombang", 0.0)
	get_tree().quit()


func use(id: StringName) -> void:
	for i in 600:
		if boss.use_skill(id):
			return
		await get_tree().physics_frame


func wait_idle() -> void:
	for i in 1200:
		if boss.phase == LastBoss.Phase.IDLE and boss.combo_skill == &"":
			return
		await get_tree().physics_frame


func wait(seconds: float) -> void:
	var n := int(ceil(seconds * Engine.physics_ticks_per_second))
	for i in n:
		await get_tree().physics_frame


func shoot(shot_name: String, wait_seconds: float) -> void:
	await wait(wait_seconds)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("res://last-bos/tests/_shots/%s.png" % shot_name)
	print("foto ", shot_name, "  skill=", boss.current_skill, " kombo=", boss.combo_skill)
