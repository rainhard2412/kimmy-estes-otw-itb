class_name LastBossPortal
extends LastBossHazard
## SKILL PORTAL HITAM: satu lubang hitam di lantai arena.
##
##   OPENING  tanda: lingkaran ungu membesar, belum menyedot
##   OPEN     menyedot Bara yang masuk jangkauan (garis putus-putus) ke tengah;
##            sampai di tengah = TERTANGKAP: tidak bisa bergerak 2 detik
##   HOLDING  sedang menahan Bara (sampai arena melepaskannya)
##   CLOSING  menutup
##
## Di tepi jangkauan tarikan lebih lemah dari jalan Bara (bisa lari keluar),
## tapi dekat tengah LEBIH KUAT dari jalan: di situ harus DASH (kebal = tidak
## tersedot). Jadi reaksi cepat = lolos, terlambat = tertangkap.

enum Step { OPENING, OPEN, HOLDING, CLOSING }

var step := Step.OPENING
var _t := 0.0
var _spin := 0.0


static func make(at: Vector2) -> LastBossPortal:
	var p := LastBossPortal.new()
	p.position = at
	p._spin = randf() * TAU
	return p


func _ready() -> void:
	z_index = -1   # di bawah Bara: Bara yang tertangkap terlihat "di dalam" portal


func is_open() -> bool:
	return step == Step.OPEN


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


func _tick(dt: float) -> void:
	_t += dt
	_spin += dt * (5.0 if step == Step.HOLDING else 2.6)
	match step:
		Step.OPENING:
			if _t >= LastBossConfig.PORTAL_OPEN_TIME:
				_enter(Step.OPEN)
		Step.OPEN:
			_pull(dt)
			if step == Step.OPEN and _t >= LastBossConfig.PORTAL_ACTIVE_TIME:
				_enter(Step.CLOSING)
		Step.HOLDING:
			var la := last_arena()
			if la == null or not la.is_player_rooted():
				_enter(Step.CLOSING)
		Step.CLOSING:
			if _t >= LastBossConfig.PORTAL_CLOSE_TIME:
				fizzle(0.05)


func _pull(dt: float) -> void:
	var la := last_arena()
	var pl := hittable_player()
	if la == null or pl == null or la.is_player_rooted() or not la.can_capture_player():
		return
	var to := global_position - pl.center()
	var dist := to.length()
	if dist > LastBossConfig.PORTAL_PULL_RADIUS:
		return
	if dist <= LastBossConfig.PORTAL_CAPTURE_RADIUS:
		if la.capture_player(global_position, LastBossConfig.ROOT_TIME):
			_enter(Step.HOLDING)
			if LastBossConfig.PORTAL_DAMAGE > 0:
				hit_player(LastBossConfig.PORTAL_DAMAGE, -to, 0.0)
		return
	# Makin dekat ke tengah, makin kuat tarikannya. Di tepi masih kalah dari
	# jalan Bara; dekat tengah lebih kuat dari jalan -> harus dash.
	var k := 1.0 - dist / LastBossConfig.PORTAL_PULL_RADIUS
	var edge := LastBossConfig.PORTAL_PULL_EDGE
	var step_len := minf(LastBossConfig.PORTAL_PULL_SPEED * (edge + (1.0 - edge) * k) * dt, dist)
	pl.global_position += to / maxf(dist, 0.001) * step_len


## Ukuran lubang sekarang 0..1.
func _openness() -> float:
	match step:
		Step.OPENING:
			return ease(clampf(_t / LastBossConfig.PORTAL_OPEN_TIME, 0.0, 1.0), 0.4)
		Step.CLOSING:
			return 1.0 - clampf(_t / LastBossConfig.PORTAL_CLOSE_TIME, 0.0, 1.0)
	return 1.0


func _draw() -> void:
	var o := _openness()
	var r := LastBossConfig.PORTAL_RADIUS * o
	var pull := LastBossConfig.PORTAL_PULL_RADIUS
	var purple := Color(0.62, 0.3, 1.0)
	if step == Step.OPENING:
		# Tanda: jangkauan sedotan berkedip pelan sebelum portal aktif.
		var a := 0.15 + 0.35 * o
		draw_arc(Vector2.ZERO, pull, 0.0, TAU, 40, Color(purple, a * 0.6), 1.0)
		draw_circle(Vector2.ZERO, pull * o, Color(0.3, 0.05, 0.5, 0.08))
	elif step == Step.OPEN:
		# Jangkauan sedotan: garis putus-putus berputar ke dalam.
		for i in 12:
			var a0 := _spin * 0.6 + TAU * float(i) / 12.0
			draw_arc(Vector2.ZERO, pull, a0, a0 + 0.28, 4, Color(purple, 0.45), 1.0)
		# Partikel tersedot: titik-titik yang bergerak dari tepi ke tengah.
		for i in 8:
			var f := fposmod(age * 0.9 + float(i) / 8.0, 1.0)
			var ang := TAU * float(i) / 8.0 + _spin * 0.3 + f * 2.0
			var p := Vector2.from_angle(ang) * lerpf(pull, r, f)
			draw_circle(p, 1.0, Color(0.85, 0.7, 1.0, 0.7 * f))
	if r <= 0.3:
		return
	# Lubang: cincin ungu + lengan spiral + inti hitam pekat.
	draw_circle(Vector2.ZERO, r + 3.0, Color(0.35, 0.08, 0.6, 0.45))
	for i in 4:
		var start := _spin + TAU * float(i) / 4.0
		draw_arc(Vector2.ZERO, r + 1.5, start, start + 1.1, 8, Color(0.8, 0.55, 1.0, 0.85), 1.5)
	draw_circle(Vector2.ZERO, r, Color(0.0, 0.0, 0.0, 1.0))
	draw_arc(Vector2.ZERO, r * 0.6, -_spin * 1.4, -_spin * 1.4 + 2.4, 8, Color(0.45, 0.2, 0.75, 0.8), 1.0)
	if step == Step.HOLDING:
		draw_arc(Vector2.ZERO, r + 6.0 + sin(age * 12.0) * 1.5, 0.0, TAU, 24, Color(1.0, 0.85, 1.0, 0.7), 1.0)
