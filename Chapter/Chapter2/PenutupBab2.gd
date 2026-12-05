extends Node2D
## BABAK 6 BAB 2 — PENUTUP: "udah aman kok".
##
## Dua bagian:
##   1. DI LUAR ANGKASA — kapal perang melayang (rusak, berasap), bintang &
##      nebula di belakang. Dialog naskah: Haikal & Reyhan menegur Bara, Bara
##      minta maaf, Felix datang terlambat.
##   2. FOTO PENUTUP — kamera mendekat ke kapal, warnanya memudar jadi foto
##      bergaris (bingkai putih + keterangan), menampilkan kerusakan besar di
##      lambungnya. Lalu layar gelap -> bocoran Bab 3.
##
## Semua digambar lewat kode dari aset yang sudah ada (kapal dari
## asset/pesawat/, bintang dari asset/SBS...), tidak ada aset gambar baru.

const MUSIK := preload("res://asset/Backsound/02_stillness_of_space.ogg")
const TEX_KAPAL := preload("res://asset/pesawat/PesawatSampingAlpha.png")
const TEX_BINTANG := preload("res://asset/SBS - Seamless Space Backgrounds - Large 1024x1024/Large 1024x1024/Starfields/Starfield_03-1024x1024.png")
const TEX_NEBULA := preload("res://asset/SBS - Seamless Space Backgrounds - Large 1024x1024/Large 1024x1024/Purple Nebula/Purple_Nebula_04-1024x1024.png")

## Lebar kapal di layar (viewport 320x180).
const LEBAR_KAPAL := 230.0
## Titik kerusakan di badan kapal (pecahan ukuran kapal: 0..1 dari kiri-atas).
const TITIK_RUSAK := [Vector2(0.46, 0.52), Vector2(0.62, 0.44), Vector2(0.55, 0.62)]

@onready var _cam: Camera2D = $Camera2D
@onready var _fade: ColorRect = $FX/Fade
@onready var _sinyal_1: Label = $Sinyal/Baris1
@onready var _sinyal_2: Label = $Sinyal/Baris2

var _musik: AudioStreamPlayer
var _dialog: DialogueBox
var _kapal: Node2D
var _kapal_sprite: Sprite2D
var _asap: Array[CPUParticles2D] = []
## Lapisan "foto": bingkai putih + garis + keterangan.
var _foto: CanvasLayer


func _ready() -> void:
	_fade.color.a = 1.0
	for l: Label in [_sinyal_1, _sinyal_2]:
		l.visible_ratio = 0.0
		var f := Bab1Font.font("medium")
		if f != null:
			l.add_theme_font_override("font", f)
	_bangun_angkasa()
	_bangun_kapal()
	_cam.position = Vector2(160, 90)
	_cam.zoom = Vector2.ONE
	_cam.make_current()
	_dialog = Bab1Fx.dialog(self)
	_musik = Bab1Fx.putar(self, MUSIK, -12.0, true)
	_main.call_deferred()


func _main() -> void:
	await Bab1Fx.tween(self, _fade, "color:a", 0.0, 1.4).finished
	await _wait(0.8)

	# Kapal melayang pelan + asap dari lambung yang bolong.
	var apung := create_tween().set_loops()
	apung.tween_property(_kapal, "position:y", _kapal.position.y - 3.0, 2.6).set_trans(Tween.TRANS_SINE)
	apung.tween_property(_kapal, "position:y", _kapal.position.y + 3.0, 2.6).set_trans(Tween.TRANS_SINE)

	await _dialog.play([
		ShipChars.line(ShipChars.HAIKAL, "Bar, kamu ngapain sih! Maksa banget, untung aja kamu ga kenapa-napa."),
		ShipChars.line(ShipChars.REYHAN, "Bar-bar, kapale makin parah ini. Kamu ini ngeyelan banget sih. Keras kepala."),
		ShipChars.line(ShipChars.BARA, "Maaf ya teman-teman, aku ga bermaksud kaya gitu.."),
		ShipChars.line(ShipChars.HAIKAL, "Yaudah iya gapapa, jangan diulang lagi, jadikan pembelajaran."),
		ShipChars.line(ShipChars.HAIKAL, "Felix mana ya? Kok ga keliatan."),
		ShipChars.line(ShipChars.FELIX, "Hai semuanya, maaf ya aku habis ada urusan di pusat tadiii."),
		ShipChars.line(ShipChars.BARA, "Ah iya gapapa, udah aman kok ini."),
	])
	if not is_inside_tree():
		return
	await _wait(1.0)

	# Kamera mendekat ke lambung yang rusak, lalu "jepret": jadi foto.
	await _jadi_foto()
	if not is_inside_tree():
		return
	await _wait(3.2)

	await Bab1Fx.redam(self, _musik, 1.6)
	if not is_inside_tree():
		return
	await Bab1Fx.tween(self, _fade, "color:a", 1.0, 1.4).finished
	if is_instance_valid(_foto):
		_foto.queue_free()
	await _wait(1.0)

	await _ketik(_sinyal_1, 2.2)
	await _wait(0.9)
	await _ketik(_sinyal_2, 1.0)
	await _wait(2.6)

	await Bab2.lanjut(Bab2.TAMAT)


