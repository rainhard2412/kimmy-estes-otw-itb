extends ShipRoom
## BABAK 7 BAB 4 — ADEGAN 6: EPILOG, PENJAGA BENIH KALPATARU.
##
## Scene TURUNAN dari DalamKapal/RuangKendali (file aslinya tidak diubah),
## dipakai sebagai "ruang observasi" kapal yang kosong & tenang di koordinat
## abstrak. Hanya Bara yang tersisa (Reyhan, Felix, Haikal, Roiyan gugur).
##
##   1. Wijayakusuma melayang tenang di ruang asing yang damai. Musik ambient
##      melankolis tempo lambat.
##   2. Bara berdiri sendiri di depan kapsul inkubator kaca; Benih Loraspirant
##      bersinar hijau lembut.
##   3. Monolog penutup.
##   4. Kamera ZOOM OUT menjauhi siluet Bara di depan kapsul, lalu fade to black
##      -> PENUTUP (bingkai ilustrasi kosong + kutipan).
##
## ASET: ruangan & tanaman sudah ada. Kaca kapsul = lapisan tembus pandang
## (overlay efek), cahaya = PointLight2D. Tidak ada gambar baru.

const POS_KAPSUL := Vector2(300.0, 214.0)
const POS_BARA_AWAL := Vector2(208.0, 276.0)
const POS_BARA := Vector2(276.0, 230.0)

@onready var _pintu_lorong: ProximityDoor = $Doors/PintuLorong
@onready var _ke_lorong: ExitDoor = $Exits/KeLorong

var _musik: AudioStreamPlayer
var _denyut: AudioStreamPlayer
var _kapsul: Node2D
var _cahaya: PointLight2D
var _ambient: CanvasModulate
var _debu: CPUParticles2D
var _sudah := false


func _ready() -> void:
	super()
	GameState.story_mode = true
	Bab1Nav.kunci(_ke_lorong)
	_pintu_lorong.locked = true
	_ambient = CanvasModulate.new()
	_ambient.color = Color(0.5, 0.58, 0.72)
	add_child(_ambient)
	_debu_melayang()
	_pasang_kapsul()
	if player != null:
		player.global_position = POS_BARA_AWAL
		player.can_move = false
		BaraJalan.pasang(player).hadap(&"atas")
	_musik = Bab4Bgm.putar(self, Bab4Bgm.EPILOG, -12.0)
	_denyut = Bab4Sfx.ulang(self, Bab4Sfx.DENYUT_HIJAU, -20.0)
	_adegan.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ------------------------------------------------------------------ pemandangan

## Kapsul inkubator kaca berisi Benih Loraspirant yang bersinar hijau lembut.
func _pasang_kapsul() -> void:
	_kapsul = Node2D.new()
	_kapsul.name = "KapsulInkubator"
	_kapsul.position = POS_KAPSUL
	_kapsul.z_index = 8
	add_child(_kapsul)
	var benih := Sprite2D.new()
	benih.texture = load("res://asset/Topdown/plantSmall1.png")
	benih.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	benih.modulate = Color(0.8, 1.0, 0.85)
	benih.scale = Vector2.ONE * 1.6
	benih.position = Vector2(0, -6)
	_kapsul.add_child(benih)
	# Kaca kapsul: tabung tembus pandang biru-kehijauan (overlay efek).
	var kaca := Control.new()
	kaca.position = Vector2(-9, -34)
	kaca.size = Vector2(18, 36)
	kaca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kapsul.add_child(kaca)
	kaca.draw.connect(func() -> void:
		kaca.draw_rect(Rect2(Vector2.ZERO, kaca.size), Color(0.5, 0.9, 0.85, 0.16))
		kaca.draw_rect(Rect2(Vector2.ZERO, kaca.size), Color(0.7, 1.0, 0.95, 0.75), false, 1.0)
		kaca.draw_rect(Rect2(Vector2(2, 3), Vector2(2, 28)), Color(1, 1, 1, 0.3))
		kaca.draw_rect(Rect2(Vector2(-2, -3), Vector2(22, 3)), Color(0.35, 0.4, 0.45))
		kaca.draw_rect(Rect2(Vector2(-2, 36), Vector2(22, 3)), Color(0.35, 0.4, 0.45)))
	kaca.queue_redraw()
	# Cahaya hijau lembut yang berdenyut pelan.
	_cahaya = PointLight2D.new()
	_cahaya.texture = Bab4Fx.tekstur_cahaya()
	_cahaya.color = Color(0.45, 1.0, 0.65)
	_cahaya.energy = 0.9
	_cahaya.texture_scale = 0.9
	_cahaya.blend_mode = Light2D.BLEND_MODE_ADD
	_cahaya.position = Vector2(0, -14)
	_kapsul.add_child(_cahaya)
	var d := create_tween().set_loops()
	d.tween_property(_cahaya, "energy", 1.25, 1.6).set_trans(Tween.TRANS_SINE)
	d.tween_property(_cahaya, "energy", 0.65, 1.8).set_trans(Tween.TRANS_SINE)
	_kapsul.tree_exited.connect(func() -> void:
		if d.is_valid():
			d.kill())
	# Spora hijau melayang naik dalam kapsul.
	var spora := CPUParticles2D.new()
	spora.position = Vector2(0, -2)
	spora.amount = 12
	spora.lifetime = 3.0
	spora.direction = Vector2(0, -1)
	spora.spread = 12.0
	spora.gravity = Vector2.ZERO
	spora.initial_velocity_min = 3.0
	spora.initial_velocity_max = 7.0
	spora.scale_amount_min = 0.5
	spora.scale_amount_max = 1.0
	spora.color = Color(0.6, 1.0, 0.75, 0.7)
	_kapsul.add_child(spora)


