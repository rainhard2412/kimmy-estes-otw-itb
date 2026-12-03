class_name LastBossSweep
extends LastBossHazard
## SKILL LASER PAMUNGKAS: sinar RAKSASA yang keluar dari badan bos dan BERPUTAR
## mengelilinginya seperti jarum jam raksasa. Bara harus BERLARI MEMUTARI bos
## searah putaran supaya tidak tersapu.
##
##   CHARGE  tanda: garis sinar awal (tipis) + panah arah putaran + inti mengisi
##   SWEEP   sinar penuh berputar (BERBAHAYA). Inti di badan bos juga berbahaya.
##   FADE    sisa cahaya, tidak berbahaya
##
## Hitungan adil: Bara (95 px/dtk) di jarak r berputar 95/r rad/dtk; selama
## r < 95/ULT_OMEGA (~86 px marah) dia lebih cepat dari sinar -> bisa kabur.
## Inti berbahaya (ULT_CORE_RADIUS) memaksa Bara tidak menempel di bos.

enum Step { CHARGE, SWEEP, FADE }

const COLOR_CORE := Color(1.0, 1.0, 1.0)
const COLOR_GLOW := Color(0.78, 0.55, 1.0)
const COLOR_EDGE := Color(0.5, 0.8, 1.0)

## Titik pusat (badan bos) — diperbarui bos tiap frame.
var origin := Vector2.ZERO
var step := Step.CHARGE
## +1 searah jarum jam, -1 berlawanan.
var spin_dir := 1.0
## Sudut awal & total putaran (radian).
var start_angle := 0.0
var total_turn := TAU
var omega := LastBossConfig.ULT_OMEGA

var _t := 0.0
var _angle := 0.0
var _swept := 0.0
var _hit_cd := 0.0


static func make(at: Vector2, start_ang: float, dir: float, turn: float, spin: float) -> LastBossSweep:
	var s := LastBossSweep.new()
	s.origin = at
	s.start_angle = start_ang
	s._angle = start_ang
	s.spin_dir = signf(dir) if dir != 0.0 else 1.0
	s.total_turn = turn
	s.omega = spin
	return s


func _ready() -> void:
	z_index = 13
	position = Vector2.ZERO


func is_sweeping() -> bool:
	return step == Step.SWEEP


func current_angle() -> float:
	return _angle


func set_origin(at: Vector2) -> void:
	origin = at


func _tick(dt: float) -> void:
	_t += dt
	_hit_cd = maxf(_hit_cd - dt, 0.0)
	match step:
		Step.CHARGE:
			_angle = start_angle
			if _t >= LastBossConfig.ULT_CHARGE:
				step = Step.SWEEP
				_t = 0.0
				if sfx() != null:
					sfx().ult()
				var la := last_arena()
				if la != null:
					la.shake_screen(3.0, 0.25)
		Step.SWEEP:
			var d := omega * dt
			_angle += spin_dir * d
			_swept += d
			_check_hit()
			if _swept >= total_turn:
				step = Step.FADE
				_t = 0.0
		Step.FADE:
			if _t >= 0.4:
				fizzle(0.06)


func _check_hit() -> void:
	if _hit_cd > 0.0:
		return
	var pl := hittable_player()
	if pl == null:
		return
	var rel := pl.center() - origin
	var dist := rel.length()
	# Inti di badan bos: berbahaya (tidak bisa menempel di bos).
	if dist <= LastBossConfig.ULT_CORE_RADIUS + pl.radius:
		_do_hit(pl, rel)
		return
	if dist > LastBossConfig.ULT_LENGTH:
		return
	var d := Vector2.from_angle(_angle)
	var perp := absf(rel.x * d.y - rel.y * d.x)
	# Hanya setengah garis ke arah _angle (sinar satu arah dari bos).
	if rel.dot(d) < 0.0:
		return
	if perp <= LastBossConfig.ULT_HALF_WIDTH + pl.radius:
		_do_hit(pl, rel)


func _do_hit(pl: ArenaActor, rel: Vector2) -> void:
	_hit_cd = LastBossConfig.ULT_HIT_CD
	var push := rel.normalized() if rel.length_squared() > 0.01 else Vector2.UP
	hit_player(LastBossConfig.ULT_DAMAGE, push, LastBossConfig.ULT_KNOCKBACK)


