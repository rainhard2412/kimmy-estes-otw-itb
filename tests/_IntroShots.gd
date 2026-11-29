extends Node
## Screenshots each phase of the intro (dev only).

var _intro: Control


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_intro_%s.png" % n)


func _until(p: String) -> void:
	while is_instance_valid(_intro) and _intro.phase != p:
		await get_tree().process_frame


func _ready() -> void:
	_intro = load("res://Intro.tscn").instantiate()
	add_child(_intro)
	await get_tree().create_timer(7.8).timeout
	await _shot("1_studio")
	await _until("paint")
	await get_tree().create_timer(1.5).timeout
	await _shot("2_paint_early")
	await _until("paint_full")
	await _shot("3_paint_full")
	await _until("black")
	await get_tree().create_timer(0.3).timeout
	await _shot("4_black_mid")
	await _until("smoke")
	await _shot("5_smoke")
	await get_tree().create_timer(0.9).timeout
	await _shot("6_smoke_late")
	get_tree().quit()
