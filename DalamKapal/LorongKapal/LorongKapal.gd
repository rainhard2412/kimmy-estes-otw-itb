extends ShipRoom
## Ship hallway. Connects KamarKru and RuangVentilasi, and holds closed doors for the
## rooms of later chapters.
##
## Story: once the ventilation room is clean, walking back into the hallway fires the
## HaikalPanggil trigger. Haikal walks up to Bara, calls him to Felix's workshop, and
## the BengkelWahana door unlocks.

@export_group("Asset (opsional)")
## Kosong = gambar Haikal dari ShipChars.
@export var haikal_texture: Texture2D
@export var haikal_portrait: Texture2D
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

	# Haikal has no walk frames, so he simply appears at his spot.
	var spot: Vector2 = $Markers/PosisiHaikal.global_position
	var haikal := ShipCutscene.make_char(self, ShipChars.HAIKAL, spot, haikal_texture)
	await ShipCutscene.appear(self, haikal, 0.3)
	ShipCutscene.mark(self, haikal, "!", 0.6)
	await ShipCutscene.wait(self, 0.25)

	var dialogue := ShipCutscene.dialogue(self)
	var pic: Texture2D = ShipChars.pic(ShipChars.HAIKAL, haikal_portrait)
	await dialogue.play([
		ShipChars.line(ShipChars.HAIKAL, "Bar, kamu dipanggil Felix untuk ke bengkel sekarang.",
			{"portrait": pic}),
		ShipChars.line(ShipChars.BARA, "Siap kapten.", {"portrait": bara_portrait}),
	])
	dialogue.queue_free()

	# Haikal leaves, the workshop door unlocks.
	ShipCutscene.leave(self, haikal)
	_set_bengkel_open(true)
	print("[Lorong] Pintu BengkelWahana terbuka.")
	bara.can_move = true
	ShipCutscene.refresh_objective(self)


func _set_bengkel_open(value: bool) -> void:
	_pintu_bengkel.locked = not value
	_ke_bengkel.locked = not value
	_info_bengkel.enabled = not value
