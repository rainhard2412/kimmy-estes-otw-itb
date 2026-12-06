extends ShipRoom
## BABAK 4 BAB 4 — ADEGAN 3: KEHANCURAN PLANET KALPATARU & KEDATANGAN AMORA.
##
## Scene TURUNAN dari DalamKapal/RuangKendali (file aslinya tidak diubah).
##
## Jalannya (naskah):
##   1. Pintu sekat anjungan terbuka otomatis (Bara & Roiyan masuk, Haikal tak
##      ada lagi). Layar hologram utama menyala: citra satelit Planet Kalpataru.
##   2. AMORA melayang di orbit planet & melepas gelombang energi penghancur
##      yang membelah inti planet sampai jadi debu (Integritas 0%).
##        Roiyan : "Tidak... tidak mungkin..."  (Amora = dewa, tidak berbicara)
##        Bara   : "...benih Loraspirant ini satu-satunya harapan..."
##   3. Radar jarak dekat berbunyi nyaring: Amora melesat menuju Wijayakusuma
##      setelah mengunci sinyal benih (tanpa dialog Amora). Bara memerintahkan
##      perisai cadangan -> AMORA (pertarungan).
##
## ASET: planet = sprite asteroid `large` yang sudah ada (diwarnai & dipecah jadi
## kepingan lewat kode). Amora = gambar milik pemilik. Panel hologram, gelombang
## & retakan adalah efek/UI yang digambar kode, bukan aset gambar.

const TEX_PLANET := preload("res://asset/asteroids/large/a10000.png")

const POS_BARA_MASUK := Vector2(208, 292)
const POS_BARA := Vector2(236, 238)
const POS_ROIYAN := Vector2(172, 246)

## Panel hologram (koordinat layar 320x180).
const PANEL_POS := Vector2(60, 8)
const PANEL_UKURAN := Vector2(200, 106)
const PUSAT_PLANET := Vector2(88, 56)       # relatif panel
const POS_AMORA_HOLO := Vector2(158, 30)    # relatif panel
const KOTAK_POTONG := Vector2i(5, 4)        # kepingan planet

@onready var _pintu_lorong: ProximityDoor = $Doors/PintuLorong
@onready var _ke_lorong: ExitDoor = $Exits/KeLorong

var _ambient: CanvasModulate
var _musik: AudioStreamPlayer
var _alarm: CanvasLayer
var _holo_layer: CanvasLayer
var _panel: Control
var _isi: Control           # area potong (clip) di dalam panel
var _planet: Node2D         # kumpulan planet + retakan
var _planet_sprite: Sprite2D
var _amora: Sprite2D
var _label_integritas: Label
var _label_judul: Label
var _label_radar: Label
var _bara: ShipPlayer
var _roiyan: StaticBody2D
var _pecahan: Array[Sprite2D] = []
var _gelombang: Node2D
var _sibuk := false


func _ready() -> void:
	super()
	GameState.story_mode = true
	Bab1Nav.kunci(_ke_lorong)
	_ambient = CanvasModulate.new()
	_ambient.color = Color(0.5, 0.52, 0.64)
	add_child(_ambient)
	_bara = player
	_bara.can_move = false
	_bara.global_position = POS_BARA_MASUK
	BaraJalan.pasang(_bara).hadap(&"atas")
	_pintu_lorong.state_changed.connect(_pintu_berubah)
	_adegan.call_deferred()


func _pintu_berubah(st: ProximityDoor.State) -> void:
	if st != ProximityDoor.State.CLOSED:
		Bab4Sfx.main(self, Bab4Sfx.PINTU_SEKAT, -8.0)


# ------------------------------------------------------------------ alur

