extends Node2D
## BABAK 6 BAB 4 — ADEGAN 5: SIASAT PENGORBANAN ROIYAN & DUA PORTAL.
##
## Sinematik penuh (tanpa kontrol pemain).
##   1. Roiyan memasang pemancar buatan pada POT KERAMIK LAMANYA agar memancarkan
##      gelombang identik dengan Benih Loraspirant. Benih ASLI tetap terkunci di
##      kompartemen utama Wijayakusuma bersama Bara. (Panel perbandingan.)
##   2. Diam-diam tanpa sinyal pelacak, Roiyan meretas inti warp -> PORTAL RAKSASA
##      terbuka di depan haluan menuju koordinat abstrak.
##   3. Roiyan naik kapal evakuasi kecil sambil memeluk pot umpan, membuka PORTAL
##      KECIL ke arah berlawanan, lalu memancing Amora. Dialog siasat.
##   4. Amora terpancing, mengejar masuk portal kecil. Kapal Roiyan meledak di
##      celah dimensi, portal kecil runtuh.
##   5. Bersamaan, Wijayakusuma + Bara masuk portal raksasa; portal tertutup rapat
##      tanpa jejak. -> EPILOG.
##
## ASET: kapal, Amora, portal = gambar milik pemilik yang sudah ada. Panel UI,
## gelombang sinyal, retakan = efek kode (bukan aset gambar). Roiyan = tidak
## tampil sebagai gambar di adegan ini (ia di dalam kapal kecilnya); fotonya
## di dialog memakai placeholder logo Godot.

const TEX_POT := preload("res://asset/Topdown/pottedPlant.png")
const TEX_KAPAL_KECIL := preload("res://asset/pesawat/PesawatBelakangAlpha.png")

const POS_KAPAL := Vector2(204.0, 100.0)
const LEBAR_KAPAL := 150.0
const POS_PORTAL_BESAR := Vector2(34.0, 118.0)
const POS_PORTAL_KECIL := Vector2(286.0, 56.0)
const POS_AMORA := Vector2(176.0, 26.0)
const LEBAR_AMORA := 62.0

@onready var _cam: Camera2D = $Camera2D
@onready var _dunia: Node2D = $Dunia
@onready var _fade: ColorRect = $FX/Fade
@onready var _kilat: ColorRect = $FX/Kilat
@onready var _ui: CanvasLayer = $UI

var _kapal: Sprite2D
var _amora: Sprite2D
var _kapal_roiyan: Node2D
var _portal_besar: Sprite2D
var _portal_kecil: Sprite2D
var _panel: Control
var _musik: AudioStreamPlayer
var _warp: AudioStreamPlayer
var _dialog: DialogueBox
var _teks: Label
var _sinyal_umpan: Node2D
var _selesai := false


func _ready() -> void:
	GameState.story_mode = true
	_fade.color.a = 1.0
	_kilat.color.a = 0.0
	Bab4Fx.angkasa(_dunia, Bab4Fx.TEX_NEBULA_AQUA, Color(0.6, 0.5, 0.75, 0.65))
	_bangun_aktor()
	_cam.position = Vector2(160, 90)
	_cam.make_current()
	_dialog = Bab1Fx.dialog(self)
	_teks = Bab4Fx.label("", 7, Color(0.8, 0.95, 1.0), "bold")
	_teks.position = Vector2(0, 8)
	_teks.size = Vector2(320, 12)
	_teks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_teks)
	_musik = Bab4Bgm.putar(self, Bab4Bgm.PORTAL, -11.0)
	_main.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ------------------------------------------------------------------ alur

