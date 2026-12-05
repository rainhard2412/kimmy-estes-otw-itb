class_name LastBossChaseStrike
extends Node2D
## SATU SERANGAN di lorong kabur (fase 3). Menutup satu/beberapa LAJUR.
##
##   TELEGRAPH  tanda bahaya di lajur yang akan kena (belum melukai).
##              Lamanya = LANE_TELEGRAPH, cukup untuk pindah lajur.
##   STRIKE     berbahaya: laser menyala penuh / aura meledak / sapuan melintas
##   FADE       memudar, tidak melukai lagi
##
## Tiga bentuk (Kind di LastBossChase):
##   LASER  pita tegak sepanjang lajur, dari atas ke bawah layar
##   AURA   cakram ledakan di satu titik pada lajur (aura_blast.gdshader)
##   WALL   DINDING BERLUBANG yang datang dari depan dan menyapu ke bawah
##          melewati Bara: lajur yang tertutup = dinding, sisanya = lubang.
##          Bara harus sudah berada di lubang saat dinding lewat.
##
## Catatan desain: dinding bergerak (bukan diam di satu ketinggian), karena di
## mode lajur Bara tidak bisa menghindar ke atas/bawah — yang bisa diubah hanya
## LAJUR. Jadi setiap serangan harus ditentukan oleh lajur, bukan ketinggian.
##
## Semua visual dari shader (amora_laser / danger_zone / aura_blast).

enum Step { TELEGRAPH, STRIKE, FADE }

## Panjang pita laser tegak (px) — lebih panjang dari layar supaya tak terlihat ujungnya.
const BEAM_LENGTH := 620.0
## Setengah lebar laser tegak yang melukai (px).
const BEAM_HALF_WIDTH := 16.0
## Setengah tebal dinding yang melukai (px).
const WALL_HALF_HEIGHT := 13.0
## Dari sejauh ini di depan Bara dinding mulai datang (px).
const WALL_START_AHEAD := 230.0
## Kecepatan dinding mendekat RELATIF Bara (px/dtk). Ditambah kecepatan lorong.
const WALL_CLOSE_SPEED := 170.0
const FADE_TIME := 0.3

var chase: LastBossChase = null
var kind := 0
## Lajur yang tertutup serangan ini.
var lanes: Array = []
var telegraph := 0.95

var step := Step.TELEGRAPH
var _t := 0.0
var finished := false
var _hit_done := false
## Node ber-shader: tanda bahaya & sinar per lajur.
var _marks: Array[ColorRect] = []
var _beams: Array[ColorRect] = []
var _aura: ColorRect = null
## Pusat aura (dunia); y-nya dikunci ke Bara tiap frame (lihat _follow_player).
var _aura_at := Vector2.ZERO
## DINDING: potongan dinding per lajur yang tertutup, dan ketinggiannya (dunia).
var _wall_y := 0.0
var _wall_marks: Array[ColorRect] = []
var _wall_beams: Array[ColorRect] = []


static func make(chase_node: LastBossChase, kind_value: int, lanes_value: Array,
		telegraph_value: float) -> LastBossChaseStrike:
	var s := LastBossChaseStrike.new()
	s.chase = chase_node
	s.kind = kind_value
	s.lanes = lanes_value.duplicate()
	s.telegraph = telegraph_value
	return s


func _ready() -> void:
	z_index = 20
	match kind:
		LastBossChase.Kind.LASER:
			_build_lasers()
		LastBossChase.Kind.AURA:
			_build_aura()
		LastBossChase.Kind.WALL:
			_build_wall()
	set_physics_process(true)


func _player() -> ArenaActor:
	if chase == null or not is_instance_valid(chase):
		return null
	return chase._player()


## Tinggi y tempat serangan dipasang: sedikit di atas Bara supaya terlihat
## datang dari depan (Bara berlari ke atas).
func _anchor_y() -> float:
	var pl := _player()
	return pl.center().y if pl != null else global_position.y


