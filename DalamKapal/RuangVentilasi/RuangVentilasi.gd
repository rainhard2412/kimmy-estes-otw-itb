extends ShipRoom
## Ventilation room. Bara cleans the vents here.
##
## Press E at Interaksi/ZonaBersihkan to start the combo-ring minigame. Every perfect
## press clears one pile of trash from the fans; one miss and all the trash comes back,
## so the player has to land `combo_needed` presses in a row. When it is done the fans
## spin clean and the dust stops.

const COMBO_SCRIPT := preload("res://minigames/combo_ring/ComboRingMinigame.gd")

## Dirt level the fans start with while the room is still uncleaned.
@export_range(0.0, 1.0) var kipas_kotor := 0.7
## Perfect presses in a row needed to clean the vents.
@export var combo_needed := 5

@onready var _zona: Interactable = $Interaksi/ZonaBersihkan
@onready var _debu: CPUParticles2D = $Efek/DebuKipas
@onready var _posisi: Marker2D = $Interaksi/PosisiBersihkan

var _sampah: Array[Node2D] = []
var _busy := false


func _ready() -> void:
	super()
	_zona.interacted.connect(_on_bersihkan)
	var kotor := not ShipStory.ventilasi_bersih
	_set_kotor(kotor)
	if kotor:
		_spawn_sampah()
	ShipCutscene.refresh_objective(self)


func _on_bersihkan(_player: Node2D) -> void:
	if _busy or ShipStory.ventilasi_bersih:
		return
	_busy = true
	_zona.enabled = false
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	await ShipCutscene.walk(self, bara, _posisi.global_position, 90.0).finished

	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	ShipCutscene.set_objective(self, "")
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.06, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var mg: ComboRingMinigame = COMBO_SCRIPT.new()
	mg.target_streak = combo_needed
	# Left part of the screen, so the fans and their trash stay visible on the right.
	mg.anchor_bottom = 1.0
	mg.anchor_right = 0.55
	layer.add_child(mg)
	mg.attempt.connect(_on_attempt)
	mg.start()
	await mg.finished
	await ShipCutscene.wait(self, 0.4)
	layer.queue_free()

	for fan in _fans():
		fan.clean()
	ShipStory.ventilasi_bersih = true
	_set_kotor(false)
	ShipCutscene.shake(self, camera, 1.5, 0.3)
	bara.can_move = true
	_busy = false
	ShipCutscene.refresh_objective(self)


## A hit clears the next pile of trash; a miss brings every pile back.
func _on_attempt(hit: bool, streak: int) -> void:
	if hit:
		var index := streak - 1
		if index >= 0 and index < _sampah.size():
			var pile := _sampah[index]
			var t := create_tween().set_parallel(true)
			t.tween_property(pile, "scale", Vector2.ONE * 0.1, 0.2)
			t.tween_property(pile, "modulate:a", 0.0, 0.2)
		# The fans clean up a bit with every hit.
		for fan in _fans():
			fan.dirt = kipas_kotor * (1.0 - float(streak) / combo_needed)
	else:
		ShipCutscene.shake(self, camera, 2.0, 0.25)
		for pile in _sampah:
			if pile.modulate.a < 1.0:
				pile.scale = Vector2.ONE * 1.4
				var t := create_tween().set_parallel(true)
				t.tween_property(pile, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.tween_property(pile, "modulate:a", 1.0, 0.15)
		for fan in _fans():
			fan.dirt = kipas_kotor


func _set_kotor(kotor: bool) -> void:
	_zona.enabled = kotor
	_debu.emitting = kotor
	if kotor:
		for fan in _fans():
			fan.dirt = kipas_kotor


## One pile of trash per required press, spread over the fans.
func _spawn_sampah() -> void:
	var fans := _fans()
	if fans.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in combo_needed:
		var fan := fans[i % fans.size()]
		var pile := _make_pile(rng)
		pile.position = fan.position + Vector2(rng.randf_range(-16, 16), rng.randf_range(-14, 14))
		$Actors.add_child(pile)
		_sampah.append(pile)


## Placeholder trash: a lumpy brown polygon with a lighter scrap on top.
func _make_pile(rng: RandomNumberGenerator) -> Node2D:
	var root := Node2D.new()
	root.z_index = 5
	for layer in 2:
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		var radius := 8.0 if layer == 0 else 4.0
		for k in 7:
			var a := TAU * k / 7.0
			pts.append(Vector2(cos(a), sin(a) * 0.7) * radius * rng.randf_range(0.7, 1.2))
		poly.polygon = pts
		poly.color = Color(0.42, 0.33, 0.2) if layer == 0 else Color(0.62, 0.58, 0.4)
		poly.position = Vector2.ZERO if layer == 0 else Vector2(rng.randf_range(-3, 3), -2)
		root.add_child(poly)
	return root


func _fans() -> Array[VentFan]:
	var out: Array[VentFan] = []
	for child in $Actors.get_children():
		if child is VentFan:
			out.append(child)
	return out
