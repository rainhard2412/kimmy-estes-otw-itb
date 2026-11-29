extends ShipRoom
## Bara's crew quarters. Chapter 1 starts here.
##
## Story: the first time the room opens, the intro cutscene plays: Bara wakes up in
## his bunk (eyes blink open), Rehan kicks the door open, tells him to clean the
## ventilation, then leaves. After that Bara walks out to the hallway.
## Rehan uses the Godot icon as placeholder art (set `rehan_texture` to replace it).

const EYE_SHADER := preload("res://Scene/Chapter1/EyeOverlay.gdshader")

@export_group("Asset (opsional)")
@export var rehan_texture: Texture2D
@export var bara_portrait: Texture2D
@export var rehan_portrait: Texture2D
## Door kick sound. Empty = generated placeholder.
@export var door_sound: AudioStream

@export_group("Cutscene")
## Turn off to skip the intro while testing the map.
@export var play_cutscene := true
## Camera zoom on Bara's face at the start.
@export var closeup_zoom := 5.0

@onready var _intro: StoryTrigger = $Triggers/IntroReyhan

var _eye_mat: ShaderMaterial


func _ready() -> void:
	super()
	# The intro is started from here, not by walking into the trigger.
	_intro.enabled = false
	if play_cutscene and not ShipStory.intro_kamar_selesai:
		_run_intro.call_deferred()
	else:
		ShipStory.intro_kamar_selesai = true
		ShipCutscene.refresh_objective(self)


func _run_intro() -> void:
	var cam := camera
	var bara: ShipPlayer = player
	var bara_sprite: Node2D = bara.get_node("Sprite")
	var stand_pos := bara.global_position
	var lie_pos: Vector2 = $Ship/Furniture/KasurBara.global_position + Vector2(0, -6)
	var rehan_spot: Vector2 = $Markers/PosisiReyhan.global_position
	var door: Node2D = $Doors/PintuLorong

	# The fitted camera view to return to after the close-up.
	var fit_zoom := cam.zoom
	var fit_pos := cam.position
	cam.set_process(false)

	# Bara asleep in bed, camera on his face, eyes shut.
	bara.can_move = false
	bara.get_node("Collision").disabled = true
	bara.global_position = lie_pos
	bara_sprite.rotation = -PI / 2.0
	cam.zoom = Vector2.ONE * closeup_zoom
	cam.global_position = lie_pos
	var eyes := _make_eyes()

	var dialogue := ShipCutscene.dialogue(self)
	var sfx := AudioStreamPlayer.new()
	sfx.stream = door_sound if door_sound else ShipCutscene.make_door_sfx()
	sfx.volume_db = -2.0
	add_child(sfx)

	# Short, sleepy blinks (kept brief on purpose).
	await ShipCutscene.wait(self, 0.5)
	await _eyes_to(0.18, 0.45)
	await ShipCutscene.wait(self, 0.15)
	await _eyes_to(0.0, 0.25)
	await ShipCutscene.wait(self, 0.3)
	await _eyes_to(0.4, 0.4)
	ShipCutscene.tween(self, _eye_mat, "shader_parameter/blur", 2.0, 0.4)
	await _eyes_to(0.05, 0.25)
	await ShipCutscene.wait(self, 0.2)

	# BRAKK! Rehan kicks the door open.
	var rehan := ShipCutscene.make_actor(self, "Rehan", ShipCutscene.REHAN_COLOR,
		door.global_position + Vector2(0, 4), rehan_texture)
	sfx.play()
	ShipCutscene.shake(self, cam, 4.0, 0.5)
	ShipCutscene.walk(self, rehan, rehan_spot, 160.0)

	# Eyes snap open in shock.
	ShipCutscene.tween(self, _eye_mat, "shader_parameter/blur", 0.0, 0.4)
	await _eyes_to(1.0, 0.25, Tween.TRANS_EXPO)
	ShipCutscene.mark(self, bara, "!")
	ShipCutscene.hop(self, bara_sprite, 3.0)
	await ShipCutscene.wait(self, 0.6)
	eyes.queue_free()

	# Zoom out to the whole room.
	ShipCutscene.tween(self, cam, "zoom", fit_zoom, 1.4, Tween.TRANS_CUBIC)
	await ShipCutscene.tween(self, cam, "position", fit_pos, 1.4, Tween.TRANS_CUBIC).finished
	ShipCutscene.mark(self, rehan, "!!")
	ShipCutscene.hop(self, rehan.get_node("Sprite"), 3.0)

	dialogue.line_started.connect(func(_i: int, line: Dictionary) -> void:
		if line.get("action") == "get_up":
			bara_sprite.rotation = 0.0
			ShipCutscene.walk(self, bara, stand_pos, 120.0)
			ShipCutscene.hop(self, bara_sprite, 4.0))
	await dialogue.play([
		{"name": "REHAN", "color": ShipCutscene.REHAN_COLOR, "portrait": rehan_portrait,
			"text": "BAR BANGUN BAR......"},
		{"name": "REHAN", "color": ShipCutscene.REHAN_COLOR, "portrait": rehan_portrait,
			"text": "Ngapain masih tidur, itu loh ventilasi kapal kotor banget, mambu pesing, bersihin sana!"},
		{"name": "BARA", "color": ShipCutscene.BARA_COLOR, "portrait": bara_portrait,
			"text": "Iya iya, aku bersihin sekarang.", "action": "get_up"},
		{"name": "BARA", "color": ShipCutscene.BARA_COLOR, "portrait": bara_portrait, "thought": true,
			"text": "Mimpi apa aku barusan..."},
	])

	# Rehan leaves through the door; Bara gets control.
	var out := ShipCutscene.walk(self, rehan, door.global_position + Vector2(0, 30), 90.0)
	out.finished.connect(rehan.queue_free)

	bara.global_position = stand_pos
	bara_sprite.rotation = 0.0
	bara.get_node("Collision").disabled = false
	cam.set_process(true)
	ShipStory.intro_kamar_selesai = true
	bara.can_move = true
	dialogue.queue_free()
	ShipCutscene.refresh_objective(self)


## Full-screen eyelid overlay. Returns its CanvasLayer (free it to remove).
func _make_eyes() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eye_mat = ShaderMaterial.new()
	_eye_mat.shader = EYE_SHADER
	_eye_mat.set_shader_parameter("open", 0.0)
	_eye_mat.set_shader_parameter("blur", 3.0)
	_eye_mat.set_shader_parameter("softness", 0.12)
	rect.material = _eye_mat
	layer.add_child(rect)
	return layer


func _eyes_to(open: float, dur: float, trans := Tween.TRANS_SINE) -> void:
	await ShipCutscene.tween(self, _eye_mat, "shader_parameter/open", open, dur, trans).finished
