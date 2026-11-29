extends Node
## Collision check for BengkelWahana: walks Bara (layer 2) at every prop from four sides
## and reports any prop it can walk through. Run with --headless:
##   godot --headless --path . res://tests/_BengkelCollision.tscn

const ROOM := "res://DalamKapal/BengkelWahana/BengkelWahana.tscn"


func _ready() -> void:
	var room: Node2D = load(ROOM).instantiate()
	add_child(room)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var player: CharacterBody2D = room.get_node("Actors/Player")
	print("player layer=", player.collision_layer, " mask=", player.collision_mask)

	var targets: Array[Node2D] = []
	for n in room.get_node("Ship/Furniture").get_children():
		targets.append(n)
	targets.append(room.get_node("Actors/Wahana"))
	targets.append(room.get_node("Actors/Felix"))

	var bad := 0
	for t in targets:
		var body := t.get_node_or_null("Body") as StaticBody2D
		if body == null:
			print("  -  %-16s (no Body: wall-mounted)" % t.name)
			continue
		var cs := body.get_node("Collision") as CollisionShape2D
		var center := cs.global_position
		var hits := 0
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			player.global_position = center - dir * 48.0
			var col := player.move_and_collide(dir * 96.0, true)
			if col != null:
				hits += 1
		var ok := hits >= 3  # props against a wall can only be reached from 3 sides
		if not ok:
			bad += 1
		print("  %s  %-16s blocked from %d/4 sides" % ["OK" if ok else "!!", t.name, hits])

	# Tile props (shelves, crates...) on the Props and Debris layers.
	for layer_name in ["Props", "Debris"]:
		var layer: TileMapLayer = room.get_node("Ship/" + layer_name)
		for cell in layer.get_used_cells():
			var center := layer.to_global(layer.map_to_local(cell))
			player.global_position = center + Vector2(0, 40)
			var col := player.move_and_collide(Vector2(0, -80), true)
			if col == null:
				bad += 1
				print("  !!  %s tile %s %s walkable" % [layer_name, cell, layer.get_cell_atlas_coords(cell)])
	print("tile props checked")
	print("RESULT: ", "SEMUA BENDA NABRAK" if bad == 0 else "%d benda masih tembus" % bad)
	get_tree().quit()
