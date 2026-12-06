extends ShipRoom
## BABAK 2 BAB 4 — ADEGAN 1: BAYANG-BAYANG PENGKHIANATAN DI ANJUNGAN.
##
## Scene TURUNAN dari DalamKapal/RuangKendali (peta & perabot sama, file
## aslinya tidak diubah). Yang ditambahkan hanya adegannya.
##
## Jalannya (naskah):
##   SINEMATIK  Lampu anjungan meredup + percikan kabel. Layar radar berkedip
##              MERAH menampilkan transmisi terenkripsi keluar kapal. Hanya
##              bip diagnostik rendah & dengung mesin melemah — TANPA BGM.
##              Kamera mengikuti Bara masuk membawa tabung Benih Loraspirant.
##              Haikal membelakangi konsol, Roiyan bersandar memegangi kepala,
##              Felix di terminal komunikasi.
##   EKSPLORASI Bara dilepas berjalan (singkat) menuju Haikal.
##   DIALOG     Felix membuka kedoknya. Alarm darurat berbunyi cepat, Felix
##              melesat ke hanggar -> DUEL.

const POS_BARA_MASUK := Vector2(208, 296)
const POS_BARA := Vector2(208, 244)
const POS_HAIKAL := Vector2(186, 146)
const POS_ROIYAN := Vector2(128, 206)
const POS_FELIX := Vector2(330, 160)
## Layar radar utama (di atas meja navigasi).
const POS_RADAR := Vector2(224, 92)
## Jarak Bara ke Haikal yang memicu dialog.
const JARAK_PICU := 62.0

@onready var _pintu_lorong: ProximityDoor = $Doors/PintuLorong
@onready var _ke_lorong: ExitDoor = $Exits/KeLorong

var _ambient: CanvasModulate
var _lampu: CanvasLayer
var _alarm: CanvasLayer
var _mesin: AudioStreamPlayer
var _bip: AudioStreamPlayer
var _radar: Node2D
var _radar_label: Label
var _kru := {}
var _kapsul: Node2D
var _percik_t := 1.5
var _bisa_picu := false
var _sibuk := false
var _radar_aktif := true


func _ready() -> void:
	super()
	GameState.story_mode = true
	Bab1Nav.kunci(_ke_lorong)
	_pintu_lorong.locked = true

	_suasana()
	_pasang_radar()
	if player != null:
		player.global_position = POS_BARA_MASUK
		BaraJalan.pasang(player).hadap(&"atas")
	if Bab4Story.pengkhianatan_terungkap:
		# Masuk lagi dari simpanan: langsung ke bagian kabur.
		_langsung_kabur.call_deferred()
	else:
		_adegan.call_deferred()


func _process(delta: float) -> void:
	_percik_t -= delta
	if _percik_t <= 0.0:
		_percik_t = randf_range(1.2, 3.2)
		_percik()
	if _radar_aktif and _radar != null:
		_radar.modulate.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 260.0))
	if _bisa_picu and not _sibuk and is_instance_valid(player) and _kru.has(ShipChars.HAIKAL):
		var haikal: Node2D = _kru[ShipChars.HAIKAL]
		if player.global_position.distance_to(haikal.global_position) < JARAK_PICU:
			_bisa_picu = false
			_dialog_pengkhianatan.call_deferred()


# ------------------------------------------------------------------ suasana

