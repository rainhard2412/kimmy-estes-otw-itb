extends ShipRoom
## W.A.H.A.N.A workshop. Felix hands Bara the repair job here.
##
## Story (Bab 1):
## 1. Bara talks to Felix (Interaksi/Felix).
## 2. That unlocks the two repair spots on WAHANA:
##    - Interaksi/PerbaikiTangan: puzzle 1, "tangan nyetrum" (match 3 cables by color).
##    - Interaksi/PerbaikiKaki: puzzle 2, "kaki ketuker" (move cables to the right leg).
## 3. Once both are fixed the emergency alarm should go off (not built yet).
##
## Prop art (workbench, toolbox, tool rack, cable reel) is still being drawn: their
## Sprite2D under Ship/Furniture has no texture yet. Drop the PNG into `texture` in the
## Inspector; the collision is already sized for the planned tile size.

@onready var _felix: Interactable = $Interaksi/Felix
@onready var _tangan: Interactable = $Interaksi/PerbaikiTangan
@onready var _kaki: Interactable = $Interaksi/PerbaikiKaki


func _ready() -> void:
	super()
	_felix.interacted.connect(_on_felix)
	_tangan.interacted.connect(_on_tangan)
	_kaki.interacted.connect(_on_kaki)
	_refresh()


func _on_felix(_player: Node2D) -> void:
	# TODO: layar gelap + dialog Felix & Bara hadap-hadapan.
	if not ShipStory.felix_sudah_bicara:
		ShipStory.felix_sudah_bicara = true
		print("[Bengkel] Tujuan: perbaiki tangan (kabel nyetrum) dan kaki (kabel ketuker) WAHANA.")
	_refresh()


func _on_tangan(_player: Node2D) -> void:
	# TODO: buka minigame puzzle 1 (cocokkan kabel merah/biru/hijau), jalankan sisa kode saat menang.
	ShipStory.tangan_wahana_beres = true
	print("[Bengkel] Minigame tangan belum ada -> langsung dianggap beres.")
	_refresh()
	_cek_selesai()


func _on_kaki(_player: Node2D) -> void:
	# TODO: buka minigame puzzle 2 (pindahkan kabel ke soket kaki yang benar).
	ShipStory.kaki_wahana_beres = true
	print("[Bengkel] Minigame kaki belum ada -> langsung dianggap beres.")
	_refresh()
	_cek_selesai()


func _cek_selesai() -> void:
	if ShipStory.tangan_wahana_beres and ShipStory.kaki_wahana_beres:
		# TODO: alarm darurat merah, pengumuman, panggilan Haikal, lalu masuk battle.
		print("[Bengkel] WAHANA beres. ALARM DARURAT -> battle (belum dibuat).")


## Repair spots only show their "E" hint while there is still work to do.
func _refresh() -> void:
	var dapat_tugas := ShipStory.felix_sudah_bicara
	_tangan.enabled = dapat_tugas and not ShipStory.tangan_wahana_beres
	_kaki.enabled = dapat_tugas and not ShipStory.kaki_wahana_beres
