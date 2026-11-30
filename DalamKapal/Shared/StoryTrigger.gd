class_name StoryTrigger
extends Area2D
## Fires once when the player walks into it. Used for story beats such as
## "Reyhan kicks the door open" or "Haikal calls Bara to the workshop".
##
## The room (or a future cutscene system) connects to `triggered`. Until then the
## debug_message is printed so the flow can be checked in-game.

signal triggered(player: Node2D)

## Identifier the story code can check, e.g. "reyhan_dobrak_pintu".
@export var trigger_id := ""
@export_multiline var debug_message := ""
## Off = ignored completely. Turn on from code when the story reaches this point.
@export var enabled := true
## Fire only the first time the player walks in.
@export var once := true

var fired := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # Player
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not enabled or (once and fired) or not body is ShipPlayer:
		return
	fired = true
	print("[Trigger %s] %s" % [trigger_id, debug_message])
	triggered.emit(body)
