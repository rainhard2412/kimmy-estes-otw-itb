extends ShipRoom
## Ship hallway. Connects KamarKru and RuangVentilasi, and holds closed doors for the
## rooms of later chapters.
##
## Story: once the ventilation room is clean, walking back into the hallway fires the
## HaikalPanggil trigger (Haikal calls Bara to the workshop) and unlocks BengkelWahana.

@onready var _haikal: StoryTrigger = $Triggers/HaikalPanggil
@onready var _pintu_bengkel: ProximityDoor = $Doors/PintuBengkel
@onready var _ke_bengkel: ExitDoor = $Exits/KeBengkel
@onready var _info_bengkel: Interactable = $Interaksi/InfoBengkel


func _ready() -> void:
	super()
	_haikal.enabled = ShipStory.ventilasi_bersih and not ShipStory.haikal_sudah_panggil
	_haikal.triggered.connect(_on_haikal_panggil)
	_set_bengkel_open(ShipStory.haikal_sudah_panggil)


func _on_haikal_panggil(_player: Node2D) -> void:
	# TODO: munculkan Haikal di Markers/PosisiHaikal dan putar dialognya di sini.
	ShipStory.haikal_sudah_panggil = true
	# Called from a physics callback: toggling door collisions has to wait a frame.
	_set_bengkel_open.call_deferred(true)
	print("[Lorong] Pintu BengkelWahana terbuka.")


func _set_bengkel_open(value: bool) -> void:
	_pintu_bengkel.locked = not value
	_ke_bengkel.locked = not value
	_info_bengkel.enabled = not value