func _debu_melayang() -> void:
	_debu = CPUParticles2D.new()
	_debu.position = Vector2(224, 150)
	_debu.z_index = 15
	_debu.amount = 36
	_debu.lifetime = 7.0
	_debu.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_debu.emission_rect_extents = Vector2(210, 150)
	_debu.direction = Vector2(0.2, -1)
	_debu.spread = 40.0
	_debu.gravity = Vector2(1, -2)
	_debu.initial_velocity_min = 1.5
	_debu.initial_velocity_max = 5.0
	_debu.scale_amount_min = 0.4
	_debu.scale_amount_max = 0.9
	_debu.color = Color(0.85, 0.95, 1.0, 0.16)
	add_child(_debu)


# ------------------------------------------------------------------ adegan

func _adegan() -> void:
	var bara: ShipPlayer = player
	var cam := camera
	cam.set_process(false)
	var tirai := Bab1Fx.tirai(self, Color(0, 0, 0, 1), 46)
	await Bab1Fx.tween(self, tirai, "color:a", 0.0, 2.0).finished
	if not is_inside_tree():
		return
	tirai.get_parent().queue_free()
	await Bab1Fx.wait(self, 1.0)

	# Bara melangkah pelan ke depan kapsul.
	await ShipCutscene.walk(self, bara, POS_BARA, 24.0).finished
	if not is_inside_tree():
		return
	bara.velocity = Vector2.ZERO
	await Bab1Fx.sorot(self, cam, (POS_BARA + POS_KAPSUL) * 0.5 + Vector2(0, -10), 2.2, 2.4)
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 1.2)

	# Monolog penutup.
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab4Chars.line(ShipChars.BARA, "Reyhan... Kapten Haikal... Roiyan... semuanya sudah pergi. Planet Kalpataru memang sudah hancur, tapi selama benih Loraspirant ini masih hidup di tanganku... Kalpataru belum benar-benar mati. Aku akan menjaganya di sini, sampai tiba waktunya dunia kita bangkit kembali.", {"thought": true}),
	])
	dialog.queue_free()
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 1.4)
	await _zoom_keluar()


## Kamera ZOOM OUT menjauhi siluet Bara di depan kapsul, lalu fade to black.
func _zoom_keluar() -> void:
	if _sudah:
		return
	_sudah = true
	var bara: ShipPlayer = player
	var cam := camera
	# Bara jadi siluet gelap di depan cahaya hijau kapsul.
	var sprite := bara.get_node_or_null("Sprite") as CanvasItem
	if sprite != null:
		create_tween().tween_property(sprite, "modulate", Color(0.12, 0.14, 0.18), 2.0)
	# Dolly out: menjauh sampai seluruh ruang observasi kecil di tengah gelap.
	var t := create_tween().set_parallel(true)
	t.tween_property(cam, "zoom", Vector2.ONE * 0.62, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "global_position", POS_KAPSUL + Vector2(-34, -20), 6.0).set_trans(Tween.TRANS_SINE)
	await Bab1Fx.wait(self, 3.6)
	if not is_inside_tree():
		return
	var tirai := Bab1Fx.tirai(self, Color(0, 0, 0, 0), 46)
	await Bab1Fx.tween(self, tirai, "color:a", 1.0, 2.6).finished
	if not is_inside_tree():
		return
	Bab1Fx.redam(self, _musik, 1.0)
	Bab1Fx.redam(self, _denyut, 1.0)
	await Bab1Fx.wait(self, 0.8)
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.PENUTUP)
