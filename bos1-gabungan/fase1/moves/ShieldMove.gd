extends GBossMove
## KREASI: TAMENG. Semua balok yang tersisa dirakit jadi dinding di depan
## kepala, dua lapis, menutupi arah Bara. Selama tameng aktif:
##
##   - damage ke kepala DARI ARAH TAMENG dipotong jadi 15%
##   - menyentuh tameng menyakitkan (pemain tidak bisa menempel ke kepala)
##   - tameng berputar mengikuti Bara, TAPI pelan: pemain yang mengitari
##     dengan cepat (atau dash) bisa menembak kepala dari samping/belakang
##
## Jadi tameng bukan dinding yang tidak ada solusinya: solusinya ada dua —
## pecahkan baloknya, atau berpindah posisi lebih cepat daripada tamengnya
## berputar. Saat marah, tameng diakhiri dengan dorongan (bash).

enum Step { RAISE, HOLD, BASH, DONE }

var step := Step.RAISE
var _step_time := 0.0
## Sudut tameng sekarang (radian).
var _angle := 0.0
var _bash_dir := Vector2.RIGHT
var _bash_done := false


func _init() -> void:
	id = &"shield"
	label = "TAMENG"
	windup = GBossConfig.SHIELD_BASH_WINDUP


## Butuh minimal 4 balok supaya dindingnya berarti.
func blocks_needed() -> int:
	return 4


## Dinding dua lapis yang tebal: sampai SHIELD_BLOCKS balok kalau ada.
func blocks_wanted() -> int:
	return GBossConfig.SHIELD_BLOCKS


## Tameng dipilih kalau bos sedang DITEKAN: banyak damage masuk belakangan,
## atau pemain rajin memecah balok, atau HP sudah menipis. Tidak dipilih kalau
## pemain sedang jauh (tidak ada gunanya menutup diri).
func score(brain: GBossBrain) -> float:
	var s := 0.35
	s += 2.0 * brain.pressure()
	s += 0.9 * brain.block_attack_rate()
	s += 0.8 * (1.0 - brain.hp_ratio())
	if brain.player_far():
		s *= 0.35
	if brain.player_close():
		s *= 1.35
	# Kalau baloknya sudah tinggal sedikit, menutup diri justru membuat semua
	# balok mudah dipecah sekaligus -> bos lebih memilih menyerang.
	if brain.block_ratio() < 0.4:
		s *= 0.5
	return s


func _on_start() -> void:
	_angle = aim.angle()
	for b in live_blocks():
		b.follow_rate = 11.0
		b.max_speed = 500.0
	cue("f1_tameng_blok")


