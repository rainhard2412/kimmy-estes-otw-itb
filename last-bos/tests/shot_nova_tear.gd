extends Node
## Foto layar SUPER NOVA (6 Des 2026, dev-only): hitam-putih menyebar bundar dari
## tengah (ikut UI), lalu SOBEKAN di lajur tiang, lalu ledakannya.
##   godot --path . res://last-bos/tests/ShotNovaTear.tscn
## Hasil: last-bos/tests/_shots/nova_*.png

const ArenaScene := preload("res://last-bos/LastBossArena.tscn")

var arena: LastBossArena = null
var boss: LastBoss = null


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	arena = ArenaScene.instantiate()
	arena.rng_seed = 20261206
	arena.invincible = true
	arena.defeat_mode = LastBossArena.DefeatMode.RESPAWN
	add_child(arena)
	await wait(LastBossConfig.ENTER_TIME + 0.5)
	boss = arena.boss
	boss.force_combo = 0
	await use(&"nova")
	# Ancang-ancang skill, lalu hitam-putih menyebar.
	await wait(LastBossConfig.SKILL_WINDUP)
	await shoot("nova_1_sebar_awal", 0.12)
	await shoot("nova_2_sebar_tengah", 0.15)
	await shoot("nova_3_penuh_tanda", 0.4)
	var warn := LastBossConfig.NOVA_TELEGRAPH
	await shoot("nova_4_retak", warn - LastBossConfig.NOVA_TEAR_TIME - 0.15 + 0.05)
	await shoot("nova_5_robek", 0.2)
	await shoot("nova_6_meletus", LastBossConfig.NOVA_TEAR_TIME - 0.15 + 0.12)
	get_tree().quit()


func use(id: StringName) -> void:
	for i in 600:
		if boss.use_skill(id):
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
	print("foto ", shot_name, " gray=", arena.gray_amount(), " spread=", arena.screen_fx.gray_spread(),
		" sobek=", arena.screen_fx.tear_count())
