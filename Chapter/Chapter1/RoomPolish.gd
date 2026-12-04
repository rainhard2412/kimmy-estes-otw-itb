class_name RoomPolish
extends Node2D
## Polish visual ringan untuk tiga ruangan Bab 1 (Kamar, Ventilasi, Bengkel).
##
## Semua efek dibangun lewat kode: tekstur glow/partikel dibuat dari Image di
## runtime, jadi tidak ada aset gambar baru. Lampu memakai PointLight2D additive
## di atas CanvasModulate tipis, supaya ruangan tetap terang tapi punya kedalaman.
##
## Dipakai dari skrip ruangan:
##     _polish = RoomPolish.attach(self, RoomPolish.Mode.KAMAR)
##
## Catatan: helper ini sengaja tidak menyentuh scene asli di DalamKapal/. Semua
## node tambahan hidup sebagai anak ruangan Bab 1 dan ikut hilang saat pindah.

enum Mode { KAMAR, VENTILASI, BENGKEL }

const LAMP_TEX := preload("res://asset/Topdown/lampRoundTable.png")
const GLOW_SIZE := 64.0

var mode: int = Mode.KAMAR

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _glow_tex: Texture2D
var _dot_tex: Texture2D
var _spark_tex: Texture2D

var _ambient: CanvasModulate
var _base_ambient := Color(0.8, 0.84, 0.96)
var _ambient_tween: Tween

var _sway: Array[Dictionary] = []
var _pulse: Array[Dictionary] = []
var _flicker: Array[Dictionary] = []
var _scanlines: Array[Dictionary] = []

var _fans: Array[VentFan] = []
var _fan_lights: Array[Dictionary] = []
var _vent_bersih := false
var _ceiling_light: PointLight2D

var _spark_timer := 1.4
var _tangan_beres := false
var _kaki_beres := false

var _alarm_on := false
var _alarm_lights: Array[PointLight2D] = []
var _alarm_particles: CPUParticles2D
var _alarm_center := Vector2.ZERO


## Pasang polish ke sebuah ruangan dan langsung bangun efeknya.
static func attach(room: Node, m: int) -> RoomPolish:
	var p := RoomPolish.new()
	p.mode = m
	room.add_child(p)
	return p


func _ready() -> void:
	_rng.randomize()
	_glow_tex = _make_radial(64, 1.7)
	_dot_tex = _make_radial(16, 2.0)
	_spark_tex = _make_spark(8)
	match mode:
		Mode.KAMAR:
			_build_kamar()
		Mode.VENTILASI:
			_build_ventilasi()
		Mode.BENGKEL:
			_build_bengkel()
	_add_vignette()
	_intro_camera()


func _process(delta: float) -> void:
	_t += delta
	_animate_sway()
	_animate_pulse()
	_animate_flicker()
	_animate_scanlines()
	if mode == Mode.VENTILASI:
		_refresh_fan_lights()
	elif mode == Mode.BENGKEL:
		_tick_sparks(delta)
	if _alarm_on:
		_tick_alarm()


# ------------------------------------------------------------------ tekstur

