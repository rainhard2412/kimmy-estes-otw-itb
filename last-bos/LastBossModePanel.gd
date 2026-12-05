class_name LastBossModePanel
extends Control
## PANEL "PILIH MODE" sebelum bertarung dengan Amora (bos terakhir).
##
## Dua pilihan, apa yang terjadi kalau Bara TUMBANG:
##   ULANG DARI AWAL  layar KALAH, lalu pertarungan dimuat ulang dari awal
##                    (HP Amora penuh lagi)
##   TETAP BANGKIT    Reyhan menolong: Bara bangkit di tempat dengan HP penuh,
##                    HP Amora TIDAK pulih — pertarungan jalan terus
##
## Kontrol: kiri/kanan (atau 1/2) memilih, ENTER/SPASI/klik memulai.
## Digambar lewat kode dengan warna HUD pertarungan (BossHud), tanpa aset baru.
## Dunia arena dibekukan selama panel terbuka (LastBossArena._ask_mode).

signal chosen(mode: int)

const BG_DIM := Color(0.01, 0.0, 0.03, 0.78)
const PANEL_BG := Color(0.05, 0.06, 0.14, 0.96)
const PANEL_EDGE := Color(0.4, 0.43, 0.6)
const CARD_BG := Color(0.07, 0.08, 0.19)
const CARD_BG_HI := Color(0.15, 0.17, 0.34)
const CARD_EDGE := Color(0.32, 0.35, 0.52)
const TITLE := Color(1.0, 0.88, 0.45)
const TEXT := Color(0.92, 0.92, 1.0)
const DIM := Color(0.62, 0.64, 0.8)
const COLOR_RESTART := Color(1.0, 0.5, 0.4)
const COLOR_RESPAWN := Color(0.55, 0.9, 1.0)

## Urutan kartu = nilai mode (LastBossArena.DefeatMode.RESTART / RESPAWN).
var options: Array[Dictionary] = [
	{
		"mode": 1, "title": "ULANG DARI AWAL", "color": COLOR_RESTART,
		"desc": "Bara tumbang = KALAH. Pertarungan diulang dari awal, HP Amora penuh lagi.",
	},
	{
		"mode": 2, "title": "TETAP BANGKIT", "color": COLOR_RESPAWN,
		"desc": "Bara tumbang = Reyhan menolong. Bangkit di tempat, HP Amora tidak pulih.",
	},
]

var _cards: Array[Button] = []
var _done := false
var _font_title: Font
var _font_body: Font


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	var heavy := BossHud._system_font(BossHud.FONT_HEAVY, 700, 100)
	_font_title = BossHud._variant(heavy, 0.12, 1)
	var body: Font = Bab1Font.font("regular")
	_font_body = body if body != null else ThemeDB.fallback_font


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = BG_DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(PANEL_BG, PANEL_EDGE, 6, 5))
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)

	col.add_child(_label("BOS TERAKHIR — PILIH MODE", _font_title, 11, TITLE, true))
	col.add_child(_label("kalau Bara tumbang...", _font_body, 6, DIM, true))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for i in options.size():
		var card := _make_card(options[i], i)
		row.add_child(card)
		_cards.append(card)
	# Kiri/kanan berpindah kartu (fokus Godot), ENTER = tekan.
	if _cards.size() == 2:
		_cards[0].focus_neighbor_right = _cards[1].get_path()
		_cards[1].focus_neighbor_left = _cards[0].get_path()

	col.add_child(_label("KIRI/KANAN  pilih   -   ENTER / klik  mulai", _font_body, 5, DIM, true))
	if not _cards.is_empty():
		_cards[0].call_deferred("grab_focus")


func _make_card(opt: Dictionary, index: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(108.0, 58.0)
	b.focus_mode = Control.FOCUS_ALL
	var accent: Color = opt["color"]
	b.add_theme_stylebox_override("normal", _box(CARD_BG, CARD_EDGE, 3, 1))
	b.add_theme_stylebox_override("hover", _box(CARD_BG_HI, accent.darkened(0.2), 3, 1))
	b.add_theme_stylebox_override("pressed", _box(CARD_BG_HI, accent, 3, 2))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), accent, 3, 2))
	b.pressed.connect(func() -> void: _pick(index))

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 5.0
	box.offset_right = -5.0
	box.offset_top = 4.0
	box.offset_bottom = -4.0
	box.add_theme_constant_override("separation", 2)
	b.add_child(box)
	box.add_child(_label("%d. %s" % [index + 1, String(opt["title"])], _font_title, 8, accent, true))
	var desc := _label(String(opt["desc"]), _font_body, 6, TEXT, true)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	return b


func _label(text: String, font: Font, size_px: int, col: Color, centered: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
	l.add_theme_constant_override("outline_size", 2)
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _box(bg: Color, edge: Color, pad: int, border: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(2)
	s.set_content_margin_all(pad)
	s.anti_aliasing = false
	return s


func _unhandled_key_input(event: InputEvent) -> void:
	if _done or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := (event as InputEventKey).physical_keycode
	if k == KEY_1 or k == KEY_KP_1:
		_pick(0)
	elif k == KEY_2 or k == KEY_KP_2:
		_pick(1)
	get_viewport().set_input_as_handled()


## Pilih kartu ke-`index` (juga dipakai tes).
func _pick(index: int) -> void:
	if _done or index < 0 or index >= options.size():
		return
	_done = true
	chosen.emit(int(options[index]["mode"]))
	queue_free()
