extends ShipRoom
## BABAK 6 BAB 3 — ADEGAN 6: EPILOG, JAKET REYHAN.
##
## Scene TURUNAN dari DalamKapal/RuangKendali (file aslinya tidak diubah).
##
## Jalannya (naskah):
##   1. Anjungan pasca-ledakan. Debu partikel melayang di udara yang tenang.
##      Hening, hanya desah pendingin udara. Pemain menggerakkan Bara BEBAS
##      (free-roam) menuju stasiun navigasi tempat Reyhan biasa duduk.
##   2. Di sandaran kursi kemudi tersampir jaket kulit penerbang Reyhan
##      (emblem Wijayakusuma usang). Pemain menekan interaksi
##      ([Periksa Jaket Pilot]).
##        Bara: "Jaket Reyhan... masih hangat."
##   3. LAYAR PENUTUP: kamera menjauh (dolly out) dari siluet Bara di samping
##      kursi kosong, latar jendela sabuk asteroid yang tenang. Fade to black.
##      Foto polaroid kenangan Reyhan + awak. Teks:
##        "Good bye, pilot from Wijayakusuma."
##   Selesai -> TAMAT (kembali ke main menu; nanti pemicu Bab 4).
##
## Aset: ruangan & perabot sudah ada. Jaket = sprite yang sudah ada (coat rack)
## diwarnai kulit + emblem kecil; foto polaroid = bingkai digambar lewat kode
## (pola sama dengan Chapter 2 PenutupBab2 — itu overlay/efek, bukan gambar).

const POS_BARA_AWAL := Vector2(208.0, 272.0)
## Kursi kemudi Reyhan (dari RuangKendali).
const POS_KURSI := Vector2(224.0, 148.0)

@onready var _pintu_lorong: ProximityDoor = $Doors/PintuLorong
@onready var _ke_lorong: ExitDoor = $Exits/KeLorong
@onready var _kursi_interaksi: Interactable = $Interaksi/KursiReyhan

var _jaket: Node2D
var _musik: AudioStreamPlayer
var _pendingin: AudioStreamPlayer
var _debu: CPUParticles2D
var _sibuk := false
var _sudah_penutup := false


func _ready() -> void:
	super()
	GameState.story_mode = true
	# Kunci semua jalan keluar: anjungan ini satu-satunya ruang di epilog.
	Bab1Nav.kunci(_ke_lorong)
	_pintu_lorong.locked = true

	# Suasana hening pasca-ledakan.
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.72, 0.74, 0.86)
	add_child(ambient)
	_pendingin = Bab3Sfx.ulang(self, Bab3Sfx.PENDINGIN, -24.0)
	_musik = Bab3Bgm.putar(self, Bab3Bgm.EPILOG, -14.0)
	_debu_melayang()

	# Jaket Reyhan tersampir di sandaran kursi kemudi.
	_pasang_jaket()

	# Interaksi kursi diganti jadi "Periksa Jaket Pilot".
	_kursi_interaksi.label_text = "Jaket Reyhan"
	_kursi_interaksi.debug_message = ""
	# Nonaktifkan dulu interaksi jendela (fokus ke jaket).
	var jendela := get_node_or_null("Interaksi/JendelaDepan") as Interactable
	if jendela != null:
		jendela.enabled = false
	_kursi_interaksi.interacted.connect(_periksa_jaket)

	if player != null and ShipStory.pending_spawn == "":
		player.global_position = POS_BARA_AWAL

	if Bab3Story.jaket_diperiksa:
		# Masuk lagi dari simpanan: langsung layar penutup.
		_penutup.call_deferred()
	else:
		_mulai.call_deferred()


func _mulai() -> void:
	var bara: ShipPlayer = player
	bara.can_move = false
	# Bara melangkah masuk, lalu diberi kendali bebas (free-roam).
	await Bab1Fx.wait(self, 0.8)
	if not is_inside_tree():
		return
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab3Chars.line(ShipChars.BARA, "...sunyi sekali.", {"thought": true}),
		Bab3Chars.radio(ShipChars.HAIKAL, "Bara... kamu nggak apa-apa?"),
		Bab3Chars.line(ShipChars.BARA, "Aku... aku ke anjungan dulu, capt.", {"thought": true}),
	])
	dialog.queue_free()
	if not is_inside_tree():
		return
	bara.can_move = true
	ShipCutscene.set_objective(self, "Periksa kursi kemudi Reyhan")


# ------------------------------------------------------------------ jaket

