extends GBossMove
## KREASI: KAPAK. Lima balok dirakit jadi kapak (gagang tall + mata kapak dari
## wide/bar), diangkat tinggi di atas Bara, lalu DIHANTAMKAN ke satu titik.
## Saat mendarat ada gelombang kejut melingkar.
##
## Beda rasa dengan pedang: lebih lambat, lebih jelas tandanya (lingkaran di
## lantai), tapi damage-nya paling besar. Mengajari pemain "jangan diam".

enum Step { FORGE, LIFT, SLAM, RECOVER }

var step := Step.FORGE
var _step_time := 0.0
## Titik hantam (terkunci saat ancang-ancang terkunci).
var _target := Vector2.ZERO
var _hit_done := false
var _shock_done := false
## Kapak berada di antara kepala dan titik hantam; 0 = di kepala, 1 = di titik.
var _reach_t := 0.0


func _init() -> void:
	id = &"axe"
	label = "KAPAK"
	windup = GBossConfig.AXE_WINDUP


func blocks_needed() -> int:
	return GBossConfig.AXE_BLOCKS


## Kapak cocok kalau Bara diam di jarak menengah, atau sering kena (= lambat
## menghindar). Kurang cocok kalau Bara menempel (terlalu dekat untuk diayun).
func score(brain: GBossBrain) -> float:
	var d := brain.distance()
	var fit := clampf(1.0 - absf(d - 95.0) / 90.0, 0.0, 1.0)
	var s := 0.35 + 1.4 * fit
	s *= 1.0 + 0.6 * brain.player_hit_rate()
	if brain.player_close():
		s *= 0.45
	if brain.enraged():
		s *= 1.2
	return s


func _on_start() -> void:
	if boss.is_enraged():
		windup *= GBossConfig.ENRAGE_WINDUP_MULT
	_target = player_pos()
	for b in live_blocks():
		b.follow_rate = 12.0
		b.max_speed = 650.0
	set_hostile(false)


func _on_tick(dt: float) -> void:
	_step_time += dt
	if not aim_locked:
		# Titik hantam mengikuti Bara, sedikit tertinggal (bisa "dipancing").
		_target = _target.lerp(player_pos(), 1.0 - exp(-5.0 * dt))
	match step:
		Step.FORGE:
			_reach_t = 0.25
			_place_axe(-0.6, 0.0)
			if _step_time >= windup * 0.35:
				_enter(Step.LIFT)
		Step.LIFT:
			# Diangkat: kapak naik tinggi di atas titik hantam, bergetar.
			var t := clampf(_step_time / maxf(windup * 0.65, 0.01), 0.0, 1.0)
			_reach_t = lerpf(0.25, 0.85, ease(t, 0.5))
			_place_axe(-1.4 * t - 0.6, t * 1.5)
			if _step_time >= windup * 0.65:
				_enter(Step.SLAM)
				cue("f1_pedang_ancang", 0.65)
		Step.SLAM:
			var t := clampf(_step_time / maxf(GBossConfig.AXE_SLAM_TIME, 0.01), 0.0, 1.0)
			_reach_t = lerpf(0.85, 1.0, t)
			_place_axe(lerpf(-2.0, 0.35, ease(t, 2.4)), 0.0)
			set_hostile(true, GBossConfig.AXE_DAMAGE, GBossConfig.AXE_KNOCKBACK, 0.6)
			if t >= 0.7 and not _hit_done:
				_hit_done = true
				_land()
			if t >= 1.0:
				_enter(Step.RECOVER)
				set_hostile(false)
		Step.RECOVER:
			# Kapak tertancap sebentar — celah bagus untuk memecah baloknya.
			_place_axe(0.35, 0.0)
			if _step_time >= GBossConfig.AXE_RECOVER:
				finish()


func _enter(s: Step) -> void:
	step = s
	_step_time = 0.0


## Susun kapak: gagang dari kepala menuju titik, mata kapak di ujungnya.
## `swing` = sudut ayunan tambahan (negatif = terangkat), `shake` = getar.
func _place_axe(swing: float, shake: float) -> void:
	var list := live_blocks()
	if list.is_empty():
		return
	var head := head_pos()
	var to := _target - head
	var base_dir := to.normalized() if to.length() > 1.0 else aim
	# Ayunan: kapak berputar di sekitar kepala, lalu turun ke titik.
	var dir := base_dir.rotated(swing * 0.5)
	var tip := head + dir * maxf(to.length() * _reach_t, 30.0)
	var jitter := Vector2(rng().randf_range(-shake, shake), rng().randf_range(-shake, shake))
	var n := list.size()
	for i in n:
		var b: GBossBlock = list[i]
		var t := float(i + 1) / float(n)
		if i < n - 2:
			# Gagang: berderet di garis kepala -> ujung.
			b.target_position = head.lerp(tip, t * 0.85) + jitter
			b.target_rotation = dir.angle() + (0.0 if GBossArt.block_upright(b.block_shape) else PI * 0.5) - PI * 0.5
		else:
			# Mata kapak: dua balok terakhir melebar di kiri-kanan ujung.
			var side := dir.orthogonal() * (8.0 if i == n - 1 else -8.0)
			b.target_position = tip + side + jitter
			b.target_rotation = dir.angle()


## Kapak mendarat: damage langsung di mata kapak + gelombang kejut.
func _land() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	cue("f1_kapak_hantam")
	cue("f1_kapak_gelombang", 1.0, -3.0)
	if arena.has_method("shake_screen"):
		arena.call("shake_screen", 4.0, 0.25)
	GBossFx.shock(arena.fx_layer(), _target, GBossConfig.AXE_SHOCK_RADIUS, GBossFx.COLOR_AREA)
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.BOOM, _target, Vector2.UP, 0.9)
	var pl: ArenaActor = arena.player_actor()
	if pl == null:
		return
	var d := pl.center().distance_to(_target)
	var dir := (pl.center() - _target)
	dir = dir.normalized() if dir.length() > 0.1 else Vector2.RIGHT
	if d <= GBossConfig.AXE_HIT_RADIUS + pl.radius:
		hit_player(GBossConfig.AXE_DAMAGE, dir, GBossConfig.AXE_KNOCKBACK)
	elif d <= GBossConfig.AXE_SHOCK_RADIUS + pl.radius:
		hit_player(GBossConfig.AXE_SHOCK_DAMAGE, dir, GBossConfig.AXE_KNOCKBACK * 0.5)


func _on_draw(c: CanvasItem) -> void:
	var local := _target - head_pos()
	match step:
		Step.FORGE, Step.LIFT:
			var t := windup_ratio()
			GBossFx.circle(c, local, GBossConfig.AXE_SHOCK_RADIUS, GBossFx.COLOR_AREA, t * 0.7, false, t)
			GBossFx.circle(c, local, GBossConfig.AXE_HIT_RADIUS, GBossFx.COLOR_MELEE, t, aim_locked, t)
			if step == Step.LIFT:
				GBossFx.bang(c, Vector2(0.0, -boss.radius - 9.0), _step_time)
		Step.SLAM:
			GBossFx.circle(c, local, GBossConfig.AXE_HIT_RADIUS, GBossFx.COLOR_MELEE, 1.0, true, 1.0)
