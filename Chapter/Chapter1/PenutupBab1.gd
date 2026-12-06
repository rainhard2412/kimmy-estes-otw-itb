extends Node2D
## BABAK 8 — PENUTUP BAB 1: "Aku pulang..."
##
## Bukan foto lagi, tapi TEMPAT: hanggar W.A.H.A.N.A. di dalam kapal.
##
## Jalannya:
##   layar gelap membuka -> hanggar kosong, kru (Reyhan, Haikal, Felix) sudah
##   menunggu di sisi atas -> WAHANA turun dari atas ke landasan bergaris
##   kuning, debu & getar -> mata WAHANA meredup, Bara melompat turun dari
##   dadanya -> Bara berjalan ke arah kru -> dialog "Aku pulang..." /
##   "Selamat pulang!" -> kru melompat senang -> layar gelap -> teks sinyal Bab 2.
##
## Semua sprite karakter menghadap ke bawah, jadi kru berdiri DI ATAS dan Bara
## datang dari bawah: mereka saling berhadapan.
##
## Ruangannya dibangun lewat kode dari aset yang sudah ada (ShipTileSet,
## Gundam.png, perabot Topdown/FelixArea). Tidak ada aset gambar baru.

const MUSIK := preload("res://asset/Backsound/02_stillness_of_space.ogg")
const TILESET := preload("res://DalamKapal/Shared/ShipTileSet.tres")
const PLAYER_SCENE := preload("res://DalamKapal/Shared/PlayerBara.tscn")
const TEX_WAHANA := preload("res://asset/Char/Gundam.png")
const TEX_KARDUS := preload("res://asset/Topdown/cardboardBoxClosed.png")
const TEX_KARDUS_BUKA := preload("res://asset/Topdown/cardboardBoxOpen.png")
const TEX_TAS := preload("res://asset/FelixArea/TasAdaObeng_20261129145556.png")
const TEX_KABEL := preload("res://asset/FelixArea/Kabel kayanya_20261129154213.png")
const TEX_RAK := preload("res://asset/FelixArea/Rak perkakas_20261129154238.png")

## Ukuran hanggar dalam petak (32 px), termasuk dinding.
const KOLOM := 14
const BARIS := 9
const PETAK := 32

## Titik-titik penting (piksel ruangan).
const POS_WAHANA := Vector2(352, 248)      # kaki WAHANA di landasan
const POS_MENDARAT := Vector2(306, 252)    # tempat Bara mendarat
const POS_BARA := Vector2(224, 136)        # Bara berdiri menghadap kru
const POS_KRU := {
	ShipChars.REYHAN: Vector2(176, 98),
	ShipChars.HAIKAL: Vector2(224, 90),
	ShipChars.FELIX: Vector2(272, 98),
}

@onready var _cam: Camera2D = $Camera2D
@onready var _fade: ColorRect = $FX/Fade
@onready var _sinyal_1: Label = $Sinyal/Baris1
@onready var _sinyal_2: Label = $Sinyal/Baris2

var _musik: AudioStreamPlayer
var _dialog: DialogueBox
var _aktor: Node2D
var _wahana: Node2D
var _mata: Node2D
var _bara: ShipPlayer
var _kru := {}
var _zoom_ruang := 1.0


func _ready() -> void:
	_fade.color.a = 1.0
	for l: Label in [_sinyal_1, _sinyal_2]:
		l.visible_ratio = 0.0
		var mono := Bab1Font.font("medium")
		if mono != null:
			l.add_theme_font_override("font", mono)
	_bangun_hanggar()
	_pasang_kamera()
	_dialog = Bab1Fx.dialog(self)
	_musik = Bab1Fx.putar(self, MUSIK, -12.0, true)
	_main.call_deferred()


