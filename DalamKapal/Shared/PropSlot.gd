@tool
class_name PropSlot
extends Sprite2D
## A Sprite2D waiting for hand-drawn art.
##
## While `texture` is empty it draws a dashed outline of `slot_size` with `slot_name`,
## in the editor only, so you can see where the prop goes. In the game it shows nothing
## until a texture is set. Once the PNG is dropped into `texture` the outline disappears
## and this behaves like a normal Sprite2D.

## Expected size of the art in pixels (e.g. 64x32 for a 2x1-tile prop).
@export var slot_size := Vector2(32, 32):
	set(value):
		slot_size = value
		queue_redraw()
## Label shown inside the outline.
@export var slot_name := "":
	set(value):
		slot_name = value
		queue_redraw()


func _ready() -> void:
	texture_changed.connect(queue_redraw)


func _draw() -> void:
	if texture != null or not Engine.is_editor_hint():
		return
	var rect := Rect2(-slot_size / 2.0, slot_size)
	var color := Color(1.0, 0.75, 0.3, 0.9)
	draw_rect(rect, Color(color, 0.12))
	draw_dashed_line(rect.position, rect.position + Vector2(rect.size.x, 0), color, 1.0, 3.0)
	draw_dashed_line(rect.position + Vector2(0, rect.size.y), rect.end, color, 1.0, 3.0)
	draw_dashed_line(rect.position, rect.position + Vector2(0, rect.size.y), color, 1.0, 3.0)
	draw_dashed_line(rect.position + Vector2(rect.size.x, 0), rect.end, color, 1.0, 3.0)
	if slot_name != "":
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(2, 9), slot_name,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 4, 8, color)
