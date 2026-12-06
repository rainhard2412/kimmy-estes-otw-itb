extends Bab1Arena
## BABAK 2 — MIMPI.
##
## Bab 1 langsung dibuka dengan pertarungan: Bara sudah di dalam WAHANA,
## melawan SATU Batara Kala Kapak. Petunjuk "pencet Z buat nyerang" muncul,
## musuhnya meledak, skor naik. Singkat — ini cuma pengenalan.
##
## Setelah menang, Bara bergumam "Aku tak akan kalah dari kalian..", lalu layar
## berkedip-kedip dan gelap: ternyata semua tadi cuma mimpi. Lanjut ke kamar.
##
## Sentuhan "mimpi": dunia diberi selubung ungu yang berdenyut pelan, dan
## suara arena sedikit diredam, supaya pemain merasa ada yang janggal tanpa
## diberi tahu. Begitu bangun di kamar, warnanya normal — kontras itu yang
## membuat "ternyata mimpi" terasa.


func _siapkan() -> void:
	waves = Bab1Waves.mimpi()
	# Satu musuh, tanpa asteroid berserakan: fokus ke cara menyerang.
	obstacle_count = 2


## Tutorial pertarungan pertama (Chapter/TutorialArena.gd): bidik, serang, perisai
## (waktu dibekukan), dash, sprint. Hanya di Story Mode & kalau pemain belum pernah
## menyelesaikannya (tersimpan di Kemajuan), kecuali `paksa_tutorial`.
var tutorial: TutorialArena = null
var paksa_tutorial := false


func _ready() -> void:
	_selubung_mimpi()
	super()
	if paksa_tutorial or not Kemajuan.tutorial_selesai():
		tutorial = TutorialArena.pasang(self)
		tutorial.selesai.connect(func() -> void: Kemajuan.tandai_tutorial())


func _selesai(_hasil: Dictionary) -> void:
	_hud.show_hint("")
	_hud.show_banner("", 0.0)
	await _bicara([
		ShipChars.line(ShipChars.BARA, "Aku tak akan kalah dari kalian.."),
	])
	if not is_inside_tree():
		return
	await _kedip_lalu_gelap()
	if not is_inside_tree():
		return
	await Bab1.lanjut(Bab1.KAMAR)


## Selubung ungu tipis yang bernapas di atas dunia (di bawah HUD).
func _selubung_mimpi() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.color = Color(0.45, 0.25, 0.75, 0.10)
	layer.add_child(rect)
	var t := create_tween().set_loops()
	t.tween_property(rect, "color:a", 0.18, 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(rect, "color:a", 0.08, 1.8).set_trans(Tween.TRANS_SINE)
