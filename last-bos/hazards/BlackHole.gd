class_name LastBossBlackHole
extends LastBossHazard
## SKILL LUBANG HITAM: lubang hitam yang MENEKUK MAP di sekitarnya (lensa
## gravitasi, seperti lubang hitam sungguhan), menembakkan LASER PINK tebal ke
## arah Bara beberapa kali, menarik Bara pelan, lalu runtuh dan MELEDAK putih.
##
##   OPENING   lubang membuka: tekukan ruang menguat, sprite pusaran membesar
##   AIM       garis bidik pink tipis mengikuti Bara, lalu TERKUNCI & berkedip
##   FIRE      laser pink tebal (BERBAHAYA) + JUMPSCARE (layar gelap sekejap)
##   COLLAPSE  cincin jangkauan ledakan berkedip
##   BLAST     ledakan putih (BERBAHAYA), lalu hilang
##
## Cara menghindar: geser menyamping saat garis bidik terkunci; jauhi lubang
## sebelum meledak. Tarikan lebih lemah dari Bara.
##
## KINERJA (5 Des 2026, pemilik: "blackhole ngelag"). Versi lama menggambar
## ulang poligon korona 28 titik + busur + lingkaran lewat `_draw` TIAP FRAME
## untuk tiap lubang (2-3 sekaligus). Sekarang badan lubang = SATU sprite
## (asset/LastBoss/efekSerangan/portalblackhole.png) yang cukup DIPUTAR, dan
## tekukan ruang dikerjakan GPU oleh satu pass lensa bersama untuk semua lubang
## (LastBossScreenFx). `_draw` tinggal garis bidik / laser / cincin runtuh yang
## murah, dan HANYA digambar ulang saat tahapnya memang berubah-ubah.

enum Step { OPENING, AIM, FIRE, COLLAPSE, BLAST }

const COLOR_CORONA_HOT := Color(0.85, 0.45, 1.0)
const COLOR_PINK := Color(1.0, 0.35, 0.8)
const COLOR_PINK_CORE := Color(1.0, 0.9, 0.97)

## Sprite pusaran hitam (latar transparan, 4096 px). Diperkecil jauh, jadi
## pakai mipmap supaya tidak berkedip.
const BODY_TEX := preload("res://asset/LastBoss/efekSerangan/portalblackhole.png")
## Lebar sprite pusaran di layar = BH_RADIUS x ini.
const BODY_SIZE_MULT := 4.2
## Jangkauan tekukan ruang = BH_RADIUS x ini (px dunia).
const LENS_RADIUS_MULT := 6.0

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
var _body: Sprite2D = null


static func make(at: Vector2, shot_count: int, start_delay := 0.0) -> LastBossBlackHole:
	var h := LastBossBlackHole.new()
	h.position = at
	h.shots = maxi(shot_count, 1)
	h.delay = start_delay
	h._spin = randf() * TAU
	return h


func _ready() -> void:
	z_index = 11
	_body = Sprite2D.new()
	_body.texture = BODY_TEX
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_body.z_index = -1   # di bawah garis bidik / laser
	_body.scale = Vector2.ZERO
	# Pusaran hitam: TIDAK ikut glow (self_modulate serangan dipasang bos ke node
	# ini; sprite anak memakai modulate biasa <= 1 supaya tetap hitam pekat).
	_body.use_parent_material = false
	add_child(_body)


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


## LastBossHazard memanggil queue_redraw() tiap frame. Di sini dibatasi: `_draw`
## hanya berisi hal yang memang berubah per frame (bidik, laser, runtuh,
## ledakan). Saat OPENING / menunggu `delay`, tidak ada yang perlu digambar.
func _needs_draw() -> bool:
	if delay > 0.0:
		return false
	return step != Step.OPENING


func _physics_process(delta: float) -> void:
	if _gone:
		return
	var dt := delta
	if arena != null and is_instance_valid(arena):
		dt *= arena.time_scale
	age += dt
	_tick(dt)
	if _needs_draw():
		queue_redraw()


