class_name ExitDoor
extends Area2D
## Walk into this zone to leave the room for another ship room.
##
## Every room is its own scene. An ExitDoor sits in a doorway, just past the door's
## blocker; touching it fades to `target_room` (looked up in ShipLayout) and asks that
## room to place the player at the Marker2D named `target_spawn` under its "Spawns".
##
## If the target room is only planned (no scene yet) it just prints a debug line, so
## doorways can be wired up before the room exists.

## Room id from ShipLayout.ROOMS, e.g. "LorongKapal".
@export var target_room := ""
## Name of the Marker2D in the target room's Spawns node.
@export var target_spawn := ""
## Locked exits do nothing (story not there yet).
@export var locked := false

var _leaving := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # Player
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _leaving or locked or not body is ShipPlayer:
		return
	if not ShipLayout.is_built(target_room):
		print("[ExitDoor %s] Ruangan '%s' belum dibuat (spawn '%s')" % [name, target_room, target_spawn])
		return
	_leaving = true
	(body as ShipPlayer).can_move = false
	ShipStory.pending_spawn = target_spawn
	SceneManager.change_scene(ShipLayout.scene_path(target_room))
