class_name BossHud
extends Control
## HUD tambahan untuk Si Ramah, digambar lewat kode (tidak ada aset baru).
## Menimpa bar bos kecil milik ArenaHud lama dengan versi yang lebih jelas:
##
##   atas tengah : nama bos + bar HP besar (ekor kerusakan kuning)
##                 di bawahnya: 1 kotak kecil per balok bos (abu = hancur)
##   saat lumpuh : bar kuning hitung mundur 10 detik "SERANG SEKARANG!"
##   saat kreasi : nama kreasinya (PEDANG / KAPAK / ...), dua kreasi = "A + B"
##
## ArenaHud lama tetap menggambar bar bos kecilnya sendiri. Supaya tidak dobel,
## arena tidak memberi tahu ArenaHud siapa bosnya (lihat BossArena: register
## memang memasang _hud.boss, jadi di sini kita kosongkan tiap frame).

const COLOR_HP := Color(1.0, 0.78, 0.15)
const COLOR_HP_ENRAGED := Color(1.0, 0.35, 0.25)
const COLOR_TRAIL := Color(1.0, 1.0, 0.85, 0.65)
const COLOR_PANEL := Color(0.05, 0.03, 0.1, 0.78)
const COLOR_BLOCK := Color(0.45, 0.85, 1.0)
const COLOR_BLOCK_USED := Color(1.0, 0.95, 0.5)
const COLOR_BLOCK_GONE := Color(0.25, 0.22, 0.32)
const COLOR_TEXT := Color(0.95, 0.92, 1.0)

var arena: BattleArena = null
var boss: BossHead = null

var _hp_shown := 1.0
var _trail := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	# Bar bos kecil milik ArenaHud tidak dipakai (kita gambar versi besar).
	if arena != null and is_instance_valid(arena):
		var hud: Variant = arena.get("_hud")
		if hud is ArenaHud:
			(hud as ArenaHud).boss = null
	if boss != null and is_instance_valid(boss):
		var r := boss.hp_ratio()
		_hp_shown = lerpf(_hp_shown, r, 1.0 - exp(-14.0 * delta))
		# Ekor kerusakan menyusul pelan: pemain lihat berapa besar damage barusan.
		_trail = lerpf(_trail, r, 1.0 - exp(-2.2 * delta)) if _trail > r else r
	queue_redraw()


func _draw() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if boss.dead and boss.modulate.a < 0.05:
		return
	var vs := size if size != Vector2.ZERO else Vector2(320.0, 180.0)
	var w := 150.0
	var at := Vector2((vs.x - w) * 0.5, 20.0)
	var font := _font()

	# Nama
	var title := BossConfig.BOSS_NAME
	if boss.is_enraged():
		title += "  (MARAH)"
	_text_center(font, Vector2(vs.x * 0.5, at.y - 11.0), title,
		COLOR_HP_ENRAGED if boss.is_enraged() else COLOR_TEXT, 8)

	# Bar HP
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(w + 4.0, 9.0)), COLOR_PANEL)
	draw_rect(Rect2(at, Vector2(w * _trail, 5.0)), COLOR_TRAIL)
	var col := COLOR_HP_ENRAGED if boss.is_enraged() else COLOR_HP
	draw_rect(Rect2(at, Vector2(w * _hp_shown, 5.0)), col)
	# Garis ambang marah, supaya pemain tahu kapan bos berubah.
	var ex := at.x + w * BossConfig.ENRAGE_HP_RATIO
	draw_line(Vector2(ex, at.y - 1.0), Vector2(ex, at.y + 6.0), Color(1, 1, 1, 0.5), 1.0)

	# Kotak balok: satu slot per balok. Biru = cadangan, kuning = dipakai kreasi, abu = hancur.
	var alive := boss.living_blocks()
	var in_move := 0
	for b in alive:
		if b.in_formation:
			in_move += 1
	var total := BossConfig.BLOCK_COUNT
	var gap := 1.0
	# Lebar kotak menyesuaikan jumlah balok supaya barisnya selebar bar HP.
	var slot := floorf((w - (total - 1) * gap) / float(maxi(total, 1)))
	var row_w := total * slot + (total - 1) * gap
	var row := Vector2((vs.x - row_w) * 0.5, at.y + 9.0)
	for i in total:
		var c := COLOR_BLOCK_GONE
		if i < in_move:
			c = COLOR_BLOCK_USED
		elif i < alive.size():
			c = COLOR_BLOCK
		if boss.is_paralyzed() and i < alive.size():
			c = Color(0.55, 0.55, 0.62)
		draw_rect(Rect2(row + Vector2(i * (slot + gap), 0.0), Vector2(slot, 3.0)), c)

	# Status di bawah
	var y := row.y + 6.0
	if boss.is_paralyzed():
		var ratio := boss.paralyze_left() / BossConfig.PARALYZE_TIME
		var blink := int(Time.get_ticks_msec() / 160) % 2 == 0
		_text_center(font, Vector2(vs.x * 0.5, y), "LUMPUH %.1f  -  SERANG KEPALANYA!" % boss.paralyze_left(),
			Color(1.0, 0.95, 0.4) if blink else Color(1.0, 0.75, 0.3), 7)
		draw_rect(Rect2(Vector2(at.x, y + 10.0), Vector2(w, 2.0)), COLOR_PANEL)
		draw_rect(Rect2(Vector2(at.x, y + 10.0), Vector2(w * ratio, 2.0)), Color(1.0, 0.9, 0.35))
	elif not boss.moves.is_empty():
		# Dua kreasi sekaligus ditulis "TAMENG + BUMERANG".
		var names: PackedStringArray = []
		for m in boss.moves:
			if not m.finished:
				names.append(m.label)
		var col_move := Color(1.0, 0.6, 0.4, 0.95) if names.size() > 1 else Color(1.0, 0.95, 0.6, 0.9)
		_text_center(font, Vector2(vs.x * 0.5, y), " + ".join(names), col_move, 7)
	elif boss.phase == BossHead.Phase.REBUILD:
		_text_center(font, Vector2(vs.x * 0.5, y), "merakit ulang...", COLOR_BLOCK, 7)


func _font() -> Font:
	var f := get_theme_default_font()
	return f if f != null else ThemeDB.fallback_font


func _text_center(font: Font, at: Vector2, text: String, color: Color, font_size: int) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := at - Vector2(w * 0.5, 0.0) + Vector2(0.0, font_size)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(font, p + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.02, 0.01, 0.04, color.a))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
