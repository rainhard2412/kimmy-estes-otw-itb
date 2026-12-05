extends GFase2Skill
## KURUNGAN KOTAK — kotak putih membungkus Bara dalam cincin yang MENYEMPIT
## sambil berputar, lalu menutup. Ide pemilik: "balok keluar ngebungkus player".
##
##   WINDUP  kotak terbang dari bos ke posisi cincin di sekeliling Bara
##   HOLD    cincin berputar & menyempit; ada SATU CELAH (hijau) yang ikut
##           berputar. Pemain harus keluar lewat celah sebelum menutup.
##           Menyentuh dinding kotak = kena.
##   CLOSE   kotak melesat ke pusat (tertutup) lalu bubar
##
## Pusat kurungan menyusul Bara pelan (CAGE_FOLLOW): lari lurus = lolos, diam =
## terjepit. Memecah 1-2 kotak dinding juga membuat celah sendiri.

enum Step { WINDUP, HOLD, CLOSE }

var step := Step.WINDUP
var _step_t := 0.0
var _cubes: Array[GFase2Cube] = []
var _center := Vector2.ZERO
var _spin := 0.0
var _gap_angle := 0.0
var _n := 0


func cubes_needed() -> int:
	return _count()


func _count() -> int:
	return GFase2Config.CAGE_CUBES_B if is_b() else GFase2Config.CAGE_CUBES


func _gap_arc() -> float:
	return GFase2Config.CAGE_GAP_ARC_B if is_b() else GFase2Config.CAGE_GAP_ARC


func score(brain: GFase2Brain) -> float:
	# Bagus melawan Bara yang jaga jarak atau terlalu lincah.
	var s := 1.0
	if brain.player_far():
		s += 0.5
	s += 0.5 * (1.0 - brain.player_hit_rate())
	return s


func _on_start() -> void:
	windup = GFase2Config.CAGE_WINDUP
	boss.play_pose(&"summon")
	_center = player_pos()
	_gap_angle = rng().randf() * TAU
	_spin = 0.0
	_cubes = take_cubes(_count(), head_pos())
	_n = _cubes.size()
	for c in _cubes:
		c.aimable = false
	_place(GFase2Config.CAGE_RADIUS_START)
	cue("f2_kurungan_putar")


## Sudut slot ke-i: dinding kotak dibagi rata di luar celah.
func _slot_angle(i: int) -> float:
	var arc := TAU - _gap_arc()
	var t := (float(i) + 0.5) / float(maxi(_n, 1))
	return _gap_angle + _gap_arc() * 0.5 + arc * t + _spin


func _place(r: float) -> void:
	var i := 0
	for c in _cubes:
		if is_instance_valid(c) and c.is_alive():
			c.set_follow(_center + Vector2.from_angle(_slot_angle(i)) * r)
		i += 1


func _radius() -> float:
	var t := clampf(_step_t / GFase2Config.CAGE_HOLD, 0.0, 1.0)
	return lerpf(GFase2Config.CAGE_RADIUS_START, GFase2Config.CAGE_RADIUS_END, ease(t, 0.7))


func _on_tick(dt: float) -> void:
	_step_t += dt
	# Pusat menyusul Bara pelan.
	_center = _center.lerp(player_pos(), 1.0 - exp(-GFase2Config.CAGE_FOLLOW * dt))
	match step:
		Step.WINDUP:
			_place(GFase2Config.CAGE_RADIUS_START)
			if _step_t >= windup:
				step = Step.HOLD
				_step_t = 0.0
				for c in _live():
					c.aimable = true
					c.touch_damage = GFase2Config.CAGE_DAMAGE
					c.touch_knockback = GFase2Config.CAGE_KNOCKBACK
					c.hostile = true
		Step.HOLD:
			_spin += GFase2Config.CAGE_SPIN * dt * (1.3 if is_b() else 1.0)
			_place(_radius())
			if _step_t >= GFase2Config.CAGE_HOLD:
				step = Step.CLOSE
				_step_t = 0.0
				cue("f2_kurungan_tutup")
		Step.CLOSE:
			_place(lerpf(GFase2Config.CAGE_RADIUS_END, 0.0, clampf(_step_t / 0.22, 0.0, 1.0)))
			if _step_t >= 0.32:
				if arena != null and is_instance_valid(arena):
					GBossFx.shock(arena.fx_layer(), _center, GFase2Config.CAGE_RADIUS_END, Color(1, 1, 1))
				finish()
	if _live().is_empty():
		finish()


func _live() -> Array[GFase2Cube]:
	var out: Array[GFase2Cube] = []
	for c in _cubes:
		if is_instance_valid(c) and c.is_alive():
			out.append(c)
	return out


func _on_end() -> void:
	for c in _live():
		c.hostile = false
		var away := (c.global_position - _center).normalized()
		c.launch(away * 110.0)
		var t := c.create_tween()
		t.tween_interval(0.3)
		t.tween_callback(c.vanish)


## Tanda: lingkaran tujuan + busur celah hijau.
func _on_draw(c: CanvasItem) -> void:
	if step == Step.CLOSE:
		return
	var local := _center - head_pos()
	var r := GFase2Config.CAGE_RADIUS_START if step == Step.WINDUP else _radius()
	var t := windup_ratio() if step == Step.WINDUP else 1.0
	GBossFx.circle(c, local, r, GBossFx.COLOR_AREA, t * 0.7, step == Step.HOLD)
	var a0 := _gap_angle + _spin - _gap_arc() * 0.5
	var a1 := _gap_angle + _spin + _gap_arc() * 0.5
	c.draw_arc(local, r, a0, a1, 12, Color(0.45, 1.0, 0.5, 0.95), 3.0)
