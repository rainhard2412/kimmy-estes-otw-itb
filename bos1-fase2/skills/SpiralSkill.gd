extends Fase2Skill
## PELURU KOTAK — bos melepas kotak putih satu-satu dalam pola SPIRAL, mengisi
## layar dengan peluru yang harus dihindari (dilewati, bukan ditembak).
##
##   WINDUP  bos mengangkat tangan (pose summon), lingkaran tanda di sekelilingnya
##   FIRE    kotak terbang keluar satu per satu, tiap tembakan diputar
##           SPIRAL_TURN radian -> pola spiral melebar. Bentuk B: dua lengan
##           berlawanan sekaligus.
##
## Kotak peluru lenyap sendiri di luar arena. Bisa ditembak, tapi terlalu banyak
## untuk dibersihkan — intinya menghindar.

enum Step { WINDUP, FIRE, DONE }

var step := Step.WINDUP
var _step_t := 0.0
var _fired := 0
var _next := 0.0
var _angle := 0.0


func cubes_needed() -> int:
	# Tidak semua sekaligus: hanya sebagian kecil hidup pada satu waktu.
	return 6


func _shots() -> int:
	return Fase2Config.SPIRAL_SHOTS_B if is_b() else Fase2Config.SPIRAL_SHOTS


func score(brain: Fase2Brain) -> float:
	# Bagus kalau Bara agak jauh (peluru butuh ruang untuk terbaca).
	return 1.2 if not brain.player_close() else 0.7


func _on_start() -> void:
	windup = Fase2Config.SPIRAL_WINDUP
	boss.play_pose(&"summon")
	_angle = aim.angle()


func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.WINDUP:
			if _step_t >= windup:
				step = Step.FIRE
				_step_t = 0.0
		Step.FIRE:
			_next -= dt
			var gap := Fase2Config.SPIRAL_GAP_B if is_b() else Fase2Config.SPIRAL_GAP
			while _next <= 0.0 and _fired < _shots():
				_shoot(_angle)
				if is_b():
					_shoot(_angle + PI)   # lengan kedua, berlawanan
				_angle += Fase2Config.SPIRAL_TURN
				_fired += 1
				_next += gap
			if _fired >= _shots():
				step = Step.DONE
				_step_t = 0.0
		Step.DONE:
			if _step_t >= 0.3:
				finish()


func _shoot(ang: float) -> void:
	var dir := Vector2.from_angle(ang)
	var made := take_cubes(1, head_pos() + dir * 10.0)
	if made.is_empty():
		return
	var c := made[0]
	c.touch_damage = Fase2Config.SPIRAL_DAMAGE
	c.touch_knockback = Fase2Config.SPIRAL_KNOCKBACK
	c.hostile = true
	c.launch(dir * Fase2Config.SPIRAL_SPEED)
	if sfx() != null and _fired % 3 == 0:
		sfx().tick()


func _on_draw(c: CanvasItem) -> void:
	if step != Step.WINDUP:
		return
	var t := windup_ratio()
	BossFx.circle(c, Vector2.ZERO, 26.0, BossFx.COLOR_RANGED, t, false, t)
