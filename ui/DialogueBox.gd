class_name DialogueBox
extends CanvasLayer
## Kotak dialog di bawah layar: foto karakter, nama, dan teks yang diketik.
##
## Pakai:
##     await $DialogueBox.play([
##         {"name": "REHAN", "text": "Halo!", "portrait": tex, "color": Color.ORANGE},
##         {"name": "BARA", "text": "Hmm...", "thought": true},   # bicara dalam hati
##     ])
##
## Key opsional per baris: "portrait" (Texture2D), "color" (warna nama/foto
## placeholder), "thought" (true = suara hati), "bos" (true = rupa dialog bos:
## panel gelap merah-emas, nama emas). Key lain bebas dipakai oleh scene lewat
## sinyal `line_started`.
## Lanjut dengan Spasi / Enter / E / klik kiri.

signal line_started(index: int, line: Dictionary)
signal finished

## Kecepatan mengetik (huruf per detik).
@export var chars_per_second := 45.0
@export var style_normal: StyleBox
@export var style_thought: StyleBox
## Rupa dialog bos / ancaman. Kalau kosong, dibuat otomatis (DialogGaya.BOS).
@export var style_bos: StyleBox

const THOUGHT_TEXT := Color(0.78, 0.76, 0.98)

@onready var _box: Control = $Box
@onready var _frame: Panel = $Box/Frame
@onready var _portrait_frame: Control = $Box/PortraitFrame
@onready var _placeholder: ColorRect = $Box/PortraitFrame/Placeholder
@onready var _initial: Label = $Box/PortraitFrame/Placeholder/Initial
@onready var _portrait: TextureRect = $Box/PortraitFrame/Portrait
@onready var _name_tag: Control = $Box/NameTag
@onready var _name: Label = $Box/NameTag/Name
@onready var _text: RichTextLabel = $Box/Text
@onready var _next: Label = $Box/Next

## Foto untuk suara non-karakter (pengumuman kapal, sistem): WAHANA. Tanpa ini kotak
## foto berisi huruf pertama nama ("P" untuk PENGUMUMAN).
const POTRET_SISTEM := preload("res://asset/Char/bara/bara_idle.png")
const NAMA_SISTEM := ["pengumuman", "sistem", "system", "pusat", "wahana"]

## Pemutar dubbing: satu baris = satu rekaman; berhenti saat baris dilewati / ditutup.
var _suara: AudioStreamPlayer
var _lines: Array = []
var _index := -1
var _active := false
var _type_tween: Tween
var _next_tween: Tween
var _box_rest_y := 0.0


func _ready() -> void:
	_suara = AudioStreamPlayer.new()
	_suara.name = "Dubbing"
	# Bus Dubbing + ducking SFX/musik selagi suara bicara (lihat Chapter/DubbingMix.gd).
	DubbingMix.pasang(_suara)
	add_child(_suara)
	_box.hide()
	_box_rest_y = _box.position.y
	# Bingkai sci-fi (sudut dipotong) menggantikan kotak membulat bawaan.
	style_normal = DialogGaya.buat(DialogGaya.Rupa.NORMAL)
	style_thought = DialogGaya.buat(DialogGaya.Rupa.HATI)
	if style_bos == null:
		style_bos = DialogGaya.buat(DialogGaya.Rupa.BOS)
	_pasang_gaya_nama()
	# Font dialog: Inter untuk teks, Aileron SemiBold untuk nama.
	GameFont.pasang_dialog(self)
	# Kalau font game belum ada: miringkan font bawaan.
	if GameFont.dialog_inter_italic() == null:
		var italic := FontVariation.new()
		italic.base_font = ThemeDB.fallback_font
		italic.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.22, 1), Vector2.ZERO)
		_text.add_theme_font_override("italics_font", italic)


## Label nama: plat bersudut potong (merah-tua untuk bos).
func _pasang_gaya_nama(bos := false) -> void:
	var sb := DialogGaya.buat(DialogGaya.Rupa.BOS if bos else DialogGaya.Rupa.NORMAL)
	sb.potong = 2.0
	sb.content_margin_left = 6.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	(_name_tag as PanelContainer).add_theme_stylebox_override("panel", sb)


## Cache potret yang sudah dipotong (texture -> AtlasTexture).
static var _cache_potret := {}


## Gambar badan penuh (tinggi jauh melebihi lebar) dipotong jadi SETENGAH BADAN
## persegi dari kepala ke bawah, supaya wajah besar & jelas di kotak dialog.
## Gambar yang sudah berupa potret (kira-kira persegi) dibiarkan.
static func setengah_badan(tex: Texture2D) -> Texture2D:
	if tex == null or tex is AtlasTexture:
		return tex
	if _cache_potret.has(tex):
		return _cache_potret[tex]
	var hasil: Texture2D = tex
	var img := tex.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var pakai := img.get_used_rect()
		if pakai.size.x > 0 and float(pakai.size.y) > float(pakai.size.x) * 1.25:
			var sisi := pakai.size.x
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(pakai.position.x, pakai.position.y, sisi, mini(sisi, pakai.size.y))
			hasil = at
	_cache_potret[tex] = hasil
	return hasil


