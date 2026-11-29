extends ShipRoom
## Bara's crew quarters. Chapter 1 starts here.
##
## Story: Bara wakes up next to his bunk (spawn "Kasur"). The IntroReyhan trigger sits
## on that spot, so it fires as soon as the room opens: that is where the
## "Reyhan kicks the door open" cutscene goes. Markers/PosisiReyhan is where Reyhan
## should stand. The cutscene itself lives in Scene/Chapter1 and is not wired up yet.

@onready var _intro: StoryTrigger = $Triggers/IntroReyhan


func _ready() -> void:
	super()
	_intro.enabled = not ShipStory.intro_kamar_selesai
	_intro.triggered.connect(_on_intro)


func _on_intro(_player: Node2D) -> void:
	# TODO: putar cutscene Reyhan dobrak pintu di sini (Reyhan di Markers/PosisiReyhan).
	ShipStory.intro_kamar_selesai = true
	print("[KamarKru] Tujuan: bersihkan ruang ventilasi (keluar lewat pintu, ke lorong).")