func _adegan() -> void:
	_sibuk = true
	var cam := camera
	var tirai := Bab1Fx.tirai(self, Color(0, 0, 0, 1), 45)
	_musik = Bab4Bgm.putar(self, Bab4Bgm.HANCUR, -14.0)
	await Bab1Fx.tween(self, tirai, "color:a", 0.0, 1.0).finished
	if not is_inside_tree():
		return
	tirai.get_parent().queue_free()

	# 1. Pintu sekat terbuka otomatis; Bara & Roiyan masuk.
	_roiyan = Bab4Chars.make_char(self, Bab4Chars.ROIYAN, Vector2(POS_BARA_MASUK.x - 22, 318))
	_roiyan.modulate.a = 0.0
	await ShipCutscene.walk(self, _bara, POS_BARA, 42.0).finished
	if not is_inside_tree():
		return
	_roiyan.modulate.a = 1.0
	await ShipCutscene.walk(self, _roiyan, POS_ROIYAN, 42.0).finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 0.5)

	# 2. Hologram menyala.
	_bangun_hologram()
	Bab4Sfx.main(self, Bab4Sfx.HOLOGRAM, -6.0)
	await Bab1Fx.tween(self, _panel, "modulate:a", 1.0, 0.8).finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 1.2)
	if not is_inside_tree():
		return

	# Amora muncul melayang di orbit.
	await Bab1Fx.tween(self, _amora, "modulate:a", 0.9, 1.0).finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 0.8)
	await _hancurkan_planet()
	if not is_inside_tree():
		return

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab4Chars.line(Bab4Chars.ROIYAN, "Tidak... tidak mungkin... Koordinat yang dibocorkan Felix... Planet Kalpataru... hancur... semuanya musnah dalam sekejap..."),
		Bab4Chars.line(ShipChars.BARA, "Kalau Kalpataru sudah hancur... berarti benih Loraspirant ini satu-satunya harapan yang tersisa di alam semesta untuk menumbuhkan Kalpataru kembali."),
	])
	if not is_inside_tree():
		return
	Bab4Story.planet_hancur = true

	# 3. Radar jarak dekat nyaring: Amora menuju Wijayakusuma.
	await _radar_amora()
	if not is_inside_tree():
		return
	await dialog.play([
		Bab4Chars.line(ShipChars.BARA, "Roiyan, aktifkan seluruh perisai cadangan kapal. Aku tidak akan membiarkan dia mengambil benih ini."),
	])
	dialog.queue_free()
	if not is_inside_tree():
		return
	await _keluar()


func _keluar() -> void:
	for p: Node in [_musik]:
		if p != null and is_instance_valid(p):
			Bab1Fx.redam(self, _musik, 0.8)
	# Perisai cadangan menyala: kilatan biru singkat sebelum bertarung.
	var kilat := Bab1Fx.tirai(self, Color(0.4, 0.7, 1.0, 0.0), 46)
	var t := create_tween()
	t.tween_property(kilat, "color:a", 0.5, 0.25)
	t.tween_property(kilat, "color", Color(0, 0, 0, 1), 0.8)
	await t.finished
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.CRADLE)


# ------------------------------------------------------------------ hologram