func _draw() -> void:
	var d := Vector2.from_angle(_angle)
	var tip := origin + d * LastBossConfig.ULT_LENGTH
	var perp := Vector2(d.y, -d.x)
	if step == Step.CHARGE:
		var t := clampf(_t / maxf(LastBossConfig.ULT_CHARGE, 0.01), 0.0, 1.0)
		# Inti terkumpul di badan bos.
		draw_circle(origin, LastBossConfig.ULT_CORE_RADIUS * t, Color(COLOR_GLOW, 0.3 + 0.3 * t))
		draw_circle(origin, LastBossConfig.ULT_CORE_RADIUS * 0.6 * t, Color(1.0, 1.0, 1.0, 0.5 + 0.4 * t))
		# Garis sinar awal (tipis, makin terang).
		var a := 0.2 + 0.6 * t
		if t > 0.7 and int(_t * 30.0) % 2 == 0:
			a = 1.0
		draw_line(origin, tip, Color(COLOR_EDGE, a), 1.0 + 2.0 * t)
		_draw_arrow(d, perp, a)
		return
	var fade := 1.0
	if step == Step.FADE:
		fade = 1.0 - clampf(_t / 0.4, 0.0, 1.0)
	var w := LastBossConfig.ULT_HALF_WIDTH
	# Pita raksasa: glow -> tepi biru -> inti putih. Sedikit menyempit di ujung.
	_taper(origin, tip, perp, (w + 6.0) * fade, Color(COLOR_GLOW, 0.4 * fade))
	_taper(origin, tip, perp, (w + 2.0) * fade, Color(COLOR_EDGE, 0.55 * fade))
	_taper(origin, tip, perp, w * 0.55 * fade, Color(COLOR_CORE, 0.95 * fade))
	# Kilauan bintang berjalan di sepanjang sinar.
	if fade > 0.2:
		for i in 9:
			var f := fposmod(age * 1.4 + float(i) / 9.0, 1.0)
			var at := origin.lerp(tip, f * 0.6)
			var off := perp * sin(age * 8.0 + float(i) * 2.0) * w * 0.4
			_star(at + off, 5.0 * fade, age * 3.0 + float(i), Color(1.0, 1.0, 1.0, 0.85 * fade))
	# Inti raksasa menyala di badan bos.
	draw_circle(origin, (LastBossConfig.ULT_CORE_RADIUS + 6.0) * fade, Color(COLOR_GLOW, 0.35 * fade))
	draw_circle(origin, LastBossConfig.ULT_CORE_RADIUS * fade, Color(COLOR_EDGE, 0.5 * fade))
	draw_circle(origin, LastBossConfig.ULT_CORE_RADIUS * 0.6 * fade, Color(1.0, 1.0, 1.0, 0.9 * fade))


## Panah melengkung di tanda: ke mana sinar akan berputar.
func _draw_arrow(d: Vector2, perp: Vector2, a: float) -> void:
	var r := 52.0
	var steps := 10
	var span := 1.1 * spin_dir
	var prev := Vector2.ZERO
	for i in steps + 1:
		var f := float(i) / float(steps)
		var ang := _angle + span * f
		var p := origin + Vector2.from_angle(ang) * r
		if i > 0:
			draw_line(prev, p, Color(COLOR_GLOW, a * 0.7), 2.0)
		prev = p
	# Mata panah di ujung lengkung.
	var head := origin + Vector2.from_angle(_angle + span) * r
	var tang := Vector2.from_angle(_angle + span + PI * 0.5 * spin_dir)
	draw_line(head, head - tang * 6.0 + perp * 0.0, Color(COLOR_GLOW, a * 0.7), 2.0)
	draw_circle(head, 3.0, Color(1.0, 1.0, 1.0, a))


func _taper(a: Vector2, b: Vector2, perp: Vector2, w: float, col: Color) -> void:
	var quad := PackedVector2Array([a + perp * w, b + perp * w * 0.3, b - perp * w * 0.3, a - perp * w])
	draw_colored_polygon(quad, col)


func _star(at: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 4:
		var ang := rot + TAU * float(k) / 4.0
		pts.append(at + Vector2.from_angle(ang) * r)
		pts.append(at + Vector2.from_angle(ang + PI * 0.25) * r * 0.3)
	draw_colored_polygon(pts, col)
