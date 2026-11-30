extends BossMove
## KREASI: GASING. Balok berputar rapat mengelilingi kepala seperti gergaji,
## lalu kepala MENYERUDUK Bara 2x (3x saat marah). Tiap seruduk didahului garis
## tanda yang terkunci, persis seperti Kapak di gelombang biasa.
##
## Ini satu-satunya kreasi di mana kepala sendiri datang mendekat: berbahaya,
## tapi juga kesempatan — kepala ada di jarak dekat dan tidak bertameng.
## Pemain berani bisa menendang (skill 1) gigi gasingnya saat bos berhenti.

enum Step { SPIN_UP, AIM, CHARGE, PAUSE, DONE }

var step := Step.SPIN_UP
var _step_time := 0.0
var _spin := 0.0
var _charges_left := BossConfig.SAW_CHARGES
var _dir := Vector2.RIGHT
var _charged := 0.0


func _init() -> void:
	id = &"saw"
	label = "GASING"
	windup = BossConfig.SAW_WINDUP


func blocks_needed() -> int:
	return 4


func blocks_wanted() -> int:
	return 8


## Gasing untuk jarak menengah-dekat, dan saat bos MARAH (paling agresif).
## Kurang dipilih saat bos ditekan (menyeruduk sambil terluka itu nekat).
func score(brain: BossBrain) -> float:
	var d := brain.distance()
	var s := 0.4 + clampf(1.0 - absf(d - 110.0) / 120.0, 0.0, 1.0) * 1.2
	s *= 1.0 - 0.4 * brain.pressure()
	if brain.enraged():
		s *= 1.6
	return s


func _on_start() -> void:
	_charges_left = BossConfig.SAW_CHARGES_ENRAGED if boss.is_enraged() else BossConfig.SAW_CHARGES
	if boss.is_enraged():
		windup *= BossConfig.ENRAGE_WINDUP_MULT
	for b in live_blocks():
		b.follow_rate = 16.0
		b.max_speed = 700.0
	set_hostile(true, BossConfig.SAW_DAMAGE, BossConfig.SAW_KNOCKBACK, BossConfig.SAW_TOUCH_COOLDOWN)
	if sfx() != null:
		sfx().spawn()


func _on_tick(dt: float) -> void:
	_step_time += dt
	var speed_up := 1.0 if step != Step.SPIN_UP else clampf(_step_time / 0.5, 0.2, 1.0)
	_spin += BossConfig.SAW_SPIN * speed_up * dt
	_place_teeth()

	match step:
		Step.SPIN_UP:
			boss.velocity = boss.velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
			if _step_time >= 0.5:
				_begin_aim()
		Step.AIM:
			# Bidik mengikuti Bara sampai terkunci, lalu diam sebentar.
			var t := _step_time / maxf(windup, 0.01)
			if t < BossConfig.AIM_LOCK_AT:
				_dir = aim_to_player()
			boss.velocity = boss.velocity.lerp(-_dir * 12.0, 1.0 - exp(-6.0 * dt))
			if _step_time >= windup:
				_enter(Step.CHARGE)
				_charged = 0.0
				if sfx() != null:
					sfx().dash()
		Step.CHARGE:
			boss.velocity = _dir * BossConfig.SAW_CHARGE_SPEED
			_charged += BossConfig.SAW_CHARGE_SPEED * dt
			_check_ram()
			if _charged >= BossConfig.SAW_CHARGE_MAX or _hit_wall():
				boss.velocity *= 0.2
				_charges_left -= 1
				_enter(Step.PAUSE if _charges_left > 0 else Step.DONE)
				if arena != null and is_instance_valid(arena):
					BossFx.shock(arena.fx_layer(), head_pos(), 26.0, BossFx.COLOR_MELEE)
		Step.PAUSE:
			boss.velocity = boss.velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			if _step_time >= BossConfig.SAW_PAUSE:
				_begin_aim()
		Step.DONE:
			boss.velocity = boss.velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
			if _step_time >= BossConfig.SAW_RECOVER:
				set_hostile(false)
				finish()


func _begin_aim() -> void:
	_enter(Step.AIM)
	_dir = aim_to_player()


func _enter(s: Step) -> void:
	step = s
	_step_time = 0.0


func _hit_wall() -> bool:
	var size := ArenaConfig.ARENA_SIZE
	var p := head_pos()
	var m := boss.radius + 10.0
	return p.x <= m or p.y <= m + 14.0 or p.x >= size.x - m or p.y >= size.y - m


## Gigi gasing: balok rapat berputar di sekitar kepala.
func _place_teeth() -> void:
	var list := live_blocks()
	var n := list.size()
	var head := head_pos()
	for i in n:
		var b: BossBlock = list[i]
		var ang := _spin + TAU * float(i) / float(maxi(n, 1))
		b.target_position = head + Vector2.from_angle(ang) * BossConfig.SAW_RADIUS
		b.target_rotation = ang


## Saat menyeruduk, kepala yang menabrak Bara juga menyakiti (bukan hanya gigi).
func _check_ram() -> void:
	if step == Step.CHARGE and player_in_circle(head_pos(), boss.radius):
		hit_player(BossConfig.SAW_DAMAGE, _dir, BossConfig.SAW_KNOCKBACK)


func _on_draw(c: CanvasItem) -> void:
	if step == Step.AIM:
		var t := clampf(_step_time / maxf(windup, 0.01), 0.0, 1.0)
		var locked := t >= BossConfig.AIM_LOCK_AT
		BossFx.line(c, Vector2.ZERO, _dir * BossConfig.SAW_CHARGE_MAX, BossFx.COLOR_MELEE, t, locked, 2.0)
		BossFx.bang(c, Vector2(0.0, -boss.radius - 9.0), _step_time)
