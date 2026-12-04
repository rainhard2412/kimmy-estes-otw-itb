extends Fase2Skill
## RUDAL KOTAK (hanya Bentuk B) — beberapa kotak putih melayang di sekitar bos,
## mengincar sebentar, lalu meluncur MENGEJAR Bara (homing, tapi beloknya tidak
## tajam: dash ke samping di detik terakhir tetap lolos).
##
##   WINDUP  kotak muncul & berjejer di belakang bos
##   HOVER   tiap kotak mengambang + garis incar ke Bara (terkunci di akhir)
##   LAUNCH  meluncur bergantian, mengejar Bara MISSILE_LIFETIME detik

enum Step { WINDUP, HOVER, LAUNCH, DONE }

var step := Step.WINDUP
var _step_t := 0.0
var _cubes: Array[Fase2Cube] = []
var _launched := 0
var _next := 0.0


func cubes_needed() -> int:
	return _count()


func _count() -> int:
	return Fase2Config.MISSILE_CUBES_B if is_b() else Fase2Config.MISSILE_CUBES


func score(brain: Fase2Brain) -> float:
	# Paling cocok melawan Bara yang jauh atau lincah.
	return 1.0 + (0.6 if brain.player_far() else 0.0) + 0.4 * (1.0 - brain.player_hit_rate())


func _on_start() -> void:
	windup = Fase2Config.MISSILE_WINDUP
	boss.play_pose(&"windup")
	_cubes = take_cubes(_count(), head_pos())
	_place()
	if sfx() != null:
		sfx().tick()


## Kotak berjejer membentuk busur di belakang bos (menjauhi Bara).
func _place() -> void:
	var back := -aim
	var n := _cubes.size()
	for i in n:
		var c := _cubes[i]
		if not is_instance_valid(c) or not c.is_alive():
			continue
		var t := 0.0 if n <= 1 else float(i) / float(n - 1) * 2.0 - 1.0
		var d := back.rotated(t * 1.1)
		c.set_follow(head_pos() + d * 30.0)


func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.WINDUP:
			_place()
			if _step_t >= windup:
				step = Step.HOVER
				_step_t = 0.0
		Step.HOVER:
			_place()
			if _step_t >= Fase2Config.MISSILE_HOVER:
				step = Step.LAUNCH
				_step_t = 0.0
		Step.LAUNCH:
			_next -= dt
			while _next <= 0.0 and _launched < _cubes.size():
				var c := _cubes[_launched]
				if is_instance_valid(c) and c.is_alive():
					var dir := (player_pos() - c.global_position).normalized()
					c.touch_damage = Fase2Config.MISSILE_DAMAGE
					c.touch_knockback = Fase2Config.MISSILE_KNOCKBACK
					c.hostile = true
					c.launch_homing(dir * Fase2Config.MISSILE_SPEED,
						Fase2Config.MISSILE_TURN, Fase2Config.MISSILE_LIFETIME)
					if sfx() != null:
						sfx().dash()
				_launched += 1
				_next += 0.14
			if _launched >= _cubes.size():
				step = Step.DONE
				_step_t = 0.0
		Step.DONE:
			if _step_t >= 0.4:
				finish()


func _on_end() -> void:
	# Kotak yang belum meluncur saat dipotong: lenyap.
	for i in _cubes.size():
		var c := _cubes[i]
		if i >= _launched and is_instance_valid(c) and c.is_alive():
			c.vanish()


## Garis incar dari tiap kotak ke Bara.
func _on_draw(c: CanvasItem) -> void:
	if step == Step.LAUNCH or step == Step.DONE:
		return
	var t := windup_ratio() if step == Step.WINDUP else 1.0
	var locked := step == Step.HOVER
	for cube in _cubes:
		if is_instance_valid(cube) and cube.is_alive():
			var from := cube.global_position - head_pos()
			var to := player_pos() - head_pos()
			BossFx.line(c, from, from + (to - from).limit_length(60.0), BossFx.COLOR_RANGED, t * 0.7, locked)
