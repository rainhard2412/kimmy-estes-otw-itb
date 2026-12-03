class_name LastBossShrink
extends LastBossHazard
## SKILL ARENA MENYEMPIT: dua dinding kegelapan berduri datang dari kiri dan
## kanan, menyisakan LORONG tegak di sekitar Bara (gaya video RISE ASPIRANT
## 3:24). Selama lorong sempit, bos melempar batu ke dalamnya — ruang hindar
## jadi kecil.
##
##   CLOSING  dinding bergerak masuk (lorong menyempit)
##   HOLD     lorong sempit; menyentuh kegelapan = damage + didorong masuk
##   OPENING  dinding mundur, arena kembali normal
##
## Lorong tidak mengikuti Bara: pusatnya dikunci di posisi Bara saat skill
## mulai. Dinding hanya mendorong, tidak menjebak — selalu ada lorong.

enum Step { CLOSING, HOLD, OPENING }

const COLOR_DARK := Color(0.02, 0.0, 0.04)
const COLOR_EDGE := Color(0.55, 0.2, 0.85)
const COLOR_THORN := Color(0.12, 0.03, 0.18)

var step := Step.CLOSING
## Pusat lorong (x dunia).
var lane_x := 480.0

var _t := 0.0
var _half := LastBossConfig.SHRINK_FROM * 0.5
var _hurt_cd := 0.0
var _seed := 0.0


static func make(center_x: float) -> LastBossShrink:
	var s := LastBossShrink.new()
	s.lane_x = center_x
	s._seed = randf() * 100.0
	return s


func _ready() -> void:
	z_index = 12
	position = Vector2.ZERO


## Setengah lebar lorong sekarang.
func half_width() -> float:
	return _half


## Batas kiri & kanan lorong (x dunia).
func lane_left() -> float:
	return lane_x - _half


func lane_right() -> float:
	return lane_x + _half


func is_holding() -> bool:
	return step == Step.HOLD


func _tick(dt: float) -> void:
	_t += dt
	_hurt_cd = maxf(_hurt_cd - dt, 0.0)
	var from_h := LastBossConfig.SHRINK_FROM * 0.5
	var to_h := LastBossConfig.SHRINK_TO * 0.5
	match step:
		Step.CLOSING:
			var k := ease(clampf(_t / LastBossConfig.SHRINK_CLOSE_TIME, 0.0, 1.0), 0.6)
			_half = lerpf(from_h, to_h, k)
			if _t >= LastBossConfig.SHRINK_CLOSE_TIME:
				step = Step.HOLD
				_t = 0.0
				var la := last_arena()
				if la != null:
					la.shake_screen(3.0, 0.25)
		Step.HOLD:
			_half = to_h
			if _t >= LastBossConfig.SHRINK_HOLD:
				step = Step.OPENING
				_t = 0.0
		Step.OPENING:
			var k := clampf(_t / LastBossConfig.SHRINK_OPEN_TIME, 0.0, 1.0)
			_half = lerpf(to_h, from_h * 2.5, k)
			if _t >= LastBossConfig.SHRINK_OPEN_TIME:
				fizzle(0.1)
				return
	_press_player(dt)


## Bara yang menyentuh kegelapan: didorong masuk lorong + damage berkala.
func _press_player(dt: float) -> void:
	var pl := player()
	if pl == null:
		return
	var x := pl.center().x
	var r := pl.radius
	var left := lane_left()
	var right := lane_right()
	var inside_left := x - r < left
	var inside_right := x + r > right
	if not inside_left and not inside_right:
		return
	# Dorong menuju lorong (juga saat dash, supaya tidak bisa menembus dinding).
	var dir := 1.0 if inside_left else -1.0
	var depth := (left - (x - r)) if inside_left else ((x + r) - right)
	var push := minf(LastBossConfig.SHRINK_PUSH * dt + depth * 0.25, depth)
	pl.global_position.x += dir * push
	if _hurt_cd <= 0.0 and hittable_player() != null and step != Step.OPENING:
		_hurt_cd = LastBossConfig.SHRINK_TICK
		hit_player(LastBossConfig.SHRINK_DAMAGE, Vector2(dir, 0.0), 60.0)


func _draw() -> void:
	var size := ArenaConfig.ARENA_SIZE
	var left := lane_left()
	var right := lane_right()
	var fade := 1.0
	if step == Step.OPENING:
		fade = 1.0 - clampf(_t / LastBossConfig.SHRINK_OPEN_TIME, 0.0, 1.0)
	# Dinding gelap kiri & kanan (sampai ujung arena).
	draw_rect(Rect2(Vector2(-40.0, -40.0), Vector2(left + 40.0, size.y + 80.0)), Color(COLOR_DARK, 0.93 * fade))
	draw_rect(Rect2(Vector2(right, -40.0), Vector2(size.x - right + 40.0, size.y + 80.0)), Color(COLOR_DARK, 0.93 * fade))
	_thorn_edge(left, 1.0, fade)
	_thorn_edge(right, -1.0, fade)


## Tepi berduri bergerigi + garis ungu menyala. `side` = arah duri (+1 ke kanan).
func _thorn_edge(x: float, side: float, fade: float) -> void:
	var size := ArenaConfig.ARENA_SIZE
	var step_y := 8.0
	var n := int(size.y / step_y) + 2
	var spikes := PackedVector2Array()
	spikes.append(Vector2(x - side * 2.0, -10.0))
	for i in n:
		var y := float(i) * step_y - 4.0
		# Panjang duri bergetar pelan (kegelapan "hidup").
		var len := 5.0 + 4.0 * absf(sin(y * 0.37 + _seed + age * 3.0))
		spikes.append(Vector2(x, y))
		spikes.append(Vector2(x + side * len, y + step_y * 0.5))
	spikes.append(Vector2(x, size.y + 10.0))
	spikes.append(Vector2(x - side * 2.0, size.y + 10.0))
	draw_colored_polygon(spikes, Color(COLOR_THORN, 0.95 * fade))
	# Garis menyala di tepi.
	var glow := 0.55 + 0.3 * sin(age * 6.0)
	draw_line(Vector2(x, -10.0), Vector2(x, size.y + 10.0), Color(COLOR_EDGE, glow * fade), 1.0)
	# Partikel ungu kecil naik di sepanjang tepi.
	for i in 6:
		var f := fposmod(age * 0.35 + float(i) / 6.0 + _seed, 1.0)
		var y := lerpf(size.y, 0.0, f)
		draw_circle(Vector2(x + side * 3.0, y), 1.0, Color(0.85, 0.6, 1.0, 0.7 * fade))
