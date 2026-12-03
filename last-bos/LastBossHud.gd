class_name LastBossHud
extends Control
## HUD Bos Terakhir, digambar lewat kode (tanpa aset baru): nama + bar HP bos
## di atas tengah, dan chip status di bawahnya (skill yang sedang dipakai, BUTA,
## atau TERSEDOT + hitung mundur). HUD lama battle-new/ArenaHud tetap menangani
## HP/mana/skor Bara; HUD ini hanya menambah panel bos di atas layar.

const COLOR_TEXT := Color(0.96, 0.93, 1.0)
const COLOR_OUTLINE := Color(0.02, 0.01, 0.05)
const COLOR_NAME := Color(0.78, 0.7, 0.95)
const COLOR_NAME_ENRAGED := Color(1.0, 0.45, 0.35)

const FRAME := Color(0.1, 0.03, 0.12)
const EDGE := Color(0.5, 0.2, 0.55)
const EMPTY := Color(0.05, 0.02, 0.06)
const FILL := Color(0.7, 0.12, 0.65)
const FILL_HI := Color(0.95, 0.4, 0.9)
const FILL_ENRAGED := Color(1.0, 0.3, 0.2)
const TRAIL := Color(1.0, 0.85, 0.7, 0.7)
const ENRAGE_MARK := Color(1.0, 0.55, 0.2, 0.8)

const NAME_Y := 9.0
const BAR_Y := 18.0
const BAR_H := 6.0
const STATUS_Y := 30.0

const SKILL_LABEL := {
	&"eye": "JURUS MATA",
	&"portal": "PORTAL HITAM",
	&"lightning": "JARING PETIR",
	&"sweep": "LASER PAMUNGKAS",
	&"bigeye": "MATA RAKSASA",
	&"blackhole": "LUBANG HITAM",
}
const SKILL_COLOR := {
	&"eye": Color(1.0, 0.3, 0.3),
	&"portal": Color(0.7, 0.45, 1.0),
	&"lightning": Color(0.5, 1.0, 1.0),
	&"sweep": Color(0.8, 0.6, 1.0),
	&"bigeye": Color(1.0, 0.35, 0.45),
	&"blackhole": Color(1.0, 0.4, 0.85),
}

var arena: LastBossArena = null
var boss: LastBoss = null

var _hp_shown := 1.0
var _trail := 1.0
var _font: Font
var _font_small: Font


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_font_small = ThemeDB.fallback_font
	set_process(true)


func _process(delta: float) -> void:
	var dt := delta
	if arena != null and is_instance_valid(arena):
		dt *= maxf(arena.time_scale, 0.0001)
	var target := 0.0
	if boss != null and is_instance_valid(boss):
		target = boss.hp_ratio()
	_hp_shown = move_toward(_hp_shown, target, dt * 0.9)
	if _trail > _hp_shown:
		_trail = move_toward(_trail, _hp_shown, dt * 0.35)
	else:
		_trail = _hp_shown
	queue_redraw()


func _draw() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if boss.dead and boss.modulate.a < 0.05:
		return
	var vw := size.x
	var cx := vw * 0.5
	var bar_w := minf(vw * 0.36, 130.0)
	var enraged := boss.is_enraged()

	# Nama bos.
	var name_col := COLOR_NAME_ENRAGED if enraged else COLOR_NAME
	_text_center(Vector2(cx, NAME_Y), LastBossConfig.BOSS_NAME, name_col, 9)

	# Bingkai bar.
	var left := cx - bar_w * 0.5
	var frame_rect := Rect2(left - 2.0, BAR_Y - 2.0, bar_w + 4.0, BAR_H + 4.0)
	draw_rect(frame_rect, FRAME)
	draw_rect(frame_rect, EDGE, false, 1.0)
	var inner := Rect2(left, BAR_Y, bar_w, BAR_H)
	draw_rect(inner, EMPTY)

	# Jejak (bekas HP yang baru hilang).
	if _trail > _hp_shown:
		draw_rect(Rect2(left, BAR_Y, bar_w * _trail, BAR_H), TRAIL)
	# Isi HP.
	var fill_col := FILL_ENRAGED if enraged else FILL
	draw_rect(Rect2(left, BAR_Y, bar_w * _hp_shown, BAR_H), fill_col)
	draw_rect(Rect2(left, BAR_Y, bar_w * _hp_shown, 2.0), FILL_HI)

	# Tanda ambang marah.
	var ex := left + bar_w * LastBossConfig.ENRAGE_HP_RATIO
	draw_line(Vector2(ex, BAR_Y - 1.0), Vector2(ex, BAR_Y + BAR_H + 1.0), ENRAGE_MARK, 1.0)

	_draw_status(cx)


func _draw_status(cx: float) -> void:
	var text := ""
	var col := COLOR_TEXT
	if arena != null and is_instance_valid(arena):
		if arena.is_player_rooted():
			text = "TERSEDOT  %.1f" % arena.root_left()
			col = Color(0.7, 0.45, 1.0)
		elif arena.is_player_blinded():
			text = "BUTA"
			col = Color(0.9, 0.3, 0.4)
	if text == "" and boss.is_casting() and boss.current_skill != &"":
		text = String(SKILL_LABEL.get(boss.current_skill, ""))
		col = SKILL_COLOR.get(boss.current_skill, COLOR_TEXT)
	elif text == "" and boss.is_enraged():
		text = "MARAH"
		col = COLOR_NAME_ENRAGED
	if text == "":
		return
	_chip(Vector2(cx, STATUS_Y), text, col)


func _chip(center: Vector2, text: String, col: Color) -> void:
	var fs := 8
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10.0
	var rect := Rect2(center.x - w * 0.5, center.y - 6.0, w, 12.0)
	draw_rect(rect, Color(0.04, 0.02, 0.06, 0.8))
	draw_rect(rect, Color(col, 0.7), false, 1.0)
	_text_center(Vector2(center.x, center.y - fs * 0.5), text, col, fs)


func _text_center(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := Vector2(at.x - w * 0.5, at.y + font_size)
	# Garis tepi tipis supaya terbaca di latar apa pun.
	for off in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(_font, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COLOR_OUTLINE)
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