func _main() -> void:
	await Bab1Fx.tween(self, _fade, "color:a", 0.0, 1.0).finished
	await _wait(0.4)

	# Kru menengok ke atas: sesuatu datang.
	for who in _kru:
		ShipCutscene.mark(self, _kru[who], "!", 0.7)
	await _wait(0.5)

	await _wahana_mendarat()
	await _bara_turun()
	if not is_inside_tree():
		return

	# Bara berjalan ke arah kru yang menunggu di atas.
	await ShipCutscene.walk(self, _bara, POS_BARA, 60.0).finished
	# Kamera mendekat ke kru & Bara. Titiknya sengaja lebih rendah dari mereka,
	# supaya keduanya tampil di atas kotak dialog (yang menutup bawah layar).
	Bab1Fx.sorot(self, _cam, Vector2(POS_BARA.x, POS_BARA.y + 26.0),
		_zoom_ruang * 1.6, 1.0)
	await _wait(0.8)

	_dialog.line_started.connect(func(_i: int, baris: Dictionary) -> void:
		if baris.get("action") == "sambut":
			for who in _kru:
				_lompat_senang(_kru[who]))
	await _dialog.play([
		ShipChars.line(ShipChars.BARA, "Aku pulang..."),
		{"name": "SEMUA", "color": Color(1.0, 0.85, 0.45), "text": "Selamat pulang!",
			"action": "sambut"},
		ShipChars.line(ShipChars.HAIKAL,
			"Kerja bagus, Bara. Hanya saja... Garuda Yaksa belum juga menjawab panggilan kita."),
	])
	await _wait(1.4)

	# ...lalu semuanya dicabut.
	await Bab1Fx.redam(self, _musik, 1.6)
	if not is_inside_tree():
		return
	await Bab1Fx.tween(self, _fade, "color:a", 1.0, 1.4).finished
	await _wait(1.0)

	# Dua baris kecil di layar gelap, diketik huruf demi huruf.
	await _ketik(_sinyal_1, 2.2)
	await _wait(0.9)
	await _ketik(_sinyal_2, 1.0)
	await _wait(2.6)

	ShipStory.bab1_selesai = true
	# Simpanan "bab 1 tamat" = pemicu Bab 2 di main menu (lihat Chapter/BabFlow.gd):
	# tombol STORY akan menawarkan LANJUT ke Bab 2.
	await Bab1.lanjut(Bab1.TAMAT)


# ------------------------------------------------------------------ adegan

## WAHANA turun dari atas ke landasan: bayangan membesar, api pendorong,
## lalu BUM — debu & getar.
func _wahana_mendarat() -> void:
	var bayangan := _bayangan(POS_WAHANA, Vector2(46, 10))
	bayangan.scale = Vector2.ONE * 0.3
	bayangan.modulate.a = 0.0
	_wahana.position = POS_WAHANA + Vector2(0, -260)
	_wahana.show()
	var api := _api_pendorong()

	var lama := 2.0
	Bab1Fx.tween(self, bayangan, "scale", Vector2.ONE, lama, Tween.TRANS_SINE)
	Bab1Fx.tween(self, bayangan, "modulate:a", 1.0, lama * 0.6)
	var t := create_tween()
	t.tween_property(_wahana, "position", POS_WAHANA, lama) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	ShipCutscene.shake(self, _cam, 1.0, lama)
	await t.finished

	ShipCutscene.shake(self, _cam, 4.0, 0.5)
	_debu(POS_WAHANA, 14, 40.0)
	Bab1Fx.bunyi_pintu(self)
	await Bab1Fx.tween(self, api, "modulate:a", 0.0, 0.5).finished
	api.queue_free()
	await _wait(0.4)
	# Mata WAHANA meredup: mesinnya dimatikan.
	await Bab1Fx.tween(self, _mata, "modulate:a", 0.15, 0.6).finished
	await _wait(0.3)


