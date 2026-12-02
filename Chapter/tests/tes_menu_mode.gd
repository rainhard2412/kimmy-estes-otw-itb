extends Node
## Foto layar panel PILIH MODE di main menu (cek tampilan kartu). Dev-only.
##   godot --path . --resolution 1280x720 res://Chapter/tests/TesMenuMode.tscn

func _ready() -> void:
	_jalan.call_deferred()


func _jalan() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path("res://Chapter/tests/_foto/"))
	var menu: Control = load("res://MainMenuAwal.tscn").instantiate()
	get_tree().root.add_child(menu)
	await get_tree().create_timer(1.0).timeout
	# Lewati animasi pembuka, langsung buka kartu mode.
	menu._intro_playing = false
	menu._phase = menu.Phase.IDLE
	menu._on_start_pressed()
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://Chapter/tests/_foto/menu_mode.png"))

	# Satu kartu disorot, untuk melihat keadaan hover/fokus.
	menu._story_button.grab_focus()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://Chapter/tests/_foto/menu_mode_fokus.png"))
	print("SELESAI")
	get_tree().quit()
