extends ShipRoom
## BABAK 4 — RUANG VENTILASI.
##
## Peta & kipasnya diwarisi dari DalamKapal/RuangVentilasi (tidak diubah).
## Bara langsung berada di ruang ventilasi (naskah: "biar ga cape gambar").
##
## Minigame bersih-bersih punya TIGA tahap (lihat minigame/BersihVentilasi.gd):
##   1. Buka tutup ventilasi — bar hijau, tekan E pas di hijau, 3x, "BRESHH!"
##   2. Angkat kotorannya    — seret gumpalan sampah ke tempat sampah
##   3. Gosok keraknya       — tahan klik, gosok bolak-balik sampai kinclong
##
## Ruangan ikut bereaksi: tiap tekanan pas membuat satu tumpukan sampah di kipas
## mental dan kipasnya ikut bersih; meleset membuat sampahnya balik.
##
## Navigator: sebelum dibersihkan, ada penanda cahaya + jejak di lantai menuju
## zona ventilasi; sesudah bersih, jejaknya berpindah menunjuk pintu keluar.

@onready var _zona: Interactable = $Interaksi/ZonaBersihkan
@onready var _debu: CPUParticles2D = $Efek/DebuKipas
@onready var _posisi: Marker2D = $Interaksi/PosisiBersihkan
@onready var _pintu_lorong: ExitDoor = $Exits/KeLorong

var _sampah: Array[Node2D] = []
var _sibuk := false
var _nav: Bab1Navigator
var _polish: RoomPolish


func _ready() -> void:
	super()
	# Pintu ventilasi membawa cerita kembali ke lorong (lewat titik simpan).
	Bab1Nav.alihkan(_pintu_lorong, Bab1.LORONG)
	_zona.interacted.connect(_mulai_bersih)
	_nav = Bab1Navigator.new()
	add_child(_nav)
	_nav.ikuti(player)
	_polish = RoomPolish.attach(self, RoomPolish.Mode.VENTILASI)
	var kotor := not ShipStory.ventilasi_bersih
	_set_kotor(kotor)
	if kotor:
		_taruh_sampah()
		_gumam.call_deferred()
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)


## Mimpi tadi masih mengganggu Bara. Diucapkan dalam hati begitu masuk, sambil
## pemain tetap bisa jalan — biar terasa pikiran yang menempel, bukan cutscene.
func _gumam() -> void:
	await _wait(0.6)
	if not is_inside_tree() or ShipStory.ventilasi_bersih:
		return
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.BARA,
			"Mimpi apa aku barusan... Masa Kalpataru bakal jadi separah itu?",
			{"thought": true}),
		ShipChars.line(ShipChars.BARA, "Nggak mungkin, lah. Pasti cuma mimpi.", {"thought": true}),
	])
	if is_instance_valid(dialog):
		dialog.queue_free()


## Penanda & jejak cahaya: ke zona ventilasi, lalu ke pintu keluar.
func _perbarui_navigasi() -> void:
	if not is_instance_valid(_nav):
		return
	_nav.bersihkan()
	if ShipStory.ventilasi_bersih:
		_nav.jejak_ke(_pintu_lorong.global_position)
	else:
		_nav.tandai(_zona.global_position)
		_nav.jejak_ke(_zona.global_position)


