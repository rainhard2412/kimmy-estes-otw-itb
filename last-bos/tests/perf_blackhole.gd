extends Node
## Ukur frame time saat skill LUBANG HITAM (pemeriksaan lag, bukan aset game).
##   godot --path . res://last-bos/tests/PerfBlackHole.tscn
## Mencetak rata-rata & terburuk ms per frame selama skill berjalan.

const ArenaScene := preload("res://last-bos/LastBossArena.tscn")


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var arena: LastBossArena = ArenaScene.instantiate()
	arena.rng_seed = 777
	arena.invincible = true
	arena.defeat_mode = LastBossArena.DefeatMode.RESPAWN
	add_child(arena)
	await get_tree().physics_frame
	var boss := arena.boss
	boss.force_combo = 0
	for i in 400:
		await get_tree().process_frame
	print("idle: ", _measure_label())
	await _sample("IDLE", 90)
	for skill: StringName in [&"blackhole", &"eye", &"nova", &"lightning"]:
		for i in 2000:
			if boss.use_skill(skill):
				break
			await get_tree().process_frame
		await _sample(String(skill), 240)
		for i in 2000:
			if boss.phase == LastBoss.Phase.IDLE:
				break
			await get_tree().process_frame
	get_tree().quit()


func _measure_label() -> String:
	return "fps=%d" % Engine.get_frames_per_second()


func _sample(label: String, frames: int) -> void:
	var worst := 0.0
	var total := 0.0
	var last := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		last = now
		total += ms
		worst = maxf(worst, ms)
	print("PERF %-10s avg %.2f ms  worst %.2f ms  draw_calls=%d  objects=%d" % [label, total / frames, worst,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