## Bara melompat turun dari dada WAHANA ke lantai hanggar.
func _bara_turun() -> void:
	var dada := POS_WAHANA + Vector2(-14, -92)
	var bayangan := _bayangan(POS_MENDARAT, Vector2(8, 3))
	bayangan.modulate.a = 0.0
	_bara.global_position = dada
	_bara.show()
	ShipCutscene.appear(self, _bara, 0.2)
	await _wait(0.35)

	# Lompatan melengkung: maju ke kiri, jatuh ke bawah.
	var lama := 0.7
	Bab1Fx.tween(self, bayangan, "modulate:a", 1.0, lama)
	var tx := create_tween()
	tx.tween_property(_bara, "global_position:x", POS_MENDARAT.x, lama)
	var ty := create_tween()
	ty.tween_property(_bara, "global_position:y", dada.y - 10.0, lama * 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ty.tween_property(_bara, "global_position:y", POS_MENDARAT.y, lama * 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ty.finished
	bayangan.queue_free()

	# Mendarat: jongkok sebentar, debu kecil.
	_debu(POS_MENDARAT, 6, 14.0)
	ShipCutscene.shake(self, _cam, 1.5, 0.25)
	var sprite: Node2D = _bara.get_node("Sprite")
	var dasar := sprite.scale
	var j := create_tween()
	j.tween_property(sprite, "scale", dasar * Vector2(1.25, 0.75), 0.08)
	j.tween_property(sprite, "scale", dasar, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.6)


func _lompat_senang(node: Node2D) -> void:
	var sprite: Node2D = node.get_node_or_null("Sprite")
	if sprite == null:
		return
	for i in 2:
		ShipCutscene.hop(self, sprite, 4.0)
		await _wait(0.28)


# ------------------------------------------------------------------ hanggar

func _bangun_hanggar() -> void:
	var lantai := TileMapLayer.new()
	lantai.name = "Lantai"
	lantai.tile_set = TILESET
	add_child(lantai)
	var dinding := TileMapLayer.new()
	dinding.name = "Dinding"
	dinding.tile_set = TILESET
	add_child(dinding)

	var akhir_x := KOLOM - 1
	var akhir_y := BARIS - 1
	for y in BARIS:
		for x in KOLOM:
			var c := Vector2i(x, y)
			if x == 0 and y == 0: dinding.set_cell(c, 0, Vector2i(3, 0))
			elif x == akhir_x and y == 0: dinding.set_cell(c, 0, Vector2i(5, 0))
			elif x == 0 and y == akhir_y: dinding.set_cell(c, 0, Vector2i(3, 2))
			elif x == akhir_x and y == akhir_y: dinding.set_cell(c, 0, Vector2i(5, 2))
			elif y == 0: dinding.set_cell(c, 0, _petak_dinding_atas(x))
			elif y == akhir_y: dinding.set_cell(c, 0, Vector2i(4, 2))
			elif x == 0: dinding.set_cell(c, 0, Vector2i(3, 1))
			elif x == akhir_x: dinding.set_cell(c, 0, Vector2i(5, 1))
			else: lantai.set_cell(c, 0, _petak_lantai(c))

	_cahaya_lampu()

	_aktor = Node2D.new()
	_aktor.name = "Actors"
	_aktor.y_sort_enabled = true
	add_child(_aktor)

	_perabot()
	_buat_wahana()

	for who in POS_KRU:
		_kru[who] = ShipCutscene.make_char(self, who, POS_KRU[who])

	_bara = PLAYER_SCENE.instantiate()
	_bara.name = "Bara"
	_aktor.add_child(_bara)
	_bara.can_move = false
	_bara.get_node("Collision").disabled = true
	_bara.hide()


## Dinding atas: sesekali panel mesin, seperti di bengkel.
func _petak_dinding_atas(x: int) -> Vector2i:
	match x:
		2: return Vector2i(8, 2)
		5: return Vector2i(6, 2)
		9: return Vector2i(7, 5)
		_: return Vector2i(4, 0)


## Lantai: landasan bergaris kuning di bawah WAHANA, kisi ventilasi di
## sepanjang tepi, sisanya pelat biasa.
func _petak_lantai(c: Vector2i) -> Vector2i:
	if c.x >= 9 and c.x <= 12 and c.y >= 5:
		var tepi := c.x == 9 or c.y == 5
		return Vector2i(1, 3) if tepi else Vector2i(1, 1)
	if c.y == 1 and (c.x == 3 or c.x == 10):
		return Vector2i(0, 3)
	if c.x == 1 and c.y == 6:
		return Vector2i(1, 5)
	return Vector2i(1, 1)


## Lingkaran cahaya hangat dari lampu atap (digambar lewat kode).
func _cahaya_lampu() -> void:
	var lampu := Node2D.new()
	lampu.name = "Cahaya"
	lampu.z_index = 1
	add_child(lampu)
	lampu.draw.connect(func() -> void:
		for p in [Vector2(224, 120), Vector2(352, 200), Vector2(96, 200)]:
			for i in 5:
				lampu.draw_circle(p, 70.0 - i * 12.0, Color(1.0, 0.85, 0.55, 0.035)))
	lampu.queue_redraw()


func _perabot() -> void:
	_benda(TEX_KARDUS, Vector2(60, 236), 1.0)
	_benda(TEX_KARDUS, Vector2(74, 248), 1.0)
	_benda(TEX_KARDUS_BUKA, Vector2(52, 254), 1.0)
	_benda(TEX_TAS, Vector2(70, 120), 0.05164, Rect2(1383, 221, 581, 476))
	_benda(TEX_KABEL, Vector2(404, 120), 0.04418, Rect2(1292, 105, 679, 581))
	_benda(TEX_RAK, Vector2(112, 52), 0.04786, Rect2(55, 1325, 1170, 630))
	_benda(TEX_RAK, Vector2(340, 52), 0.04786, Rect2(55, 1325, 1170, 630))


func _benda(tex: Texture2D, di: Vector2, skala: float, wilayah := Rect2()) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if skala < 1.0 \
		else CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * skala
	s.modulate = Color(0.86, 0.9, 1.0)
	if wilayah.has_area():
		s.region_enabled = true
		s.region_rect = wilayah
		s.offset = Vector2(0, -wilayah.size.y / 2.0)
	_aktor.add_child(s)
	s.position = di


## WAHANA: pose berdiri dari Gundam.png (potongan yang sama dengan bengkel).
func _buat_wahana() -> void:
	_wahana = Node2D.new()
	_wahana.name = "Wahana"
	_aktor.add_child(_wahana)
	_wahana.position = POS_WAHANA
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = TEX_WAHANA
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.region_enabled = true
	s.region_rect = Rect2(42, 41, 321, 453)
	s.offset = Vector2(0, -226.5)
	s.scale = Vector2.ONE * 0.33
	s.modulate = Color(0.92, 0.94, 1.0)
	_wahana.add_child(s)

	# Mata hijau WAHANA (menyala saat mendarat, lalu meredup).
	_mata = Node2D.new()
	_mata.position = Vector2(8, -131)
	_wahana.add_child(_mata)
	_mata.draw.connect(func() -> void:
		_mata.draw_circle(Vector2.ZERO, 6.0, Color(0.4, 1.0, 0.9, 0.3))
		_mata.draw_circle(Vector2.ZERO, 2.0, Color(0.85, 1.0, 1.0, 0.95)))
	_mata.queue_redraw()
	_wahana.hide()


## Api pendorong di bawah kaki WAHANA selama turun.
func _api_pendorong() -> Node2D:
	var api := Node2D.new()
	api.z_index = -1
	_wahana.add_child(api)
	api.draw.connect(func() -> void:
		for kaki in [Vector2(-22, 0), Vector2(20, 0)]:
			api.draw_circle(kaki + Vector2(0, 4), 9.0, Color(1.0, 0.55, 0.2, 0.35))
			api.draw_circle(kaki + Vector2(0, 8), 5.0, Color(1.0, 0.85, 0.4, 0.7))
			api.draw_circle(kaki + Vector2(0, 11), 2.5, Color(1.0, 1.0, 0.9, 0.9)))
	api.queue_redraw()
	var t := create_tween().set_loops()
	t.tween_property(api, "scale", Vector2(1.0, 1.3), 0.08)
	t.tween_property(api, "scale", Vector2(1.0, 0.9), 0.08)
	api.tree_exiting.connect(t.kill)
	return api


func _bayangan(di: Vector2, ukuran: Vector2) -> Node2D:
	var b := Node2D.new()
	b.z_index = 1
	b.position = di
	add_child(b)
	b.draw.connect(func() -> void:
		var titik := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			titik.append(Vector2(cos(a) * ukuran.x, sin(a) * ukuran.y))
		b.draw_colored_polygon(titik, Color(0, 0, 0, 0.35)))
	b.queue_redraw()
	return b


## Gumpalan debu yang menyebar dan memudar.
func _debu(di: Vector2, jumlah: int, jarak: float) -> void:
	for i in jumlah:
		var d := Node2D.new()
		d.z_index = 30
		d.position = di + Vector2(randf_range(-6, 6), randf_range(-2, 2))
		add_child(d)
		var r := randf_range(2.5, 5.0)
		d.draw.connect(func() -> void:
			d.draw_circle(Vector2.ZERO, r, Color(0.75, 0.78, 0.85, 0.55)))
		d.queue_redraw()
		var arah := Vector2.from_angle(randf_range(PI * 0.9, PI * 2.1))
		arah.y *= 0.4
		var t := create_tween().set_parallel(true)
		t.tween_property(d, "position", d.position + arah * jarak * randf_range(0.6, 1.0), 0.7) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(d, "scale", Vector2.ONE * 1.8, 0.7)
		t.tween_property(d, "modulate:a", 0.0, 0.7)
		t.chain().tween_callback(d.queue_free)


# ------------------------------------------------------------------ bantuan

## Zoom supaya seluruh hanggar terlihat.
func _pasang_kamera() -> void:
	var ruang := Rect2(0, 0, KOLOM * PETAK, BARIS * PETAK).grow(8.0)
	var view := get_viewport_rect().size
	_zoom_ruang = minf(view.x / ruang.size.x, view.y / ruang.size.y)
	_cam.zoom = Vector2.ONE * _zoom_ruang
	_cam.position = ruang.get_center()
	_cam.position_smoothing_enabled = false
	_cam.make_current()


func _ketik(label: Label, lama: float) -> void:
	label.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(label, "visible_ratio", 1.0, lama)
	await t.finished


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
