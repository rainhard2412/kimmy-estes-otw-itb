extends GFase2Skill
## MEMANGGIL — bos mengangkat kedua tangan (pose 05 / 14), lalu kroco lahir.
## Bentuk A: banteng & gurita. Bentuk B: + chimera, dan lebih banyak.
## Maksimal GFase2Config.MINION_MAX kroco hidup sekaligus.
##
## AMBUSH: sebagian kroco (MINION_AMBUSH_CHANCE) lahir LANGSUNG dekat Bara dan
## LANGSUNG menyerang tanpa jeda diam — serangan bisa datang tiba-tiba. Yang
## lain lahir agak jauh dan menyerang dengan ritme biasa.

enum Step { WINDUP, RECOVER }

var step := Step.WINDUP
var _step_t := 0.0
var _spots: Array[Vector2] = []
var _ambush: Array[bool] = []


func score(brain: GFase2Brain) -> float:
	var room := GFase2Config.MINION_MAX - boss.living_minions().size()
	if room <= 0:
		return 0.0
	# Lebih suka memanggil kalau kroco sedikit dan Bara jaga jarak.
	return 0.7 + 0.25 * float(room) + (0.4 if brain.player_far() else 0.0)


func _on_start() -> void:
	windup = GFase2Config.SUMMON_WINDUP * (0.8 if is_b() else 1.0)
	boss.play_pose(&"summon")
	cue("f2_summon_panggil")
	var room := GFase2Config.MINION_MAX - boss.living_minions().size()
	var want := GFase2Config.MINION_SUMMON_B if is_b() else GFase2Config.MINION_SUMMON
	var n := mini(want, room)
	var r := rng()
	var pc := player_pos()
	for i in n:
		var amb := r.randf() < GFase2Config.MINION_AMBUSH_CHANCE
		var dist := GFase2Config.MINION_AMBUSH_DIST if amb else r.randf_range(85.0, 115.0)
		var p := pc + Vector2.from_angle(r.randf() * TAU) * dist
		p.x = clampf(p.x, 20.0, ArenaConfig.ARENA_SIZE.x - 20.0)
		p.y = clampf(p.y, 34.0, ArenaConfig.ARENA_SIZE.y - 20.0)
		_spots.append(p)
		_ambush.append(amb)


func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.WINDUP:
			if _step_t >= windup:
				var types := GFase2Config.MINION_TYPES_B if is_b() else GFase2Config.MINION_TYPES_A
				for i in _spots.size():
					var kind: StringName = types[rng().randi() % types.size()]
					boss.spawn_minion(kind, _spots[i], _ambush[i])
				step = Step.RECOVER
				_step_t = 0.0
		Step.RECOVER:
			if _step_t >= GFase2Config.SUMMON_RECOVER:
				finish()


## Tanda: lingkaran ungu tempat kroco lahir (ambush = merah, lebih kecil & cepat
## berkedip, supaya pemain tahu "yang ini langsung nyerang").
func _on_draw(c: CanvasItem) -> void:
	if step != Step.WINDUP:
		return
	var t := windup_ratio()
	for i in _spots.size():
		var col := GBossFx.COLOR_MELEE if _ambush[i] else Color(0.8, 0.5, 1.0)
		GBossFx.circle(c, _spots[i] - head_pos(), 14.0, col, t, _ambush[i] and t > 0.6, t)
