extends Node
## TEMP: cek jalur pintu bengkel dari lorong.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	ShipStory.reset()
	ShipStory.intro_kamar_selesai = true
	ShipStory.ventilasi_bersih = true
	ShipStory.haikal_sudah_panggil = true
	get_tree().change_scene_to_file("res://Chapter/Chapter1/LorongBab1.tscn")
	await _wait(0.6)
	var lorong := get_tree().current_scene
	print("scene: ", lorong.scene_file_path)
	var pintu := lorong.get_node("Exits/KeBengkel") as Area2D
	var door := lorong.get_node("Doors/PintuBengkel")
	print("door locked=", door.locked, " state=", door.state, " monitoring=", pintu.monitoring)
	print("player start=", lorong.player.global_position, " door=", pintu.global_position)

	# Jalan pelan ke pintu seperti pemain sungguhan.
	var start: Vector2 = lorong.player.global_position
	var target: Vector2 = pintu.global_position
	for i in 60:
		if not is_instance_valid(lorong) or not is_instance_valid(lorong.player):
			break
		lorong.player.global_position = start.lerp(target, float(i + 1) / 60.0)
		await get_tree().physics_frame
	print("after walk: ", get_tree().current_scene.scene_file_path)
	await _wait(0.8)
	print("final: ", get_tree().current_scene.scene_file_path)
	get_tree().quit()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
