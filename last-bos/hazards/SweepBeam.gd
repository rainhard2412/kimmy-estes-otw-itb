class_name LastBossSweep
extends LastBossHazard
## SKILL SINAR MENYAPU: sinar tebal berkilau dari tangan bos yang MENYAPU
## perlahan seperti jarum jam. Gaya video referensi (RISE ASPIRANT 3:08):
## inti putih + glow ungu-biru + kilauan bintang di sepanjang sinar.
##
##   AIM    tanda: garis tipis di sudut awal + busur jangkauan sapuan
##   SWEEP  sinar penuh menyapu dari sudut awal ke sudut akhir (BERBAHAYA)
##   FADE   sisa cahaya, tidak berbahaya
##
## Cara menghindar: lari ke sisi yang SUDAH dilewati sinar, atau dash menembus
## (dash kebal). Sinar berputar pelan, jadi selalu ada sisi aman.

enum Step { AIM, SWEEP, FADE }

const COLOR_CORE := Color(1.0, 1.0, 1.0)
const COLOR_GLOW := Color(0.72, 0.55, 1.0)
const COLOR_EDGE := Color(0.45, 0.8, 1.0)

## Titik pangkal sinar (tangan bos) — diperbarui bos tiap frame.
var origin := Vector2.ZERO
var from_angle := 0.0
var to_angle := 0.0
var step := Step.AIM
## Sudah berapa kali lewat (marah: menyapu balik).
var passes := 1

var _t := 0.0
var _pass := 0
var _hit_cd := 0.0
var _angle := 0.0


static func make(at: Vector2, start_angle: float, end_angle: float, pass_count := 1) -> LastBossSweep:
	var s := LastBossSweep.new()
	s.origin = at
	s.from_angle = start_angle
	s.to_angle = end_angle
	s._angle = start_angle
	s.passes = maxi(pass_count, 1)
	return s


func _ready() -> void:
	z_index = 13
	position = Vector2.ZERO


## Sedang berbahaya?
func is_sweeping() -> bool:
	return step == Step.SWEEP


## Sudut sinar sekarang (radian).
func current_angle() -> float:
	return _angle


## Titik pangkal diperbarui bos (tangan ikut bergerak).
func set_origin(at: Vector2) -> void:
	origin = at


func _tick(dt: float) -> void:
	_t += dt
	_hit_cd = maxf(_hit_cd - dt, 0.0)
	match step:
		Step.AIM:
			_angle = from_angle
			if _t >= LastBossConfig.SWEEP_TELEGRAPH:
				step = Step.SWEEP
				_t = 0.0
				if sfx() != null:
					sfx().ult()
				var la := last_arena()
				if la != null:
					la.shake_screen(2.0, 0.2)
		Step.SWEEP:
			var k := clampf(_t / maxf(LastBossConfig.SWEEP_TIME, 0.01), 0.0, 1.0)
			# Pass ganjil: dari awal ke akhir. Pass genap: menyapu balik.
			var a := from_angle
			var b := to_angle
			if _pass % 2 == 1:
				a = to_angle
				b = from_angle
			_angle = lerp_angle(a, b, k)
			_check_hit()
			if k >= 1.0:
				_pass += 1
				if _pass >= passes:
					step = Step.FADE
					_t = 0.0
				else:
					_t = 0.0
		Step.FADE:
			if _t >= 0.35:
				fizzle(0.05)


func _check_hit() -> void:
	if _hit_cd > 0.0:
		return
	var pl := hittable_player()
	if pl == null:
		return
	var d := Vector2.from_angle(_angle)
	var rel := pl.center() - origin
	var along := rel.dot(d)
	# Hanya di depan pangkal dan dalam panjang sinar.
	if along < 0.0 or along > LastBossConfig.SWEEP_LENGTH:
		return
	var perp := absf(rel.x * d.y - rel.y * d.x)
	if perp > LastBossConfig.SWEEP_HALF_WIDTH + pl.radius:
		return
	_hit_cd = 0.5
	hit_player(LastBossConfig.SWEEP_DAMAGE, d, LastBossConfig.SWEEP_KNOCKBACK)


func _draw() -> void:
	var d := Vector2.from_angle(_angle)
	var tip := origin + d * LastBossConfig.SWEEP_LENGTH
	var perp := Vector2(d.y, -d.x)
	if step == Step.AIM:
		var t := clampf(_t / maxf(LastBossConfig.SWEEP_TELEGRAPH, 0.01), 0.0, 1.0)
		var alpha := 0.2 + 0.5 * t
		if t > 0.65 and int(_t * 30.0) % 2 == 0:
			alpha = 0.9
		# Busur jangkauan sapuan: pemain tahu ke mana sinar akan berputar.
		var steps := 18
		for i in steps:
			var f0 := float(i) / float(steps)
			var f1 := float(i + 1) / float(steps)
			var a0 := lerp_angle(from_angle, to_angle, f0)
			var a1 := lerp_angle(from_angle, to_angle, f1)
			var r := 46.0
			draw_line(origin + Vector2.from_angle(a0) * r, origin + Vector2.from_angle(a1) * r,
				Color(COLOR_GLOW, alpha * 0.45), 1.0)
		# Garis tanda tipis di sudut awal.
		draw_line(origin, tip, Color(COLOR_EDGE, alpha), 1.0)
		return
	var fade := 1.0
	if step == Step.FADE:
		fade = 1.0 - clampf(_t / 0.35, 0.0, 1.0)
	var w := LastBossConfig.SWEEP_HALF_WIDTH
	# Glow luar -> inti putih. Ujung sinar menyempit (seperti di video).
	_taper(origin, tip, perp, (w + 4.0) * fade, Color(COLOR_GLOW, 0.4 * fade))
	_taper(origin, tip, perp, (w + 1.0) * fade, Color(COLOR_EDGE, 0.55 * fade))
	_taper(origin, tip, perp, w * 0.5 * fade, Color(COLOR_CORE, 0.92 * fade))
	# Kilauan bintang berjalan di sepanjang sinar.
	if fade > 0.2:
		for i in 7:
			var f := fposmod(age * 1.6 + float(i) / 7.0, 1.0)
			var at := origin.lerp(tip, f * 0.55)
			var off := perp * sin(age * 9.0 + float(i) * 2.0) * w * 0.4
			_star(at + off, 4.0 * fade, age * 3.0 + float(i), Color(1.0, 1.0, 1.0, 0.85 * fade))
	# Pangkal: cahaya terang di tangan bos.
	draw_circle(origin, (w + 6.0) * fade, Color(COLOR_GLOW, 0.3 * fade))
	draw_circle(origin, (w * 0.7) * fade, Color(1.0, 1.0, 1.0, 0.8 * fade))


## Pita yang menyempit di ujung (pangkal lebar, ujung tipis).
func _taper(a: Vector2, b: Vector2, perp: Vector2, w: float, col: Color) -> void:
	var quad := PackedVector2Array([a + perp * w, b + perp * w * 0.25, b - perp * w * 0.25, a - perp * w])
	draw_colored_polygon(quad, col)


func _star(at: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 4:
		var ang := rot + TAU * float(k) / 4.0
		pts.append(at + Vector2.from_angle(ang) * r)
		pts.append(at + Vector2.from_angle(ang + PI * 0.25) * r * 0.3)
	draw_colored_polygon(pts, col)
