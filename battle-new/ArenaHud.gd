class_name ArenaHud
extends Control
## HUD arena, digambar lewat kode (aset progress bar yang ada berwarna abu
## dan ukurannya 270px — terlalu besar untuk layar 320x180).
##
## Isi:
##   kiri atas   : bar HP + bar mana (garis tipis di bar mana = biaya skill)
##   kanan atas  : skor + gelombang
##   bawah tengah: 4 slot (serang, skill 1, ultimate, dash) dengan jam cooldown
##                 dan nama tombolnya — otomatis ikut kalau pemain ganti tombol
##   tepi layar  : panah penunjuk musuh di luar layar
##   atas        : bar HP bos (kalau ada)
##   tengah      : banner gelombang & petunjuk
##
## Arena memanggil refresh(...) tiap frame. HUD tidak menyimpan logika game.

const COLOR_HP := Color(0.95, 0.3, 0.3)
const COLOR_HP_LOW := Color(1.0, 0.15, 0.1)
const COLOR_MANA := Color(0.35, 0.65, 1.0)
const COLOR_PANEL := Color(0.05, 0.03, 0.1, 0.72)
const COLOR_TEXT := Color(0.92, 0.9, 1.0)
const COLOR_DIM := Color(0.55, 0.5, 0.7)
const COLOR_READY := Color(1.0, 0.85, 0.35)
const COLOR_ENEMY_ARROW := Color(1.0, 0.4, 0.35)
const COLOR_ARCHER_ARROW := Color(0.85, 0.5, 1.0)

var player: ArenaPlayer
var arena: BattleArena
var wave_text := ""
var score := 0
var banner := ""
var banner_time := 0.0
## Teks petunjuk di bawah. Pakai show_hint() supaya bisa memudar sendiri.
var hint := ""
var boss: ArenaEnemy = null
## Sisa detik petunjuk tampil; <= -1 berarti menetap (jeda / layar hasil).
var _hint_left := -1.0
## true selama minigame drum: HUD bawah disembunyikan supaya tidak menimpa
## jalur not (overlay drum memakai bagian bawah layar).
var minigame := false

## Kilau slot saat skill dipakai / mana tidak cukup.
var _flash := [0.0, 0.0, 0.0, 0.0]
var _deny := [0.0, 0.0, 0.0, 0.0]
var _hp_shown := 1.0
var _mana_shown := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func show_banner(text: String, seconds := 1.6) -> void:
	banner = text
	banner_time = seconds


## Petunjuk di bawah layar. `seconds` 0 = menetap sampai diganti.
## Petunjuk tutorial gelombang memudar sendiri supaya tidak menutupi arena.
func show_hint(text: String, seconds := 0.0) -> void:
	hint = text
	_hint_left = seconds if seconds > 0.0 else -1.0


## Kedipkan slot (0 serang, 1 skill 1, 2 ultimate, 3 dash).
func pulse(slot: int) -> void:
	if slot >= 0 and slot < _flash.size():
		_flash[slot] = 1.0


## Slot bergetar merah: dipencet tapi belum bisa (mana / cooldown).
func deny(slot: int) -> void:
	if slot >= 0 and slot < _deny.size():
		_deny[slot] = 1.0