# ------------------------------------------------------------------ foto penutup

## Kamera mendekat ke kerusakan, kilatan putih "jepret", lalu bingkai foto:
## warna memudar, garis foto, dan keterangan di bawahnya.
func _jadi_foto() -> void:
	var rusak := _kapal.position + Vector2(0.0, -6.0)
	await Bab1Fx.sorot(self, _cam, rusak, 1.5, 2.0)
	if not is_inside_tree():
		return
	await _wait(0.4)

	# Kilatan kamera.
	var kilat := Bab1Fx.tirai(self, Color(1, 1, 1, 0), 48)
	var t := create_tween()
	t.tween_property(kilat, "color:a", 0.95, 0.07)
	t.tween_property(kilat, "color:a", 0.0, 0.5)
	t.tween_callback(func() -> void:
		var cl := kilat.get_parent()
		if is_instance_valid(cl):
			cl.queue_free())
	await _wait(0.25)
	if not is_inside_tree():
		return

	# Dunia dibekukan & diwarnai seperti cetakan foto.
	var warna := CanvasModulate.new()
	warna.color = Color(1, 1, 1)
	add_child(warna)
	Bab1Fx.tween(self, warna, "color", Color(0.92, 0.88, 0.82), 1.0)

	_foto = CanvasLayer.new()
	_foto.layer = 47
	add_child(_foto)
	var papan := Control.new()
	papan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foto.add_child(papan)
	var vs := get_viewport().get_visible_rect().size
	papan.draw.connect(func() -> void:
		# Bingkai foto putih tebal + bagian bawah lebih lebar (gaya polaroid).
		var tepi := 10.0
		var bawah := 26.0
		papan.draw_rect(Rect2(Vector2.ZERO, Vector2(vs.x, tepi)), Color(0.94, 0.93, 0.9))
		papan.draw_rect(Rect2(Vector2(0, vs.y - bawah), Vector2(vs.x, bawah)), Color(0.94, 0.93, 0.9))
		papan.draw_rect(Rect2(Vector2.ZERO, Vector2(tepi, vs.y)), Color(0.94, 0.93, 0.9))
		papan.draw_rect(Rect2(Vector2(vs.x - tepi, 0), Vector2(tepi, vs.y)), Color(0.94, 0.93, 0.9))
		# Garis-garis halus (tekstur cetakan).
		var i := tepi
		while i < vs.y - bawah:
			papan.draw_line(Vector2(tepi, i), Vector2(vs.x - tepi, i), Color(0, 0, 0, 0.05), 1.0)
			i += 3.0)
	papan.queue_redraw()

	var ket := Label.new()
	ket.text = "W.A.H.A.N.A. — kapal perang WIJAYAKUSUMA, sektor 3"
	ket.add_theme_font_size_override("font_size", 6)
	ket.add_theme_color_override("font_color", Color(0.25, 0.22, 0.2))
	var f := Bab1Font.font("italic")
	if f != null:
		ket.add_theme_font_override("font", f)
	ket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ket.size = Vector2(vs.x, 10.0)
	ket.position = Vector2(0, vs.y - 20.0)
	ket.modulate.a = 0.0
	papan.add_child(ket)
	Bab1Fx.tween(self, ket, "modulate:a", 1.0, 0.8)

	# CanvasLayer tidak punya modulate: yang dipudarkan papannya.
	papan.modulate.a = 0.0
	await Bab1Fx.tween(self, papan, "modulate:a", 1.0, 0.6).finished


# ------------------------------------------------------------------ pemandangan

