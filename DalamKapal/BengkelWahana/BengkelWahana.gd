extends ShipRoom
## W.A.H.A.N.A workshop. Felix hands Bara the repair job here, and after the
## repairs the chapter's emergency alarm goes off.
##
## Story (Bab 1):
## 1. Bara talks to Felix (Interaksi/Felix) -> dialog tugas perbaikan.
## 2. That unlocks the two repair spots on WAHANA:
##    - Interaksi/PerbaikiTangan: puzzle 1, "tangan nyetrum" (match 3 cables by color).
##    - Interaksi/PerbaikiKaki: puzzle 2, "kaki ketuker" (move cables to the right leg).
## 3. Once both are fixed: alarm darurat merah + pengumuman Reyhan, Haikal
##    menugaskan Bara, lalu masuk pertarungan (ChapterFlow.mulai_perang_bab1()).
##
## Prop art (workbench, toolbox, tool rack, cable reel) is still being drawn: their
## Sprite2D under Ship/Furniture has no texture yet. Drop the PNG into `texture` in the
## Inspector; the collision is already sized for the planned tile size.

@export_group("Asset (opsional)")
@export var bara_portrait: Texture2D
@export var felix_portrait: Texture2D
@export var reyhan_portrait: Texture2D
@export var haikal_portrait: Texture2D
## Kosong = gambar Haikal dari ShipChars.
@export var haikal_texture: Texture2D

@onready var _felix: Interactable = $Interaksi/Felix
@onready var _tangan: Interactable = $Interaksi/PerbaikiTangan
@onready var _kaki: Interactable = $Interaksi/PerbaikiKaki

var _busy := false


func _ready() -> void:
	super()
	_felix.interacted.connect(_on_felix)
	_tangan.interacted.connect(_on_tangan)
	_kaki.interacted.connect(_on_kaki)
	_refresh()
	ShipCutscene.refresh_objective(self)


func _on_felix(_player: Node2D) -> void:
	if _busy or ShipStory.felix_sudah_bicara:
		return
	_busy = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO

	var dialogue := ShipCutscene.dialogue(self)
	await dialogue.play([
		ShipChars.line(ShipChars.FELIX,
			"Bar, tolong ya, ini sistem listrik sama kabel ada yang bermasalah.",
			{"portrait": ShipChars.pic(ShipChars.FELIX, felix_portrait)}),
		ShipChars.line(ShipChars.BARA, "Oke, tak periksa sekalian perbaiki.",
			{"portrait": ShipChars.pic(ShipChars.BARA, bara_portrait)}),
	])
	dialogue.queue_free()

	ShipStory.felix_sudah_bicara = true
	bara.can_move = true
	_busy = false
	_refresh()
	ShipCutscene.refresh_objective(self)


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
	if _busy or not (ShipStory.tangan_wahana_beres and ShipStory.kaki_wahana_beres):
		return
	if ShipStory.perang_bab1_mulai:
		return
	ShipStory.perang_bab1_mulai = true
	_alarm_darurat()


## Alarm merah, pengumuman Reyhan, lalu Haikal menugaskan Bara dan pertarungan
## Bab 1 dimulai.
func _alarm_darurat() -> void:
	_busy = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	_tangan.enabled = false
	_kaki.enabled = false

	var alarm := ShipCutscene.alarm_merah(self)
	ShipCutscene.shake(self, camera, 2.5, 0.6)
	await ShipCutscene.wait(self, 0.8)

	var dialogue := ShipCutscene.dialogue(self)
	dialogue.layer = 25
	await dialogue.play([
		ShipChars.line(ShipChars.REYHAN,
			"PERHATIAN SELURUH ANGGOTA WIJAYAKUSUMA. WASPADA! Kawanan Batara Kala telah masuk ke area kita! WASPADA!",
			{"portrait": ShipChars.pic(ShipChars.REYHAN, reyhan_portrait)}),
	])

	# Haikal comes to give Bara his orders (no walk frames: he appears).
	var spot := bara.global_position + Vector2(36, 0)
	var haikal := ShipCutscene.make_char(self, ShipChars.HAIKAL, spot, haikal_texture)
	await ShipCutscene.appear(self, haikal, 0.3)
	ShipCutscene.mark(self, haikal, "!", 0.6)
	await ShipCutscene.wait(self, 0.25)

	var pic: Texture2D = ShipChars.pic(ShipChars.HAIKAL, haikal_portrait)
	await dialogue.play([
		ShipChars.line(ShipChars.HAIKAL,
			"Bara, Felix lagi bersihin Batara Kala di area lain yang lebih banyak. Tolong kamu bersihkan yang di sekitar kapal perang kita. Ini darurat! Segera laksanakan.",
			{"portrait": pic}),
		ShipChars.line(ShipChars.BARA,
			"Tapi kapten, aku hanya menguasai dasarnya. Aku masih belum mahir.",
			{"portrait": ShipChars.pic(ShipChars.BARA, bara_portrait)}),
		ShipChars.line(ShipChars.HAIKAL,
			"Aku percaya kamu, Bar! Aku dan Reyhan akan membantu menggunakan kapal perang. Cukup lawan yang susah dijangkau saja!",
			{"portrait": pic}),
	])
	dialogue.queue_free()
	alarm.queue_free()

	ChapterFlow.mulai_perang_bab1()


## Repair spots only show their "E" hint while there is still work to do.
func _refresh() -> void:
	var dapat_tugas := ShipStory.felix_sudah_bicara
	_felix.enabled = not ShipStory.felix_sudah_bicara
	_tangan.enabled = dapat_tugas and not ShipStory.tangan_wahana_beres
	_kaki.enabled = dapat_tugas and not ShipStory.kaki_wahana_beres