func is_active() -> bool:
	return _active


func play(lines: Array) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = -1
	_active = true
	_box.show()
	_box.modulate.a = 0.0
	_box.position.y = _box_rest_y + 10.0
	var t := create_tween().set_parallel(true)
	t.tween_property(_box, "modulate:a", 1.0, 0.2)
	t.tween_property(_box, "position:y", _box_rest_y, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_show_next()
	await finished


func _show_next() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	var line: Dictionary = _lines[_index]
	var thought: bool = line.get("thought", false)
	var speaker: String = line.get("name", "")
	var color: Color = line.get("color", Color(0.7, 0.75, 0.9))

	var bos: bool = line.get("bos", false)
	_frame.add_theme_stylebox_override("panel", style_bos if bos else (style_thought if thought else style_normal))

	_name_tag.visible = speaker != ""
	_name.text = speaker + ("  (dalam hati)" if thought else "")
	_name.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5) if bos else color.lightened(0.35))
	_pasang_gaya_nama(bos)

	var tex: Texture2D = setengah_badan(line.get("portrait"))
	if tex == null and speaker.strip_edges().to_lower().split(" ")[0] in NAMA_SISTEM:
		tex = POTRET_SISTEM
	_portrait.texture = tex
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.visible = tex != null
	_placeholder.visible = tex == null
	_placeholder.color = color.darkened(0.45)
	_initial.text = speaker.left(1)
	_portrait_frame.modulate = Color(0.75, 0.75, 0.85) if thought else Color.WHITE

	var body: String = line.get("text", "")
	if thought:
		_text.text = "[i][color=#%s](%s)[/color][/i]" % [THOUGHT_TEXT.to_html(false), body]
	else:
		_text.text = body

	_set_next_visible(false)
	if _type_tween:
		_type_tween.kill()
	_text.visible_ratio = 0.0
	var dur := maxf(_text.get_total_character_count() / chars_per_second, 0.05)
	# Baris berdubbing: teks selesai diketik kira-kira bersamaan dengan suaranya
	# (tidak lebih cepat dari ketikan normal, dan tidak lebih dari 20 dtk).
	var rekaman := Dubbing.cari(speaker, body)
	if not rekaman.is_empty():
		dur = clampf(maxf(dur, (rekaman["stream"] as AudioStream).get_length() * 0.92), 0.05, 20.0)
	_type_tween = create_tween()
	_type_tween.tween_property(_text, "visible_ratio", 1.0, dur)
	_type_tween.tween_callback(_set_next_visible.bind(true))

	# Little pop on each new line.
	_portrait_frame.scale = Vector2.ONE * 0.9
	create_tween().tween_property(_portrait_frame, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_putar_suara(speaker, body)
	line_started.emit(_index, line)


## Putar rekaman dubbing baris ini kalau ada (cocok lewat pembicara + teks).
## Baris tanpa rekaman tetap senyap seperti sebelumnya.
func _putar_suara(speaker: String, teks: String) -> void:
	_suara.stop()
	var d := Dubbing.cari(speaker, teks)
	if d.is_empty():
		return
	_suara.stream = d["stream"]
	_suara.volume_db = d["db"]
	_suara.play()


## Hentikan suara (baris dilewati / kotak ditutup).
func _hentikan_suara() -> void:
	if _suara != null:
		_suara.stop()


func _advance() -> void:
	if _type_tween and _type_tween.is_running():
		_type_tween.kill()
		_text.visible_ratio = 1.0
		_set_next_visible(true)
	else:
		_hentikan_suara()
		_show_next()


func _close() -> void:
	_hentikan_suara()
	_active = false
	_set_next_visible(false)
	var t := create_tween().set_parallel(true)
	t.tween_property(_box, "modulate:a", 0.0, 0.18)
	t.tween_property(_box, "position:y", _box_rest_y + 10.0, 0.18)
	await t.finished
	_box.hide()
	_box.position.y = _box_rest_y
	finished.emit()


func _set_next_visible(on: bool) -> void:
	if _next_tween:
		_next_tween.kill()
	_next.visible = on
	if on:
		_next.position.y = _next.position.y
		_next_tween = create_tween().set_loops()
		_next_tween.tween_property(_next, "modulate:a", 0.25, 0.45)
		_next_tween.tween_property(_next, "modulate:a", 1.0, 0.45)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or (
		event is InputEventMouseButton and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		get_viewport().set_input_as_handled()
		_advance()