## Jaket kulit penerbang di sandaran kursi. Memakai sprite gantungan jas
## (coatRackStanding) yang sudah ada, diwarnai cokelat kulit, dengan titik
## emblem Wijayakusuma yang usang. Bukan gambar baru.
func _pasang_jaket() -> void:
	_jaket = Node2D.new()
	_jaket.position = POS_KURSI + Vector2(0, -6)
	_jaket.z_index = 6
	var s := Sprite2D.new()
	s.texture = load("res://asset/Topdown/coatRackStanding.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.modulate = Color(0.55, 0.33, 0.2)   # cokelat kulit usang
	s.scale = Vector2.ONE * 0.9
	_jaket.add_child(s)
	# Emblem Wijayakusuma kecil & pudar (titik cahaya oranye, warna Reyhan).
	var emblem := PointLight2D.new()
	emblem.texture = _tex_cahaya()
	emblem.color = ShipChars.warna(ShipChars.REYHAN)
	emblem.energy = 0.35
	emblem.blend_mode = Light2D.BLEND_MODE_ADD
	emblem.texture_scale = 0.12
	emblem.position = Vector2(0, -2)
	_jaket.add_child(emblem)
	add_child(_jaket)


func _periksa_jaket(_pemain: Node2D) -> void:
	if _sibuk or _sudah_penutup:
		return
	_sibuk = true
	_kursi_interaksi.enabled = false
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")

	# Kamera mendekat ke jaket.
	var cam := camera
	cam.set_process(false)
	await Bab1Fx.sorot(self, cam, _jaket.position, 2.4, 1.2)
	if not is_inside_tree():
		return

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab3Chars.line(ShipChars.BARA, "Jaket Reyhan... masih hangat."),
	])
	dialog.queue_free()
	if not is_inside_tree():
		return
	Bab3Story.jaket_diperiksa = true
	await Bab1Fx.wait(self, 1.2)
	if not is_inside_tree():
		return
	await _penutup()


# ------------------------------------------------------------------ layar penutup

func _penutup() -> void:
	if _sudah_penutup:
		return
	_sudah_penutup = true
	var cam := camera
	cam.set_process(false)

	# Dolly out: kamera menjauh perlahan dari Bara & kursi kosong.
	var pusat := POS_KURSI + Vector2(-8, 20)
	await Bab1Fx.sorot(self, cam, pusat, 0.9, 2.2)
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 1.0)
	if not is_inside_tree():
		return

	# Fade to black.
	var tirai := Bab1Fx.tirai(self, Color(0, 0, 0, 0), 46)
	await Bab1Fx.tween(self, tirai, "color:a", 1.0, 1.6).finished
	if not is_inside_tree():
		return
	await Bab1Fx.redam(self, _musik, 1.2)
	if not is_inside_tree():
		return

	# Foto polaroid kenangan + teks perpisahan.
	await _foto_polaroid()
	if not is_inside_tree():
		return
	await Bab3.lanjut(Bab3.TAMAT)


