extends Node
## Foto kotak dialog: NORMAL, HATI, BOS. Memastikan bingkai sci-fi tampil & tidak error.
func _ready() -> void:
	_j.call_deferred()
func _j() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Chapter/tests/_foto/"))
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.06, 0.14); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new(); cl.layer = -1; cl.add_child(bg); add_child(cl)
	var box: DialogueBox = load("res://ui/DialogueBox.tscn").instantiate()
	add_child(box)
	var baris := [
		[ShipChars.line(ShipChars.HAIKAL, "Bara, kamu dipanggil Felix ke bengkel sekarang. Jangan lupa bawa kunci inggrisnya.")],
		[ShipChars.line(ShipChars.BARA, "Mimpi tadi terasa nyata sekali... aku harap itu cuma mimpi.", {"thought": true})],
		[ShipChars.line(ShipChars.FELIX, "Aku bukan pengkhianat. Aku mata-mata yang ditanam sejak awal.", {"bos": true})],
	]
	var nama := ["normal", "hati", "bos"]
	for i in 3:
		box.play(baris[i])
		await get_tree().create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://Chapter/tests/_foto/dialog_%s.png" % nama[i]))
		box._advance(); box._advance()
		await get_tree().create_timer(0.5).timeout
	print("SELESAI")
	get_tree().quit()
