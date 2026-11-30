extends BossMove
## KREASI: PEDANG. Enam balok dirakit jadi pedang (bilah panjang + palang +
## ujung), diangkat tinggi, lalu DITEBASKAN dalam busur lebar.
##
## Cara menghindar: busurnya digambar sebagai kipas sebelum tebasan. Berdiri
## di luar jangkauan, atau dash menembusnya.
##
## Kenapa balok masih bisa dipecah saat jadi pedang: inilah inti fase 1 —
## pemain bisa memilih "patahkan senjatanya" daripada menghindar terus.

enum Step { FORGE, RAISE, SWING, RECOVER }

const BLADE_SHAPES: Array[StringName] = [&"tall", &"tall", &"tall", &"wide", &"bar", &"cube"]

var step := Step.FORGE
var _step_time := 0.0
## Sudut pangkal pedang sekarang (radian, ruang dunia).
var _angle := 0.0
var _angle_from := 0.0
var _angle_to := 0.0
var _swing_dir := 1.0
var _hit_done := false
## Jarak tiap balok dari kepala (posisinya di sepanjang bilah).
var _offsets: Array[float] = []


func _init() -> void:
	id = &"sword"
	label = "PEDANG"
	windup = BossConfig.SWORD_WINDUP


func blocks_needed() -> int:
	return BossConfig.SWORD_BLOCKS


## Pedang: serangan jarak dekat-menengah. Paling cocok kalau Bara agak dekat
## dan bos masih punya cukup balok untuk merakitnya.
func score(brain: BossBrain) -> float:
	var d := brain.distance()
	# Puncak di jarak ~70px (panjang pedang), turun cepat kalau terlalu jauh.
	var fit := clampf(1.0 - absf(d - 70.0) / 95.0, 0.0, 1.0)
	var s := 0.5 + 1.6 * fit
	# Pemain yang lincah (jarang kena) membuat tebasan lebar lebih berguna
	# daripada hantaman satu titik.
	s *= 1.0 + 0.35 * (1.0 - brain.player_hit_rate())
	# Bos yang sedang ditekan lebih memilih bertahan daripada menebas.
	s *= 1.0 - 0.35 * brain.pressure()
	if brain.enraged():
		s *= 1.25
	return s


func _on_start() -> void:
	step = Step.FORGE
	_step_time = 0.0
	_angle = aim.angle()
	# Balok disusun jadi bilah: tall bertumpuk menjauh dari kepala, wide/bar
	# jadi palang di pangkal, cube jadi ujung.
	var list := live_blocks()
	_offsets.clear()
	var reach := 18.0
	for i in list.size():
		var b: BossBlock = list[i]
		_offsets.append(reach)
		b.follow_rate = 13.0
		b.max_speed = 600.0
		reach += maxf(BossArt.block_length(b.block_shape) * 0.78, 7.0)
	set_hostile(false)
	if sfx() != null:
		sfx().slash()


func _on_tick(dt: float) -> void:
	_step_time += dt
	match step:
		Step.FORGE:
			# Merakit: bilah mengambang di samping kepala, mengikuti Bara.
			_angle = lerp_angle(_angle, aim.angle(), 1.0 - exp(-6.0 * dt))
			_place_blade(_angle, 1.0)
			if _step_time >= windup * 0.45:
				_enter(Step.RAISE)
				# Arah tebasan dipilih SEKALI: searah atau berlawanan jarum jam.
				_swing_dir = 1.0 if rng().randf() < 0.5 else -1.0
		Step.RAISE:
			# Mengangkat: pedang ditarik ke belakang busur, siap menebas.
			# Busur mengikuti bidikan sampai terkunci (BossMove.tick).
			var t := clampf(_step_time / maxf(windup * 0.55, 0.01), 0.0, 1.0)
			_angle_to = aim.angle() + BossConfig.SWORD_ARC * 0.5 * _swing_dir
			_angle_from = aim.angle() - BossConfig.SWORD_ARC * 0.5 * _swing_dir
			_angle = lerp_angle(_angle, _angle_from, 1.0 - exp(-9.0 * dt))
			_place_blade(_angle, 1.0 + 0.1 * t)
			if _step_time >= windup * 0.55:
				_enter(Step.SWING)
				if sfx() != null:
					sfx().slash()
		Step.SWING:
			var t := clampf(_step_time / maxf(BossConfig.SWORD_SWING_TIME, 0.01), 0.0, 1.0)
			# Percepatan di tengah tebasan (terasa berat lalu "wush").
			var e := ease(t, 2.2) if t < 0.5 else 1.0 - ease(1.0 - t, 0.45)
			_angle = lerp_angle(_angle_from, _angle_to, e)
			_place_blade(_angle, 1.0)
			set_hostile(true, BossConfig.SWORD_DAMAGE, BossConfig.SWORD_KNOCKBACK, 0.5)
			_check_blade_hit()
			if t >= 1.0:
				_enter(Step.RECOVER)
				set_hostile(false)
		Step.RECOVER:
			# Pedang melayang turun, lalu dibubarkan.
			_place_blade(_angle, 0.9)
			if _step_time >= BossConfig.SWORD_RECOVER:
				finish()


