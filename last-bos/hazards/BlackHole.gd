class_name LastBossBlackHole
extends LastBossHazard
## SKILL LUBANG HITAM: lubang hitam berkorona ungu-biru dengan pilar cahaya
## tipis menembusnya (gaya video referensi Lunar Veil 0:20-0:30). Menembakkan
## LASER PINK tebal ke arah Bara beberapa kali, menarik Bara pelan, lalu
## runtuh dan MELEDAK putih.
##
##   OPENING   lubang membuka (korona tumbuh)
##   AIM       garis bidik pink tipis mengikuti Bara, lalu TERKUNCI & berkedip
##   FIRE      laser pink tebal (BERBAHAYA)
##   COLLAPSE  cincin jangkauan ledakan berkedip
##   BLAST     ledakan putih (BERBAHAYA), lalu hilang
##
## Cara menghindar: geser menyamping saat garis bidik terkunci; jauhi lubang
## sebelum meledak. Tarikan lebih lemah dari Bara.

enum Step { OPENING, AIM, FIRE, COLLAPSE, BLAST }

const COLOR_VOID := Color(0.02, 0.0, 0.05)
const COLOR_CORONA := Color(0.42, 0.25, 0.95)
const COLOR_CORONA_HOT := Color(0.85, 0.45, 1.0)
const COLOR_PINK := Color(1.0, 0.35, 0.8)
const COLOR_PINK_CORE := Color(1.0, 0.9, 0.97)

var step := Step.OPENING
var shots := LastBossConfig.BH_SHOTS
## Jeda sebelum mulai (supaya beberapa lubang menembak bergantian).
var delay := 0.0

var _t := 0.0
var _shot := 0
var _aim_angle := 0.0
var _hit_done := false
var _blast_done := false
var _spin := 0.0
var _flicker: Array[float] = []


static func make(at: Vector2, shot_count: int, start_delay := 0.0) -> LastBossBlackHole:
	var h := LastBossBlackHole.new()
	h.position = at
	h.shots = maxi(shot_count, 1)
	h.delay = start_delay
	h._spin = randf() * TAU
	for i in 14:
		h._flicker.append(randf())
	return h


func _ready() -> void:
	z_index = 11


func is_firing() -> bool:
	return step == Step.FIRE


func is_blasting() -> bool:
	return step == Step.BLAST


func aim_angle() -> float:
	return _aim_angle


func shots_fired() -> int:
	return _shot


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


func _tick(dt: float) -> void:
	_spin += dt * 1.8
	if delay > 0.0:
		delay -= dt
		return
	_t += dt
	_pull(dt)
	match step:
		Step.OPENING:
			if _t >= LastBossConfig.BH_OPEN:
				_begin_aim()
		Step.AIM:
			# Ikuti Bara, lalu kunci (pemain melihat ke mana laser akan lewat).
			if _t < LastBossConfig.BH_AIM - LastBossConfig.BH_AIM_LOCK:
				_track()
			if _t >= LastBossConfig.BH_AIM:
				_enter(Step.FIRE)
				_hit_done = false
				if sfx() != null:
					sfx().slash()
				var la := last_arena()
				if la != null:
					la.shake_screen(2.2, 0.15)
		Step.FIRE:
			_check_laser()
			if _t >= LastBossConfig.BH_FIRE:
				_shot += 1
				if _shot >= shots:
					_enter(Step.COLLAPSE)
					if sfx() != null:
						sfx().tick()
				else:
					_t = -LastBossConfig.BH_SHOT_GAP
					step = Step.AIM
					_track()
		Step.COLLAPSE:
			if _t >= LastBossConfig.BH_COLLAPSE:
				_enter(Step.BLAST)
				_blast()
		Step.BLAST:
			if _t >= 0.35:
				fizzle(0.1)


func _begin_aim() -> void:
	_enter(Step.AIM)
	_track()


func _track() -> void:
	var pl := player()
	if pl != null:
		_aim_angle = (pl.center() - global_position).angle()


