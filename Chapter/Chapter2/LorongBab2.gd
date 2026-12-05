extends ShipRoom
## BABAK 3 BAB 2 — LORONG KAPAL: dimarahi, lalu benahi lambung kapal.
##
## Peta & pintunya diwarisi dari DalamKapal/LorongKapal (tidak diubah).
##
## Jalannya (naskah):
##   1. Kapal baru kena serangan: lampu darurat, kru sudah berkumpul.
##      Felix & Reyhan memarahi Bara, Haikal melerai dan menyuruh Bara
##      membenarkan bagian kapal yang rusak, lalu ke bengkel.
##   2. Dua titik bocor di dinding lorong (retakan + percikan). Tiap titik:
##      minigame TAMBAL PELAT + LAS (minigame/TambalLambung.gd).
##   3. Dua-duanya beres -> pintu bengkel terbuka -> BENGKEL.
##
## Kru TIDAK menghilang setelah dialog (sama seperti Bab 1): mereka tetap
## berdiri di lorong.

## Dua titik bocor di dinding lorong (koordinat lorong; dinding atas y ~ 18).
## Dipilih di antara pintu-pintu, supaya tidak menutupi pintu mana pun.
const TITIK_BOCOR := [Vector2(456, 34), Vector2(752, 34)]
## Pelat yang pas tiap lubang (TambalLambung.Bentuk): beda-beda biar tidak hafalan.
const BENTUK_BOCOR := [TambalLambung.Bentuk.SEGITIGA, TambalLambung.Bentuk.BUNDAR]

## Posisi kru saat memarahi Bara (dekat pintu ventilasi, tempat Bara muncul).
const POS_BARA := Vector2(392, 96)
const POS_KRU := {
	ShipChars.FELIX: Vector2(430, 74),
	ShipChars.REYHAN: Vector2(466, 92),
	ShipChars.HAIKAL: Vector2(500, 76),
}

@onready var _pintu_bengkel: ProximityDoor = $Doors/PintuBengkel
@onready var _ke_bengkel: ExitDoor = $Exits/KeBengkel

var _nav: Bab1Navigator
var _sibuk := false
var _alarm: CanvasLayer
var _bocor: Array[Interactable] = []
var _tanda_bocor: Array[Node2D] = []
var _percik_t := 0.0


func _ready() -> void:
	super()
	# Semua pintu dikunci kecuali bengkel (yang baru terbuka setelah lambung beres).
	for jalur in ["Exits/KeKamar", "Exits/KeVentilasi", "Exits/KeLabBenih",
			"Exits/KeRuangKendali", "Exits/KeCafeteria"]:
		Bab1Nav.kunci(get_node(jalur) as ExitDoor)
	Bab1Nav.alihkan(_ke_bengkel, Bab2.BENGKEL, Bab2Story.lambung_beres(), Bab2.lanjut)
	_pintu_bengkel.locked = not Bab2Story.lambung_beres()
	var info := get_node_or_null("Interaksi/InfoBengkel") as Interactable
	if info != null:
		info.enabled = false
	# Haikal di lorong Bab 1 dipanggil lewat trigger; di Bab 2 tidak dipakai.
	var trig := get_node_or_null("Triggers/HaikalPanggil") as StoryTrigger
	if trig != null:
		trig.enabled = false

	_nav = Bab1Navigator.new()
	add_child(_nav)
	_nav.ikuti(player)
	_buat_titik_bocor()

	# Kru selalu ada di lorong selama Bab 2 (tidak menghilang).
	for who in POS_KRU:
		ShipCutscene.make_char(self, who, POS_KRU[who])

	if not Bab2Story.lambung_beres():
		_alarm = ShipCutscene.alarm_merah(self)
	if player != null and ShipStory.pending_spawn == "":
		player.global_position = POS_BARA

	if not Bab2Story.dimarahi:
		_dimarahi.call_deferred()
	else:
		_perbarui()


