class_name LastBossBigEye
extends LastBossHazard
## SKILL MATA RAKSASA: mata besar memenuhi layar (gaya video RISE ASPIRANT
## 5:02 — pupil spiral, kelopak membuka). Pupil MENGIKUTI Bara; lingkaran bidik
## membuntuti dengan kecepatan terbatas, lalu TERKUNCI dan sorot meledak di
## titik itu.
##
##   OPENING  kelopak membuka, pupil berputar
##   TRACK    bidik membuntuti Bara (lebih lambat dari Bara)
##   LOCK     bidik berhenti & berkedip — lari keluar sekarang!
##   BLAST    sorot meledak: damage + serpihan merah ke segala arah
##   CLOSING  kelopak menutup
##
## Cara menghindar: terus bergerak supaya bidik tertinggal, lalu lari/dash
## keluar lingkaran saat terkunci.

enum Step { OPENING, TRACK, LOCK, BLAST, CLOSING }

const COLOR_SCLERA := Color(0.97, 0.94, 0.98)
const COLOR_IRIS := Color(0.75, 0.1, 0.25)
const COLOR_PUPIL := Color(0.05, 0.0, 0.04)
const COLOR_LID := Color(0.06, 0.02, 0.08)
const COLOR_MARK := Color(1.0, 0.25, 0.3)

var step := Step.OPENING
## Pusat mata (tengah arena/kamera) — diisi bos.
var eye_at := Vector2.ZERO
## Berapa kali menatap (satu tatapan = TRACK -> LOCK -> BLAST).
var stares := LastBossConfig.BIGEYE_STARES
var track_time := LastBossConfig.BIGEYE_TRACK

var _t := 0.0
var _aim := Vector2.ZERO
var _spin := 0.0
var _stare_done := 0
var _blast_done := false
var _shards_done := false


static func make(at: Vector2, stare_count: int, track_seconds: float) -> LastBossBigEye:
	var e := LastBossBigEye.new()
	e.eye_at = at
	e.stares = maxi(stare_count, 1)
	e.track_time = maxf(track_seconds, 0.2)
	return e


func _ready() -> void:
	z_index = -2   # di belakang Bara: mata jadi latar yang menatap
	position = Vector2.ZERO
	_aim = eye_at


## Titik bidik sekarang (untuk tes).
func aim_point() -> Vector2:
	return _aim


## Sedang mengunci atau meledak (berbahaya segera)?
func is_locked() -> bool:
	return step == Step.LOCK or step == Step.BLAST


## Sudah menatap berapa kali.
func stares_done() -> int:
	return _stare_done


func _tick(dt: float) -> void:
	_t += dt
	_spin += dt * 1.6
	match step:
		Step.OPENING:
			if _t >= LastBossConfig.BIGEYE_OPEN:
				_begin_track()
		Step.TRACK:
			_follow(dt)
			if _t >= track_time:
				step = Step.LOCK
				_t = 0.0
				if sfx() != null:
					sfx().tick()
		Step.LOCK:
			if _t >= LastBossConfig.BIGEYE_LOCK:
				step = Step.BLAST
				_t = 0.0
				_blast()
		Step.BLAST:
			if _t >= 0.3:
				_stare_done += 1
				if _stare_done >= stares:
					step = Step.CLOSING
					_t = 0.0
				else:
					_begin_track()
		Step.CLOSING:
			if _t >= LastBossConfig.BIGEYE_CLOSE:
				fizzle(0.05)


func _begin_track() -> void:
	step = Step.TRACK
	_t = 0.0
	_blast_done = false
	_shards_done = false
	# Bidik mulai dari posisi Bara saat ini, lalu tertinggal saat dia bergerak.
	var pl := player()
	if pl != null:
		_aim = pl.center()


## Bidik mengejar Bara LEBIH CEPAT dari jalan biasa, jadi lari lurus tidak
## melepaskannya. Tapi bidik tidak bisa mengikuti Bara yang sedang DASH (kebal),
## jadi dash = lolos. Itu yang memaksa pemain memakai dash, bukan jalan.
func _follow(dt: float) -> void:
	var pl := player()
	if pl == null:
		return
	# Sedang dash/kebal: bidik kehilangan jejak (tetap di tempat terakhir).
	if pl.is_invulnerable():
		return
	_aim = _aim.move_toward(pl.center(), LastBossConfig.BIGEYE_TRACK_SPEED * dt)


func _blast() -> void:
	if _blast_done:
		return
	_blast_done = true
	if sfx() != null:
		sfx().hit()
	var la := last_arena()
	if la != null:
		la.shake_screen(4.0, 0.25)
	var layer := fx_layer()
	if layer != null:
		ArenaFx.spawn(layer, ArenaFx.Kind.BOOM, _aim, Vector2.UP, 1.6, 0.0, Color(1.0, 0.3, 0.35))
		ArenaFx.ring(layer, _aim, LastBossConfig.BIGEYE_BLAST_RADIUS, Color(1.0, 0.4, 0.45), 0.4)
	var pl := hittable_player()
	if pl != null and pl.center().distance_to(_aim) <= LastBossConfig.BIGEYE_BLAST_RADIUS + pl.radius:
		var dir := (pl.center() - _aim)
		if dir.length_squared() < 0.001:
			dir = Vector2.UP
		hit_player(LastBossConfig.BIGEYE_DAMAGE, dir.normalized(), LastBossConfig.BIGEYE_KNOCKBACK)
	_spawn_shards()