func _mulai_bersih(_pemain: Node2D) -> void:
	if _sibuk or ShipStory.ventilasi_bersih:
		return
	_sibuk = true
	_zona.enabled = false
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	if is_instance_valid(_nav):
		_nav.bersihkan()
	await ShipCutscene.walk(self, bara, _posisi.global_position, 90.0).finished

	# Lapisan gelap + papan minigame di atas ruangan.
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	ShipCutscene.set_objective(self, "")

	var mg := BersihVentilasi.new()
	mg.font = Bab1Font.font("regular")
	Bab1Font.pasang(mg)
	layer.add_child(mg)
	# Ruangan ikut bereaksi ke tiap tekanan di tahap 1.
	mg.tekanan.connect(_on_tekanan)
	mg.start()
	await mg.selesai
	await _wait(0.3)
	layer.queue_free()

	for fan in _kipas():
		fan.clean()
	for pile in _sampah:
		if is_instance_valid(pile):
			pile.modulate.a = 0.0
	ShipStory.ventilasi_bersih = true
	_set_kotor(false)
	ShipCutscene.shake(self, camera, 1.5, 0.3)
	Bab1Fx.teks_tengah(self, "Ventilasi bersih!", Color(0.7, 1.0, 0.8), 13)
	await _wait(0.8)
	Bab1.simpan(Bab1.VENTILASI)   # titik simpan: ventilasi beres
	bara.can_move = true
	_sibuk = false
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)


## Satu tekanan di tahap 1: pas = satu tumpukan sampah mental & kipas membaik;
## meleset = semua sampah balik lagi.
func _on_tekanan(pas: bool, combo: int) -> void:
	if pas:
		var idx := combo - 1
		if idx >= 0 and idx < _sampah.size():
			var pile := _sampah[idx]
			var t := create_tween().set_parallel(true)
			t.tween_property(pile, "position", pile.position + Vector2(randf_range(-30, 30), -40), 0.35)
			t.tween_property(pile, "scale", Vector2.ONE * 0.1, 0.3)
			t.tween_property(pile, "modulate:a", 0.0, 0.3)
		for fan in _kipas():
			fan.dirt = 0.7 * (1.0 - float(combo) / BersihVentilasi.TARGET_BUKA)
		if is_instance_valid(_polish):
			_polish.kipas_pas(combo)
		ShipCutscene.shake(self, camera, 1.2, 0.15)
	else:
		if is_instance_valid(_polish):
			_polish.kipas_meleset()
		ShipCutscene.shake(self, camera, 2.4, 0.3)
		for pile in _sampah:
			if pile.modulate.a < 1.0:
				pile.scale = Vector2.ONE * 1.4
				var t := create_tween().set_parallel(true)
				t.tween_property(pile, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.tween_property(pile, "modulate:a", 1.0, 0.15)
		for fan in _kipas():
			fan.dirt = 0.7


func _set_kotor(kotor: bool) -> void:
	_zona.enabled = kotor
	_debu.emitting = kotor
	if is_instance_valid(_polish):
		_polish.set_ventilasi_bersih(not kotor)
	if kotor:
		for fan in _kipas():
			fan.dirt = 0.7


func _taruh_sampah() -> void:
	var fans := _kipas()
	if fans.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in BersihVentilasi.TARGET_BUKA:
		var fan := fans[i % fans.size()]
		var pile := _buat_sampah(rng)
		pile.position = fan.position + Vector2(rng.randf_range(-16, 16), rng.randf_range(-14, 14))
		$Actors.add_child(pile)
		_sampah.append(pile)


## Sampah sementara: poligon cokelat bergumpal (sama seperti ruangan asli).
func _buat_sampah(rng: RandomNumberGenerator) -> Node2D:
	var root := Node2D.new()
	root.z_index = 5
	for lapis in 2:
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		var radius := 8.0 if lapis == 0 else 4.0
		for k in 7:
			var a := TAU * k / 7.0
			pts.append(Vector2(cos(a), sin(a) * 0.7) * radius * rng.randf_range(0.7, 1.2))
		poly.polygon = pts
		poly.color = Color(0.42, 0.33, 0.2) if lapis == 0 else Color(0.62, 0.58, 0.4)
		poly.position = Vector2.ZERO if lapis == 0 else Vector2(rng.randf_range(-3, 3), -2)
		root.add_child(poly)
	return root


func _kipas() -> Array[VentFan]:
	var out: Array[VentFan] = []
	for child in $Actors.get_children():
		if child is VentFan:
			out.append(child)
	return out


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