func _on_tick(dt: float) -> void:
	_step_time += dt
	# Tameng memutar mengikuti Bara, tapi lambat (ini celahnya).
	var want := (player_pos() - head_pos()).angle()
	var rate := GBossConfig.SHIELD_TURN_RATE
	if step == Step.BASH:
		rate *= 0.3
	_angle = _rotate_toward(_angle, want, rate * dt)
	_place_wall()

	match step:
		Step.RAISE:
			boss.guard_angle = _angle
			set_hostile(true, GBossConfig.SHIELD_TOUCH_DAMAGE, GBossConfig.SHIELD_TOUCH_KNOCKBACK, 0.8)
			if _step_time >= 0.3:
				_enter(Step.HOLD)
		Step.HOLD:
			boss.guard_angle = _angle
			# Bos mundur pelan menjauhi Bara: terasa seperti bertahan.
			var away := (head_pos() - player_pos())
			if away.length() > 1.0:
				boss.velocity = boss.velocity.move_toward(
					away.normalized() * GBossConfig.MOVE_SPEED * 0.5, GBossConfig.MOVE_ACCEL * dt)
			if _step_time >= GBossConfig.SHIELD_HOLD:
				# Saat marah: tameng diakhiri dorongan. Kalau tidak, selesai.
				if boss.is_enraged():
					_enter(Step.BASH)
					_bash_dir = (player_pos() - head_pos()).normalized()
					cue("f1_tameng_seruduk")
				else:
					_enter(Step.DONE)
		Step.BASH:
			var t := clampf(_step_time / maxf(GBossConfig.SHIELD_BASH_TIME + windup, 0.01), 0.0, 1.0)
			if _step_time < windup:
				# Ancang-ancang dorongan: bos menarik diri sedikit.
				boss.velocity = boss.velocity.move_toward(-_bash_dir * 30.0, 400.0 * dt)
			else:
				boss.guard_angle = _bash_dir.angle()
				boss.velocity = _bash_dir * GBossConfig.SHIELD_BASH_PUSH * 4.0
				set_hostile(true, GBossConfig.SHIELD_BASH_DAMAGE, GBossConfig.SHIELD_TOUCH_KNOCKBACK * 1.4, 0.5)
				if not _bash_done and player_in_circle(head_pos() + _bash_dir * 24.0, 20.0):
					_bash_done = true
					hit_player(GBossConfig.SHIELD_BASH_DAMAGE, _bash_dir, GBossConfig.SHIELD_TOUCH_KNOCKBACK * 1.4)
			if t >= 1.0:
				_enter(Step.DONE)
		Step.DONE:
			boss.guard_angle = NAN
			set_hostile(false)
			finish()


func _enter(s: Step) -> void:
	step = s
	_step_time = 0.0


## Putar `from` menuju `to` maksimal `max_step` radian.
static func _rotate_toward(from: float, to: float, max_step: float) -> float:
	var diff := angle_difference(from, to)
	return from + clampf(diff, -max_step, max_step)


## Susun dinding: balok melengkung di depan kepala, dua lapis.
func _place_wall() -> void:
	var list := live_blocks()
	var n := list.size()
	if n == 0:
		return
	var head := head_pos()
	# Lapis dalam dapat balok lebih banyak (yang langsung menutup kepala).
	var inner := int(ceil(float(n) * 0.6))
	for i in n:
		var b: GBossBlock = list[i]
		var is_inner := i < inner
		var count := inner if is_inner else n - inner
		var idx := i if is_inner else i - inner
		# Sebar dalam busur 150 derajat di depan kepala.
		var spread := 1.3 if is_inner else 1.6
		var t := 0.5 if count <= 1 else float(idx) / float(count - 1)
		var ang := _angle + lerpf(-spread * 0.5, spread * 0.5, t)
		var dist := GBossConfig.SHIELD_RADIUS + (0.0 if is_inner else GBossConfig.SHIELD_LAYER_GAP)
		b.target_position = head + Vector2.from_angle(ang) * dist
		# Balok dihadapkan tegak lurus ke arah luar (seperti perisai).
		b.target_rotation = ang + (PI * 0.5 if GBossArt.block_upright(b.block_shape) else 0.0)


func _on_draw(c: CanvasItem) -> void:
	if step == Step.DONE:
		return
	var r_in := GBossConfig.SHIELD_RADIUS - 6.0
	var r_out := GBossConfig.SHIELD_RADIUS + GBossConfig.SHIELD_LAYER_GAP + 8.0
	# Busur biru = daerah yang damage-nya dipotong. Pemain belajar: tembak dari sisi lain.
	GBossFx.sector(c, Vector2.ZERO, r_in, r_out,
		_angle - GBossConfig.GUARDED_HALF_ANGLE, _angle + GBossConfig.GUARDED_HALF_ANGLE,
		GBossFx.COLOR_SHIELD, 0.8)
	if step == Step.BASH:
		var strength := clampf(_step_time / maxf(windup, 0.01), 0.0, 1.0)
		GBossFx.line(c, Vector2.ZERO, _bash_dir * 60.0, GBossFx.COLOR_MELEE, strength,
			_step_time >= windup, 2.0)
		GBossFx.bang(c, Vector2(0.0, -boss.radius - 9.0), _step_time)
