extends Node
## Screenshots the still side-view ship in the menu and on the loading screen,
## and checks that it never moves between frames.


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_sideship_%s.png" % name)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	var menu: Control = load("res://MainMenuAwal.tscn").instantiate()
	add_child(menu)
	await _wait(3.5)
	await _shot("0_idle")

	# The ship must hold exactly one position while the menu idles.
	var side: Control = menu.get_node("SideShip")
	var first := side.position
	var moved := 0
	for i in 60:
		await get_tree().process_frame
		if side.position != first:
			moved += 1
	print("side_pos=", first, " frames_moved=", moved)

	menu.get_node("StartArea/Rows/StartButton").pressed.emit()
	await _wait(0.6)
	menu.get_node("ModePanel/EndlessButton").pressed.emit()
	await _wait(2.2)
	await _shot("2_ready")

	menu._launch()
	var tree := get_tree()
	tree.create_timer(7.0).timeout.connect(func():
		print("current_scene=", tree.current_scene.scene_file_path if tree.current_scene else "null")
		tree.quit())
	await _wait(2.6)
	var load_ship: Control = menu.get_node("Transition/Loading/LoadingShip")
	var lfirst := load_ship.position
	await _shot("3_loading_start")
	await _wait(1.0)
	print("loading_ship_still=", load_ship.position == lfirst, " pos=", lfirst)
	await _shot("4_loading_mid")