func _bangun_hologram() -> void:
	_holo_layer = CanvasLayer.new()
	_holo_layer.layer = 8
	add_child(_holo_layer)
	_panel = Control.new()
	_panel.position = PANEL_POS
	_panel.size = PANEL_UKURAN
	_panel.modulate.a = 0.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holo_layer.add_child(_panel)

	var latar := ColorRect.new()
	latar.color = Color(0.03, 0.14, 0.22, 0.82)
	latar.size = PANEL_UKURAN
	latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(latar)
	# Bingkai tipis.
	for r: Rect2 in [Rect2(0, 0, PANEL_UKURAN.x, 1), Rect2(0, PANEL_UKURAN.y - 1, PANEL_UKURAN.x, 1),
			Rect2(0, 0, 1, PANEL_UKURAN.y), Rect2(PANEL_UKURAN.x - 1, 0, 1, PANEL_UKURAN.y)]:
		var b := ColorRect.new()
		b.color = Color(0.4, 0.85, 1.0, 0.9)
		b.position = r.position
		b.size = r.size
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(b)

	# Area isi (dipotong supaya kepingan tidak bocor keluar panel).
	_isi = Control.new()
	_isi.position = Vector2(1, 12)
	_isi.size = PANEL_UKURAN - Vector2(2, 24)
	_isi.clip_contents = true
	_isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_isi)

	# Planet Kalpataru (sprite asteroid yang sudah ada, diwarnai hijau-biru).
	_planet = Node2D.new()
	_planet.position = PUSAT_PLANET - _isi.position
	_isi.add_child(_planet)
	_planet_sprite = Sprite2D.new()
	_planet_sprite.texture = TEX_PLANET
	_planet_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_planet_sprite.scale = Vector2.ONE * 0.3
	_planet_sprite.modulate = Color(0.45, 0.95, 0.75, 0.95)
	_planet.add_child(_planet_sprite)
	var cahaya := Bab4Fx.kilau(_planet, Vector2.ZERO, 120.0, Color(0.3, 0.9, 0.6, 0.18), -1)
	cahaya.name = "Aura"

	# Amora melayang di orbit (transparan dulu).
	_amora = Sprite2D.new()
	_amora.texture = Bab4Chars.TEX_AMORA_SUMBER
	_amora.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_amora.scale = Vector2.ONE * 0.026
	_amora.position = POS_AMORA_HOLO - _isi.position
	_amora.modulate = Color(0.75, 0.92, 1.0, 0.0)
	_isi.add_child(_amora)
	var melayang := create_tween().set_loops()
	melayang.tween_property(_amora, "position:y", _amora.position.y - 3.0, 1.6).set_trans(Tween.TRANS_SINE)
	melayang.tween_property(_amora, "position:y", _amora.position.y + 3.0, 1.6).set_trans(Tween.TRANS_SINE)

	# Teks.
	_label_judul = Bab4Fx.label("CITRA SATELIT  -  PLANET KALPATARU", 5, Color(0.6, 0.95, 1.0))
	_label_judul.position = Vector2(5, 3)
	_panel.add_child(_label_judul)
	_label_integritas = Bab4Fx.label("INTEGRITAS PLANET: 100%", 6, Color(0.5, 1.0, 0.65), "bold")
	_label_integritas.position = Vector2(5, PANEL_UKURAN.y - 11)
	_panel.add_child(_label_integritas)
	_label_radar = Bab4Fx.label("", 5, Color(1.0, 0.4, 0.35), "bold")
	_label_radar.position = Vector2(100, PANEL_UKURAN.y - 11)
	_label_radar.size = Vector2(98, 10)
	_label_radar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_label_radar)

	# Kedip halus hologram.
	var f := create_tween().set_loops()
	f.tween_property(latar, "modulate:a", 0.8, 0.12)
	f.tween_property(latar, "modulate:a", 1.0, 0.3)
	f.tween_interval(0.6)


