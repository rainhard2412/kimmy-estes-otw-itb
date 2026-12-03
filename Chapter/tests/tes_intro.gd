extends Node
## Foto layar peringatan & studio intro (cek tampilan Poppins). Dev-only.
##   godot --path . --resolution 1280x720 res://Chapter/tests/TesIntro.tscn

var _intro: Control


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://Chapter/tests/_foto/intro_%s.png" % n))


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path("res://Chapter/tests/_foto/"))
	_intro = load("res://Intro.tscn").instantiate()
	add_child(_intro)
	# Peringatan muncul ~0.8 dtk, tampil 4.5 dtk.
	await get_tree().create_timer(1.6).timeout
	await _shot("1_peringatan")
	# Tunggu studio (fase tetap "" sampai paint; studio di antara warning & paint).
	while is_instance_valid(_intro) and _intro.phase == "":
		if _intro._studio_box != null and _intro._studio_box.modulate.a > 0.9:
			break
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await _shot("2_studio")
	print("SELESAI")
	get_tree().quit()
