extends Node
## Foto layar fitur 5 Des 2026 (pemeriksaan mata, dev-only):
## panel PILIH MODE, UI pertarungan, tangan A-Cradle berjangkauan jauh,
## badan Bara/Amora tidak menyala saat kena, serangan tetap menyala.
##   godot --path . res://last-bos/tests/ShotLastBossMode.tscn
## Hasil: last-bos/tests/_shots/mode_*.png

const ArenaScene := preload("res://last-bos/LastBossArena.tscn")

var arena: LastBossArena = null


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	arena = ArenaScene.instantiate()
	arena.rng_seed = 20261205
	arena.invincible = true
	add_child(arena)
	await shoot("mode_1_panel", 0.6)
	# Pindah fokus ke kartu 2 supaya terlihat sorotannya.
	var ev := InputEventAction.new()
	ev.action = &"ui_right"
	ev.pressed = true
	Input.parse_input_event(ev)
	await shoot("mode_2_panel_kartu2", 0.3)
	arena.mode_panel._pick(1)
	await shoot("mode_3_hud_masuk", 1.0)
	await wait(LastBossConfig.ENTER_TIME)
	var boss := arena.boss
	await shoot("mode_4_hud_bertarung", 0.5)

	# Kena serangan: Bara & Amora berkedip, tapi TIDAK memancar.
	boss.hurt(5, Vector2.UP, 0.0)
	arena.player_actor().rig.flash(Color(3.0, 1.4, 1.4))
	await shoot("mode_5_kedip_tidak_menyala", 0.02)

	# Skill (serangan) tetap menyala + nama skill di HUD.
	boss.use_skill(&"eye")
	await wait(1.4)
	arena.clear_blind()
	await shoot("mode_6_serangan_menyala", 0.3)
	arena.clear_blind()
	await shoot("mode_6b_bola_mengejar", 1.0)
	await wait(4.0)
	arena.clear_blind()

	# Tangan: Bara berdiri AGAK JAUH (58 px) — dulu di luar jangkauan.
	for h in arena.actors_layer().get_children():
		if h is LastBossHazard:
			(h as LastBossHazard).fizzle(0.01)
	for i in 300:
		if boss.phase == LastBoss.Phase.IDLE and not boss.is_teleporting():
			break
		await get_tree().physics_frame
	boss.set_physics_process(false)
	var hands := boss.hands_node()
	var pl := arena.player_actor()
	for i in 400:
		pl.global_position = boss.global_position + Vector2(0.0, 58.0) - ArenaActor.CENTER_OFFSET
		pl.velocity = Vector2.ZERO
		arena.clear_blind()
		await get_tree().physics_frame
		if hands.step == LastBossHands.Step.WINDUP:
			break
	arena.clear_blind()
	await shoot("mode_7_tangan_ancang_jauh", 0.3)
	for i in 200:
		arena.clear_blind()
		await get_tree().physics_frame
		if hands.is_dangerous():
			break
	arena.clear_blind()
	await shoot("mode_8_tangan_tampar_jauh", 0.1)
	get_tree().quit()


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
	print("foto ", shot_name)