func _bangun_angkasa() -> void:
	var nebula := Sprite2D.new()
	nebula.texture = TEX_NEBULA
	nebula.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nebula.position = Vector2(160, 90)
	nebula.scale = Vector2.ONE * 0.42
	nebula.modulate = Color(0.75, 0.7, 0.95, 0.85)
	nebula.z_index = -20
	add_child(nebula)
	var bintang := Sprite2D.new()
	bintang.texture = TEX_BINTANG
	bintang.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bintang.position = Vector2(160, 90)
	bintang.scale = Vector2.ONE * 0.42
	bintang.modulate = Color(1, 1, 1, 0.5)
	bintang.z_index = -19
	add_child(bintang)
	# Nebula berputar amat pelan: ruang terasa hidup.
	var t := create_tween().set_loops()
	t.tween_property(nebula, "rotation", 0.05, 22.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(nebula, "rotation", -0.05, 22.0).set_trans(Tween.TRANS_SINE)


## Kapal + kerusakan: lubang gelap bergerigi, tepi menghitam, asap & bunga api.
func _bangun_kapal() -> void:
	_kapal = Node2D.new()
	_kapal.position = Vector2(168, 96)
	add_child(_kapal)

	_kapal_sprite = Sprite2D.new()
	_kapal_sprite.texture = TEX_KAPAL
	_kapal_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_kapal_sprite.scale = Vector2.ONE * (LEBAR_KAPAL / float(TEX_KAPAL.get_width()))
	_kapal.add_child(_kapal_sprite)

	var ukuran := TEX_KAPAL.get_size() * _kapal_sprite.scale
	var rusak := Node2D.new()
	rusak.z_index = 2
	_kapal.add_child(rusak)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	# Titik kerusakan dalam koordinat lokal kapal (pusat sprite = 0,0).
	var titik: Array[Vector2] = []
	for t: Vector2 in TITIK_RUSAK:
		titik.append((t - Vector2(0.5, 0.5)) * ukuran)
	rusak.draw.connect(func() -> void:
		for i in titik.size():
			var c: Vector2 = titik[i]
			var r := 9.0 - float(i) * 2.0
			# Jelaga di sekitar lubang.
			rusak.draw_circle(c, r * 2.1, Color(0.08, 0.06, 0.07, 0.55))
			# Lubang bergerigi (luar angkasa tembus pandang).
			var pts := PackedVector2Array()
			var rg := RandomNumberGenerator.new()
			rg.seed = 7 + i
			for k in 11:
				var a := TAU * float(k) / 11.0
				pts.append(c + Vector2.from_angle(a) * r * rg.randf_range(0.65, 1.3))
			rusak.draw_colored_polygon(pts, Color(0.02, 0.02, 0.04))
			var tepi := pts.duplicate()
			tepi.append(pts[0])
			rusak.draw_polyline(tepi, Color(0.5, 0.22, 0.14), 1.2)
			# Bara api sisa yang berdenyut.
			var denyut := 0.35 + 0.3 * sin(Time.get_ticks_msec() / 320.0 + float(i))
			rusak.draw_polyline(tepi, Color(1.0, 0.45, 0.2, denyut), 1.0)
		# Retakan panjang dari lubang terbesar.
		var a0: Vector2 = titik[0]
		rusak.draw_line(a0, a0 + Vector2(-34, 12), Color(0.1, 0.09, 0.1, 0.8), 1.6)
		rusak.draw_line(a0, a0 + Vector2(22, 20), Color(0.1, 0.09, 0.1, 0.8), 1.2))
	# Digambar ulang terus supaya bara apinya berdenyut.
	var denyut_t := create_tween().set_loops()
	denyut_t.tween_callback(rusak.queue_redraw).set_delay(0.05)

	# Asap tipis dari tiap lubang.
	for i in titik.size():
		var p := CPUParticles2D.new()
		p.position = titik[i]
		p.z_index = 3
		p.amount = 14
		p.lifetime = 2.6
		p.direction = Vector2(0.2, -1)
		p.spread = 22.0
		p.gravity = Vector2(6, -12)
		p.initial_velocity_min = 5.0
		p.initial_velocity_max = 14.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.8
		p.color = Color(0.5, 0.48, 0.52, 0.35)
		_kapal.add_child(p)
		_asap.append(p)


# ------------------------------------------------------------------ bantuan

func _ketik(label: Label, lama: float) -> void:
	label.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(label, "visible_ratio", 1.0, lama)
	await t.finished


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
