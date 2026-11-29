class_name Interactable
extends Area2D
## Something the player can use with the `interact` key (E).
##
## Drop it in a room with a CollisionShape2D child sized to the "reach" zone. When the
## player stands inside, a small "E" hint pops up; pressing E emits `interacted`.
## If several interactables overlap, only the one closest to the player reacts, so a
## bed next to a locker never fires both at once.
##
## Rooms connect to `interacted` to start dialogue, a minigame, a cutscene, etc.
## Until that exists, `debug_message` is printed so the flow can be tested.

signal interacted(player: Node2D)

const GROUP := &"ship_interactable"

## Short name, shown in debug output.
@export var label_text := "Objek"
## Printed on interact while nothing else handles it yet.
@export_multiline var debug_message := ""
@export var enabled := true:
	set(value):
		enabled = value
		_refresh_hint()
## Where the "E" hint floats, relative to this node.
@export var hint_offset := Vector2(0, -28)

var _hint: Label
var _player: Node2D


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = 2  # Player
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_hint()


func _process(_delta: float) -> void:
	_refresh_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or not _is_focused():
		return
	get_viewport().set_input_as_handled()
	if debug_message != "":
		print("[%s] %s" % [label_text, debug_message])
	else:
		print("[Interact] ", label_text)
	interacted.emit(_player)


## True when the player is in reach and no other interactable is closer.
func _is_focused() -> bool:
	if not enabled or not is_instance_valid(_player):
		return false
	var mine := global_position.distance_squared_to(_player.global_position)
	for other in get_tree().get_nodes_in_group(GROUP):
		if other == self or not (other as Interactable)._has_player(_player):
			continue
		var theirs := (other as Node2D).global_position.distance_squared_to(_player.global_position)
		# Ties broken by instance id so exactly one node wins.
		if theirs < mine or (theirs == mine and other.get_instance_id() < get_instance_id()):
			return false
	return true


func _has_player(player: Node2D) -> bool:
	return enabled and _player == player


func _on_body_entered(body: Node2D) -> void:
	if body is ShipPlayer:
		_player = body


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null


func _build_hint() -> void:
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = "E"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 10)
	_hint.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12))
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.size = Vector2(16, 14)
	_hint.position = hint_offset - _hint.size / 2.0
	_hint.z_index = 50
	_hint.visible = false
	add_child(_hint)


func _refresh_hint() -> void:
	if is_instance_valid(_hint):
		_hint.visible = _is_focused()
