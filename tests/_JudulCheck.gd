extends Node
## Diagnosa judul patah-patah (dev only).

func _ready() -> void:
	var menu: Control = load("res://MainMenuAwal.tscn").instantiate()
	add_child(menu)
	var judul: TextureRect = menu.get_node("Judul")
	var tex := judul.texture
	print("tex_size=", tex.get_size(), " mipmaps=", tex.get_image().has_mipmaps())
	print("judul_filter=", judul.texture_filter, " snap_px=",
		ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"))
	await get_tree().create_timer(4.0).timeout
	var deltas: Array[float] = []
	var steps: Array[float] = []
	var last := judul.position.y
	var t := 0.0
	while t < 10.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		deltas.append(d * 1000.0)
		steps.append(absf(judul.position.y - last) * 4.0) # px di layar 1280x720
		last = judul.position.y
	var slow := deltas.filter(func(x): return x > 20.0).size()
	var fast := deltas.filter(func(x): return x < 12.0).size()
	print("frames=", deltas.size(), " drop(>20ms)=", slow, " short(<12ms)=", fast)
	print("delta_min=", snappedf(deltas.min(), 0.1), " max=", snappedf(deltas.max(), 0.1))
	print("judul_step_px max=", snappedf(steps.max(), 0.01))
	get_tree().quit()