func _process(delta: float) -> void:
	# Memakai waktu nyata: HUD tetap responsif saat slow-mo.
	banner_time = maxf(banner_time - delta, 0.0)
	if _hint_left > 0.0:
		_hint_left = maxf(_hint_left - delta, 0.0)
		if _hint_left <= 0.0:
			hint = ""
	for i in _flash.size():
		_flash[i] = maxf(_flash[i] - delta * 4.0, 0.0)
		_deny[i] = maxf(_deny[i] - delta * 3.0, 0.0)
	if player != null and is_instance_valid(player):
		var hp_ratio := float(player.hp) / float(maxi(player.max_hp, 1))
		var mana_ratio := player.mana / ArenaConfig.MANA_MAX
		_hp_shown = lerpf(_hp_shown, hp_ratio, 1.0 - exp(-8.0 * delta))
		_mana_shown = lerpf(_mana_shown, mana_ratio, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var vs := size if size != Vector2.ZERO else Vector2(320.0, 180.0)
	if player != null and is_instance_valid(player):
		_draw_bars()
		if not minigame:
			_draw_slots(vs)
	_draw_offscreen(vs)
	_draw_top_right(vs)
	_draw_boss(vs)
	_draw_banner(vs)


# ------------------------------------------------------------------ HP & mana

func _draw_bars() -> void:
	var at := Vector2(6.0, 6.0)
	var w := 78.0
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(w + 4.0, 20.0)), COLOR_PANEL)
	# HP
	var hp_ratio := float(player.hp) / float(maxi(player.max_hp, 1))
	var hp_col := COLOR_HP_LOW if hp_ratio < 0.3 and int(Time.get_ticks_msec() / 180) % 2 == 0 else COLOR_HP
	draw_rect(Rect2(at, Vector2(w, 6.0)), Color(0.2, 0.05, 0.08))
	draw_rect(Rect2(at, Vector2(w * _hp_shown, 6.0)), Color(1.0, 0.85, 0.85, 0.6))   # ekor kerusakan
	draw_rect(Rect2(at, Vector2(w * hp_ratio, 6.0)), hp_col)
	_text(at + Vector2(w + 6.0, -2.0), "%d" % player.hp, COLOR_TEXT, 8)
	# Mana
	var m := at + Vector2(0.0, 9.0)
	draw_rect(Rect2(m, Vector2(w, 5.0)), Color(0.05, 0.08, 0.2))
	draw_rect(Rect2(m, Vector2(w * _mana_shown, 5.0)), COLOR_MANA)
	# Garis biaya: kelihatan kapan skill 1 / ultimate sudah terjangkau.
	for cost: float in [ArenaConfig.SKILL1_MANA, ArenaConfig.ULT_MANA]:
		var x: float = m.x + w * cost / ArenaConfig.MANA_MAX
		var reached: bool = player.mana >= cost
		draw_line(Vector2(x, m.y - 1.0), Vector2(x, m.y + 6.0), COLOR_READY if reached else COLOR_DIM, 1.0)
	_text(m + Vector2(w + 6.0, -3.0), "%d" % int(player.mana), COLOR_MANA.lightened(0.3), 7)
	if player.guarding:
		_text(at + Vector2(0.0, 15.0), "GUARD", Color(0.6, 0.9, 1.0), 7)


# ------------------------------------------------------------------ slot skill

func _draw_slots(vs: Vector2) -> void:
	var slots := [
		{"action": ArenaInput.ATTACK, "name": "Serang", "cd": player.cd_attack, "max": ArenaConfig.ATTACK_INTERVAL, "cost": 0.0, "col": Color(1.0, 0.6, 0.2)},
		{"action": ArenaInput.SKILL1, "name": "Tendang", "cd": player.cd_skill1, "max": ArenaConfig.SKILL1_COOLDOWN, "cost": ArenaConfig.SKILL1_MANA, "col": Color(1.0, 0.45, 0.15)},
		{"action": ArenaInput.ULT, "name": "ULTI", "cd": player.cd_ult, "max": ArenaConfig.ULT_COOLDOWN, "cost": ArenaConfig.ULT_MANA, "col": Color(1.0, 0.85, 0.3)},
		{"action": ArenaInput.DASH, "name": "Dash", "cd": player.cd_dash, "max": ArenaConfig.DASH_COOLDOWN, "cost": 0.0, "col": Color(0.55, 0.85, 1.0)},
	]
	# Tombol yang dipakai senjata: nama, cooldown & biaya mana milik senjata itu.
	for pair in [[0, "lmb"], [1, "rmb"], [2, "ult"]]:
		var info: Array = player.weapon_slot_info(pair[1])
		if info.is_empty():
			continue
		var s: Dictionary = slots[pair[0]]
		s["name"] = info[0]
		s["max"] = info[1]
		s["cost"] = info[2]
		s["weapon"] = true
	var box := 22.0
	var gap := 6.0
	var total := slots.size() * box + (slots.size() - 1) * gap
	var x0 := (vs.x - total) * 0.5
	var y := vs.y - box - 12.0
	for i in slots.size():
		var s: Dictionary = slots[i]
		var shake: Vector2 = Vector2(randf_range(-1.0, 1.0), 0.0) * 2.0 * float(_deny[i])
		var pos: Vector2 = Vector2(x0 + i * (box + gap), y) + shake
		var cd: float = s["cd"]
		var cd_max: float = s["max"]
		var cost: float = s["cost"]
		var col: Color = s["col"]
		var ready: bool = cd <= 0.0 and player.mana >= cost
		draw_rect(Rect2(pos, Vector2(box, box)), COLOR_PANEL)
		draw_rect(Rect2(pos, Vector2(box, box)), col if ready else COLOR_DIM, false, 1.0)
		# Isi tengah: ikon sederhana per slot (senjata = ikon pedang)
		if s.get("weapon", false):
			_draw_weapon_icon(pos + Vector2(box, box) * 0.5, col if ready else COLOR_DIM)
		else:
			_draw_slot_icon(i, pos + Vector2(box, box) * 0.5, col if ready else COLOR_DIM)
		# Jam cooldown (menyapu searah jarum jam)
		if cd > 0.0 and cd_max > 0.0:
			var frac := clampf(cd / cd_max, 0.0, 1.0)
			_draw_pie(pos + Vector2(box, box) * 0.5, box * 0.5 - 1.0, frac, Color(0.0, 0.0, 0.0, 0.6))
			if cd > 0.95:
				_text(pos + Vector2(box * 0.5 - 5.0, 6.0), "%d" % ceili(cd), COLOR_TEXT, 8)
		elif player.mana < cost:
			draw_rect(Rect2(pos, Vector2(box, box)), Color(0.05, 0.1, 0.35, 0.55))
		if _flash[i] > 0.0:
			draw_rect(Rect2(pos - Vector2(1, 1), Vector2(box + 2, box + 2)), Color(1, 1, 1, _flash[i] * 0.8), false, 1.0)
		if _deny[i] > 0.0:
			draw_rect(Rect2(pos, Vector2(box, box)), Color(1, 0.2, 0.2, _deny[i] * 0.35))
		# Nama tombol (mengikuti setting pemain)
		var key := ArenaInput.slot_text(s["action"], 0)
		_text_center(pos + Vector2(box * 0.5, box + 1.0), _short_key(key), COLOR_TEXT, 6)
		# Nama senjata di atas slot, supaya pemain tahu apa yang terpasang.
		if s.get("weapon", false):
			_text_center(pos + Vector2(box * 0.5, -8.0), String(s["name"]), col, 6)
		# Biaya mana di pojok
		if cost > 0.0:
			_text(pos + Vector2(1.0, -1.0), "%d" % int(cost), COLOR_MANA.lightened(0.3), 6)


