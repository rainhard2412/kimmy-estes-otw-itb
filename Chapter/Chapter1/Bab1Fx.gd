class_name Bab1Fx
extends RefCounted
## Kotak alat kecil untuk cutscene Bab 1 (semua statis, `host` = scene pemilik
## tween & node, jadi semuanya ikut hilang bersama scene-nya).
##
## Melengkapi DalamKapal/Shared/ShipCutscene (yang tidak diubah): di sini
## hanya hal-hal yang dibutuhkan penekanan emosi Bab 1 — napas, getar halus,
## bunyi, tirai, teks tengah layar.

const DIALOG_SCENE := preload("res://ui/DialogueBox.tscn")
const BUNYI_ALARM := preload("res://asset/Backsound/04_emergency_alarm.ogg")


## Kotak dialog dengan font Poppins (lihat Bab1Font).
static func dialog(host: Node) -> DialogueBox:
	var box: DialogueBox = DIALOG_SCENE.instantiate()
	host.add_child(box)
	Bab1Font.pasang_dialog(box)
	return box


static func tween(host: Node, obj: Object, prop: String, nilai: Variant, lama: float,
		trans := Tween.TRANS_QUAD) -> Tween:
	var t := host.create_tween()
	t.tween_property(obj, prop, nilai, lama).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return t


static func wait(host: Node, detik: float) -> void:
	await host.get_tree().create_timer(detik).timeout


## Badan naik-turun pelan seperti napas berat orang yang baru terbangun.
## Berhenti sendiri setelah `kali` tarikan napas.
static func napas(host: Node, node: Node2D, kali := 3) -> void:
	var dasar := node.scale
	var t := host.create_tween()
	for i in kali:
		t.tween_property(node, "scale", dasar * Vector2(1.04, 0.97), 0.55).set_trans(Tween.TRANS_SINE)
		t.tween_property(node, "scale", dasar, 0.65).set_trans(Tween.TRANS_SINE)


## Bunyi "BRAKK!" pintu didobrak (file dari ShipCutscene.DOOR_SFX).
static func bunyi_pintu(host: Node) -> void:
	var st := ShipCutscene.make_door_sfx()
	if st == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = -2.0
	host.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Musik/bunyi dari file yang sudah ada di asset/. Kembalikan pemutarnya.
static func putar(host: Node, stream: AudioStream, db := -6.0, ulang := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	host.add_child(p)
	if ulang:
		p.finished.connect(p.play)
	p.play()
	return p


## Pelankan lalu hentikan sebuah pemutar suara.
static func redam(host: Node, p: AudioStreamPlayer, lama := 0.8) -> void:
	if p == null or not is_instance_valid(p):
		return
	var t := host.create_tween()
	t.tween_property(p, "volume_db", -40.0, lama)
	await t.finished
	if is_instance_valid(p):
		p.queue_free()


## Layar penuh satu warna di atas segalanya. Bebaskan node-nya untuk menghapus.
static func tirai(host: Node, warna: Color, layer := 40) -> ColorRect:
	var cl := CanvasLayer.new()
	cl.layer = layer
	host.add_child(cl)
	var rect := ColorRect.new()
	rect.color = warna
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(rect)
	return rect


## Teks besar di tengah layar yang muncul lalu hilang (mis. "BRESHH!", "x2").
static func teks_tengah(host: Node, teks: String, warna: Color, ukuran := 14,
		posisi := Vector2(0.5, 0.42), lama := 0.7) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 12
	host.add_child(cl)
	var label := Label.new()
	label.text = teks
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f := Bab1Font.font("bold")
	if f != null:
		label.add_theme_font_override("font", f)
	label.add_theme_font_size_override("font_size", ukuran)
	label.add_theme_color_override("font_color", warna)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.08))
	label.add_theme_constant_override("outline_size", 5)
	var vs: Vector2 = host.get_viewport().get_visible_rect().size
	label.size = Vector2(200, 30)
	label.position = vs * posisi - label.size / 2.0
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * 1.6
	cl.add_child(label)
	var t := host.create_tween()
	t.tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(lama)
	t.tween_property(label, "modulate:a", 0.0, 0.25)
	t.tween_callback(cl.queue_free)


## Kamera cutscene: geser + zoom halus ke `titik` (koordinat dunia). Matikan
## dulu _process kamera ruangan (cam.set_process(false)) supaya tidak melawan.
static func sorot(host: Node, cam: Camera2D, titik: Vector2, zoom: float, lama: float,
		trans := Tween.TRANS_CUBIC) -> void:
	if not is_instance_valid(cam):
		return
	cam.position_smoothing_enabled = false
	var t := host.create_tween().set_parallel(true)
	t.tween_property(cam, "global_position", titik, lama).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "zoom", Vector2.ONE * zoom, lama).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	await t.finished
