extends SceneTree
func _init() -> void:
	var w := load("res://data/items/a_certain_lance.tres") as WeaponData
	print("waist from tres = ", w.action.star_waist)
	for v in [0.18, 1.0, 2000.0]:
		w.action.star_waist = v
		print(v, " -> stored ", w.action.star_waist, "  waist pt = ", Vector2(23.0 * w.action.star_waist, 7.0 * w.action.star_waist))
	quit()