## Lampu meredup, dengung mesin melemah, bip diagnostik rendah. TANPA BGM.
func _suasana() -> void:
	_ambient = CanvasModulate.new()
	_ambient.color = Color(0.42, 0.4, 0.5)
	add_child(_ambient)

	# Lampu darurat merah-oranye berkedip tak beraturan (korslet).
	_lampu = CanvasLayer.new()
	_lampu.layer = 6
	var rect := ColorRect.new()
	rect.color = Color(0.9, 0.25, 0.15, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lampu.add_child(rect)
	add_child(_lampu)
	var t := create_tween().set_loops()
	t.tween_property(rect, "color:a", 0.2, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(rect, "color:a", 0.03, 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(rect, "color:a", 0.14, 0.08)
	t.tween_property(rect, "color:a", 0.02, 0.12)
	t.tween_property(rect, "color:a", 0.18, 0.9).set_trans(Tween.TRANS_SINE)
	_lampu.tree_exited.connect(func() -> void:
		if t.is_valid():
			t.kill())

	# Dengung mesin melemah (loop, pelan) + bip diagnostik frekuensi rendah.
	_mesin = Bab4Sfx.ulang(self, Bab4Sfx.MESIN, -17.0, 0.8)
	_bip = Bab4Sfx.ulang(self, Bab4Sfx.BIP, -22.0, 0.55)


## Layar radar utama: panel merah berkedip + teks transmisi terenkripsi.
func _pasang_radar() -> void:
	_radar = Node2D.new()
	_radar.name = "LayarRadar"
	_radar.position = POS_RADAR
	_radar.z_index = 30
	add_child(_radar)
	var panel := ColorRect.new()
	panel.color = Color(0.5, 0.04, 0.05, 0.55)
	panel.size = Vector2(112, 26)
	panel.position = Vector2(-56, -13)
	_radar.add_child(panel)
	var garis := ColorRect.new()
	garis.color = Color(1.0, 0.3, 0.25, 0.9)
	garis.size = Vector2(112, 1)
	garis.position = Vector2(-56, -13)
	_radar.add_child(garis)
	_radar_label = Bab4Fx.label("TRANSMISI KELUAR\n>>> ENKRIPSI ??? <<<", 4, Color(1.0, 0.55, 0.5))
	_radar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radar_label.size = Vector2(112, 24)
	_radar_label.position = Vector2(-56, -11)
	_radar.add_child(_radar_label)


func _percik() -> void:
	var titik := Vector2(104, 112) if randf() < 0.5 else Vector2(344, 112)
	var cahaya := PointLight2D.new()
	cahaya.texture = Bab4Fx.tekstur_cahaya()
	cahaya.position = titik
	cahaya.energy = 0.0
	cahaya.color = Color(0.8, 0.9, 1.0)
	cahaya.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(cahaya)
	var bunga := CPUParticles2D.new()
	bunga.position = titik
	bunga.z_index = 20
	bunga.amount = 10
	bunga.lifetime = 0.5
	bunga.one_shot = true
	bunga.explosiveness = 0.95
	bunga.direction = Vector2(0, 1)
	bunga.spread = 70.0
	bunga.gravity = Vector2(0, 120)
	bunga.initial_velocity_min = 25.0
	bunga.initial_velocity_max = 70.0
	bunga.scale_amount_min = 0.5
	bunga.scale_amount_max = 1.2
	bunga.color = Color(1.0, 0.85, 0.5)
	add_child(bunga)
	bunga.emitting = true
	Bab4Sfx.main(self, Bab4Sfx.PERCIK, -15.0, randf_range(0.85, 1.15))
	var t := create_tween()
	t.tween_property(cahaya, "energy", 1.3, 0.05)
	t.tween_property(cahaya, "energy", 0.0, 0.28)
	t.tween_callback(cahaya.queue_free)
	bunga.finished.connect(bunga.queue_free)


## Tabung Benih Loraspirant: tanaman kecil + cahaya hijau berdenyut.
func _buat_kapsul() -> Node2D:
	var pot := Node2D.new()
	pot.name = "TabungBenih"
	pot.z_index = 12
	var s := Sprite2D.new()
	s.texture = load("res://asset/Topdown/plantSmall1.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.modulate = Color(0.75, 1.0, 0.8)
	s.scale = Vector2.ONE * 1.3
	pot.add_child(s)
	var cahaya := PointLight2D.new()
	cahaya.texture = Bab4Fx.tekstur_cahaya()
	cahaya.color = Color(0.45, 1.0, 0.6)
	cahaya.energy = 0.7
	cahaya.blend_mode = Light2D.BLEND_MODE_ADD
	cahaya.texture_scale = 0.5
	pot.add_child(cahaya)
	var denyut := create_tween().set_loops()
	denyut.tween_property(cahaya, "energy", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	denyut.tween_property(cahaya, "energy", 0.55, 0.55).set_trans(Tween.TRANS_SINE)
	pot.tree_exited.connect(func() -> void:
		if denyut.is_valid():
			denyut.kill())
	return pot


# ------------------------------------------------------------------ adegan

func _adegan() -> void:
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO

	# Kru sudah di posisi masing-masing.
	_kru[ShipChars.HAIKAL] = Bab4Chars.make_char(self, ShipChars.HAIKAL, POS_HAIKAL)
	_kru[Bab4Chars.ROIYAN] = Bab4Chars.make_char(self, Bab4Chars.ROIYAN, POS_ROIYAN)
	_kru[ShipChars.FELIX] = Bab4Chars.make_char(self, ShipChars.FELIX, POS_FELIX)
	# Haikal MEMBELAKANGI kamera (menghadap konsol): sprite digelapkan sedikit.
	(_kru[ShipChars.HAIKAL].get_node("Sprite") as Sprite2D).modulate = Color(0.78, 0.78, 0.85)
	# Roiyan bersandar memegangi kepala: miring pelan.
	(_kru[Bab4Chars.ROIYAN] as Node2D).rotation = 0.14

	# Bara membawa tabung benih.
	_kapsul = _buat_kapsul()
	bara.add_child(_kapsul)
	_kapsul.position = Vector2(0, -12)

	var cam := camera
	cam.set_process(false)
	var fit_zoom: Vector2 = cam.zoom
	var fit_pos: Vector2 = cam.position

	# --- Sinematik: layar radar merah berkedip.
	cam.zoom = Vector2.ONE * 2.8
	cam.global_position = POS_RADAR + Vector2(0, 10)
	cam.reset_smoothing()
	var fade := Bab1Fx.tirai(self, Color(0, 0, 0, 1), 45)
	await Bab1Fx.tween(self, fade, "color:a", 0.0, 1.2).finished
	if not is_inside_tree():
		return
	Bab4Sfx.main(self, Bab4Sfx.DATA_KIRIM, -12.0)
	await Bab1Fx.wait(self, 1.6)
	if not is_inside_tree():
		return
	fade.get_parent().queue_free()

	# Kamera turun ke kru, lalu ke pintu tempat Bara masuk.
	await Bab1Fx.sorot(self, cam, Vector2(224, 168), 1.7, 2.0)
	if not is_inside_tree():
		return
	var kembali := create_tween().set_parallel(true)
	kembali.tween_property(cam, "zoom", fit_zoom, 1.0).set_trans(Tween.TRANS_CUBIC)
	kembali.tween_property(cam, "position", fit_pos, 1.0).set_trans(Tween.TRANS_CUBIC)
	await kembali.finished
	if not is_inside_tree():
		return

	# Bara masuk ke anjungan.
	await ShipCutscene.walk(self, bara, POS_BARA, 38.0).finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 0.4)

	# --- Eksplorasi singkat: Bara dilepas menuju Haikal.
	cam.set_process(true)
	bara.can_move = true
	ShipCutscene.set_objective(self, "Dekati Kapten Haikal")
	_sibuk = false
	_bisa_picu = true


## Dipicu saat Bara cukup dekat dengan Haikal (atau langsung oleh tes).
func _dialog_pengkhianatan() -> void:
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	var cam := camera
	cam.set_process(false)
	await Bab1Fx.sorot(self, cam, Vector2(224, 168), 1.5, 1.0)
	if not is_inside_tree():
		return

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab4Chars.line(ShipChars.BARA, "Benih Loraspirant sudah aku kunci di kapsul cadangan. Tapi sistem navigasi kita terus mengirim sinyal keluar sejak ledakan tadi... Siapa yang menyalakan pemancar jarak jauh?"),
		Bab4Chars.line(ShipChars.HAIKAL, "Pemancar itu tidak rusak, Bara. Ada yang sengaja membukanya secara manual dari dalam anjungan ini."),
	])
	if not is_inside_tree():
		return
	# Roiyan menegakkan badan, menatap layar.
	create_tween().tween_property(_kru[Bab4Chars.ROIYAN], "rotation", 0.0, 0.4)
	ShipCutscene.mark(self, _kru[Bab4Chars.ROIYAN], "!", 0.8)
	_radar_label.text = "GELOMBANG PEMANDU\nBATARA KALA"
	await dialog.play([
		Bab4Chars.line(Bab4Chars.ROIYAN, "Tunggu... frekuensi gelombang ini... Ini bukan kode armada Wijayakusuma! Ini gelombang pemandu milik kawanan Batara Kala!"),
		Bab4Chars.line(ShipChars.FELIX, "Terlambat. Sinyalnya sudah terkirim penuh."),
	])
	if not is_inside_tree():
		return
	Bab4Sfx.main(self, Bab4Sfx.DATA_KIRIM, -8.0, 0.8)
	_radar_label.text = "TRANSMISI TERKIRIM\n100%"
	ShipCutscene.mark(self, player, "!", 0.8)
	await dialog.play([
		Bab4Chars.line(ShipChars.BARA, "Felix?! Apa maksud kamu?!"),
		Bab4Chars.line(ShipChars.FELIX, "Kalian pikir serangan di Chapter 1 sampai gugurnya Reyhan barusan cuma kebetulan? Setiap rute pelarian Wijayakusuma, setiap titik lemah lambung kapal... aku yang mengirim semuanya ke Batara Kala.", {"bos": true}),
		Bab4Chars.line(ShipChars.HAIKAL, "Jadi selama ini... pengkhianat di dalam kapal kita sendiri adalah kamu, Felix?!"),
		Bab4Chars.line(ShipChars.FELIX, "Aku bukan pengkhianat. Aku memang mata-mata yang ditanam sejak awal. Tugas utamaku cuma dua: memastikan koordinat Planet Kalpataru bocor ke tangan Yang Mulia Amora, dan membawa pulang Benih Loraspirant yang tersisa di kapal ini.", {"bos": true}),
	])
	if not is_inside_tree():
		return
	Bab4Story.pengkhianatan_terungkap = true
	dialog.queue_free()
	await _kabur_felix()


## Alarm darurat berbunyi CEPAT, Felix melesat ke hanggar membajak Gundam.
func _kabur_felix() -> void:
	_radar_aktif = false
	if is_instance_valid(_lampu):
		_lampu.queue_free()
	_alarm = ShipCutscene.alarm_merah(self)
	Bab1Fx.redam(self, _bip, 0.3)
	_bip = Bab4Sfx.ulang(self, Bab4Sfx.ALARM_CEPAT, -10.0)
	ShipCutscene.shake(self, camera, 2.0, 0.8)
	var felix: Node2D = _kru[ShipChars.FELIX]
	ShipCutscene.mark(self, player, "!!", 0.9)
	await Bab1Fx.wait(self, 0.7)
	if not is_inside_tree():
		return
	# Felix menerobos keluar lewat pintu, meninggalkan anjungan.
	Bab4Sfx.main(self, Bab4Sfx.PINTU_SEKAT, -8.0)
	var lari := create_tween()
	lari.tween_property(felix, "global_position", Vector2(felix.global_position.x, 300.0), 0.9) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	lari.parallel().tween_property(felix, "modulate:a", 0.0, 0.9).set_delay(0.3)
	await lari.finished
	if not is_inside_tree():
		return
	var d := Bab1Fx.dialog(self)
	await d.play([
		Bab4Chars.line(ShipChars.HAIKAL, "FELIX!! Dia menuju hanggar! Dia mau membajak Gundam!"),
	])
	d.queue_free()
	if not is_inside_tree():
		return
	await _keluar()


## Masuk dari simpanan setelah kedok terbuka: langsung alarm + keluar.
func _langsung_kabur() -> void:
	_sibuk = true
	player.can_move = false
	_kru[ShipChars.HAIKAL] = Bab4Chars.make_char(self, ShipChars.HAIKAL, POS_HAIKAL)
	_kru[Bab4Chars.ROIYAN] = Bab4Chars.make_char(self, Bab4Chars.ROIYAN, POS_ROIYAN)
	_kru[ShipChars.FELIX] = Bab4Chars.make_char(self, ShipChars.FELIX, POS_FELIX)
	player.global_position = POS_BARA
	await _kabur_felix()


func _keluar() -> void:
	for p: AudioStreamPlayer in [_mesin, _bip]:
		if p != null and is_instance_valid(p):
			Bab1Fx.redam(self, p, 0.8)
	var fade := Bab1Fx.tirai(self, Color(0, 0, 0, 0), 46)
	await Bab1Fx.tween(self, fade, "color:a", 1.0, 0.9).finished
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.DUEL)
