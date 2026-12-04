class_name ShipRoom
extends Node2D
## Root script for a ship room scene.
##
## Places the player on arrival: at the Marker2D named by ShipStory.pending_spawn when
## we came through a door, otherwise at `default_spawn` (first load / testing).
## Spawn points live as Marker2D children of a node called "Spawns".

@export var player: ShipPlayer
## Snapped onto the player after spawning, so a following camera does not pan in.
@export var camera: Camera2D
## Spawn used when the scene is opened directly (F6) or at the start of the story.
@export var default_spawn := ""


func _ready() -> void:
	var spawn := ShipStory.pending_spawn
	ShipStory.pending_spawn = ""
	if spawn == "":
		spawn = default_spawn
	place_player(spawn)
	# Tombol TAS / MERAKIT / debug F9 untuk semua ruangan kapal (lihat ShipMenuHud).
	var menu := ShipMenuHud.new()
	menu.player = player
	add_child(menu)


## Moves the player onto a spawn marker. Unknown names are reported and ignored.
func place_player(spawn_name: String) -> void:
	if spawn_name == "" or not is_instance_valid(player):
		return
	var marker := get_node_or_null(NodePath("Spawns/" + spawn_name)) as Marker2D
	if marker == null:
		push_warning("%s: spawn '%s' tidak ada di Spawns/" % [name, spawn_name])
		return
	player.global_position = marker.global_position
	player.velocity = Vector2.ZERO
	if camera is ShipCamera and not (camera as ShipCamera).fit_room:
		camera.global_position = player.global_position
		camera.reset_smoothing()
