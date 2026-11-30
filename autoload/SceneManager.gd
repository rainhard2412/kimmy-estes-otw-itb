extends CanvasLayer
## Scene switching with a fade.

var _rect := ColorRect.new()

func _ready() -> void:
	layer = 100
	_rect.color = Color.BLACK
	_rect.modulate.a = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)

func change_scene(path: String) -> void:
	await _fade_out()
	get_tree().change_scene_to_file(path)
	_fade_in()


## Switch to a scene you built yourself. Use this when the new scene needs
## properties set before its _ready runs (e.g. a battle's wave list):
##     var arena := preload(".../BattleArena.tscn").instantiate()
##     arena.waves = ...
##     await SceneManager.change_to_node(arena)
func change_to_node(node: Node) -> void:
	await _fade_out()
	var tree := get_tree()
	var old := tree.current_scene
	if old != null:
		# Free the old scene only after this frame: it may still be the node
		# that called us, and freeing it mid-call would cut that code off.
		old.queue_free()
	tree.root.add_child(node)
	tree.current_scene = node
	_fade_in()


func _fade_out() -> void:
	var t := create_tween()
	t.tween_property(_rect, "modulate:a", 1.0, 0.3)
	await t.finished


func _fade_in() -> void:
	create_tween().tween_property(_rect, "modulate:a", 0.0, 0.3)