func _build_lasers() -> void:
	for i: int in lanes:
		var x := chase.lane_x(i)
		var mark := LastBossShade.zone_band(BEAM_LENGTH, BEAM_HALF_WIDTH * 2.4,
			Color(1.0, 0.3, 0.5), 1)
		mark.rotation = PI * 0.5   # pita tegak
		LastBossShade.place(mark, Vector2(x, _anchor_y()))
		add_child(mark)
		_marks.append(mark)
		var beam := LastBossShade.laser(BEAM_LENGTH, BEAM_HALF_WIDTH * 3.2, 2)
		beam.rotation = PI * 0.5
		# Pangkal di atas layar, memanjang ke BAWAH (rotasi +90 derajat).
		LastBossShade.place_laser(beam, Vector2(x, _anchor_y() - BEAM_LENGTH * 0.5))
		LastBossShade.set_param(beam, "width", (BEAM_HALF_WIDTH * 2.0) / (BEAM_HALF_WIDTH * 3.2))
		LastBossShade.set_param(beam, "charge", 0.0)
		LastBossShade.set_param(beam, "seed", float(i) * 1.7)
		add_child(beam)
		_beams.append(beam)


func _build_aura() -> void:
	var i: int = lanes[0]
	var r := LastBossConfig.LANE_GAP * 1.15
	var at := Vector2(chase.lane_x(i), _anchor_y())
	var mark := LastBossShade.zone_circle(r, Color(1.0, 0.45, 0.2), 1)
	LastBossShade.place(mark, at)
	add_child(mark)
	_marks.append(mark)
	_aura = LastBossShade.aura_blast(r, float(i) * 2.3, 2)
	LastBossShade.set_param(_aura, "kill_ratio", 0.62)
	LastBossShade.place(_aura, at)
	_aura.visible = false
	add_child(_aura)
	_aura_at = at


## Dinding: satu potongan per lajur tertutup. Tanda bahaya (garis tipis) muncul
## di lajur itu sepanjang jalur Bara, lalu dinding laser datang dari depan.
func _build_wall() -> void:
	var pl := _player()
	_wall_y = (pl.global_position.y if pl != null else 0.0) - WALL_START_AHEAD
	var seg_w := LastBossConfig.LANE_GAP * 0.92
	for i: int in lanes:
		var x := chase.lane_x(i)
		# Tanda: pita tegak pucat di lajur (lajur ini akan dilewati dinding).
		var mark := LastBossShade.zone_band(BEAM_LENGTH * 0.7, seg_w, Color(0.65, 0.5, 1.0), 1)
		mark.rotation = PI * 0.5
		LastBossShade.place(mark, Vector2(x, _anchor_y() - 60.0))
		LastBossShade.set_param(mark, "intensity", 0.8)
		add_child(mark)
		_wall_marks.append(mark)
		# Potongan dinding: laser pendek mendatar selebar satu lajur.
		var beam := LastBossShade.laser(seg_w, WALL_HALF_HEIGHT * 3.4, 2)
		LastBossShade.place_laser(beam, Vector2(x - seg_w * 0.5, _wall_y))
		LastBossShade.set_param(beam, "width", (WALL_HALF_HEIGHT * 2.0) / (WALL_HALF_HEIGHT * 3.4))
		LastBossShade.set_param(beam, "charge", 0.0)
		LastBossShade.set_param(beam, "seed", float(i) * 2.9)
		add_child(beam)
		_wall_beams.append(beam)


func _physics_process(delta: float) -> void:
	if finished or chase == null or not is_instance_valid(chase):
		return
	_t += delta
	_follow_player()
	match step:
		Step.TELEGRAPH:
			var c := clampf(_t / maxf(telegraph, 0.01), 0.0, 1.0)
			_set_marks(c)
			if _t >= telegraph:
				_enter(Step.STRIKE)
				_begin_strike()
		Step.STRIKE:
			_tick_strike()
			if _t >= strike_time():
				_enter(Step.FADE)
		Step.FADE:
			var k := 1.0 - clampf(_t / FADE_TIME, 0.0, 1.0)
			_set_beam_charge(k)
			if _aura != null:
				LastBossShade.set_param(_aura, "progress",
					clampf(0.55 + 0.45 * (1.0 - k), 0.0, 1.0))
			if _t >= FADE_TIME:
				finished = true
				queue_free()


