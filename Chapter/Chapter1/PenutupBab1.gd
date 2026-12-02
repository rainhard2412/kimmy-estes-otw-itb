extends Control
## BABAK 8 — PENUTUP BAB 1.
##
## Bara pulang dengan selamat. Layar gelap membuka ke "foto" kru berdiri
## rangkulan seperti polaroid yang dipajang, dengan dialog penutup:
##     Bara: "Aku pulang..."
##     Semua: "Selamat pulang!"
##
## Lalu — justru saat pemain merasa aman — layar jadi gelap dan muncul dua
## baris kecil:
##     [sinyal batara kala terdeteksi: 10x lebih besar dari sebelumnya...]
##     [chapter 2: ???]
##
## Penekanan emosi yang disengaja: hangatnya foto dibiarkan bernapas beberapa
## detik tanpa teks apa pun, baru kemudian dicabut. Teks peringatan diketik
## huruf demi huruf dengan bunyi pelan, supaya terasa seperti layar monitor
## yang masih membaca data — bukan judul film.
##
## Karakter yang gambarnya belum ada tampil sebagai kotak berwarna berisi huruf
## depan namanya (sama seperti di kotak dialog). Kalau nanti ada SATU gambar
## foto rangkulan, isi `foto_bersama` di Inspector: gambar itu yang dipakai.

## Urutan kru di foto, dari kiri ke kanan.
const URUTAN := [ShipChars.REYHAN, ShipChars.BARA, ShipChars.HAIKAL, ShipChars.FELIX]

const MUSIK := preload("res://asset/Backsound/02_stillness_of_space.ogg")

@export_group("Asset (opsional)")
## Satu gambar foto rangkulan yang sudah jadi. Kalau diisi, dipakai apa adanya.
@export var foto_bersama: Texture2D

@onready var _fade: ColorRect = $Fade
@onready var _rangka: Control = $Foto
@onready var _tunggal: TextureRect = $Foto/Tunggal
@onready var _barisan: HBoxContainer = $Foto/Barisan
@onready var _dialog: DialogueBox = $DialogueBox
@onready var _sinyal: VBoxContainer = $Sinyal
@onready var _sinyal_1: Label = $Sinyal/Baris1
@onready var _sinyal_2: Label = $Sinyal/Baris2

var _musik: AudioStreamPlayer


func _ready() -> void:
	_fade.color.a = 1.0
	_rangka.modulate.a = 0.0
	_rangka.scale = Vector2.ONE * 0.92
	_sinyal.modulate.a = 0.0
	_sinyal_1.visible_ratio = 0.0
	_sinyal_2.visible_ratio = 0.0
	Bab1Font.pasang(self)
	Bab1Font.pasang_dialog(_dialog)
	var mono := Bab1Font.font("medium")
	if mono != null:
		_sinyal_1.add_theme_font_override("font", mono)
		_sinyal_2.add_theme_font_override("font", mono)
	_bangun_foto()
	_musik = Bab1Fx.putar(self, MUSIK, -12.0, true)
	_main.call_deferred()


func _main() -> void:
	await _tween(_fade, "color:a", 0.0, 1.0).finished
	await _wait(0.4)

	# Foto dipajang: naik sedikit sambil muncul.
	_tween(_rangka, "scale", Vector2.ONE, 0.7, Tween.TRANS_BACK)
	await _tween(_rangka, "modulate:a", 1.0, 0.7).finished
	# Hangatnya dibiarkan bernapas dulu, tanpa teks apa pun.
	await _wait(1.2)

	await _dialog.play([
		ShipChars.line(ShipChars.BARA, "Aku pulang..."),
		{"name": "SEMUA", "color": Color(1.0, 0.85, 0.45), "text": "Selamat pulang!"},
	])
	await _wait(1.4)

	# ...lalu semuanya dicabut.
	await Bab1Fx.redam(self, _musik, 1.6)
	if not is_inside_tree():
		return
	_tween(_rangka, "modulate:a", 0.0, 1.2)
	await _tween(_fade, "color:a", 1.0, 1.4).finished
	await _wait(1.0)

	# Dua baris kecil di layar gelap, diketik huruf demi huruf.
	_tween(_sinyal, "modulate:a", 1.0, 0.4)
	await _ketik(_sinyal_1, 2.2)
	await _wait(0.9)
	await _ketik(_sinyal_2, 1.0)
	await _wait(2.6)

	ShipStory.bab1_selesai = true
	await Bab1.lanjut(Bab1.TAMAT)


## Teks muncul huruf demi huruf.
func _ketik(label: Label, lama: float) -> void:
	label.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(label, "visible_ratio", 1.0, lama)
	await t.finished


# ------------------------------------------------------------------ foto

func _bangun_foto() -> void:
	if foto_bersama:
		_tunggal.texture = foto_bersama
		_tunggal.show()
		_barisan.hide()
		return
	_tunggal.hide()
	_barisan.show()
	for who in URUTAN:
		_barisan.add_child(_anggota(who))


## Satu anggota kru di foto: gambarnya kalau ada, kalau belum kotak berwarna
## berisi huruf depan namanya. Semua setinggi sama supaya berdirinya sejajar.
func _anggota(who: StringName) -> Control:
	const TINGGI := 52.0
	const LEBAR := 30.0

	var kotak := VBoxContainer.new()
	kotak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kotak.add_theme_constant_override("separation", 0)

	var gambar := Control.new()
	gambar.custom_minimum_size = Vector2(LEBAR, TINGGI)
	gambar.clip_contents = true
	var tex: Texture2D = ShipChars.texture(who)
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# Dipotong di pinggang: foto rangkulan, bukan foto badan penuh.
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gambar.add_child(pic)
	else:
		var isi := ColorRect.new()
		isi.color = ShipChars.warna(who).darkened(0.5)
		isi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gambar.add_child(isi)
		var huruf := Label.new()
		huruf.text = ShipChars.nama(who).left(1)
		huruf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		huruf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		huruf.add_theme_font_size_override("font_size", 16)
		huruf.add_theme_color_override("font_color", ShipChars.warna(who).lightened(0.5))
		huruf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gambar.add_child(huruf)
	kotak.add_child(gambar)

	var nama := Label.new()
	nama.text = ShipChars.nama(who)
	nama.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nama.add_theme_font_size_override("font_size", 5)
	nama.add_theme_color_override("font_color", ShipChars.warna(who).lightened(0.3))
	nama.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12))
	nama.add_theme_constant_override("outline_size", 3)
	kotak.add_child(nama)
	return kotak


# ------------------------------------------------------------------ bantuan

func _tween(obj: Object, prop: String, nilai: Variant, lama: float,
		trans := Tween.TRANS_SINE) -> Tween:
	var t := create_tween()
	t.tween_property(obj, prop, nilai, lama).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return t


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