func _enter(s: Step) -> void:
	step = s
	_step_time = 0.0


## Tempatkan tiap balok di sepanjang bilah pada sudut `ang`.
func _place_blade(ang: float, stretch: float) -> void:
	var list := live_blocks()
	var head := head_pos()
	var dir := Vector2.from_angle(ang)
	for i in list.size():
		var b: BossBlock = list[i]
		var dist: float = _offsets[i] if i < _offsets.size() else 20.0 + i * 8.0
		b.target_position = head + dir * dist * stretch
		# Balok berdiri (tall) dirotasi supaya sumbu panjangnya sejajar bilah.
		b.target_rotation = ang + (PI * 0.5 if not BossArt.block_upright(b.block_shape) else 0.0)


## Tebasan mengenai Bara: diperiksa di sepanjang bilah (bukan hanya sentuhan
## balok), supaya tebasan cepat tidak melewati Bara tanpa terasa.
func _check_blade_hit() -> void:
	if _hit_done:
		return
	var pl: ArenaActor = arena.player_actor() if arena != null and is_instance_valid(arena) else null
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return
	var head := head_pos()
	var reach := _blade_reach()
	var to := pl.center() - head
	if to.length() > reach + pl.radius:
		return
	if absf(angle_difference(to.angle(), _angle)) > 0.45:
		return
	_hit_done = true
	hit_player(BossConfig.SWORD_DAMAGE, to.normalized(), BossConfig.SWORD_KNOCKBACK)
	if arena != null and is_instance_valid(arena):
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SLASH, pl.center(), to.normalized(), 1.2)


func _blade_reach() -> float:
	var r := 20.0
	for v in _offsets:
		r = maxf(r, float(v))
	return r + 8.0


func _on_draw(c: CanvasItem) -> void:
	var reach := _blade_reach()
	match step:
		Step.FORGE:
			# Belum mengancam: hanya garis tipis ke arah bidik.
			BossFx.line(c, Vector2.ZERO, Vector2.from_angle(_angle) * reach,
				BossFx.COLOR_MELEE, 0.3 * windup_ratio())
		Step.RAISE:
			var t := clampf(_step_time / maxf(windup * 0.55, 0.01), 0.0, 1.0)
			# Overlay kepala tidak ikut berputar, jadi sudut dunia = sudut lokal.
			BossFx.sector(c, Vector2.ZERO, 14.0, reach, _arc_start(_angle_from, _angle_to),
				_arc_end(_angle_from, _angle_to), BossFx.COLOR_MELEE, t, aim_locked)
			BossFx.bang(c, Vector2(0.0, -boss.radius - 9.0), _step_time)
		Step.SWING:
			BossFx.sector(c, Vector2.ZERO, 14.0, reach, _arc_start(_angle_from, _angle),
				_arc_end(_angle_from, _angle), BossFx.COLOR_MELEE, 1.0)


## Sektor digambar dari sudut kecil ke besar, lewat jalur terpendek.
func _arc_start(a: float, b: float) -> float:
	return a if angle_difference(a, b) >= 0.0 else b


func _arc_end(a: float, b: float) -> float:
	var s := _arc_start(a, b)
	return s + absf(angle_difference(a, b))