func _main() -> void:
	await Bab1Fx.tween(self, _fade, "color:a", 0.0, 1.2).finished
	if not is_inside_tree():
		return
	await _tunggu(0.6)

	# 1. Pot umpan + benih asli.
	await _panel_umpan()
	if not is_inside_tree():
		return

	# 2. Portal raksasa terbuka di depan haluan.
	await _buka_portal_besar()
	if not is_inside_tree():
		return

	# 3. Roiyan naik kapal evakuasi; dialog siasat.
	await _roiyan_keluar()
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab4Chars.radio(Bab4Chars.ROIYAN, "Bara... dengar aku baik-baik. Benih Loraspirant yang asli tetap ada di dalam kapsul kapal besarmu. Aku sudah menyiapkan satu portal raksasa tepat di depan haluan Wijayakusuma menuju koordinat abstrak. Begitu portalnya terbuka penuh, langsung tancap gas masuk ke sana. Jangan pernah menoleh ke belakang."),
		Bab4Chars.line(ShipChars.BARA, "Roiyan?! Apa yang kamu lakukan di dalam pesawat evakuasi kecil itu?! Keluar sekarang!"),
		Bab4Chars.radio(Bab4Chars.ROIYAN, "Aku ini peneliti benih, Bara. Aku nggak bisa bertarung kayak kamu, Kapten Haikal, atau Reyhan. Tapi setidaknya... aku masih bisa menipu monster itu. Biar aku yang bawa umpannya keluar."),
	])
	if not is_inside_tree():
		return

	# 4. Portal kecil di arah berlawanan; Amora terpancing; kapal Roiyan hancur.
	await _umpan_dan_amora()
	if not is_inside_tree():
		return

	# 5. Wijayakusuma masuk portal raksasa; portal menutup tanpa jejak.
	await _wijayakusuma_masuk()
	if not is_inside_tree():
		return
	Bab4Story.portal_selesai = true
	await _ke_epilog()


func _ke_epilog() -> void:
	if _selesai:
		return
	_selesai = true
	Bab1Fx.redam(self, _musik, 1.0)
	await _tunggu(1.2)
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.EPILOG)


# ------------------------------------------------------------------ pemandangan