## Foto penghormatan untuk Reyhan: sosoknya BESAR bersama kapalnya, berlatar
## luar angkasa. Bingkai polaroid & garis cetakan digambar lewat kode (overlay,
## pola sama dengan PenutupBab2 Chapter 2); isi fotonya memakai sprite Reyhan,
## kapalnya, dan latar bintang/nebula yang sudah ada — tidak ada gambar baru.
func _foto_polaroid() -> void:
	var lapis := CanvasLayer.new()
	lapis.layer = 48
	add_child(lapis)
	var vs := get_viewport().get_visible_rect().size

	# Papan foto: bingkai putih gaya polaroid + garis cetakan halus.
	var papan := Control.new()
	papan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lapis.add_child(papan)
	var tepi := 20.0
	var bawah := 44.0
	# Area dalam foto (di dalam bingkai).
	var dalam := Rect2(tepi, tepi, vs.x - tepi * 2.0, vs.y - tepi - bawah)
	papan.draw.connect(func() -> void:
		# Bingkai putih tebal, bawah lebih lebar (polaroid).
		papan.draw_rect(Rect2(Vector2.ZERO, Vector2(vs.x, tepi)), Color(0.95, 0.94, 0.9))
		papan.draw_rect(Rect2(Vector2(0, vs.y - bawah), Vector2(vs.x, bawah)), Color(0.95, 0.94, 0.9))
		papan.draw_rect(Rect2(Vector2.ZERO, Vector2(tepi, vs.y)), Color(0.95, 0.94, 0.9))
		papan.draw_rect(Rect2(Vector2(vs.x - tepi, 0), Vector2(tepi, vs.y)), Color(0.95, 0.94, 0.9))
		# Garis cetakan halus di area foto.
		var i := tepi
		while i < vs.y - bawah:
			papan.draw_line(Vector2(tepi, i), Vector2(vs.x - tepi, i), Color(0, 0, 0, 0.05), 1.0)
			i += 3.0)
	papan.queue_redraw()

	# Isi foto, DIPOTONG supaya tidak bocor keluar bingkai (latar angkasa &
	# kapalnya lebih besar dari area foto).
	var jendela := Control.new()
	jendela.position = dalam.position
	jendela.size = dalam.size
	jendela.clip_contents = true
	jendela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lapis.add_child(jendela)
	var isi := Node2D.new()
	isi.position = dalam.size * 0.5
	jendela.add_child(isi)
	# Bingkai & garis cetakan di ATAS foto.
	lapis.move_child(papan, -1)

	# Latar luar angkasa: nebula + bintang (foto diambil di tengah sabuk).
	var nebula := Sprite2D.new()
	nebula.texture = load("res://asset/FelixArea/Nebula Blue.png")
	nebula.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nebula.scale = Vector2.ONE * (dalam.size.x / float(nebula.texture.get_width()))
	nebula.modulate = Color(0.55, 0.6, 0.85, 0.9)
	isi.add_child(nebula)
	var bintang := Sprite2D.new()
	bintang.texture = load("res://asset/FelixArea/Stars-Big_1_2_PC.png")
	bintang.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bintang.scale = Vector2.ONE * (dalam.size.x / float(bintang.texture.get_width()))
	bintang.modulate = Color(1, 1, 1, 0.6)
	isi.add_child(bintang)

	# Kapal Reyhan, besar, di belakang-kanan.
	var kapal := Sprite2D.new()
	kapal.texture = load("res://asset/pesawat/PesawatSampingAlpha.png")
	kapal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	kapal.scale = Vector2.ONE * (210.0 / float(kapal.texture.get_width()))
	kapal.position = Vector2(26, -6)
	isi.add_child(kapal)

	# Reyhan, BESAR, di depan-kiri — fokus foto penghormatan.
	var reyhan := Sprite2D.new()
	reyhan.texture = load("res://asset/Char/Reyhan/Reyhan idle jelek_20261130120700.png")
	reyhan.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reyhan.scale = Vector2.ONE * (dalam.size.y * 0.92 / reyhan.texture.get_height())
	reyhan.position = Vector2(-dalam.size.x * 0.22, 4)
	isi.add_child(reyhan)

	# Sedikit kehangatan sepia pada foto (CanvasLayer tidak punya modulate,
	# jadi yang diwarnai & dipudarkan adalah papan + isinya).
	var hangat := Color(1.0, 0.96, 0.88)

	# Jepret: bunyi shutter + kemunculan.
	Bab3Sfx.main(self, Bab3Sfx.JEPRET, -8.0)
	papan.modulate = Color(1, 1, 1, 0)
	isi.modulate = Color(hangat.r, hangat.g, hangat.b, 0.0)
	var muncul := create_tween().set_parallel(true)
	muncul.tween_property(papan, "modulate:a", 1.0, 0.6)
	muncul.tween_property(isi, "modulate:a", 1.0, 0.6)
	await muncul.finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 1.6)
	if not is_inside_tree():
		return

	# Teks perpisahan.
	var teks := Label.new()
	teks.text = "Good bye, pilot from Wijayakusuma."
	teks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	teks.add_theme_font_size_override("font_size", 9)
	teks.add_theme_color_override("font_color", Color(0.2, 0.18, 0.16))
	var f := Bab1Font.font("italic")
	if f != null:
		teks.add_theme_font_override("font", f)
	teks.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	teks.offset_top = -bawah + 4.0
	teks.offset_bottom = -6.0
	teks.modulate.a = 0.0
	papan.add_child(teks)
	await Bab1Fx.tween(self, teks, "modulate:a", 1.0, 1.0).finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 3.2)


# ------------------------------------------------------------------ suasana

## Debu partikel melayang tenang di udara anjungan.
func _debu_melayang() -> void:
	_debu = CPUParticles2D.new()
	_debu.position = Vector2(224, 150)
	_debu.z_index = 15
	_debu.amount = 40
	_debu.lifetime = 6.0
	_debu.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_debu.emission_rect_extents = Vector2(210, 150)
	_debu.direction = Vector2(0.2, -1)
	_debu.spread = 40.0
	_debu.gravity = Vector2(2, -3)
	_debu.initial_velocity_min = 2.0
	_debu.initial_velocity_max = 6.0
	_debu.scale_amount_min = 0.4
	_debu.scale_amount_max = 1.0
	_debu.color = Color(0.9, 0.92, 1.0, 0.18)
	add_child(_debu)


func _tex_cahaya() -> Texture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex
