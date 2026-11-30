extends Control
## Penutup Bab 1: Bara pulang dengan selamat.
##
## Layar gelap, lalu "foto" kru berdiri rangkulan muncul seperti polaroid yang
## dipajang, dengan dialog penutup di bawahnya. Setelah itu kembali ke main menu.
##
## Karakter yang gambarnya belum ada (Bara, Felix) tampil sebagai kotak berwarna
## berisi huruf depan namanya, sama seperti di kotak dialog. Kalau nanti ada SATU
## gambar foto rangkulan yang sudah jadi, isi `foto_bersama` di Inspector: gambar
## itu dipakai dan susunan per karakter ini dilewati.

const MAIN_MENU := "res://MainMenuAwal.tscn"

## Urutan kru di foto, dari kiri ke kanan.
const URUTAN := [ShipChars.REYHAN, ShipChars.BARA, ShipChars.HAIKAL, ShipChars.FELIX]

@export_group("Asset (opsional)")
## Satu gambar foto rangkulan yang sudah jadi. Kalau diisi, dipakai apa adanya.
@export var foto_bersama: Texture2D
@export var bara_portrait: Texture2D

@onready var _fade: ColorRect = $Fade
@onready var _frame: Control = $Foto
@onready var _single: TextureRect = $Foto/Tunggal
@onready var _row: HBoxContainer = $Foto/Barisan
@onready var _dialogue: DialogueBox = $DialogueBox


func _ready() -> void:
	_fade.color.a = 1.0
	_frame.modulate.a = 0.0
	_frame.scale = Vector2.ONE * 0.92
	_build_photo()
	_play()


func _play() -> void:
	await _tween(_fade, "color:a", 0.0, 0.9).finished
	await _wait(0.3)

	# Foto dipajang: naik sedikit sambil muncul.
	_tween(_frame, "scale", Vector2.ONE, 0.7, Tween.TRANS_BACK)
	await _tween(_frame, "modulate:a", 1.0, 0.7).finished
	await _wait(0.5)

	await _dialogue.play([
		ShipChars.line(ShipChars.BARA, "Aku pulang...",
			{"portrait": ShipChars.pic(ShipChars.BARA, bara_portrait)}),
		{"name": "SEMUA", "color": Color(1.0, 0.85, 0.45), "text": "Selamat pulang!"},
	])
	await _wait(0.8)

	await _tween(_fade, "color:a", 1.0, 1.0).finished
	await SceneManager.change_scene(MAIN_MENU)


# ------------------------------------------------------------------ foto

func _build_photo() -> void:
	if foto_bersama:
		_single.texture = foto_bersama
		_single.show()
		_row.hide()
		return
	_single.hide()
	_row.show()
	for who in URUTAN:
		_row.add_child(_make_member(who))


## Satu anggota kru di foto: gambarnya kalau ada, kalau belum kotak berwarna
## berisi huruf depan namanya (sama seperti placeholder di kotak dialog).
## Semua anggota memakai kotak setinggi sama supaya berdirinya sejajar.
func _make_member(who: StringName) -> Control:
	const TINGGI := 52.0
	const LEBAR := 30.0

	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", 0)

	var art := Control.new()
	art.custom_minimum_size = Vector2(LEBAR, TINGGI)
	art.clip_contents = true
	var tex: Texture2D = ShipChars.texture(who)
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# Potong di pinggang: foto rangkulan, bukan foto badan penuh.
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(pic)
	else:
		# Belum ada gambar: kotak berwarna sebesar yang lain, dengan huruf depan.
		var fill := ColorRect.new()
		fill.color = ShipChars.warna(who).darkened(0.5)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(fill)
		var initial := Label.new()
		initial.text = ShipChars.nama(who).left(1)
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		initial.add_theme_font_size_override("font_size", 16)
		initial.add_theme_color_override("font_color", ShipChars.warna(who).lightened(0.5))
		initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(initial)
	box.add_child(art)

	var tag := Label.new()
	tag.text = ShipChars.nama(who)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 5)
	tag.add_theme_color_override("font_color", ShipChars.warna(who).lightened(0.3))
	tag.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12))
	tag.add_theme_constant_override("outline_size", 3)
	box.add_child(tag)
	return box


# ------------------------------------------------------------------ helpers

func _tween(obj: Object, prop: String, value: Variant, dur: float,
		trans := Tween.TRANS_SINE) -> Tween:
	var t := create_tween()
	t.tween_property(obj, prop, value, dur).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return t


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
