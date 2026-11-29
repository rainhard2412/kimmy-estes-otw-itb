extends Node
## Mengukur FPS main menu (dev only).

func _ready() -> void:
	add_child(load("res://MainMenuAwal.tscn").instantiate())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().create_timer(4.0).timeout
	var frames := 0
	var t := 0.0
	var worst := 0.0
	while t < 5.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		frames += 1
		worst = maxf(worst, d)
	var vp := get_viewport()
	print("avg_fps=", snappedf(frames / t, 0.1))
	print("worst_frame_ms=", snappedf(worst * 1000.0, 0.1))
	print("engine_fps=", Engine.get_frames_per_second())
	print("max_fps=", Engine.max_fps)
	print("vsync=", DisplayServer.window_get_vsync_mode())
	print("refresh=", DisplayServer.screen_get_refresh_rate())
	print("window=", DisplayServer.window_get_size())
	print("viewport=", vp.get_visible_rect().size)
	print("msaa2d=", vp.msaa_2d, " scaling3d=", vp.scaling_3d_scale)
	print("renderer=", RenderingServer.get_current_rendering_driver_name(), " / ", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	print("gpu=", RenderingServer.get_video_adapter_name())
	get_tree().quit()