## Ikon pedang sederhana untuk slot yang dipakai senjata.
func _draw_weapon_icon(c: Vector2, col: Color) -> void:
	draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), col, 1.0)
	draw_line(c + Vector2(2, -4), c + Vector2(5, -2), col, 1.0)
	draw_line(c + Vector2(-5, 2), c + Vector2(-2, 5), col, 1.0)


func _draw_slot_icon(i: int, c: Vector2, col: Color) -> void:
	match i:
		0:   # serang: bola api kecil
			draw_circle(c, 3.0, col)
			draw_line(c + Vector2(-7, 0), c + Vector2(-3, 0), col, 1.0)
		1:   # tendang: busur api
			draw_arc(c, 5.0, -2.2, 0.6, 10, col, 2.0)
			draw_line(c, c + Vector2(5, -3), col, 1.0)
		2:   # ultimate: dua not drum
			draw_circle(c + Vector2(-3, -2), 2.5, col)
			draw_circle(c + Vector2(3, 2), 2.5, col)
			draw_arc(c, 7.0, 0.0, TAU, 16, Color(col.r, col.g, col.b, 0.5), 1.0)
		3:   # dash: dua panah
			draw_line(c + Vector2(-6, 0), c + Vector2(5, 0), col, 1.0)
			draw_line(c + Vector2(5, 0), c + Vector2(2, -3), col, 1.0)
			draw_line(c + Vector2(5, 0), c + Vector2(2, 3), col, 1.0)
			draw_line(c + Vector2(-6, -3), c + Vector2(-2, -3), Color(col.r, col.g, col.b, 0.5), 1.0)
			draw_line(c + Vector2(-6, 3), c + Vector2(-2, 3), Color(col.r, col.g, col.b, 0.5), 1.0)


## Juring gelap untuk cooldown: `frac` 1.0 = penuh, 0.0 = kosong.
func _draw_pie(c: Vector2, r: float, frac: float, col: Color) -> void:
	if frac <= 0.0:
		return
	var pts := PackedVector2Array([c])
	var steps := maxi(int(24 * frac), 2)
	var start := -PI * 0.5
	for k in steps + 1:
		var a := start + TAU * frac * float(k) / float(steps)
		pts.append(c + Vector2.from_angle(a) * r)
	draw_colored_polygon(pts, col)