## LASER & AURA mengikuti KETINGGIAN Bara. Bara naik 140-220 px/dtk, jadi
## serangan yang dipasang di satu ketinggian sudah tertinggal jauh di belakang
## sebelum tandanya habis (auranya bahkan tidak terlihat lagi — terbukti di foto
## 33_lorong_aura_serang). Yang menentukan bahaya memang LAJUR (x), bukan
## ketinggian, jadi y-nya dikunci ke Bara. DINDING dikecualikan: ketinggian
## justru inti serangannya.
func _follow_player() -> void:
	if kind == LastBossChase.Kind.WALL:
		return
	var pl := _player()
	if pl == null:
		return
	var y := pl.center().y
	for m in _marks:
		LastBossShade.place_y(m, y)
	for n in _beams.size():
		# Laser tegak: pangkal di atas layar, ujung jauh di bawah Bara.
		LastBossShade.place_laser(_beams[n],
			Vector2(chase.lane_x(int(lanes[n])), y - BEAM_LENGTH * 0.5))
	if _aura != null:
		_aura_at.y = y
		LastBossShade.place(_aura, _aura_at)


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


func _set_marks(c: float) -> void:
	for m in _marks:
		LastBossShade.set_param(m, "charge", c)
	for m in _wall_marks:
		LastBossShade.set_param(m, "charge", c)
	# Dinding mulai terlihat samar sejak tanda (datang dari kejauhan).
	for b in _wall_beams:
		LastBossShade.set_param(b, "charge", c * 0.35)


func _begin_strike() -> void:
	# Tanda hilang, serangan menyala.
	for m in _marks:
		m.visible = false
	for m in _wall_marks:
		m.visible = false
	if _aura != null:
		_aura.visible = true
		LastBossShade.set_param(_aura, "progress", 0.0)
	_set_beam_charge(1.0)
	var s := chase.arena.sfx() if chase.arena != null else null
	if s != null:
		s.ult()
	if chase.arena != null and is_instance_valid(chase.arena):
		chase.arena.shake_screen(5.0, 0.25)


func _set_beam_charge(c: float) -> void:
	for b in _beams:
		LastBossShade.set_param(b, "charge", c)
	for b in _wall_beams:
		LastBossShade.set_param(b, "charge", c)


## Lama dinding berbahaya: waktu yang dibutuhkan untuk menyapu dari depan Bara
## sampai lewat di belakangnya.
func strike_time() -> float:
	if kind == LastBossChase.Kind.WALL:
		return (WALL_START_AHEAD + 60.0) / WALL_CLOSE_SPEED
	return LastBossConfig.LANE_STRIKE


func _tick_strike() -> void:
	if _aura != null:
		LastBossShade.set_param(_aura, "progress", clampf(_t / LastBossConfig.LANE_STRIKE, 0.0, 1.0))
	if kind == LastBossChase.Kind.WALL:
		# Dinding mendekat: relatif Bara ia turun WALL_CLOSE_SPEED px/dtk. Bara
		# sendiri naik scroll_speed, jadi di dunia dinding naik lebih lambat.
		var pl0 := _player()
		var speed := chase.scroll_speed() - WALL_CLOSE_SPEED
		_wall_y -= speed * get_physics_process_delta_time()
		for b in _wall_beams:
			LastBossShade.place_y(b, _wall_y)
		if pl0 != null and _wall_y > pl0.global_position.y + 60.0:
			_t = strike_time()   # sudah lewat: selesai
	if _hit_done:
		return
	var pl := _player()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return
	if not _hits(pl):
		return
	_hit_done = true
	var dir := Vector2.DOWN
	if chase.arena != null and is_instance_valid(chase.arena):
		chase.arena.on_enemy_projectile_hit(LastBossConfig.LANE_DAMAGE, dir,
			LastBossConfig.LANE_KNOCKBACK)
		ArenaFx.spawn(chase.arena.fx_layer(), ArenaFx.Kind.HURT, pl.center(), dir, 1.4)


## Serangan ini mengenai Bara sekarang?
func _hits(pl: ArenaActor) -> bool:
	match kind:
		LastBossChase.Kind.LASER:
			for i: int in lanes:
				if absf(pl.center().x - chase.lane_x(i)) <= BEAM_HALF_WIDTH + pl.radius:
					return true
		LastBossChase.Kind.AURA:
			if _aura != null:
				var r := LastBossConfig.LANE_GAP * 1.15 * 0.62
				return pl.center().distance_to(_aura_at) <= r + pl.radius
		LastBossChase.Kind.WALL:
			if absf(pl.center().y - _wall_y) > WALL_HALF_HEIGHT + pl.radius:
				return false
			for i: int in lanes:
				if absf(pl.center().x - chase.lane_x(i)) <= LastBossConfig.LANE_GAP * 0.46:
					return true
	return false
