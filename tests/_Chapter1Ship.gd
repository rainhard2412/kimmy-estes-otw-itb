extends Node
## Plays Chapter 1 through the ship rooms with scripted input and saves screenshots.

const OUT := "res://tests/_shots/ch1_"

func _ready() -> void:
	# Keep this runner alive across scene changes: give the tree a throwaway scene.
	var dummy := Node.new()
	get_tree().root.add_child.call_deferred(dummy)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = dummy
	ShipStory.reset()
	await _test_combo()
	get_tree().change_scene_to_file("res://DalamKapal/KamarKru/KamarKru.tscn")
	await _wait(0.9); _shot("01_closeup")
	await _wait(1.6); _shot("02_kick")
	await _wait(2.2); _shot("03_room")
	for i in 12:
		await _press_accept(); await _wait(0.6)
	_shot("04_free")
	print("intro_done=", ShipStory.intro_kamar_selesai)

	get_tree().change_scene_to_file("res://DalamKapal/RuangVentilasi/RuangVentilasi.tscn")
	await _wait(0.6)
	var room := get_tree().current_scene
	room._on_bersihkan(null)
	await _wait(3.0)
	_shot("05_minigame")
	var mg: ComboRingMinigame = null
	for n in room.find_children("*", "", true, false):
		if n is ComboRingMinigame: mg = n
	print("room=", room.name, " mg=", mg)
	# one hit, one miss (trash returns), then five hits.
	await _hit(mg); await _miss(mg); _shot("06_after_miss")
	for i in 5:
		await _hit(mg)
	await _wait(1.0)
	_shot("07_clean")
	print("vent_clean=", ShipStory.ventilasi_bersih)

	ShipStory.pending_spawn = "DariVentilasi"
	get_tree().change_scene_to_file("res://DalamKapal/LorongKapal/LorongKapal.tscn")
	await _wait(3.0)
	_shot("08_haikal")
	for i in 6:
		await _press_accept(); await _wait(0.6)
	print("haikal_done=", ShipStory.haikal_sudah_panggil)
	_shot("09_after")
	get_tree().quit()


func _test_combo() -> void:
	var mg := ComboRingMinigame.new()
	add_child(mg)
	mg.start()
	var ok := true
	for i in 4:
		mg._ring_active = true; mg._ring_time = mg._current_approach; mg.press()
	ok = ok and mg.streak == 4
	mg._ring_active = true; mg._ring_time = 0.1; mg.press()
	ok = ok and mg.streak == 0
	for i in 5:
		mg._ring_active = true; mg._ring_time = mg._current_approach; mg.press()
	ok = ok and not mg.running
	print("combo_logic_ok=", ok)
	mg.queue_free()


func _hit(mg: ComboRingMinigame) -> void:
	while not mg._ring_active:
		await get_tree().process_frame
	while mg._ring_time < mg._current_approach - 0.02:
		await get_tree().process_frame
	mg.press()
	await _wait(0.1)


func _miss(mg: ComboRingMinigame) -> void:
	while not mg._ring_active:
		await get_tree().process_frame
	mg.press()
	await _wait(0.3)


func _press_accept() -> void:
	var e := InputEventAction.new()
	e.action = "ui_accept"; e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = "ui_accept"; r.pressed = false
	Input.parse_input_event(r)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