## Serpihan merah menyebar dari titik ledakan (dipakai sebagai bola mata kecil).
func _spawn_shards() -> void:
	if _shards_done or boss == null or not is_instance_valid(boss):
		return
	_shards_done = true
	var n := LastBossConfig.BIGEYE_SHARDS
	for i in n:
		var ang := TAU * float(i) / float(n) + randf() * 0.3
		var sh := LastBossShard.make(_aim, Vector2.from_angle(ang), LastBossConfig.BIGEYE_SHARD_SPEED)
		boss.spawn_hazard(sh)


## Seberapa terbuka kelopak sekarang (0 = tertutup, 1 = terbuka penuh).
func _openness() -> float:
	if step == Step.OPENING:
		return ease(clampf(_t / LastBossConfig.BIGEYE_OPEN, 0.0, 1.0), 0.4)
	if step == Step.CLOSING:
		return 1.0 - clampf(_t / LastBossConfig.BIGEYE_CLOSE, 0.0, 1.0)
	return 1.0


func _draw() -> void:
	var o := _openness()
	if o <= 0.01:
		return
	var sz := LastBossConfig.BIGEYE_SIZE
	var half := sz * 0.5
	var c := eye_at
	# Bentuk mata (lensa): dua busur atas & bawah, tingginya ikut kelopak.
	var h := half.y * o
	var lens := PackedVector2Array()
	var n := 30
	for i in n + 1:
		var f := float(i) / float(n)
		var x := lerpf(-half.x, half.x, f)
		var k := sin(f * PI)
		lens.append(c + Vector2(x, -h * k))
	for i in n + 1:
		var f := 1.0 - float(i) / float(n)
		var x := lerpf(-half.x, half.x, f)
		var k := sin(f * PI)
		lens.append(c + Vector2(x, h * k))
	draw_colored_polygon(lens, Color(COLOR_SCLERA, 0.3))
	draw_polyline(lens, Color(COLOR_MARK, 0.75), 2.0)

	# Iris + pupil spiral, mengarah ke titik bidik.
	var look := (_aim - c).limit_length(minf(half.x, half.y) * 0.55 * o)
	var ic := c + look
	var ir := minf(half.y * o, 34.0)
	if ir > 1.0:
		draw_circle(ic, ir, Color(COLOR_IRIS, 0.78))
		draw_circle(ic, ir * 0.55, Color(COLOR_PUPIL, 0.92))
		# Spiral di pupil (ciri khas video).
		var arms := 3
		for arm in arms:
			var pts := PackedVector2Array()
			var steps := 22
			for i in steps:
				var f := float(i) / float(steps)
				var ang := _spin + TAU * float(arm) / float(arms) + f * 5.0
				pts.append(ic + Vector2.from_angle(ang) * (ir * 0.92 * (1.0 - f)))
			if pts.size() > 1:
				draw_polyline(pts, Color(1.0, 0.75, 0.8, 0.35), 1.0)
		# Kilap kecil.
		draw_circle(ic + Vector2(-ir * 0.3, -ir * 0.35), ir * 0.16, Color(1.0, 1.0, 1.0, 0.6))

	# Kelopak gelap menutupi sisa layar atas & bawah.
	if o < 1.0:
		var lid := (1.0 - o) * half.y
		draw_rect(Rect2(c + Vector2(-half.x, -half.y), Vector2(sz.x, lid)), Color(COLOR_LID, 0.75))
		draw_rect(Rect2(c + Vector2(-half.x, half.y - lid), Vector2(sz.x, lid)), Color(COLOR_LID, 0.75))

	_draw_aim()


## Lingkaran bidik di titik sorot.
func _draw_aim() -> void:
	if step != Step.TRACK and step != Step.LOCK and step != Step.BLAST:
		return
	var r := LastBossConfig.BIGEYE_BLAST_RADIUS
	if step == Step.BLAST:
		var f := 1.0 - clampf(_t / 0.3, 0.0, 1.0)
		draw_circle(_aim, r * (1.0 + (1.0 - f) * 1.2), Color(1.0, 0.4, 0.4, 0.5 * f))
		draw_circle(_aim, r * 0.5 * f, Color(1.0, 1.0, 1.0, f))
		return
	var blink := 1.0
	var alpha := 0.55
	if step == Step.TRACK:
		# Cincin hitung mundur menyempit ke lingkaran bidik: saat hampir bertemu,
		# itu aba-aba untuk bersiap DASH.
		var k := clampf(_t / maxf(track_time, 0.01), 0.0, 1.0)
		var ring_r := lerpf(r + 44.0, r, k)
		draw_arc(_aim, ring_r, 0.0, TAU, 32, Color(COLOR_MARK, 0.5), 1.0)
	if step == Step.LOCK:
		# Terkunci: berkedip cepat = meledak sebentar lagi. DASH SEKARANG.
		blink = 1.0 if int(_t * 24.0) % 2 == 0 else 0.4
		alpha = 0.95
	draw_arc(_aim, r, 0.0, TAU, 28, Color(COLOR_MARK, alpha * blink), 1.0)
	draw_circle(_aim, r, Color(COLOR_MARK, 0.08 * blink))
	# Palang bidik.
	for k in 4:
		var d := Vector2.from_angle(TAU * float(k) / 4.0 + (0.0 if step == Step.LOCK else _spin * 0.5))
		draw_line(_aim + d * (r - 5.0), _aim + d * (r + 3.0), Color(COLOR_MARK, alpha * blink), 1.0)