func _check_laser() -> void:
	if _hit_done:
		return
	var pl := hittable_player()
	if pl == null:
		return
	var d := Vector2.from_angle(_aim_angle)
	var rel := pl.center() - global_position
	if rel.dot(d) < 0.0 or rel.length() > LastBossConfig.BH_LASER_LENGTH:
		return
	var perp := absf(rel.x * d.y - rel.y * d.x)
	if perp <= LastBossConfig.BH_LASER_HALF_WIDTH + pl.radius:
		_hit_done = true
		hit_player(LastBossConfig.BH_LASER_DAMAGE, d, LastBossConfig.BH_LASER_KNOCKBACK)


## Tarikan pelan ke lubang (lebih lemah dari Bara) selama aktif.
func _pull(dt: float) -> void:
	if step == Step.OPENING or step == Step.BLAST:
		return
	var la := last_arena()
	if la != null and la.is_player_rooted():
		return
	var pl := hittable_player()
	if pl == null:
		return
	var to := global_position - pl.center()
	var dist := to.length()
	if dist > LastBossConfig.BH_PULL_RADIUS or dist < 4.0:
		return
	var k := 1.0 - dist / LastBossConfig.BH_PULL_RADIUS
	pl.global_position += to / dist * LastBossConfig.BH_PULL_SPEED * (0.4 + 0.6 * k) * dt


func _blast() -> void:
	if _blast_done:
		return
	_blast_done = true
	if sfx() != null:
		sfx().hit()
	var la := last_arena()
	if la != null:
		la.shake_screen(5.0, 0.3)
	var layer := fx_layer()
	if layer != null:
		ArenaFx.spawn(layer, ArenaFx.Kind.BOOM, global_position, Vector2.UP, 2.0, 0.0, Color(1.0, 0.95, 1.0))
		ArenaFx.ring(layer, global_position, LastBossConfig.BH_BLAST_RADIUS, Color(0.85, 0.7, 1.0), 0.45)
	var pl := hittable_player()
	if pl != null and pl.center().distance_to(global_position) <= LastBossConfig.BH_BLAST_RADIUS + pl.radius:
		var dir := pl.center() - global_position
		if dir.length_squared() < 0.01:
			dir = Vector2.UP
		hit_player(LastBossConfig.BH_BLAST_DAMAGE, dir.normalized(), 180.0)


## Seberapa besar lubang sekarang (0..1).
func _openness() -> float:
	if delay > 0.0:
		return 0.0
	match step:
		Step.OPENING:
			return ease(clampf(_t / LastBossConfig.BH_OPEN, 0.0, 1.0), 0.4)
		Step.COLLAPSE:
			# Menyusut sambil bergetar sebelum meledak.
			return 1.0 - 0.45 * clampf(_t / LastBossConfig.BH_COLLAPSE, 0.0, 1.0)
		Step.BLAST:
			return 0.0
	return 1.0