func _tick(dt: float) -> void:
	_spin += dt * 1.8
	_update_body()
	if delay > 0.0:
		delay -= dt
		return
	_t += dt
	_pull(dt)
	_bend()
	match step:
		Step.OPENING:
			if _t >= LastBossConfig.BH_OPEN:
				_begin_aim()
		Step.AIM:
			# Ikuti Bara, lalu kunci (pemain melihat ke mana laser akan lewat).
			if _t < LastBossConfig.BH_AIM - LastBossConfig.BH_AIM_LOCK:
				_track()
			if _t >= LastBossConfig.BH_AIM:
				_fire()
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


## Laser menembak: JUMPSCARE — layar tiba-tiba gelap sekejap, lalu langsung
## balik normal tepat saat sinarnya terlihat (permintaan pemilik).
func _fire() -> void:
	_enter(Step.FIRE)
	_hit_done = false
	if sfx() != null:
		sfx().slash()
	var la := last_arena()
	if la != null:
		la.jumpscare(LastBossConfig.BH_JUMPSCARE_DARK, LastBossConfig.BH_JUMPSCARE_FADE)
		la.shake_screen(3.5, 0.18)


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


## Minta arena MENEKUK MAP di sekitar lubang ini (satu pass GPU untuk semua
## lubang, lihat LastBossScreenFx).
func _bend() -> void:
	var la := last_arena()
	if la == null:
		return
	var s := _openness()
	if s <= 0.01:
		return
	# Saat runtuh, tekukan sedikit menguat (ruang "tertarik" sebelum meledak).
	if step == Step.COLLAPSE:
		s *= 1.0 + 0.35 * clampf(_t / LastBossConfig.BH_COLLAPSE, 0.0, 1.0)
	la.bend_space(global_position, LastBossConfig.BH_RADIUS * LENS_RADIUS_MULT, clampf(s, 0.0, 1.0))


## Sprite pusaran: membesar saat membuka, berputar, menyusut saat runtuh.
func _update_body() -> void:
	if _body == null:
		return
	var o := _openness()
	var want := LastBossConfig.BH_RADIUS * BODY_SIZE_MULT * 2.0
	var k := want / float(maxi(BODY_TEX.get_width(), 1))
	var wob := 1.0 + 0.04 * sin(age * 9.0)
	if step == Step.COLLAPSE:
		# Bergetar keras sebelum meledak.
		wob += 0.08 * sin(age * 60.0)
	_body.scale = Vector2.ONE * k * o * wob
	_body.rotation = -_spin
	_body.visible = o > 0.01


func _blast() -> void:
	if _blast_done:
		return
	_blast_done = true
	if _body != null:
		_body.visible = false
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
			return 1.0 - 0.45 * clampf(_t / LastBossConfig.BH_COLLAPSE, 0.0, 1.0)
		Step.BLAST:
			return 0.0
	return 1.0


func _draw() -> void:
	if delay > 0.0:
		return
	match step:
		Step.AIM:
			_draw_aim()
		Step.FIRE:
			_draw_laser()
		Step.COLLAPSE:
			var k := clampf(_t / LastBossConfig.BH_COLLAPSE, 0.0, 1.0)
			var blink := 1.0 if int(_t * 20.0) % 2 == 0 else 0.45
			draw_arc(Vector2.ZERO, LastBossConfig.BH_BLAST_RADIUS, 0.0, TAU, 32,
				Color(1.0, 0.85, 1.0, (0.4 + 0.5 * k) * blink), 1.5)
		Step.BLAST:
			var f := 1.0 - clampf(_t / 0.35, 0.0, 1.0)
			var br := LastBossConfig.BH_BLAST_RADIUS * (0.7 + 0.5 * (1.0 - f))
			draw_circle(Vector2.ZERO, br, Color(0.85, 0.75, 1.0, 0.45 * f))
			draw_circle(Vector2.ZERO, br * 0.6, Color(1.0, 1.0, 1.0, 0.85 * f))
			_star(Vector2.ZERO, br * 1.3, 0.0, Color(1.0, 1.0, 1.0, 0.7 * f), 0.12)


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