func _make_radial(size: int, falloff: float) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size - 1, size - 1) * 0.5
	var maxd := float(size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c) / maxd
			var a := pow(clampf(1.0 - d, 0.0, 1.0), falloff)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _make_spark(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length() / (float(size) * 0.5)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.2)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _make_scanlines(w: int, h: int) -> Texture2D:
	var img := Image.create(maxi(w, 1), maxi(h, 1), false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	for y in maxi(h, 1):
		if y % 2 == 0:
			for x in maxi(w, 1):
				img.set_pixel(x, y, Color(0.65, 1.0, 1.0, 0.22))
	return ImageTexture.create_from_image(img)


func _make_vignette(w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c := Vector2(w - 1, h - 1) * 0.5
	var maxd := c.length()
	for y in h:
		for x in w:
			var d := Vector2(x, y).distance_to(c) / maxd
			var a := smoothstep(0.5, 1.0, d) * 0.5
			img.set_pixel(x, y, Color(0.02, 0.03, 0.08, a))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ node dasar

func _add_ambient(color: Color) -> void:
	_base_ambient = color
	_ambient = CanvasModulate.new()
	_ambient.name = "PolishAmbient"
	_ambient.color = color
	add_child(_ambient)


func _light(pos: Vector2, color: Color, energy: float, scale: float, z := 40) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = _glow_tex
	l.texture_scale = scale
	l.color = color
	l.energy = energy
	l.blend_mode = Light2D.BLEND_MODE_ADD
	l.shadow_enabled = false
	l.range_z_min = -4096
	l.range_z_max = 4096
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.position = pos
	l.z_index = z
	add_child(l)
	return l


func _glow(pos: Vector2, color: Color, radius: float, z := 41) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _glow_tex
	s.position = pos
	s.modulate = color
	s.scale = Vector2.ONE * (radius * 2.0 / GLOW_SIZE)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mat
	s.z_index = z
	add_child(s)
	return s


func _dust(pos: Vector2, extents: Vector2, amount: int, color: Color,
		z := 20, lifetime := 8.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2(0, -1)
	p.spread = 38.0
	p.gravity = Vector2(0, -1.5)
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 5.5
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.95
	p.color = color
	p.texture = _dot_tex
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.z_index = z
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	add_child(p)
	p.emitting = true
	return p


func _burst(pos: Vector2, color: Color, count := 16, speed := 45.0,
		lifetime := 0.5) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = count
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.95
	p.randomness = 0.6
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, 90)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.9
	p.color = color
	p.texture = _spark_tex
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.z_index = 45
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	add_child(p)
	p.emitting = true
	var timer := get_tree().create_timer(lifetime + 0.4)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


func _flash(pos: Vector2, color: Color, energy: float, scale: float,
		duration := 0.4) -> void:
	var l := _light(pos, color, energy, scale, 46)
	var t := create_tween()
	t.tween_property(l, "energy", 0.0, duration).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(l.queue_free)


func _add_scanlines(screen: Sprite2D) -> void:
	if screen == null or screen.texture == null:
		return
	var ov := Sprite2D.new()
	ov.texture = _make_scanlines(
		int(screen.texture.get_width()), int(screen.texture.get_height()))
	ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ov.z_index = 1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ov.material = mat
	ov.modulate = Color(0.75, 1.0, 1.0, 0.0)
	screen.add_child(ov)
	_scanlines.append({"node": ov, "phase": _rng.randf() * TAU})


func _add_lamp(parent: Node2D, local_pos: Vector2, color: Color, energy: float,
		scale: float, glow_radius: float) -> void:
	if parent == null:
		return
	var lamp := Sprite2D.new()
	lamp.texture = LAMP_TEX
	lamp.position = local_pos
	lamp.scale = Vector2(0.8, 0.8)
	lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(lamp)
	var gp := parent.to_global(local_pos)
	_light(gp, color, energy, scale)
	_glow(gp, Color(color, 0.2), glow_radius)


func _add_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PolishVignette"
	layer.layer = 5
	add_child(layer)
	var rect := TextureRect.new()
	rect.texture = _make_vignette(160, 90)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# ------------------------------------------------------------------ kamar

func _build_kamar() -> void:
	_add_ambient(Color(0.72, 0.77, 0.94))
	var room := get_parent()

	# Cahaya plafon tengah: kolam hangat yang menjaga ruangan tetap terbaca.
	_ceiling_light = _light(Vector2(192, 112), Color(1.0, 0.9, 0.72), 0.7, 4.0)
	# Napas ruangan yang sangat pelan, biar tidak terasa beku.
	_pulse.append({"light": _ceiling_light, "base": 0.7, "speed": 0.55,
		"phase": 0.0, "amp": 0.06})

	# Lampu meja kecil (aset yang sudah ada) + pantulan hangat.
	var meja := room.get_node_or_null("Ship/Furniture/Meja") as Node2D
	_add_lamp(meja, Vector2(17, -12), Color(1.0, 0.68, 0.35), 1.05, 1.25, 9.5)

	# Monitor: cahaya cyan + garis scanline yang berkedip pelan.
	var screen := room.get_node_or_null("Ship/Furniture/Meja/ComputerScreen") as Sprite2D
	if screen != null:
		var gp := screen.to_global(Vector2.ZERO)
		_light(gp, Color(0.45, 0.85, 1.0), 0.7, 0.85)
		_glow(gp, Color(0.4, 0.8, 1.0, 0.24), 12.0)
		_add_scanlines(screen)

	# Pintu: cahaya dingin tipis dari lorong.
	_light(Vector2(176, 202), Color(0.5, 0.7, 1.0), 0.35, 0.9)

	# Tanaman & gantungan bergoyang sangat halus.
	var plant := room.get_node_or_null("Ship/Furniture/Meja/PlantSmall1") as Node2D
	if plant != null:
		_sway.append({"node": plant, "base": plant.rotation, "amp": 0.045,
			"speed": 1.3, "phase": 0.4})
	var rack := room.get_node_or_null("Ship/Furniture/Gantungan/Sprite") as Node2D
	if rack != null:
		_sway.append({"node": rack, "base": rack.rotation, "amp": 0.03,
			"speed": 1.1, "phase": 1.7})

	# Debu di kolam lampu meja dan di tengah ruangan.
	_dust(Vector2(326, 48), Vector2(34, 22), 14, Color(1.0, 0.85, 0.6, 0.45), 22, 7.0)
	_dust(Vector2(192, 112), Vector2(120, 70), 22, Color(0.75, 0.85, 1.0, 0.3), 21, 10.0)


## Ruangan mulai gelap saat Bara masih tidur; dipanggil sebelum tirai dibuka.
func set_bangun_gelap() -> void:
	_kill_ambient_tween()
	if _ambient != null:
		_ambient.color = Color(0.22, 0.25, 0.36)


## Terangkan ruangan pelan-pelan, menyambung dengan mata Bara yang terbuka.
func terangkan(duration: float) -> void:
	_kill_ambient_tween()
	if _ambient == null:
		return
	if duration <= 0.0:
		_ambient.color = _base_ambient
		return
	_ambient_tween = create_tween()
	_ambient_tween.tween_property(_ambient, "color", _base_ambient, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_normal() -> void:
	_kill_ambient_tween()
	if _ambient != null:
		_ambient.color = _base_ambient


## Kilatan + debu saat Reyhan mendobrak pintu.
func door_flash() -> void:
	var pos := Vector2(176, 198)
	_flash(pos, Color(0.85, 0.9, 1.0), 2.2, 1.8, 0.55)
	_burst(pos, Color(0.8, 0.85, 1.0, 0.8), 22, 65.0, 0.65)
	_burst(pos, Color(0.7, 0.6, 0.45, 0.7), 16, 40.0, 0.8)


func _kill_ambient_tween() -> void:
	if _ambient_tween != null and _ambient_tween.is_valid():
		_ambient_tween.kill()
	_ambient_tween = null


# ------------------------------------------------------------------ ventilasi

func _build_ventilasi() -> void:
	_vent_bersih = ShipStory.ventilasi_bersih
	_add_ambient(Color(0.82, 0.9, 1.0) if _vent_bersih else Color(0.66, 0.72, 0.88))
	var room := get_parent()

	# Lampu neon plafon yang berkedip.
	_ceiling_light = _light(Vector2(224, 96), Color(0.78, 0.9, 1.0), 0.9, 4.2)
	_flicker.append({"light": _ceiling_light, "base": 0.9, "speed": 9.0,
		"phase": 0.0, "dropout": 4.3})

	# Mulut ventilasi utama.
	_light(Vector2(352, 192), Color(0.35, 0.8, 1.0), 0.5, 1.6)
	_light(Vector2(144, 20), Color(0.5, 0.7, 1.0), 0.3, 0.9)

	# Empat kipas: glow cyan + lampu status kecil di sudutnya.
	for i in 4:
		var fan := room.get_node_or_null("Actors/VentFan%d" % (i + 1)) as VentFan
		if fan == null:
			continue
		_fans.append(fan)
		var gp := fan.global_position
		var glow := _light(gp, Color(0.35, 0.85, 1.0), 0.8, 1.0)
		var dot := _glow(gp + Vector2(22, -22), Color(1.0, 0.45, 0.15, 0.9), 6.0, 42)
		_fan_lights.append({"fan": fan, "glow": glow, "dot": dot})

	# Debu ruangan + uap dari ventilasi.
	_dust(Vector2(224, 150), Vector2(200, 110), 34, Color(0.7, 0.85, 1.0, 0.35), 20, 9.0)
	_dust(Vector2(352, 192), Vector2(60, 40), 18, Color(0.8, 0.95, 1.0, 0.45), 21, 5.0)

	# Debu kipas yang sudah ada: beri tekstur bulat + additive, jangan kotak.
	var debu := room.get_node_or_null("Efek/DebuKipas") as CPUParticles2D
	if debu != null:
		debu.texture = _dot_tex
		debu.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		debu.material = mat
		debu.z_index = 20

	_refresh_fan_lights()


func _refresh_fan_lights() -> void:
	for d in _fan_lights:
		var fan: VentFan = d["fan"]
		var glow: PointLight2D = d["glow"]
		var dot: Sprite2D = d["dot"]
		if not is_instance_valid(fan) or not is_instance_valid(glow):
			continue
		var bersih := 1.0 - clampf(fan.dirt / 0.7, 0.0, 1.0)
		if _vent_bersih:
			bersih = 1.0
		var c := Color(1.0, 0.45, 0.15).lerp(Color(0.3, 1.0, 0.6), bersih)
		glow.color = c
		glow.energy = lerpf(0.55, 0.95, bersih)
		if is_instance_valid(dot):
			dot.modulate = Color(c, 0.9)


## Dipanggil saat ventilasi selesai dibersihkan: lampu berubah segar + ledakan.
func set_ventilasi_bersih(bersih: bool) -> void:
	if _vent_bersih == bersih:
		return
	_vent_bersih = bersih
	_base_ambient = Color(0.82, 0.9, 1.0) if bersih else Color(0.66, 0.72, 0.88)
	if _ambient != null:
		var t := create_tween()
		t.tween_property(_ambient, "color", _base_ambient, 0.8) \
			.set_trans(Tween.TRANS_SINE)
	_refresh_fan_lights()
	if bersih:
		bersih_total()


func kipas_pas(combo: int) -> void:
	if _fans.is_empty():
		return
	var fan := _fans[(combo - 1) % _fans.size()]
	if is_instance_valid(fan):
		var gp := fan.global_position
		_burst(gp, Color(0.85, 0.95, 1.0, 0.8), 16, 45.0, 0.5)
		_flash(gp, Color(0.5, 0.9, 1.0), 0.9, 0.9, 0.35)


func kipas_meleset() -> void:
	_burst(Vector2(352, 192), Color(0.7, 0.55, 0.35, 0.7), 14, 35.0, 0.6)


func bersih_total() -> void:
	for fan in _fans:
		if not is_instance_valid(fan):
			continue
		var gp := fan.global_position
		_burst(gp, Color(0.6, 1.0, 0.85, 0.9), 20, 55.0, 0.6)
		_flash(gp, Color(0.5, 1.0, 0.8), 1.2, 1.2, 0.5)
	_flash(Vector2(352, 192), Color(0.7, 1.0, 0.9), 1.5, 2.0, 0.6)


# ------------------------------------------------------------------ bengkel

func _build_bengkel() -> void:
	_add_ambient(Color(0.7, 0.75, 0.9))
	var room := get_parent()

	# Lampu plafon bengkel yang berkedip.
	_ceiling_light = _light(Vector2(224, 120), Color(0.8, 0.88, 1.0), 0.8, 4.2)
	_flicker.append({"light": _ceiling_light, "base": 0.8, "speed": 8.0,
		"phase": 1.2, "dropout": 5.7})

	# Monitor meja komputer.
	var screen := room.get_node_or_null("Ship/Furniture/MejaKomputer/Detail1") as Sprite2D
	if screen != null:
		var gp := screen.to_global(Vector2.ZERO)
		_light(gp, Color(0.45, 0.85, 1.0), 0.6, 0.8)
		_glow(gp, Color(0.4, 0.8, 1.0, 0.24), 11.0)
		_add_scanlines(screen)

	# Lampu kerja hangat di meja bengkel.
	var bench := room.get_node_or_null("Ship/Furniture/MejaKerja") as Node2D
	_add_lamp(bench, Vector2(30, -18), Color(1.0, 0.68, 0.35), 1.0, 1.5, 10.0)

	# WAHANA: inti dan matanya berdenyut.
	var wahana := room.get_node_or_null("Actors/Wahana") as Node2D
	if wahana != null:
		var core := _light(wahana.position + Vector2(0, -90),
			Color(0.35, 0.9, 1.0), 1.0, 1.5)
		_pulse.append({"light": core, "base": 1.0, "speed": 1.8,
			"phase": 0.0, "amp": 0.22})
		var eye := _light(wahana.position + Vector2(0, -125),
			Color(0.7, 1.0, 1.0), 0.6, 0.55)
		_pulse.append({"light": eye, "base": 0.6, "speed": 2.6,
			"phase": 1.4, "amp": 0.35})
		_glow(wahana.position + Vector2(0, -125), Color(0.5, 1.0, 1.0, 0.35), 6.0)

	# Gulungan kabel bergoyang halus.
	var cable := room.get_node_or_null("Ship/Furniture/GulunganKabel/Sprite") as Node2D
	if cable != null:
		_sway.append({"node": cable, "base": cable.rotation, "amp": 0.025,
			"speed": 0.9, "phase": 0.7})

	# Debu ruangan + debu hangat di sekitar lampu kerja.
	_dust(Vector2(224, 170), Vector2(200, 120), 26, Color(0.8, 0.85, 1.0, 0.3), 20, 10.0)
	_dust(Vector2(130, 160), Vector2(60, 40), 12, Color(1.0, 0.8, 0.5, 0.4), 22, 7.0)

	# Pintu.
	_light(Vector2(208, 20), Color(0.5, 0.7, 1.0), 0.3, 0.9)


func _tick_sparks(delta: float) -> void:
	_spark_timer -= delta
	if _spark_timer > 0.0:
		return
	var room := get_parent()
	var points: Array[Vector2] = []
	var hand := room.get_node_or_null("Interaksi/PerbaikiTangan") as Node2D
	var leg := room.get_node_or_null("Interaksi/PerbaikiKaki") as Node2D
	if hand != null and not ShipStory.tangan_wahana_beres:
		points.append(hand.global_position + Vector2(-6, -6))
	if leg != null and not ShipStory.kaki_wahana_beres:
		points.append(leg.global_position + Vector2(0, -4))
	if not points.is_empty():
		var p := points[_rng.randi() % points.size()]
		_burst(p, Color(0.55, 0.9, 1.0, 0.9), 12, 60.0, 0.45)
		_flash(p, Color(0.45, 0.85, 1.0), 1.0, 0.45, 0.25)
	_spark_timer = _rng.randf_range(1.1, 2.6)


func set_tangan_beres() -> void:
	if _tangan_beres:
		return
	_tangan_beres = true
	var hand := get_parent().get_node_or_null("Interaksi/PerbaikiTangan") as Node2D
	if hand != null:
		var p := hand.global_position + Vector2(-6, -6)
		_burst(p, Color(0.6, 1.0, 0.8, 0.9), 18, 50.0, 0.5)
		_flash(p, Color(0.6, 1.0, 0.8), 1.2, 0.9, 0.4)


func set_kaki_beres() -> void:
	if _kaki_beres:
		return
	_kaki_beres = true
	var leg := get_parent().get_node_or_null("Interaksi/PerbaikiKaki") as Node2D
	if leg != null:
		var p := leg.global_position + Vector2(0, -4)
		_burst(p, Color(0.6, 1.0, 0.8, 0.9), 18, 50.0, 0.5)
		_flash(p, Color(0.6, 1.0, 0.8), 1.2, 0.9, 0.4)


## Nyalakan/matikan lampu darurat merah yang berputar + ember.
func set_alarm(on: bool) -> void:
	if on == _alarm_on:
		return
	_alarm_on = on
	if on:
		_alarm_center = Vector2(224, 160) if mode == Mode.BENGKEL else Vector2(224, 144)
		for i in 2:
			var l := _light(_alarm_center, Color(1.0, 0.12, 0.12), 1.2, 2.8, 44)
			_alarm_lights.append(l)
		_alarm_particles = _dust(_alarm_center, Vector2(210, 140), 30,
			Color(1.0, 0.25, 0.15, 0.55), 43, 2.8)
		_alarm_particles.preprocess = 0.0
		_alarm_particles.gravity = Vector2(0, -10)
		_alarm_particles.initial_velocity_min = 4.0
		_alarm_particles.initial_velocity_max = 18.0
		_alarm_particles.scale_amount_min = 0.4
		_alarm_particles.scale_amount_max = 1.2
	else:
		for l in _alarm_lights:
			if is_instance_valid(l):
				l.queue_free()
		_alarm_lights.clear()
		if is_instance_valid(_alarm_particles):
			_alarm_particles.emitting = false
			_alarm_particles.queue_free()
		_alarm_particles = null


func _tick_alarm() -> void:
	for i in _alarm_lights.size():
		var l := _alarm_lights[i]
		if not is_instance_valid(l):
			continue
		var a := _t * 1.8 + i * PI
		l.position = _alarm_center + Vector2(cos(a) * 150.0, sin(a) * 70.0)
		l.energy = 0.9 + 0.6 * absf(sin(_t * 6.0 + i * 1.3))


# ------------------------------------------------------------------ animasi

func _animate_sway() -> void:
	for d in _sway:
		var n: Node2D = d["node"]
		if not is_instance_valid(n):
			continue
		var base: float = d["base"]
		var amp: float = d["amp"]
		var speed: float = d["speed"]
		var phase: float = d["phase"]
		n.rotation = base + sin(_t * speed + phase) * amp


func _animate_pulse() -> void:
	for d in _pulse:
		var l: PointLight2D = d["light"]
		if not is_instance_valid(l):
			continue
		var base: float = d["base"]
		var amp: float = d["amp"]
		var speed: float = d["speed"]
		var phase: float = d["phase"]
		l.energy = base * (1.0 + sin(_t * speed + phase) * amp)


func _animate_flicker() -> void:
	for d in _flicker:
		var l: PointLight2D = d["light"]
		if not is_instance_valid(l):
			continue
		var base: float = d["base"]
		var speed: float = d["speed"]
		var phase: float = d["phase"]
		var dropout: float = d["dropout"]
		var e := base * (0.82 + 0.18 * absf(sin(_t * speed + phase)))
		if fmod(_t + phase, dropout) < 0.12:
			e *= 0.25
		l.energy = e


func _animate_scanlines() -> void:
	for d in _scanlines:
		var n: Sprite2D = d["node"]
		if not is_instance_valid(n):
			continue
		var phase: float = d["phase"]
		var a := 0.12 + 0.07 * sin(_t * 6.0 + phase)
		if fmod(_t + phase, 3.7) < 0.06:
			a = 0.0
		n.modulate.a = a


# ------------------------------------------------------------------ kamera

## Sorot detail ruangan dulu, lalu mundur ke seluruh ruangan. Dilewati saat
## headless supaya tes tetap cepat dan deterministik.
func _intro_camera() -> void:
	if mode == Mode.KAMAR:
		return
	if DisplayServer.get_name() == "headless":
		return
	var cam := get_parent().get_node_or_null("Camera2D") as ShipCamera
	if cam == null or not cam.fit_room:
		return
	var final_pos := cam.position
	var final_zoom := cam.zoom
	var start_pos: Vector2
	var mid_pos: Vector2
	match mode:
		Mode.VENTILASI:
			start_pos = Vector2(144, 48)
			mid_pos = Vector2(352, 192)
		Mode.BENGKEL:
			start_pos = Vector2(208, 48)
			mid_pos = Vector2(340, 180)
		_:
			return
	cam.position = start_pos
	cam.zoom = Vector2.ONE * 2.2
	var t := create_tween()
	t.tween_property(cam, "position", mid_pos, 0.8) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(cam, "zoom", Vector2.ONE * 1.35, 0.8) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "position", final_pos, 0.95) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(cam, "zoom", final_zoom, 0.95) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