func _draw() -> void:
	if delay > 0.0:
		# Titik ungu kecil: di sini akan muncul lubang.
		draw_circle(Vector2.ZERO, 2.0, Color(COLOR_CORONA_HOT, 0.6))
		return
	var o := _openness()
	var r := LastBossConfig.BH_RADIUS * o
	if step == Step.BLAST:
		var f := 1.0 - clampf(_t / 0.35, 0.0, 1.0)
		var br := LastBossConfig.BH_BLAST_RADIUS * (0.7 + 0.5 * (1.0 - f))
		draw_circle(Vector2.ZERO, br, Color(0.85, 0.75, 1.0, 0.45 * f))
		draw_circle(Vector2.ZERO, br * 0.6, Color(1.0, 1.0, 1.0, 0.85 * f))
		_star(Vector2.ZERO, br * 1.3, 0.0, Color(1.0, 1.0, 1.0, 0.7 * f), 0.12)
		return

	# Pilar cahaya tipis menembus lubang (vertikal + mendatar, seperti di video).
	var pillar := 0.35 * o
	draw_line(Vector2(0.0, -300.0), Vector2(0.0, 300.0), Color(COLOR_CORONA_HOT, pillar * 0.6), 1.0)
	draw_line(Vector2(-40.0, 0.0), Vector2(40.0, 0.0), Color(COLOR_CORONA_HOT, pillar * 0.5), 1.0)

	if r > 0.5:
		# Korona bergerigi: lidah-lidah ungu-biru berkedip di sekitar lubang.
		var spikes := PackedVector2Array()
		var n := _flicker.size()
		for i in n * 2:
			var ang := _spin * 0.4 + TAU * float(i) / float(n * 2)
			var fk: float = _flicker[i % n]
			var len := r * (1.9 + 0.8 * fk + 0.3 * sin(age * 7.0 + float(i)))
			if i % 2 == 1:
				len = r * 1.35
			spikes.append(Vector2.from_angle(ang) * len)
		draw_colored_polygon(spikes, Color(COLOR_CORONA, 0.55))
		draw_circle(Vector2.ZERO, r * 1.55, Color(COLOR_CORONA_HOT, 0.4))
		# Lengan spiral tersedot.
		for i in 3:
			var a0 := -_spin + TAU * float(i) / 3.0
			draw_arc(Vector2.ZERO, r * 1.25, a0, a0 + 1.4, 8, Color(1.0, 0.8, 1.0, 0.7), 1.0)
		# Inti hitam pekat + kilau bintang di tengah.
		draw_circle(Vector2.ZERO, r, COLOR_VOID)
		_star(Vector2.ZERO, r * 0.7, _spin, Color(1.0, 0.9, 1.0, 0.75), 0.25)

	match step:
		Step.AIM:
			_draw_aim()
		Step.FIRE:
			_draw_laser()
		Step.COLLAPSE:
			var k := clampf(_t / LastBossConfig.BH_COLLAPSE, 0.0, 1.0)
			var blink := 1.0 if int(_t * 20.0) % 2 == 0 else 0.45
			draw_arc(Vector2.ZERO, LastBossConfig.BH_BLAST_RADIUS, 0.0, TAU, 36,
				Color(1.0, 0.85, 1.0, (0.4 + 0.5 * k) * blink), 1.5)
			draw_circle(Vector2.ZERO, LastBossConfig.BH_BLAST_RADIUS, Color(1.0, 0.8, 1.0, 0.07 * blink))


## Garis bidik pink tipis: berkedip saat terkunci.
func _draw_aim() -> void:
	if _t < 0.0:
		return
	var d := Vector2.from_angle(_aim_angle)
	var locked := _t >= LastBossConfig.BH_AIM - LastBossConfig.BH_AIM_LOCK
	var a := 0.35
	if locked:
		a = 0.95 if int(_t * 28.0) % 2 == 0 else 0.4
	var tip := d * LastBossConfig.BH_LASER_LENGTH
	draw_line(Vector2.ZERO, tip, Color(COLOR_PINK, a), 1.0)
	if locked:
		var perp := Vector2(d.y, -d.x) * LastBossConfig.BH_LASER_HALF_WIDTH
		draw_line(perp, tip + perp, Color(COLOR_PINK, a * 0.4), 1.0)
		draw_line(-perp, tip - perp, Color(COLOR_PINK, a * 0.4), 1.0)


## Laser pink tebal: glow pink -> inti putih-pink, berdenyut.
func _draw_laser() -> void:
	var d := Vector2.from_angle(_aim_angle)
	var perp := Vector2(d.y, -d.x)
	var tip := d * LastBossConfig.BH_LASER_LENGTH
	var w := LastBossConfig.BH_LASER_HALF_WIDTH
	var k := 1.0 - clampf(_t / LastBossConfig.BH_FIRE, 0.0, 1.0)
	var pulse := 1.0 + 0.12 * sin(age * 60.0)
	_band(tip, perp, (w + 4.0) * pulse, Color(COLOR_PINK, 0.4 * (0.5 + 0.5 * k)))
	_band(tip, perp, w * pulse, Color(COLOR_PINK, 0.85))
	_band(tip, perp, w * 0.4 * pulse, Color(COLOR_PINK_CORE, 0.95))
	# Kilauan di mulut lubang.
	_star(Vector2.ZERO, 14.0 * pulse, age * 4.0, Color(1.0, 0.85, 0.95, 0.9), 0.2)


func _band(tip: Vector2, perp: Vector2, w: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([perp * w, tip + perp * w, tip - perp * w, -perp * w]), col)


func _star(at: Vector2, r: float, rot: float, col: Color, waist: float) -> void:
	var pts := PackedVector2Array()
	for k in 4:
		var ang := rot + TAU * float(k) / 4.0
		pts.append(at + Vector2.from_angle(ang) * r)
		pts.append(at + Vector2.from_angle(ang + PI * 0.25) * r * waist)
	draw_colored_polygon(pts, col)