## Amora melepas gelombang energi penghancur yang membelah inti planet.
func _hancurkan_planet() -> void:
	# Amora mengangkat tangan: berkilau, mengisi tenaga.
	Bab4Sfx.main(self, Bab4Sfx.MERIAM_ISI, -6.0, 0.7)
	var kilau := Bab4Fx.kilau(_isi, _amora.position + Vector2(0, 2), 22.0, Color(1.0, 0.85, 0.45, 0.0), 5)
	var ti := create_tween()
	ti.tween_property(kilau, "modulate:a", 0.95, 1.2)
	ti.parallel().tween_property(kilau, "scale", kilau.scale * 2.2, 1.2)
	await ti.finished
	if not is_inside_tree():
		return

	# Gelombang penghancur: berkas ke planet + cincin melebar.
	Bab4Sfx.main(self, Bab4Sfx.PLANET_HANCUR, -2.0)
	_gelombang = Node2D.new()
	_gelombang.z_index = 6
	_isi.add_child(_gelombang)
	var dari: Vector2 = _amora.position + Vector2(-4, 4)
	var ke: Vector2 = _planet.position
	var radius := [0.0]
	var kuat := [1.0]
	_gelombang.draw.connect(func() -> void:
		var c := Color(1.0, 0.8, 0.45, kuat[0])
		_gelombang.draw_line(dari, ke, c, 5.0)
		_gelombang.draw_line(dari, ke, Color(1, 1, 1, kuat[0]), 2.0)
		if radius[0] > 0.0:
			_gelombang.draw_arc(ke, radius[0], 0.0, TAU, 48, c, 2.5, true))
	_gelombang.queue_redraw()
	var tg := create_tween().set_parallel(true)
	tg.tween_method(func(v: float) -> void:
		radius[0] = v
		_gelombang.queue_redraw(), 0.0, 130.0, 1.6)
	tg.tween_method(func(v: float) -> void:
		kuat[0] = v
		_gelombang.queue_redraw(), 1.0, 0.0, 1.8).set_delay(0.2)
	kilau.queue_free()
	Bab4Fx.goyang(self, camera, 3.0, 1.0)

	# Planet retak dari inti, berguncang.
	_retakan()
	var guncang := create_tween()
	for i in 14:
		guncang.tween_property(_planet, "position", PUSAT_PLANET - _isi.position + Vector2(randf_range(-2, 2), randf_range(-2, 2)), 0.06)
	_hitung_integritas(100, 0, 1.8)
	await Bab1Fx.wait(self, 1.4)
	if not is_inside_tree():
		return

	# Terbelah: kepingan terlempar, jadi debu.
	_pecah_planet()
	Bab4Fx.kedip(self, _flash(), 0.7, 0.04, 0.6, Color(0.9, 1.0, 0.95))
	Bab4Fx.goyang(self, camera, 6.0, 1.4)
	await Bab1Fx.wait(self, 2.2)
	if not is_inside_tree():
		return
	_label_integritas.text = "INTEGRITAS PLANET: 0%"
	_label_integritas.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	_label_judul.text = "SINYAL KALPATARU HILANG"
	_label_judul.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	if is_instance_valid(_gelombang):
		_gelombang.queue_free()
	await Bab1Fx.wait(self, 1.0)


## Retakan bercahaya dari inti planet (efek garis, bukan aset gambar).
func _retakan() -> void:
	var retak := Node2D.new()
	retak.z_index = 3
	_planet.add_child(retak)
	var progres := [0.0]
	var garis: Array = []
	for i in 7:
		var a := TAU * float(i) / 7.0 + randf_range(-0.3, 0.3)
		var titik: Array[Vector2] = [Vector2.ZERO]
		var p := Vector2.ZERO
		for j in 5:
			p += Vector2.from_angle(a + randf_range(-0.5, 0.5)) * randf_range(8.0, 14.0)
			titik.append(p)
		garis.append(titik)
	retak.draw.connect(func() -> void:
		for g: Array in garis:
			var n := int(clampf(progres[0], 0.0, 1.0) * float(g.size() - 1)) + 1
			for k in range(1, mini(n, g.size())):
				retak.draw_line(g[k - 1], g[k], Color(1.0, 0.9, 0.6, 0.95), 1.4)
				retak.draw_line(g[k - 1], g[k], Color(1.0, 0.4, 0.2, 0.5), 3.0))
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		progres[0] = v
		retak.queue_redraw(), 0.0, 1.0, 1.3)


func _hitung_integritas(dari: int, ke: int, lama: float) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		var n := int(round(v))
		_label_integritas.text = "INTEGRITAS PLANET: %d%%" % n
		var warna := Color(0.5, 1.0, 0.65).lerp(Color(1.0, 0.3, 0.3), 1.0 - float(n) / 100.0)
		_label_integritas.add_theme_color_override("font_color", warna), float(dari), float(ke), lama)