static func _short_key(text: String) -> String:
	match text:
		"Klik Kiri": return "LMB"
		"Klik Kanan": return "RMB"
		"Klik Tengah": return "MMB"
		"Spasi": return "SPC"
	return text.substr(0, 5)


# ------------------------------------------------------------------ musuh di luar layar

func _draw_offscreen(vs: Vector2) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var cam: Camera2D = arena.camera()
	if cam == null:
		return
	var view_center: Vector2 = cam.get_screen_center_position()
	var half := vs * 0.5
	var margin := 8.0
	for e: ArenaEnemy in arena.living_enemies():
		var rel: Vector2 = e.center() - view_center
		if absf(rel.x) < half.x - 4.0 and absf(rel.y) < half.y - 4.0:
			continue   # kelihatan di layar
		var dir := rel.normalized()
		# Jepit ke tepi layar
		var t := minf((half.x - margin) / maxf(absf(dir.x), 0.001), (half.y - margin) / maxf(absf(dir.y), 0.001))
		var p := half + dir * t
		var col := COLOR_ARCHER_ARROW if e.kind == ArenaEnemy.Kind.ARCHER else COLOR_ENEMY_ARROW
		if e.kind == ArenaEnemy.Kind.HEALER:
			col = ArenaEnemy.COLOR_HEAL   # dukun: hijau, supaya mudah diburu duluan
		elif e.kind == ArenaEnemy.Kind.MBAH:
			col = ArenaEnemy.COLOR_WINDUP_MBAH
		if e.state == ArenaEnemy.State.WINDUP:
			col = Color(1.0, 1.0, 0.5) if int(Time.get_ticks_msec() / 90) % 2 == 0 else col
		var size_value := 4.0 if not e.is_boss else 6.0
		var tip := p + dir * size_value
		var side := dir.orthogonal() * size_value * 0.7
		draw_colored_polygon(PackedVector2Array([tip, p - dir * 2.0 + side, p - dir * 2.0 - side]), col)


# ------------------------------------------------------------------ skor & gelombang

func _draw_top_right(vs: Vector2) -> void:
	_text_right(Vector2(vs.x - 6.0, 4.0), "SKOR %d" % score, COLOR_READY, 8)
	_text_right(Vector2(vs.x - 6.0, 14.0), wave_text, COLOR_DIM.lightened(0.3), 7)
	if arena != null and is_instance_valid(arena):
		var left: int = arena.enemies_remaining()
		if left > 0:
			_text_right(Vector2(vs.x - 6.0, 23.0), "musuh %d" % left, COLOR_ENEMY_ARROW, 7)


func _draw_boss(vs: Vector2) -> void:
	if boss == null or not is_instance_valid(boss) or not boss.is_alive():
		return
	var w := 120.0
	var at := Vector2((vs.x - w) * 0.5, 30.0)
	_text_center(at + Vector2(w * 0.5, -10.0), boss.data.label().to_upper(), COLOR_HP.lightened(0.3), 7)
	draw_rect(Rect2(at - Vector2(1, 1), Vector2(w + 2, 5)), COLOR_PANEL)
	draw_rect(Rect2(at, Vector2(w * float(boss.hp) / float(maxi(boss.max_hp, 1)), 3)), COLOR_HP)


func _draw_banner(vs: Vector2) -> void:
	if banner_time > 0.0 and banner != "":
		var a := clampf(banner_time / 0.3, 0.0, 1.0)
		var y := vs.y * 0.36
		draw_rect(Rect2(Vector2(0.0, y - 4.0), Vector2(vs.x, 22.0)), Color(0.05, 0.02, 0.1, 0.55 * a))
		_text_center(Vector2(vs.x * 0.5, y), banner, Color(1.0, 0.9, 0.5, a), 14)
	if hint != "" and not minigame:
		# Memudar di detik terakhir.
		var ha := 0.85 if _hint_left < 0.0 else 0.85 * clampf(_hint_left / 0.8, 0.0, 1.0)
		_text_center(Vector2(vs.x * 0.5, vs.y - 52.0), hint, Color(0.7, 0.9, 1.0, ha), 7)


# ------------------------------------------------------------------ teks

func _text(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(font, at + d + Vector2(0.0, font_size), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, Color(0.02, 0.01, 0.04, color.a))
	draw_string(font, at + Vector2(0.0, font_size), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_center(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(at - Vector2(w * 0.5, 0.0), text, color, font_size)


func _text_right(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(at - Vector2(w, 0.0), text, color, font_size)
