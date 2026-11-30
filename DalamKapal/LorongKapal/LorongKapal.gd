extends ShipRoom
## Ship hallway. Connects KamarKru and RuangVentilasi, and holds closed doors for the
## rooms of later chapters.
##
## Story: once the ventilation room is clean, walking back into the hallway fires the
## HaikalPanggil trigger. Haikal walks up to Bara, calls him to Felix's workshop, and
## the BengkelWahana door unlocks.

@export_group("Asset (opsional)")
@export var haikal_texture: Texture2D = preload("res://asset/Char/Haikal/Haikal_20261129131829.png")
@export var haikal_portrait: Texture2D = preload("res://asset/Char/Haikal/Haikal_20261129131829.png")
@export var bara_portrait: Texture2D

@onready var _haikal: StoryTrigger = $Triggers/HaikalPanggil
@onready var _pintu_bengkel: ProximityDoor = $Doors/PintuBengkel
@onready var _ke_bengkel: ExitDoor = $Exits/KeBengkel
@onready var _info_bengkel: Interactable = $Interaksi/InfoBengkel


func _ready() -> void:
	super()
	_haikal.enabled = ShipStory.ventilasi_bersih and not ShipStory.haikal_sudah_panggil
	_haikal.triggered.connect(_on_haikal_panggil)
	_set_bengkel_open(ShipStory.haikal_sudah_panggil)
	ShipCutscene.refresh_objective(self)


func _on_haikal_panggil(_player: Node2D) -> void:
	ShipStory.haikal_sudah_panggil = true
	_play_haikal.call_deferred()


func _play_haikal() -> void:
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO

	# Haikal comes in from down the hallway and walks up to Bara.
	var spot: Vector2 = $Markers/PosisiHaikal.global_position
	var haikal := ShipCutscene.make_actor(self, "Haikal", ShipCutscene.HAIKAL_COLOR,
		spot + Vector2(140, 0), haikal_texture, Vector2(24, 34))
	await ShipCutscene.walk(self, haikal, spot, 110.0).finished
	ShipCutscene.mark(self, haikal, "!", 0.6)
	ShipCutscene.hop(self, haikal.get_node("Sprite"), 3.0)
	await ShipCutscene.wait(self, 0.25)

	var dialogue := ShipCutscene.dialogue(self)
	await dialogue.play([
		{"name": "HAIKAL", "color": ShipCutscene.HAIKAL_COLOR, "portrait": haikal_portrait,
			"text": "Bar kamu di panggil felix ke bengkel sekarang!"},
		{"name": "BARA", "color": ShipCutscene.BARA_COLOR, "portrait": bara_portrait,
			"text": "Okeee Siap Capt "},
	])
	dialogue.queue_free()

	# Haikal heads back the way he came, the workshop door unlocks.
	var out := ShipCutscene.walk(self, haikal, spot + Vector2(160, 0), 110.0)
	out.finished.connect(haikal.queue_free)
	_set_bengkel_open(true)
	print("[Lorong] Pintu BengkelWahana terbuka.")
	bara.can_move = true
	ShipCutscene.refresh_objective(self)


func _set_bengkel_open(value: bool) -> void:
	_pintu_bengkel.locked = not value
	_ke_bengkel.locked = not value
	_info_bengkel.enabled = not value