func _bangun_aktor() -> void:
	_kapal = Bab4Fx.kapal(_dunia, LEBAR_KAPAL, POS_KAPAL)
	_kapal.modulate = Color(0.66, 0.64, 0.72)
	_kapal.z_index = 3
	var napas := create_tween().set_loops()
	napas.tween_property(_kapal, "position:y", POS_KAPAL.y - 2.5, 2.2).set_trans(Tween.TRANS_SINE)
	napas.tween_property(_kapal, "position:y", POS_KAPAL.y + 2.5, 2.2).set_trans(Tween.TRANS_SINE)

	# Amora melayang jauh di atas, menunggu (belum memburu).
	_amora = Sprite2D.new()
	_amora.texture = Bab4Chars.TEX_AMORA_SUMBER
	_amora.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_amora.scale = Vector2.ONE * (LEBAR_AMORA / 1400.0)
	_amora.position = POS_AMORA
	_amora.z_index = 2
	_amora.modulate = Color(0.9, 0.82, 0.95, 0.95)
	_dunia.add_child(_amora)
	var t := create_tween().set_loops()
	t.tween_property(_amora, "position:y", POS_AMORA.y - 3.0, 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(_amora, "position:y", POS_AMORA.y + 3.0, 1.8).set_trans(Tween.TRANS_SINE)

	# Kapal evakuasi kecil Roiyan (tersembunyi dulu).
	_kapal_roiyan = Node2D.new()
	_kapal_roiyan.position = POS_KAPAL + Vector2(14.0, 14.0)
	_kapal_roiyan.z_index = 4
	_kapal_roiyan.visible = false
	var k := Sprite2D.new()
	k.texture = TEX_KAPAL_KECIL
	k.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	k.scale = Vector2.ONE * (20.0 / float(TEX_KAPAL_KECIL.get_width()))
	k.rotation = PI * 0.5
	_kapal_roiyan.add_child(k)
	# Pot umpan di kokpit: bersinar hijau lembut.
	var pot := Sprite2D.new()
	pot.texture = TEX_POT
	pot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pot.scale = Vector2.ONE * 0.28
	pot.modulate = Color(0.7, 1.0, 0.8)
	_kapal_roiyan.add_child(pot)
	var cahaya := Bab4Fx.kilau(_kapal_roiyan, Vector2.ZERO, 12.0, Color(0.4, 1.0, 0.6, 0.7), 5)
	var d := create_tween().set_loops()
	d.tween_property(cahaya, "modulate:a", 0.25, 0.4).set_trans(Tween.TRANS_SINE)
	d.tween_property(cahaya, "modulate:a", 0.85, 0.5).set_trans(Tween.TRANS_SINE)
	# Api dorong.
	var dorong := CPUParticles2D.new()
	dorong.position = Vector2(-11.0, 0.0)
	dorong.amount = 14
	dorong.lifetime = 0.35
	dorong.direction = Vector2(-1, 0)
	dorong.spread = 12.0
	dorong.gravity = Vector2.ZERO
	dorong.initial_velocity_min = 40.0
	dorong.initial_velocity_max = 90.0
	dorong.scale_amount_min = 0.6
	dorong.scale_amount_max = 1.6
	dorong.color = Color(1.0, 0.75, 0.4, 0.85)
	_kapal_roiyan.add_child(dorong)
	_dunia.add_child(_kapal_roiyan)

	# Dua portal (gambar milik pemilik: portalkaburfase3.png), tertutup dulu.
	_portal_besar = _buat_portal(POS_PORTAL_BESAR, Color(0.7, 0.85, 1.0, 0.0))
	_portal_kecil = _buat_portal(POS_PORTAL_KECIL, Color(1.0, 0.6, 0.85, 0.0))


func _buat_portal(di: Vector2, warna: Color) -> Sprite2D:
	var p := Sprite2D.new()
	p.texture = Bab4Fx.TEX_PORTAL
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.position = di
	p.scale = Vector2.ONE * 0.01
	p.modulate = warna
	p.z_index = 1
	_dunia.add_child(p)
	return p


## Cincin berputar pelan: portal "hidup".
func _putar(p: Sprite2D, kecepatan: float) -> void:
	var t := create_tween().set_loops()
	t.tween_property(p, "rotation", p.rotation + TAU * signf(kecepatan), 9.0 / absf(kecepatan))


# ------------------------------------------------------------------ bagian adegan

## Panel perbandingan: POT UMPAN (sinyal dipalsukan) vs BENIH ASLI (terkunci).
func _panel_umpan() -> void:
	_teks.text = "RUANG LAB  -  ROIYAN"
	_panel = Control.new()
	_panel.position = Vector2(30, 40)
	_panel.size = Vector2(260, 98)
	_panel.modulate.a = 0.0
	_ui.add_child(_panel)
	var latar := ColorRect.new()
	latar.color = Color(0.02, 0.08, 0.14, 0.86)
	latar.size = _panel.size
	_panel.add_child(latar)
	for sisi: Rect2 in [Rect2(0, 0, 260, 1), Rect2(0, 97, 260, 1), Rect2(0, 0, 1, 98), Rect2(259, 0, 1, 98), Rect2(129, 6, 1, 86)]:
		var b := ColorRect.new()
		b.color = Color(0.4, 0.85, 1.0, 0.8)
		b.position = sisi.position
		b.size = sisi.size
		_panel.add_child(b)

	# Kiri: pot keramik lama + pemancar buatan.
	var l1 := Bab4Fx.label("POT UMPAN  (pemancar buatan)", 5, Color(1.0, 0.75, 0.4), "bold")
	l1.position = Vector2(6, 4)
	_panel.add_child(l1)
	var pot := Sprite2D.new()
	pot.texture = TEX_POT
	pot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pot.scale = Vector2.ONE * 0.9
	pot.position = Vector2(64, 50)
	_panel.add_child(pot)
	_sinyal_umpan = Node2D.new()
	_sinyal_umpan.position = Vector2(64, 50)
	_panel.add_child(_sinyal_umpan)
	var fase := [0.0]
	_sinyal_umpan.draw.connect(func() -> void:
		for i in 3:
			var r: float = fmod(fase[0] + float(i) * 0.33, 1.0)
			_sinyal_umpan.draw_arc(Vector2.ZERO, 8.0 + r * 34.0, 0.0, TAU, 40,
				Color(1.0, 0.7, 0.35, (1.0 - r) * 0.85), 1.4, true))
	# Tween milik node-nya sendiri: ikut mati saat panel dibebaskan.
	var ts := _sinyal_umpan.create_tween().set_loops()
	ts.tween_method(func(v: float) -> void:
		fase[0] = v
		_sinyal_umpan.queue_redraw(), 0.0, 1.0, 1.6)
	var l1b := Bab4Fx.label("GELOMBANG: IDENTIK DENGAN BENIH", 4, Color(1.0, 0.8, 0.5))
	l1b.position = Vector2(8, 86)
	_panel.add_child(l1b)

	# Kanan: benih asli terkunci di kompartemen utama.
	var l2 := Bab4Fx.label("BENIH ASLI  (terkunci aman)", 5, Color(0.5, 1.0, 0.65), "bold")
	l2.position = Vector2(136, 4)
	_panel.add_child(l2)
	var benih := Sprite2D.new()
	benih.texture = load("res://asset/Topdown/plantSmall1.png")
	benih.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	benih.modulate = Color(0.75, 1.0, 0.8)
	benih.scale = Vector2.ONE * 1.6
	benih.position = Vector2(194, 50)
	_panel.add_child(benih)
	var aura := Bab4Fx.kilau(_panel, Vector2(194, 50), 40.0, Color(0.4, 1.0, 0.55, 0.5), 1)
	var da := aura.create_tween().set_loops()   # milik aura: mati bersama panel
	da.tween_property(aura, "modulate:a", 0.25, 0.6).set_trans(Tween.TRANS_SINE)
	da.tween_property(aura, "modulate:a", 0.6, 0.7).set_trans(Tween.TRANS_SINE)
	var l2b := Bab4Fx.label("KOMPARTEMEN UTAMA  -  BERSAMA BARA", 4, Color(0.6, 1.0, 0.75))
	l2b.position = Vector2(136, 86)
	_panel.add_child(l2b)

	Bab4Sfx.main(self, Bab4Sfx.HOLOGRAM, -8.0)
	await Bab1Fx.tween(self, _panel, "modulate:a", 1.0, 0.7).finished
	if not is_inside_tree():
		return
	Bab4Sfx.main(self, Bab4Sfx.DATA_KIRIM, -10.0, 1.2)
	_teks.text = "ROIYAN MEMASANG PEMANCAR PADA POT LAMA..."
	await _tunggu(2.8)
	if not is_inside_tree():
		return
	await Bab1Fx.tween(self, _panel, "modulate:a", 0.0, 0.5).finished
	_panel.queue_free()
	_teks.text = ""


## Roiyan meretas inti warp (tanpa sinyal pelacak): portal raksasa terbuka.
func _buka_portal_besar() -> void:
	_teks.text = "INTI WARP DIRETAS  -  TANPA SINYAL PELACAK"
	_warp = Bab4Sfx.ulang(self, Bab4Sfx.WARP_DENGUNG, -17.0)
	Bab4Fx.goyang(self, _cam, 1.5, 2.0)
	await _tunggu(1.4)
	if not is_inside_tree():
		return
	Bab4Sfx.main(self, Bab4Sfx.PORTAL_BUKA, -3.0)
	Bab4Fx.kedip(self, _kilat, 0.4, 0.05, 0.6, Color(0.7, 0.85, 1.0))
	_putar(_portal_besar, 1.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(_portal_besar, "scale", Vector2.ONE * 0.058, 2.6) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(_portal_besar, "modulate:a", 0.95, 1.2)
	await t.finished
	_teks.text = "PORTAL RAKSASA MENUJU KOORDINAT ABSTRAK"
	await _tunggu(1.2)
	_teks.text = ""


## Kapal evakuasi kecil meluncur keluar dari lambung, memeluk pot umpan.
func _roiyan_keluar() -> void:
	_kapal_roiyan.visible = true
	_kapal_roiyan.modulate.a = 0.0
	Bab4Sfx.main(self, Bab4Sfx.PALKA, -8.0, 1.2)
	var t := create_tween().set_parallel(true)
	t.tween_property(_kapal_roiyan, "modulate:a", 1.0, 0.5)
	t.tween_property(_kapal_roiyan, "position", POS_KAPAL + Vector2(14.0, 34.0), 1.2) \
		.set_trans(Tween.TRANS_CUBIC)
	await t.finished
	if not is_inside_tree():
		return
	ShipCutscene.mark(self, _kapal_roiyan, "!", 0.8)
	await _tunggu(0.5)


## Portal kecil di arah berlawanan; kapal Roiyan memancing, Amora mengejar.
func _umpan_dan_amora() -> void:
	# Portal kecil terbuka di kanan-atas (berlawanan dengan portal raksasa).
	Bab4Sfx.main(self, Bab4Sfx.PORTAL_BUKA, -6.0, 1.4)
	_putar(_portal_kecil, -1.6)
	var tp := create_tween().set_parallel(true)
	tp.tween_property(_portal_kecil, "scale", Vector2.ONE * 0.02, 1.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tp.tween_property(_portal_kecil, "modulate:a", 0.95, 0.8)
	await tp.finished
	if not is_inside_tree():
		return

	# Kapal Roiyan melesat ke portal kecil.
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -5.0)
	var kpl := create_tween()
	kpl.tween_property(_kapal_roiyan, "position", Vector2(238.0, 66.0), 1.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _tunggu(0.5)

	# Amora menangkap sinyal umpan: ia berpaling dari Wijayakusuma & mengejar.
	Bab4Sfx.main(self, Bab4Sfx.RADAR_PING, -8.0)
	ShipCutscene.mark(self, _amora, "!", 0.9)
	_teks.text = "AMORA MENGEJAR SINYAL UMPAN"
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -4.0, 0.8)
	var ka := create_tween()
	ka.tween_property(_amora, "position", Vector2(250.0, 60.0), 1.1) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await kpl.finished
	if not is_inside_tree():
		return

	# Kapal Roiyan masuk portal kecil -> meledak di celah dimensi.
	var masuk := create_tween().set_parallel(true)
	masuk.tween_property(_kapal_roiyan, "position", POS_PORTAL_KECIL, 0.35)
	masuk.tween_property(_kapal_roiyan, "scale", Vector2.ONE * 0.3, 0.35)
	await masuk.finished
	_kapal_roiyan.visible = false
	Bab4Sfx.main(self, Bab4Sfx.GUNDAM_LEDAK, -3.0, 1.1)
	Bab4Fx.ledakan(self, _dunia, POS_PORTAL_KECIL, 1.3)
	Bab4Fx.kedip(self, _kilat, 0.8, 0.02, 0.8, Color(1.0, 0.85, 0.7))
	Bab4Fx.goyang(self, _cam, 7.0, 0.9)
	# Amora ikut tertelan.
	var tm := create_tween().set_parallel(true)
	tm.tween_property(_amora, "position", POS_PORTAL_KECIL, 0.5)
	tm.tween_property(_amora, "scale", _amora.scale * 0.1, 0.5)
	tm.tween_property(_amora, "modulate:a", 0.0, 0.5)
	await tm.finished
	# Portal kecil runtuh menghilang.
	Bab4Sfx.main(self, Bab4Sfx.PORTAL_TUTUP, -3.0)
	var tc := create_tween().set_parallel(true)
	tc.tween_property(_portal_kecil, "scale", Vector2.ONE * 0.001, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tc.tween_property(_portal_kecil, "modulate:a", 0.0, 0.9)
	await tc.finished
	_teks.text = ""
	await _tunggu(0.9)


## Wijayakusuma masuk portal raksasa (menyusut ke dalam), portal menutup rapat.
func _wijayakusuma_masuk() -> void:
	_teks.text = "WIJAYAKUSUMA MASUK PORTAL"
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -6.0, 0.6)
	var t := create_tween().set_parallel(true)
	t.tween_property(_kapal, "position", POS_PORTAL_BESAR + Vector2(8.0, 0.0), 3.2) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_kapal, "scale", _kapal.scale * 0.08, 3.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_kapal, "modulate:a", 0.0, 0.6).set_delay(2.7)
	Bab4Fx.goyang(self, _cam, 2.5, 3.0)
	await t.finished
	if not is_inside_tree():
		return
	# Portal tertutup rapat tanpa jejak.
	Bab4Sfx.main(self, Bab4Sfx.PORTAL_TUTUP, -2.0, 0.8)
	Bab4Fx.kedip(self, _kilat, 0.5, 0.05, 0.7, Color(0.8, 0.9, 1.0))
	var tc := create_tween().set_parallel(true)
	tc.tween_property(_portal_besar, "scale", Vector2.ONE * 0.001, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tc.tween_property(_portal_besar, "modulate:a", 0.0, 1.4)
	await tc.finished
	if is_instance_valid(_warp):
		Bab1Fx.redam(self, _warp, 0.5)
	_teks.text = ""
	await _tunggu(1.8)
	if not is_inside_tree():
		return
	await Bab1Fx.tween(self, _fade, "color:a", 1.0, 1.4).finished


func _tunggu(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