## Planet terbelah jadi kepingan (potongan region dari sprite yang sama) yang
## terlempar ke segala arah & memudar jadi debu.
func _pecah_planet() -> void:
	var ukuran := TEX_PLANET.get_size()
	var sel := Vector2(ukuran.x / KOTAK_POTONG.x, ukuran.y / KOTAK_POTONG.y)
	_planet_sprite.visible = false
	var aura := _planet.get_node_or_null("Aura")
	if aura != null:
		aura.queue_free()
	for gy in KOTAK_POTONG.y:
		for gx in KOTAK_POTONG.x:
			var s := Sprite2D.new()
			s.texture = TEX_PLANET
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			s.region_enabled = true
			s.region_rect = Rect2(Vector2(gx, gy) * sel, sel)
			s.scale = _planet_sprite.scale
			s.modulate = _planet_sprite.modulate
			var lokal := (Vector2(gx, gy) * sel + sel * 0.5 - ukuran * 0.5) * _planet_sprite.scale
			s.position = lokal
			_planet.add_child(s)
			_pecahan.append(s)
			var arah := (lokal + Vector2(randf_range(-4, 4), randf_range(-4, 4))).normalized()
			if arah == Vector2.ZERO:
				arah = Vector2.RIGHT
			var t := create_tween().set_parallel(true)
			var jauh := randf_range(60.0, 140.0)
			t.tween_property(s, "position", lokal + arah * jauh, randf_range(1.6, 2.4)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(s, "rotation", randf_range(-3.0, 3.0), 2.0)
			t.tween_property(s, "modulate:a", 0.0, 1.4).set_delay(0.9)
			t.tween_property(s, "scale", s.scale * 0.2, 2.0)
	# Debu hijau-abu menyebar.
	var debu := CPUParticles2D.new()
	debu.amount = 60
	debu.lifetime = 2.2
	debu.one_shot = true
	debu.explosiveness = 0.9
	debu.spread = 180.0
	debu.gravity = Vector2.ZERO
	debu.initial_velocity_min = 20.0
	debu.initial_velocity_max = 90.0
	debu.scale_amount_min = 0.8
	debu.scale_amount_max = 2.2
	debu.color = Color(0.5, 0.75, 0.62, 0.8)
	debu.z_index = 4
	_planet.add_child(debu)
	debu.emitting = true


# ------------------------------------------------------------------ radar

## Radar jarak dekat berbunyi nyaring: Amora melesat menuju Wijayakusuma.
func _radar_amora() -> void:
	_alarm = ShipCutscene.alarm_merah(self)
	var ping := Bab4Sfx.ulang(self, Bab4Sfx.RADAR_PING, -6.0)
	Bab4Fx.goyang(self, camera, 2.0, 0.6)
	_label_radar.text = "OBJEK MENDEKAT!"
	var kedip := create_tween().set_loops()
	kedip.tween_property(_label_radar, "modulate:a", 0.2, 0.14)
	kedip.tween_property(_label_radar, "modulate:a", 1.0, 0.14)
	# Amora membesar ke arah layar = melesat mendekat.
	_label_judul.text = "PELACAKAN SINYAL BENIH  -  AMORA"
	var t := create_tween().set_parallel(true)
	t.tween_property(_amora, "scale", Vector2.ONE * 0.045, 2.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(_amora, "position", PUSAT_PLANET - _isi.position + Vector2(20, 4), 2.4)
	t.tween_property(_amora, "modulate", Color(1.0, 0.92, 0.8, 1.0), 2.4)
	await t.finished
	if not is_inside_tree():
		return
	Bab4Fx.kedip(self, _flash(), 0.35, 0.03, 0.3, Color(1, 0.5, 0.4))
	await Bab1Fx.redam(self, ping, 0.6)
	kedip.kill()
	_label_radar.modulate.a = 1.0
	if is_instance_valid(_alarm):
		_alarm.queue_free()


func _flash() -> ColorRect:
	if _kilat_rect == null or not is_instance_valid(_kilat_rect):
		var cl := CanvasLayer.new()
		cl.layer = 44
		add_child(cl)
		_kilat_rect = ColorRect.new()
		_kilat_rect.color = Color(1, 1, 1, 0)
		_kilat_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_kilat_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cl.add_child(_kilat_rect)
	return _kilat_rect

var _kilat_rect: ColorRect
