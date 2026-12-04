extends Fase2Skill
## BARISAN KOTAK — dinding kotak putih berjejer di satu sisi Bara, lalu meluncur
## menyapu melewatinya. Ada SATU CELAH di barisan: pemain harus lari ke celah itu
## atau memecah satu kotak untuk membuat celah sendiri.
##
##   WINDUP  kotak berbaris tegak lurus arah sapuan; garis jalur sapuan tampak
##   SWEEP   barisan meluncur lurus; kotak lenyap sendiri di luar arena
##
## Di Bentuk B barisan lebih panjang dan lebih cepat.

enum Step { WINDUP, SWEEP }

var step := Step.WINDUP
var _step_t := 0.0
var _cubes: Array[Fase2Cube] = []
var _dir := Vector2.RIGHT
var _line_at := Vector2.ZERO
var _gap_index := 0
## Jumlah slot barisan (termasuk slot celah yang kosong).
var _slots := 0


func cubes_needed() -> int:
	return _count() - 1   # satu slot sengaja kosong (celah)


func _count() -> int:
	return Fase2Config.SWEEP_CUBES_B if is_b() else Fase2Config.SWEEP_CUBES


func score(brain: Fase2Brain) -> float:
	# Bagus melawan Bara yang lincah (jarang kena): memaksa memilih celah.
	return 0.9 + 0.6 * (1.0 - brain.player_hit_rate())


func _on_start() -> void:
	windup = Fase2Config.SWEEP_WINDUP * (0.8 if is_b() else 1.0)
	boss.play_pose(&"summon")
	var r := rng()
	# Sapuan dari salah satu dari 4 arah, barisannya 120px dari Bara.
	var dirs := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
	_dir = dirs[r.randi() % dirs.size()]
	_line_at = player_pos() - _dir * 120.0
	_slots = _count()
	_gap_index = r.randi_range(1, _slots - 2)
	# Kotak hanya diambil untuk slot yang TERPAKAI: slot celah sengaja dibiarkan
	# kosong, jadi tidak ada kotak yang dibuang sia-sia dari stok.
	for i in _slots:
		if i == _gap_index:
			continue
		var made := take_cubes(1, head_pos())
		if made.is_empty():
			break   # stok habis
		var c := made[0]
		c.set_follow(_slot(i))
		_cubes.append(c)
	if sfx() != null:
		sfx().tick()


func _slot(i: int) -> Vector2:
	var side := _dir.orthogonal()
	var off := (float(i) - float(_slots - 1) * 0.5) * Fase2Config.SWEEP_GAP * 0.5
	return _line_at + side * off




func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.WINDUP:
			if _step_t >= windup:
				step = Step.SWEEP
				_step_t = 0.0
				var spd := Fase2Config.SWEEP_SPEED_B if is_b() else Fase2Config.SWEEP_SPEED
				for c in _live():
					c.touch_damage = Fase2Config.SWEEP_DAMAGE
					c.touch_knockback = Fase2Config.SWEEP_KNOCKBACK
					c.hostile = true
					c.launch(_dir * spd)
				if sfx() != null:
					sfx().dash()
		Step.SWEEP:
			if _live().is_empty() or _step_t > 6.0:
				finish()


func _live() -> Array[Fase2Cube]:
	var out: Array[Fase2Cube] = []
	for c in _cubes:
		if is_instance_valid(c) and c.is_alive():
			out.append(c)
	return out


func _on_end() -> void:
	if step == Step.WINDUP:
		for c in _live():
			c.vanish()


## Garis jalur sapuan + penanda celah (hijau = aman di sini).
func _on_draw(c: CanvasItem) -> void:
	if step != Step.WINDUP:
		return
	var t := windup_ratio()
	var side := _dir.orthogonal()
	var half := float(_slots) * Fase2Config.SWEEP_GAP * 0.25
	var base := _line_at - head_pos()
	var reach := _dir * 260.0
	BossFx.line(c, base - side * half, base - side * half + reach, BossFx.COLOR_AREA, t * 0.6)
	BossFx.line(c, base + side * half, base + side * half + reach, BossFx.COLOR_AREA, t * 0.6)
	var gap := _slot(_gap_index) - head_pos()
	BossFx.line(c, gap, gap + reach, Color(0.5, 1.0, 0.55), t)
