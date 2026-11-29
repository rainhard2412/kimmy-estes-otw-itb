extends Node
## Screenshot + flow check for DalamKapal/BengkelWahana/BengkelWahana.tscn.
## Run with a window (not --headless):
##   godot --path . res://tests/_BengkelShot.tscn
## Saves tests/_shots/BengkelWahana.png and prints the story flow.

const OUT_DIR := "res://tests/_shots"


func _ready() -> void:
	ShipStory.reset()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var room: Node2D = load("res://DalamKapal/BengkelWahana/BengkelWahana.tscn").instantiate()
	add_child(room)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT_DIR.path_join("BengkelWahana.png"))
	print("saved BengkelWahana.png")

	var felix: Interactable = room.get_node("Interaksi/Felix")
	var tangan: Interactable = room.get_node("Interaksi/PerbaikiTangan")
	var kaki: Interactable = room.get_node("Interaksi/PerbaikiKaki")
	print("awal: tangan=", tangan.enabled, " kaki=", kaki.enabled)
	felix.interacted.emit(null)
	print("habis Felix: tangan=", tangan.enabled, " kaki=", kaki.enabled)
	tangan.interacted.emit(null)
	kaki.interacted.emit(null)
	print("habis perbaikan: tangan=", tangan.enabled, " kaki=", kaki.enabled,
		" story=", ShipStory.tangan_wahana_beres, ShipStory.kaki_wahana_beres)
	print("is_built=", ShipLayout.is_built("BengkelWahana"))
	ShipStory.reset()
	get_tree().quit()
