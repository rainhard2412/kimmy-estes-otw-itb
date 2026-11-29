extends ShipRoom
## Ventilation room. Bara cleans the vents here.
##
## Interaksi/ZonaBersihkan is where the cleaning minigame starts; Interaksi/PosisiBersihkan
## marks where Bara should stand while playing it. Until the room is cleaned, the fans
## run dirty (dim and slow) and dust drifts around them.

## Dirt level the fans start with while the room is still uncleaned.
@export_range(0.0, 1.0) var kipas_kotor := 0.7

@onready var _zona: Interactable = $Interaksi/ZonaBersihkan
@onready var _debu: CPUParticles2D = $Efek/DebuKipas


func _ready() -> void:
	super()
	_zona.interacted.connect(_on_bersihkan)
	_set_kotor(not ShipStory.ventilasi_bersih)


func _on_bersihkan(_player: Node2D) -> void:
	# TODO: buka minigame bersih-bersih di sini, jalankan sisa kode ini saat menang.
	for fan in _fans():
		fan.clean()
	ShipStory.ventilasi_bersih = true
	_set_kotor(false)
	print("[Ventilasi] Minigame belum ada -> langsung dianggap bersih. Keluar ke lorong untuk tes Haikal.")


func _set_kotor(kotor: bool) -> void:
	_zona.enabled = kotor
	_debu.emitting = kotor
	if kotor:
		for fan in _fans():
			fan.dirt = kipas_kotor


func _fans() -> Array[VentFan]:
	var out: Array[VentFan] = []
	for child in $Actors.get_children():
		if child is VentFan:
			out.append(child)
	return out