# ------------------------------------------------------------------ adegan

func _dimarahi() -> void:
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	bara.global_position = POS_BARA
	await Bab1Fx.wait(self, 0.6)

	ShipCutscene.shake(self, camera, 2.0, 0.5)
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.FELIX,
			"Bar! kamu ngapain sih maksa banget, berujung malah bikin kita repot."),
		ShipChars.line(ShipChars.REYHAN,
			"Gara-gara kamu Bar, kapal ini jadi rusak, gimana sekarang? Lain kali jangan gegabah lagi."),
		ShipChars.line(ShipChars.BARA, "...", {"thought": true}),
		ShipChars.line(ShipChars.HAIKAL,
			"Udah, gausah berantem kalian semua."),
		ShipChars.line(ShipChars.HAIKAL,
			"Bara, sana kamu benerin bagian kapal yang rusak, habis itu pergi ke bengkel. Felix mau memberitahumu cara merakit senjata dan kemampuan WAHANA."),
		ShipChars.line(ShipChars.BARA, "...siap, capt."),
	])
	dialog.queue_free()

	Bab2Story.dimarahi = true
	Bab2.simpan(Bab2.LORONG)   # titik simpan: sudah dimarahi, tinggal benahi lambung
	bara.can_move = true
	_sibuk = false
	_perbarui()


## Satu titik bocor: dinding retak + percikan. Interactable "E" di bawahnya.
func _buat_titik_bocor() -> void:
	for i in TITIK_BOCOR.size():
		var di: Vector2 = TITIK_BOCOR[i]
		var tanda := Node2D.new()
		tanda.z_index = 30
		tanda.position = di
		add_child(tanda)
		var dari_awal := i
		tanda.draw.connect(func() -> void:
			if _bocor_beres(dari_awal):
				# Sudah ditambal: pelat & jahitan las.
				tanda.draw_rect(Rect2(-7, -6, 14, 12), Color(0.5, 0.55, 0.66))
				tanda.draw_rect(Rect2(-7, -6, 14, 12), Color(1.0, 0.75, 0.35, 0.8), false, 1.0)
				return
			# Lubang: hitam + tepi terkoyak + kedip merah.
			var titik := PackedVector2Array()
			for k in 9:
				var a := TAU * float(k) / 9.0
				titik.append(Vector2(cos(a) * (6.0 + (k % 2) * 2.5), sin(a) * (5.0 + (k % 3))))
			tanda.draw_colored_polygon(titik, Color(0.02, 0.02, 0.05))
			var tepi := titik.duplicate()
			tepi.append(titik[0])
			tanda.draw_polyline(tepi, Color(0.85, 0.45, 0.3), 1.2)
			var denyut := 0.3 + 0.3 * sin(Time.get_ticks_msec() / 230.0 + dari_awal)
			tanda.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 16, Color(1.0, 0.35, 0.3, denyut), 1.0))
		_tanda_bocor.append(tanda)

		var zona := Interactable.new()
		zona.label_text = "Lambung bocor %d" % (i + 1)
		zona.position = di + Vector2(0, 26)
		zona.hint_offset = Vector2(0, -34)
		var bentuk := CollisionShape2D.new()
		var lingkar := CircleShape2D.new()
		lingkar.radius = 22.0
		bentuk.shape = lingkar
		zona.add_child(bentuk)
		add_child(zona)
		zona.interacted.connect(_on_bocor.bind(i))
		_bocor.append(zona)


func _bocor_beres(i: int) -> bool:
	return Bab2Story.lambung_1_beres if i == 0 else Bab2Story.lambung_2_beres


func _process(delta: float) -> void:
	for t in _tanda_bocor:
		if is_instance_valid(t):
			t.queue_redraw()
	# Percikan sesekali dari lubang yang belum ditambal.
	_percik_t -= delta
	if _percik_t <= 0.0:
		_percik_t = randf_range(0.6, 1.4)
		for i in TITIK_BOCOR.size():
			if not _bocor_beres(i):
				Bab2Fx.percik_las(self, TITIK_BOCOR[i], 3)


