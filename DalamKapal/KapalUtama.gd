@tool
extends Node2D
## Overview of the whole ship, for checking the layout in the editor.
##
## Not part of the game: every room is played as its own scene. This one copies the
## floor/hull/props of every built room to its place from ShipLayout and outlines the
## rooms that are only planned, so you can see how everything fits together. Open it in
## the editor (or press F6) after editing a room. Tick "refresh" to reload.

@export var refresh := false:
	set(value):
		if is_node_ready():
			_rebuild()

const BUILT := Color(0.45, 0.85, 1.0, 0.9)
const PLANNED := Color(1.0, 0.75, 0.3, 0.9)
const DOOR := Color(1.0, 0.35, 0.45, 0.9)

@onready var _rooms: Node2D = $Rooms
@onready var _overlay: Node2D = $Overlay


func _ready() -> void:
	_overlay.draw.connect(_draw_overlay)
	_rebuild()


func _rebuild() -> void:
	for child in _rooms.get_children():
		_rooms.remove_child(child)
		child.queue_free()
	for room: String in ShipLayout.ROOMS:
		var copy := RoomPeek.visual_copy(ShipLayout.scene_path(room))
		if copy == null:
			continue
		copy.name = room
		copy.position = ShipLayout.origin_px(room)
		_rooms.add_child(copy)
	_overlay.queue_redraw()


## Drawn on a node above the rooms, so outlines and names stay on top.
func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	for room: String in ShipLayout.ROOMS:
		var info: Dictionary = ShipLayout.ROOMS[room]
		var rect := ShipLayout.rect_px(room)
		var built := ShipLayout.is_built(room)
		var color := BUILT if built else PLANNED
		if not built:
			_overlay.draw_rect(rect, Color(color, 0.15))
		_overlay.draw_rect(rect, color, false, 4.0)
		if info.has("door"):
			var door := Rect2(rect.position + Vector2(info["door"] * ShipLayout.TILE),
				Vector2.ONE * ShipLayout.TILE)
			_overlay.draw_rect(door, DOOR, false, 4.0)
		var at := rect.position + Vector2(10, 34)
		_overlay.draw_string(font, at, info["label"], HORIZONTAL_ALIGNMENT_LEFT,
			rect.size.x - 20, 26, color)
		if not built:
			_overlay.draw_string(font, at + Vector2(0, 30), "(rencana)",
				HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 22, color)
