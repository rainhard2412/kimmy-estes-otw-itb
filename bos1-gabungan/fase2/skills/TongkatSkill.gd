extends GFase2Skill
## TONGKAT KOTAK — kotak putih menyusun jadi tongkat panjang dari tangan bos,
## lalu diayun menyapu busur ke arah Bara. Ide pemilik: "buat tongkat ngehantam
## lawan".
##
##   WINDUP  kotak berkumpul jadi tongkat, terangkat ke sisi awal busur.
##           Tanda kipas = jangkauan ayunan. Bidikan terkunci di AIM_LOCK_AT.
##   SWING   tongkat menyapu STAFF_SWING_ARC radian; tiap ruas melukai
##   RECOVER tongkat diam sebentar lalu bubar
##
## Pecahkan ruas tongkat = tongkat makin pendek (jangkauan berkurang). Tidak
## membuat bos lumpuh (keputusan pemilik).

enum Step { WINDUP, SWING, RECOVER }

var step := Step.WINDUP
var _step_t := 0.0
var _cubes: Array[GFase2Cube] = []
var _angle := 0.0
var _side := 1.0


func cubes_needed() -> int:
	return GFase2Config.STAFF_CUBES


func score(brain: GFase2Brain) -> float:
	var d := brain.distance()
	var reach := GFase2Config.STAFF_CUBES * GFase2Config.STAFF_SEGMENT
	if d > reach + 30.0:
		return 0.35
	return 1.3


func _on_start() -> void:
	windup = GFase2Config.STAFF_WINDUP * (0.8 if is_b() else 1.0)
	boss.play_pose(&"windup")
	_side = 1.0 if rng().randf() < 0.5 else -1.0
	_cubes = take_cubes(GFase2Config.STAFF_CUBES, head_pos())
	_angle = _start_angle()
	_place(true)


func _start_angle() -> float:
	return aim.angle() - _side * GFase2Config.STAFF_SWING_ARC * 0.5


func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.WINDUP:
			if not aim_locked:
				_angle = _start_angle()
			_place(false)
			if _step_t >= windup:
				step = Step.SWING
				_step_t = 0.0
				boss.play_pose(&"strike")
				for c in _live():
					c.touch_damage = GFase2Config.STAFF_DAMAGE
					c.touch_knockback = GFase2Config.STAFF_KNOCKBACK
					c.hostile = true
				cue("f2_tongkat_ayun")
		Step.SWING:
			var t := clampf(_step_t / GFase2Config.STAFF_SWING_TIME, 0.0, 1.0)
			_angle = _start_angle() + _side * GFase2Config.STAFF_SWING_ARC * ease(t, 0.6)
			_place(false)
			if t >= 1.0:
				step = Step.RECOVER
				_step_t = 0.0
				for c in _live():
					c.hostile = false
		Step.RECOVER:
			_place(false)
			if _step_t >= GFase2Config.STAFF_RECOVER:
				finish()
	if _live().is_empty() and step != Step.RECOVER:
		finish()


## Taruh ruas tongkat berjejer dari kepala ke arah `_angle`.
func _place(snap: bool) -> void:
	var dir := Vector2.from_angle(_angle)
	var i := 0
	for c in _cubes:
		i += 1
		if not is_instance_valid(c) or not c.is_alive():
			continue
		var at := head_pos() + dir * (10.0 + GFase2Config.STAFF_SEGMENT * float(i))
		c.set_follow(at)
		c.rotation = _angle
		if snap:
			c.global_position = head_pos() + dir * 6.0


func _live() -> Array[GFase2Cube]:
	var out: Array[GFase2Cube] = []
	for c in _cubes:
		if is_instance_valid(c) and c.is_alive():
			out.append(c)
	return out


func _on_end() -> void:
	# Tongkat bubar: ruas terlempar sedikit lalu lenyap.
	for c in _live():
		c.hostile = false
		var away := (c.global_position - head_pos()).normalized()
		c.launch(away * 90.0)
		var t := c.create_tween()
		t.tween_interval(0.35)
		t.tween_callback(c.vanish)


func _on_draw(c: CanvasItem) -> void:
	if step != Step.WINDUP:
		return
	var reach := 10.0 + GFase2Config.STAFF_SEGMENT * float(_live().size()) + GFase2Art.CUBE_HALF
	var a0 := _start_angle()
	var a1 := a0 + _side * GFase2Config.STAFF_SWING_ARC
	GBossFx.sector(c, Vector2.ZERO, 8.0, reach, minf(a0, a1), maxf(a0, a1),
		GBossFx.COLOR_MELEE, windup_ratio(), aim_locked)