func _on_bocor(_pemain: Node2D, i: int) -> void:
	if _sibuk or _bocor_beres(i):
		return
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	if is_instance_valid(_nav):
		_nav.bersihkan()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var mg := TambalLambung.new()
	mg.bentuk_benar = BENTUK_BOCOR[i]
	mg.judul = "Tambal lambung bocor %d/2" % (i + 1)
	mg.font = Bab1Font.font("regular")
	Bab1Font.pasang(mg)
	layer.add_child(mg)
	mg.dicoba.connect(func(benar: bool) -> void:
		ShipCutscene.shake(self, camera, 1.2 if benar else 2.2, 0.2))
	mg.start()
	await mg.selesai
	await Bab1Fx.wait(self, 0.3)
	layer.queue_free()
	if not is_inside_tree():
		return

	if i == 0:
		Bab2Story.lambung_1_beres = true
	else:
		Bab2Story.lambung_2_beres = true
	Bab2Fx.percik_las(self, TITIK_BOCOR[i], 10)
	ShipCutscene.shake(self, camera, 1.5, 0.3)
	Bab1Fx.teks_tengah(self, "Lambung %d rapat!" % (i + 1), Color(0.6, 1.0, 0.7), 12)
	Bab2.simpan(Bab2.LORONG)   # titik simpan: satu lubang beres
	bara.can_move = true
	_sibuk = false
	_perbarui()

	if Bab2Story.lambung_beres():
		await _lambung_selesai()


## Dua lubang rapat: alarm padam, Haikal lewat radio, pintu bengkel terbuka.
func _lambung_selesai() -> void:
	if is_instance_valid(_alarm):
		_alarm.queue_free()
	await Bab1Fx.wait(self, 0.6)
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.HAIKAL, "Tekanan kabin normal lagi. Kerja bagus, Bar."),
		ShipChars.line(ShipChars.HAIKAL, "Sekarang ke bengkel, Felix sudah nunggu."),
	])
	dialog.queue_free()
	_perbarui()


# ------------------------------------------------------------------ tampilan

func _perbarui() -> void:
	for i in _bocor.size():
		_bocor[i].enabled = not _bocor_beres(i)
	var terbuka := Bab2Story.lambung_beres()
	_pintu_bengkel.locked = not terbuka
	Bab1Nav.set_aktif(_ke_bengkel, terbuka)
	_perbarui_navigasi()
	ShipCutscene.set_objective(self, _tujuan())
	var hud := get_node_or_null("ObjectiveHud/Panel")
	if hud != null:
		Bab1Font.pasang(hud)


func _tujuan() -> String:
	if not Bab2Story.lambung_beres():
		var sisa := int(not Bab2Story.lambung_1_beres) + int(not Bab2Story.lambung_2_beres)
		return "Tambal lambung kapal yang bocor (%d lagi)" % sisa
	return "Pergi ke bengkel"


func _perbarui_navigasi() -> void:
	if not is_instance_valid(_nav):
		return
	_nav.bersihkan()
	if Bab2Story.lambung_beres():
		_nav.jejak_ke(_ke_bengkel.global_position)
		_nav.tandai(_ke_bengkel.global_position)
		return
	var dekat := Vector2.INF
	for i in TITIK_BOCOR.size():
		if _bocor_beres(i):
			continue
		var p: Vector2 = TITIK_BOCOR[i] + Vector2(0, 26)
		_nav.tandai(p)
		if is_instance_valid(player) and (dekat == Vector2.INF \
				or p.distance_to(player.global_position) < dekat.distance_to(player.global_position)):
			dekat = p
	if dekat != Vector2.INF:
		_nav.jejak_ke(dekat)
