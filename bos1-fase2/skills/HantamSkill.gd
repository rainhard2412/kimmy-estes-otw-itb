extends Fase2Skill
## HANTAM — tangan menghantam ke arah Bara + gelombang kejut di titik hantam.
## Pose: 03 -> 04 (Bentuk A, satu tangan), 12 -> 13 (Bentuk B, lebih cepat &
## lebih sakit). Tidak pakai kotak putih.
##
##   WINDUP  bos condong ke belakang, titik hantam (lingkaran) mengikuti Bara
##           lalu TERKUNCI di AIM_LOCK_AT
##   STRIKE  hantam: kena langsung (HIT_RADIUS) + gelombang kejut (SHOCK_RADIUS)
##   RECOVER jeda, bos terbuka

enum Step { WINDUP, STRIKE, RECOVER }

var step := Step.WINDUP
var _step_t := 0.0
var _point := Vector2.ZERO


func score(brain: Fase2Brain) -> float:
	# Senjata jarak menengah: paling cocok kalau Bara tidak terlalu jauh.
	var d := brain.distance()
	if d > Fase2Config.HANTAM_REACH + 60.0:
		return 0.4
	return 1.4 if d < Fase2Config.HANTAM_REACH else 1.0


func _on_start() -> void:
	windup = Fase2Config.HANTAM_WINDUP_B if is_b() else Fase2Config.HANTAM_WINDUP
	if boss.is_desperate():
		windup *= 0.8
	boss.play_pose(&"windup")
	_point = _target_point()


func _target_point() -> Vector2:
	var to := player_pos() - head_pos()
	var reach := minf(to.length(), Fase2Config.HANTAM_REACH)
	return head_pos() + aim * reach


func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.WINDUP:
			if not aim_locked:
				_point = _target_point()
			if _step_t >= windup:
				step = Step.STRIKE
				_step_t = 0.0
				boss.play_pose(&"strike")
				_slam()
		Step.STRIKE:
			if _step_t >= Fase2Config.HANTAM_STRIKE:
				step = Step.RECOVER
				_step_t = 0.0
		Step.RECOVER:
			if _step_t >= Fase2Config.HANTAM_RECOVER:
				finish()


func _slam() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var dmg := Fase2Config.HANTAM_DAMAGE_B if is_b() else Fase2Config.HANTAM_DAMAGE
	var dir := (_point - head_pos()).normalized() if _point != head_pos() else aim
	if player_in_circle(_point, Fase2Config.HANTAM_HIT_RADIUS):
		hit_player(dmg, dir, Fase2Config.HANTAM_KNOCKBACK)
	elif player_in_circle(_point, Fase2Config.HANTAM_SHOCK_RADIUS):
		hit_player(Fase2Config.HANTAM_SHOCK_DAMAGE, (player_pos() - _point).normalized(),
			Fase2Config.HANTAM_KNOCKBACK * 0.6)
	var col := Color(0.8, 0.55, 1.0) if is_b() else BossFx.COLOR_MELEE
	BossFx.shock(arena.fx_layer(), _point, Fase2Config.HANTAM_SHOCK_RADIUS, col)
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.BOOM, _point, Vector2.UP, 1.0, 0.4, col)
	if arena.has_method("shake_screen"):
		arena.call("shake_screen", 4.0, 0.25)
	if sfx() != null:
		sfx().death()


func _on_draw(c: CanvasItem) -> void:
	if step != Step.WINDUP:
		return
	var local := _point - head_pos()
	var t := windup_ratio()
	BossFx.line(c, Vector2.ZERO, local, BossFx.COLOR_MELEE, t * 0.6, aim_locked)
	BossFx.circle(c, local, Fase2Config.HANTAM_SHOCK_RADIUS, BossFx.COLOR_AREA, t * 0.5, aim_locked)
	BossFx.circle(c, local, Fase2Config.HANTAM_HIT_RADIUS, BossFx.COLOR_MELEE, t, aim_locked, t)
