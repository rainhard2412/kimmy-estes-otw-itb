extends Node2D
## Alat debug (BUTUH jendela): pratinjau rig A Cradle saja — tiga pose + bulatan
## hitbox tangan, supaya bisa dilihat bentuk & jangkauannya tanpa arena.
##   godot --path . res://battle-new/tests/ShotCradleRig.tscn
## PNG: %TEMP%/cradle_rig_*.png

var _rig: ACradleRig


func _ready() -> void:
	var out := OS.get_environment("TEMP").replace("\\", "/")
	_rig = ArenaArt.make_cradle_rig()
	_rig.position = Vector2(160, 55)
	_rig.scale = Vector2(0.62, 0.62)   # pratinjau: seluruh badan muat di layar
	add_child(_rig)
	await get_tree().process_frame
	for pose in [&"idle", &"windup", &"attack"]:
		_rig.play(pose)
		var length: float = maxf(_rig.pose_length(pose), 0.1)
		for i in 3:
			var t: float = length * ([0.0, 0.5, 0.95][i] as float)
			var anim: AnimationPlayer = _rig.get_node("%Anim")
			anim.seek(t, true)
			anim.pause()   # diam di frame ini supaya garis bantu cocok dengan gambar
			await get_tree().process_frame
			queue_redraw()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/cradle_rig_%s_%d.png" % [out, pose, i])
		print(pose, " len=", length, " handL=", _rig.hand_center(true), " handR=", _rig.hand_center(false),
			" r=", _rig.hand_radius(),
			" body.scale=", _rig.get_node("%Body").scale, " body.global_scale=", _rig.get_node("%Body").global_scale)
	get_tree().quit()


func _draw() -> void:
	if _rig == null:
		return
	for left in [true, false]:
		draw_arc(_rig.hand_center(left), _rig.hand_radius(), 0.0, TAU, 32, Color(1, 0.3, 0.3, 0.9), 1.0)
	draw_circle(_rig.position, 2.0, Color.YELLOW)
