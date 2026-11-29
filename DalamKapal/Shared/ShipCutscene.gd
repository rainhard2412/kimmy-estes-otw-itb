class_name ShipCutscene
extends RefCounted
## Small toolbox for the story cutscenes inside the ship rooms.
##
## Everything is static and takes the room (`host`) as first argument, so tweens and
## nodes belong to that room and disappear with it. Characters without art yet are the
## Godot icon tinted in their colour; swap `texture` in make_actor() later.

const DIALOGUE_SCENE := preload("res://ui/DialogueBox.tscn")
const PLACEHOLDER := preload("res://icon.svg")

const BARA_COLOR := Color(0.35, 0.55, 0.95)
const REHAN_COLOR := Color(0.95, 0.55, 0.25)
const HAIKAL_COLOR := Color(0.95, 0.85, 0.4)


## Adds a DialogueBox to the room and returns it.
static func dialogue(host: Node) -> DialogueBox:
	var box: DialogueBox = DIALOGUE_SCENE.instantiate()
	host.add_child(box)
	return box


## Placeholder NPC: a tinted sprite on a static body (layer 1, so doors open for it).
## Added under the room's y-sorted "Actors" node when there is one.
static func make_actor(host: Node, actor_name: String, color: Color, at: Vector2,
		texture: Texture2D = null, visual_size := Vector2(20, 20)) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = actor_name
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 8)
	shape.shape = rect
	body.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = texture if texture else PLACEHOLDER
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Uniform scale that fits inside visual_size, so art keeps its proportions.
	var fit := visual_size / sprite.texture.get_size()
	sprite.scale = Vector2.ONE * minf(fit.x, fit.y)
	sprite.offset.y = -sprite.texture.get_size().y * 0.25
	if texture == null:
		sprite.modulate = color
	body.add_child(sprite)
	var parent: Node = host.get_node_or_null("Actors")
	(parent if parent else host).add_child(body)
	body.global_position = at
	return body


static func wait(host: Node, seconds: float) -> void:
	await host.get_tree().create_timer(seconds).timeout


static func tween(host: Node, obj: Object, prop: String, value: Variant, dur: float,
		trans := Tween.TRANS_QUAD) -> Tween:
	var t := host.create_tween()
	t.tween_property(obj, prop, value, dur).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return t


## Walks a node to `to` at `speed` px/s. Await the returned tween's `finished`.
static func walk(host: Node, node: Node2D, to: Vector2, speed := 80.0) -> Tween:
	var dur := maxf(node.global_position.distance_to(to) / speed, 0.05)
	var t := host.create_tween()
	t.tween_property(node, "global_position", to, dur)
	return t


static func hop(host: Node, node: Node2D, height := 3.0) -> void:
	var base := node.position
	var t := host.create_tween()
	t.tween_property(node, "position", base + Vector2(0, -height), 0.1).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "position", base, 0.14).set_ease(Tween.EASE_IN)


## Shows a short text ("!", "!!") above a node for `dur` seconds.
static func mark(host: Node, node: Node2D, text: String, dur := 0.8) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(24, 16)
	label.position = Vector2(-12, -30)
	label.z_index = 60
	node.add_child(label)
	host.get_tree().create_timer(dur).timeout.connect(label.queue_free)


## Camera shake that fades out over `dur`.
static func shake(host: Node, cam: Camera2D, strength: float, dur: float) -> void:
	var t := host.create_tween()
	t.tween_method(_shake_step.bind(cam), strength, 0.0, dur)


static func _shake_step(s: float, cam: Camera2D) -> void:
	if is_instance_valid(cam):
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * s


# ------------------------------------------------------------------ objective HUD

## Shows the current chapter goal in the top-left corner, based on ShipStory.
static func refresh_objective(host: Node) -> void:
	var text := ""
	if not ShipStory.intro_kamar_selesai:
		text = ""
	elif not ShipStory.ventilasi_bersih:
		text = "Bersihkan ventilasi kapal"
	elif not ShipStory.haikal_sudah_panggil:
		text = "Keluar ke lorong"
	else:
		text = "Pergi ke bengkel Felix"
	set_objective(host, text)


static func set_objective(host: Node, text: String) -> void:
	var hud: CanvasLayer = host.get_node_or_null("ObjectiveHud")
	if text == "":
		if hud:
			hud.queue_free()
		return
	var fresh := hud == null
	if fresh:
		hud = _build_objective(host)
	var panel: Control = hud.get_node("Panel")
	var label: Label = panel.get_node("VBox/Text")
	if not fresh and label.text == text:
		return
	label.text = text
	panel.modulate.a = 0.0
	panel.position.x = -40.0
	var t := host.create_tween().set_parallel(true)
	t.tween_property(panel, "modulate:a", 1.0, 0.4)
	t.tween_property(panel, "position:x", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _build_objective(host: Node) -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.name = "ObjectiveHud"
	hud.layer = 5
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(0, 6)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.12, 0.8)
	style.border_width_left = 2
	style.border_color = Color(1, 0.7, 0.3)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", style)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 0)
	var title := Label.new()
	title.text = "TUJUAN"
	title.add_theme_font_size_override("font_size", 5)
	title.add_theme_color_override("font_color", Color(1, 0.75, 0.4))
	var label := Label.new()
	label.name = "Text"
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", Color(0.92, 0.95, 1))
	vbox.add_child(title)
	vbox.add_child(label)
	panel.add_child(vbox)
	hud.add_child(panel)
	host.add_child(hud)
	return hud


# ------------------------------------------------------------------ sound

## Temporary "BRAKK!" for the door: a low thud plus a short rattle.
static func make_door_sfx() -> AudioStreamWAV:
	const RATE := 22050
	const LENGTH := 0.7
	var n := int(RATE * LENGTH)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.35)
		var s := sin(TAU * 55.0 * t) * exp(-t * 9.0) * 0.9
		s += lp * exp(-t * 22.0) * 1.2
		var t2 := t - 0.11
		if t2 > 0.0:
			s += sin(TAU * 80.0 * t2) * exp(-t2 * 14.0) * 0.5
			s += lp * exp(-t2 * 30.0) * 0.6
		var t3 := t - 0.2
		if t3 > 0.0:
			s += lp * exp(-t3 * 10.0) * 0.25 * absf(sin(TAU * 18.0 * t3))
		data.encode_s16(i * 2, int(clampf(s * 0.8, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
