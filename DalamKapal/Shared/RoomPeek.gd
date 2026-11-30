@tool
class_name RoomPeek
extends Node2D
## Shows a faded glimpse of the neighbouring room through a doorway, so the space
## behind a door looks like the next room instead of only empty space.
##
## Every room is its own scene, so the neighbour is not really there. This node opens
## the neighbour's scene, copies its "Ship" node (floor, hull, props, furniture) with
## every collision stripped, places it where ShipLayout says the neighbour is, and fades
## it out with distance from `door_center`. Because it reads the real scene, the glimpse
## stays correct when the neighbour is edited later. Also runs in the editor.
##
## Put it between SpaceBackground and Ship: the current room covers it wherever it has
## tiles, so the glimpse only shows outside this room's hull.

const FADE_SHADER := preload("res://DalamKapal/Shared/PeekFade.gdshader")

## This room's id in ShipLayout.ROOMS.
@export var this_room := "":
	set(value):
		this_room = value
		_queue_rebuild()
## The room on the other side of the door, id in ShipLayout.ROOMS.
@export var neighbour_room := "":
	set(value):
		neighbour_room = value
		_queue_rebuild()
## Doorway centre in this room's pixels. The glimpse is clearest here.
@export var door_center := Vector2.ZERO:
	set(value):
		door_center = value
		_update_uniforms()
## Fully visible within this distance of the door.
@export var inner_radius := 24.0:
	set(value):
		inner_radius = value
		_update_uniforms()
## Completely faded out past this distance.
@export var outer_radius := 120.0:
	set(value):
		outer_radius = value
		_update_uniforms()
## Darkens the glimpse a little so it reads as "another room".
@export_range(0.0, 1.0) var brightness := 0.8:
	set(value):
		brightness = value
		_update_uniforms()

var _material: ShaderMaterial
var _pending := false


func _ready() -> void:
	_rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_update_uniforms()


## Builds a collision-free, script-free copy of a room's "Ship" node.
## Returns null if the scene is missing or has no Ship node.
static func visual_copy(scene_path: String) -> Node2D:
	if scene_path == "" or not ResourceLoader.exists(scene_path):
		return null
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return null
	# Never added to the tree, so none of the neighbour's own scripts run.
	var room := packed.instantiate()
	var ship := room.get_node_or_null("Ship") as Node2D
	if ship == null:
		push_warning("RoomPeek: %s has no 'Ship' node" % scene_path)
		room.free()
		return null
	room.remove_child(ship)
	room.free()
	_strip(ship)
	return ship


static func _strip(node: Node) -> void:
	node.owner = null
	for child in node.get_children():
		if child is CollisionObject2D:
			node.remove_child(child)
			child.free()
		else:
			_strip(child)
	if node is TileMapLayer:
		node.collision_enabled = false
		node.navigation_enabled = false


func _queue_rebuild() -> void:
	if not is_node_ready() or _pending:
		return
	_pending = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_pending = false
	set_notify_transform(true)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if not ShipLayout.has_room(this_room) or not ShipLayout.has_room(neighbour_room):
		return
	var ship := visual_copy(ShipLayout.scene_path(neighbour_room))
	if ship == null:
		return
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = FADE_SHADER
	_apply_material(ship)
	ship.position += ShipLayout.offset_between(this_room, neighbour_room)
	add_child(ship)
	_update_uniforms()


func _apply_material(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).material = _material
	for child in node.get_children():
		_apply_material(child)


func _update_uniforms() -> void:
	if _material == null or not is_inside_tree():
		return
	# The shader works in global pixels.
	_material.set_shader_parameter("door_center", to_global(door_center))
	_material.set_shader_parameter("inner_radius", inner_radius)
	_material.set_shader_parameter("outer_radius", outer_radius)
	_material.set_shader_parameter("brightness", brightness)
