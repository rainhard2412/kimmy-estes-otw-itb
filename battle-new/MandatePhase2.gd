class_name MandatePhase2
extends Node2D
## FASE 2 Mandate of Heaven: dimulai begitu HP-nya habis pertama kali (lihat
## ArenaEnemy._die()). Node ini mengambil alih seluruh tampilan & perilaku bos;
## siklus retakan/mata fase 1 TIDAK dipakai lagi.
##
## Siklus: GANTI DIMENSI -> serangan -> GANTI DIMENSI -> serangan berikutnya ...
## Urutan serangan tetap: EDGEBALL -> DASH -> BARRAGE -> ulang.
##
## GANTI DIMENSI (sama persis setiap kali, termasuk yang pertama):
##   kaca pecah + gambar phase2intro muncul -> Bara ditarik ke pusatnya TANPA
##   kendali (tween, menembus tabrakan) -> kamera zoom + layar hitam -> latar
##   diganti saat gelap -> layar terang lagi, dimensi KOSONG sebentar -> serangan.
##   Selama itu: semua bahaya fase 2 dibuang, Bara KEBAL, bos tidak bisa dilukai.
##
## Bisa dilukai kapan pun gambarnya ada di layar (termasuk saat di "latar" dan
## saat menerjang), kecuali selama ganti dimensi. Semua angka: MANDATE_P2_* di
## ArenaConfig. Tanpa aset baru: latar = shader (MandateDimension), kedalaman =
## skala + kegelapan, "pecah" = MandateGlass + frame 5 mini-fractures.

enum Attack { EDGEBALL, DASH, BARRAGE }
enum Step { SHIFT, EMPTY, ATTACK }

## Urutan serangan (tetap).
const ORDER := [Attack.EDGEBALL, Attack.DASH, Attack.BARRAGE]

var arena: BattleArena = null
var boss: ArenaEnemy = null
## Serangan yang sedang / akan dijalankan.
var attack: Attack = Attack.EDGEBALL
var step := Step.SHIFT
## Latar dimensi (shader). Dibuat saat fase 2 dimulai.
var dimension: MandateDimension = null
## true = sedang ganti dimensi (bos kebal, Bara kebal & tanpa kendali).
var shifting := false

var _t := 0.0
var _order_index := 0
var _rng := RandomNumberGenerator.new()

# --- tampilan
var _sprite := Sprite2D.new()
var _inverted := false

# --- edgeball
var _orbs: Array[Sprite2D] = []
var _projectiles: Array[MandateP2Projectile] = []
var _spawned := 0
var _to_spawn := 0
var _spawn_timer := 0.0

# --- dash
var _dash_index := 0
var _dash_from := Vector2.ZERO
var _dash_to := Vector2.ZERO
var _dash_dir := Vector2.RIGHT
var _dash_hit := false
var _dash_running := false
## true = dash ini sudah menghantam ujungnya; diam sampai dash berikutnya dimulai.
var _dash_waiting := false
var _lane := Node2D.new()
var _lane_alpha := 0.0

# --- barrage
var _barrage: MandateP2Barrage = null


## Mulai fase 2. Dipasang sebagai anak `boss_node` supaya ikut hidup-matinya.
static func start(arena_node: BattleArena, boss_node: ArenaEnemy) -> MandatePhase2:
	var p := MandatePhase2.new()
	p.arena = arena_node
	p.boss = boss_node
	boss_node.add_child(p)
	return p


func _ready() -> void:
	_rng.randomize()
	top_level = true   # posisi sendiri di dunia, tidak ikut transform bos
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.z_index = 6
	add_child(_sprite)
	_lane.z_index = 2
	_lane.top_level = true   # lajur diam di dunia; node ini ikut gambar yang menerjang
	_lane.visible = false
	_lane.draw.connect(_draw_lane)
	add_child(_lane)
	if arena != null and is_instance_valid(arena):
		dimension = MandateDimension.start(arena)
		arena.enter_empty_dimension()   # asteroid dibuang, angkasa disembunyikan
	_show(ArenaArt.MANDATE_P2_INTRO, ArenaConfig.MANDATE_P2_INTRO_SIZE)
	_begin_shift(true)


# ------------------------------------------------------------------ dipanggil bos tiap frame

## Majukan fase 2 `dt` detik (waktu dunia). Dipanggil ArenaEnemy._process_mandate.
func advance(dt: float, pl: ArenaActor) -> void:
	if shifting:
		return   # seluruh urutan ganti dimensi jalan sebagai coroutine (_run_shift)
	_t += dt
	match step:
		Step.EMPTY:
			if _t >= ArenaConfig.MANDATE_P2_EMPTY_TIME:
				_start_attack()
		Step.ATTACK:
			match attack:
				Attack.EDGEBALL:
					_step_edgeball(dt, pl)
				Attack.DASH:
					_step_dash(dt, pl)
				Attack.BARRAGE:
					_step_barrage(dt, pl)
		Step.SHIFT:
			pass


## Titik badan yang bisa dipukul, TERDEKAT ke `ref`. Saat edgeball ada dua bola;
## selain itu satu titik di gambarnya. Dipakai ArenaEnemy.center().
func nearest_hit_point(ref: Vector2) -> Vector2:
	if attack == Attack.EDGEBALL and step == Step.ATTACK:
		var best := global_position
		var best_d := INF
		for o in _orbs:
			if o != null and is_instance_valid(o):
				var d := o.global_position.distance_to(ref)
				if d < best_d:
					best_d = d
					best = o.global_position
		return best
	return global_position


## Radius badan yang dipakai serangan Bara SEKARANG (ikut skala gambar).
func current_radius() -> float:
	match attack:
		Attack.EDGEBALL:
			return ArenaConfig.MANDATE_P2_ORB_RADIUS
		Attack.DASH:
			return ArenaConfig.MANDATE_P2_DASH_SIZE * 0.5 * 0.45
		_:
			return ArenaConfig.MANDATE_P2_BODY_RADIUS * ArenaConfig.MANDATE_P2_BACK_SCALE


## Bisa dilukai sekarang? (tidak selama ganti dimensi)
func is_hittable() -> bool:
	return not shifting and step == Step.ATTACK


# ------------------------------------------------------------------ ganti dimensi

func _begin_shift(first: bool) -> void:
	shifting = true
	step = Step.SHIFT
	_clear_hazards()
	_run_shift(first)


## Satu ritual ganti dimensi penuh. Coroutine: ditunggu lewat `shifting`.
func _run_shift(_first: bool) -> void:
	var a := arena
	if a == null or not is_instance_valid(a):
		shifting = false
		return
	# Wujud pecah: di tengah arena, supaya tarikan Bara selalu ke tempat yang sama.
	global_position = ArenaConfig.ARENA_SIZE * 0.5
	_inverted = false
	if dimension != null and is_instance_valid(dimension):
		dimension.set_inverted(false)
	_show(ArenaArt.MANDATE_P2_INTRO, ArenaConfig.MANDATE_P2_INTRO_SIZE)
	MandateGlass.burst(a, global_position)
	a.shake_screen(4.0, 0.3)

	# Bara ditarik ke pusat: kendali dicabut, kebal, posisi ditween (menembus
	# tabrakan). Tidak ada cara keluar — itu memang maunya.
	var pl := a.player_actor() as ArenaPlayer
	if pl != null and is_instance_valid(pl) and pl.is_alive():
		pl.controls_locked = true
		pl.grant_invuln(ArenaConfig.MANDATE_P2_PULL_TIME + ArenaConfig.MANDATE_P2_BLACK_IN
			+ ArenaConfig.MANDATE_P2_BLACK_HOLD + ArenaConfig.MANDATE_P2_BLACK_OUT
			+ ArenaConfig.MANDATE_P2_EMPTY_TIME + 0.2)
		var want := global_position - ArenaActor.CENTER_OFFSET
		var pull := a.create_tween()
		pull.tween_property(pl, "global_position", want, ArenaConfig.MANDATE_P2_PULL_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		await pull.finished
	else:
		await a.get_tree().create_timer(ArenaConfig.MANDATE_P2_PULL_TIME).timeout
	if not is_inside_tree() or a == null or not is_instance_valid(a):
		return

	# Sampai di pusat: kamera zoom + layar hitam. Latar diganti saat gelap penuh.
	a.zoom_camera(ArenaConfig.MANDATE_P2_ZOOM, ArenaConfig.MANDATE_P2_BLACK_IN)
	var black := a.fade_black(ArenaConfig.MANDATE_P2_BLACK_IN,
		ArenaConfig.MANDATE_P2_BLACK_HOLD, ArenaConfig.MANDATE_P2_BLACK_OUT)
	await a.get_tree().create_timer(ArenaConfig.MANDATE_P2_BLACK_IN).timeout
	if not is_inside_tree():
		return
	# Gelap penuh: ganti latar & sembunyikan bos. Kamera dikunci di tengah arena
	# (seluruh panggung tampak) — tepat di sini supaya lompatannya tidak terlihat.
	if dimension != null and is_instance_valid(dimension):
		dimension.snap_mode(_mode_for(attack))
	_sprite.visible = false
	a.lock_camera(ArenaConfig.ARENA_SIZE * 0.5, ArenaConfig.MANDATE_P2_CAMERA_FIT)
	await black
	if not is_inside_tree():
		return

	# Dimensi kosong: Bara dapat kendalinya lagi, bos belum muncul.
	if pl != null and is_instance_valid(pl):
		pl.controls_locked = false
	_t = 0.0
	step = Step.EMPTY
	shifting = false


## Latar untuk serangan tertentu.
static func _mode_for(a: Attack) -> MandateDimension.Mode:
	match a:
		Attack.DASH:
			return MandateDimension.Mode.TWISTED
		Attack.BARRAGE:
			return MandateDimension.Mode.VORTEX
		_:
			return MandateDimension.Mode.KALEIDOSCOPE


## Serangan berikutnya menurut urutan tetap, lalu ganti dimensi lagi.
func _next_attack() -> void:
	_order_index = (_order_index + 1) % ORDER.size()
	attack = ORDER[_order_index]
	_begin_shift(false)


## Buang semua bahaya fase 2 (dipanggil tiap ganti dimensi & saat bos mati).
func _clear_hazards() -> void:
	for p in _projectiles:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_projectiles.clear()
	for o in _orbs:
		if o != null and is_instance_valid(o):
			o.queue_free()
	_orbs.clear()
	if _barrage != null and is_instance_valid(_barrage):
		_barrage.queue_free()
	_barrage = null
	_lane.visible = false
	_lane_alpha = 0.0
	_dash_running = false
	_dash_waiting = false


# ------------------------------------------------------------------ mulai serangan

func _start_attack() -> void:
	_t = 0.0
	step = Step.ATTACK
	_sprite.visible = true
	match attack:
		Attack.EDGEBALL:
			_setup_edgeball()
		Attack.DASH:
			_setup_dash()
		Attack.BARRAGE:
			_setup_barrage()


# ------------------------------------------------------------------ EDGEBALL

func _setup_edgeball() -> void:
	# Bos "lenyap": badannya jadi dua bola di kiri & kanan (keduanya bisa dipukul).
	_sprite.visible = false
	var y := ArenaConfig.ARENA_SIZE.y * 0.5
	var inset := ArenaConfig.MANDATE_P2_ORB_INSET
	for x: float in [inset, ArenaConfig.ARENA_SIZE.x - inset]:
		var o := Sprite2D.new()
		o.texture = ArenaArt.MANDATE_P2_EDGEBALL
		o.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		o.scale = Vector2.ONE * (ArenaConfig.MANDATE_P2_ORB_SIZE
			/ float(ArenaArt.MANDATE_P2_EDGEBALL.get_height()))
		o.z_index = 6
		if arena != null and is_instance_valid(arena):
			arena.fx_layer().add_child(o)
		o.global_position = Vector2(x, y)
		_orbs.append(o)
	_to_spawn = _rng.randi_range(ArenaConfig.MANDATE_P2_PROJ_COUNT.x, ArenaConfig.MANDATE_P2_PROJ_COUNT.y)
	_spawned = 0
	_spawn_timer = 0.0
	# Bos "berada" di bola kiri supaya panah HUD & auto-aim punya titik.
	if not _orbs.is_empty():
		global_position = _orbs[0].global_position


func _step_edgeball(dt: float, pl: ArenaActor) -> void:
	_spawn_timer -= dt
	if _spawned < _to_spawn and _spawn_timer <= 0.0:
		_spawn_timer = ArenaConfig.MANDATE_P2_PROJ_INTERVAL
		_spawned += 1
		_spawn_projectile()
	for i in range(_projectiles.size() - 1, -1, -1):
		var p: MandateP2Projectile = _projectiles[i]
		if p == null or not is_instance_valid(p) or p.advance(dt, pl):
			_projectiles.remove_at(i)
	if _spawned >= _to_spawn and _projectiles.is_empty():
		_next_attack()


func _spawn_projectile() -> void:
	if arena == null or not is_instance_valid(arena) or _orbs.is_empty():
		return
	var m := ArenaConfig.MANDATE_P2_PROJ_MARGIN
	var at := Vector2(
		_rng.randf_range(m, ArenaConfig.ARENA_SIZE.x - m),
		_rng.randf_range(m, ArenaConfig.ARENA_SIZE.y - m))
	# Bola tujuan ACAK (bukan yang terdekat): sebagian jadi menyeberangi tengah,
	# supaya lajur tengah tidak jadi tempat aman gratis.
	var orb: Sprite2D = _orbs[_rng.randi() % _orbs.size()]
	_projectiles.append(MandateP2Projectile.spawn(arena.fx_layer(), arena, at,
		orb.global_position, _rng))


# ------------------------------------------------------------------ DASH

func _setup_dash() -> void:
	_dash_index = 0
	_begin_one_dash()


## Satu terjangan: muncul di luar layar, garis peringatan lewat Bara, arah
## TERKUNCI saat peringatan habis.
func _begin_one_dash() -> void:
	_dash_hit = false
	_dash_running = false
	_dash_waiting = false
	_t = 0.0
	var pl := _player()
	var target := pl.center() if pl != null and pl.is_alive() else ArenaConfig.ARENA_SIZE * 0.5
	# Datang dari tepi acak: arah = dari luar layar menembus Bara.
	var ang := _rng.randf() * TAU
	_dash_dir = Vector2.from_angle(ang)
	# Mulai tepat DI LUAR tepi arena pada lajur yang melewati Bara (bukan sejauh
	# jari-jari arena: kalau tidak, ada ~1 detik terjangan yang tidak kelihatan).
	_dash_from = _entry_outside(target, _dash_dir)
	# Dash terakhir keluar layar; yang lain berhenti di dalam tepi seberang
	# supaya pecah + balik warnanya kelihatan.
	if _dash_index >= ArenaConfig.MANDATE_P2_DASH_COUNT - 1:
		_dash_to = _dash_from + _dash_dir * (ArenaConfig.ARENA_SIZE.length()
			+ ArenaConfig.MANDATE_P2_DASH_OFFSCREEN * 2.0)
	else:
		_dash_to = _end_inside(_dash_from, _dash_dir)
	global_position = _dash_from
	_show(_dash_texture(), ArenaConfig.MANDATE_P2_DASH_SIZE)
	_sprite.visible = true
	_sprite.rotation = _dash_dir.angle()
	_lane_alpha = 1.0


## Titik masuk: dari `through` mundur sepanjang -`d` sampai tepat DI LUAR tepi
## arena terdekat, lalu OFFSCREEN lagi — jadi terjangan langsung masuk layar.
static func _entry_outside(through: Vector2, d: Vector2) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	# t = jarak mundur (ke -d) sampai menyeberang TIAP tepi; ambil yang TERDEKAT.
	var t := INF
	for axis in 2:
		var v: float = d[axis]
		if absf(v) < 0.0001:
			continue
		var wall: float = (0.0 if v > 0.0 else size[axis])   # tepi di belakang
		var hit: float = (through[axis] - wall) / v
		if hit > 0.0:
			t = minf(t, hit)
	if t == INF:
		t = size.length()
	return through - d * (t + ArenaConfig.MANDATE_P2_DASH_OFFSCREEN)


## Titik berhenti dash: sejauh END_INSET DI DALAM tepi arena pada arah `d`.
static func _end_inside(from: Vector2, d: Vector2) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	var inset := ArenaConfig.MANDATE_P2_DASH_END_INSET
	# Jarak sampai keluar kotak arena, lalu dikurangi inset.
	var far := size.length() * 2.0
	for axis in 2:
		var p: float = from[axis]
		var v: float = d[axis]
		if absf(v) < 0.0001:
			continue
		var wall: float = (size[axis] if v > 0.0 else 0.0)
		far = minf(far, (wall - p) / v)
	return from + d * maxf(far - inset, 0.0)


func _dash_texture() -> Texture2D:
	return ArenaArt.MANDATE_P2_DASH_WHITE if _inverted else ArenaArt.MANDATE_P2_DASH_BLACK


func _step_dash(dt: float, pl: ArenaActor) -> void:
	if _dash_waiting:
		return   # sudah menghantam; menunggu giliran dash berikutnya (timer)
	if not _dash_running:
		# Garis peringatan: lajur terkunci dari tempat masuk melewati Bara.
		_lane.visible = true
		_lane.global_position = _dash_from
		_lane.rotation = 0.0
		_lane.queue_redraw()
		if _t >= ArenaConfig.MANDATE_P2_DASH_TELEGRAPH:
			_dash_running = true
			_lane.visible = false
		return
	# Menerjang lurus ke _dash_to; arah tidak pernah berubah (bisa disamping).
	var to := _dash_to - global_position
	var stepv := ArenaConfig.MANDATE_P2_DASH_SPEED * dt
	if to.length() <= stepv:
		global_position = _dash_to
		_finish_one_dash()
		return
	global_position += to.normalized() * stepv
	_dash_hit_test(pl)


func _dash_hit_test(pl: ArenaActor) -> void:
	if _dash_hit or arena == null or not is_instance_valid(arena):
		return
	if not (pl is ArenaPlayer) or not pl.is_alive() or (pl as ArenaPlayer).is_hurt_invulnerable():
		return
	if pl.center().distance_to(global_position) <= ArenaConfig.MANDATE_P2_DASH_HALF_WIDTH + pl.radius:
		_dash_hit = true
		arena.on_enemy_piercing_hit(boss, ArenaConfig.MANDATE_P2_DASH_DAMAGE, _dash_dir,
			ArenaConfig.MANDATE_P2_DASH_KNOCKBACK)


## Ujung terjangan: ruang pecah (frame 5 retakan kecil + kaca pecah) dan warna
## dimensi DIBALIK. Dash terakhir langsung lanjut ke serangan berikutnya.
func _finish_one_dash() -> void:
	_dash_running = false
	_dash_waiting = true
	_dash_index += 1
	var last := _dash_index >= ArenaConfig.MANDATE_P2_DASH_COUNT
	if arena != null and is_instance_valid(arena):
		_stamp_fracture(global_position)
		MandateGlass.burst(arena, global_position)
		arena.shake_screen(3.0, 0.2)
	_inverted = not _inverted
	if dimension != null and is_instance_valid(dimension):
		dimension.set_inverted(_inverted)
	if last:
		_sprite.visible = false
		_next_attack()
		return
	_sprite.texture = _dash_texture()   # warna terbalik: ganti ke pasangan putih/hitam
	_sprite.visible = false
	_t = 0.0
	# Jeda sebentar, lalu masuk lagi dari tepi lain.
	var timer := get_tree().create_timer(ArenaConfig.MANDATE_P2_DASH_GAP)
	timer.timeout.connect(func() -> void:
		if is_inside_tree() and step == Step.ATTACK and attack == Attack.DASH:
			_begin_one_dash())


## Cap satu retakan frame 5 (celah hitam) di `at`, lalu memudar.
func _stamp_fracture(at: Vector2) -> void:
	var tex := MandateFracture.frame_tex(MandateFracture.FRAMES - 1)
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var cell: Vector2 = tex.region.size
	s.scale = Vector2.ONE * (ArenaConfig.MANDATE_P2_DASH_STAMP_SIZE / (cell.x * MandateFracture.ART_W))
	s.rotation = _rng.randf() * TAU
	s.z_index = 7
	arena.fx_layer().add_child(s)
	s.global_position = at
	var t := s.create_tween()
	t.tween_interval(0.25)
	t.tween_property(s, "modulate:a", 0.0, 0.45)
	t.tween_callback(s.queue_free)


func _draw_lane() -> void:
	var d := _dash_dir
	var len_px := _dash_from.distance_to(_dash_to) + ArenaConfig.MANDATE_P2_DASH_OFFSCREEN
	var hw := ArenaConfig.MANDATE_P2_DASH_HALF_WIDTH
	var a := _lane_alpha * (1.0 if int(Time.get_ticks_msec() / 80) % 2 == 0 else 0.5)
	var c := ArenaConfig.MANDATE_LASER_GLOW
	# Digambar di ruang lokal lajur (yang ditaruh di titik masuk dash, tanpa putaran).
	var p0 := Vector2.ZERO
	var p1 := d * len_px
	var n := (p1 - p0).normalized().orthogonal() * hw
	_lane.draw_colored_polygon(PackedVector2Array([p0 + n, p1 + n, p1 - n, p0 - n]),
		Color(c.r, c.g, c.b, 0.18 * a))
	_lane.draw_line(p0, p1, Color(0.8, 0.93, 1.0, 0.9 * a), 1.5)


# ------------------------------------------------------------------ BARRAGE

func _setup_barrage() -> void:
	# Bos "ke latar": gambar diam diperkecil & digelapkan, melayang di atas Bara.
	_show(_stationary_texture(), ArenaConfig.MANDATE_P2_BODY_SIZE)
	_sprite.visible = true
	_sprite.rotation = 0.0
	_apply_back_depth()
	var pl := _player()
	var x := pl.center().x if pl != null and pl.is_alive() else ArenaConfig.ARENA_SIZE.x * 0.5
	global_position = Vector2(x, ArenaConfig.MANDATE_P2_BACK_Y)
	_barrage = null


func _stationary_texture() -> Texture2D:
	return ArenaArt.MANDATE_P2_STATIONARY_WHITE if _inverted else ArenaArt.MANDATE_P2_STATIONARY_BLACK


## Ilusi kedalaman: skala lebih kecil + lebih gelap = jauh di latar. Hitbox ikut
## (body_radius memakai BACK_SCALE), jadi yang tampak = yang bisa dipukul.
func _apply_back_depth() -> void:
	_sprite.scale *= ArenaConfig.MANDATE_P2_BACK_SCALE
	var d := ArenaConfig.MANDATE_P2_BACK_DARK
	_sprite.modulate = Color(d, d, d, 1.0)
	_sprite.z_index = -3   # di belakang Bara & peluru, tetap di atas latar dimensi


func _step_barrage(dt: float, pl: ArenaActor) -> void:
	# X terpaku pada Bara (menggantung tepat di atasnya), tinggi tetap.
	if pl != null and pl.is_alive():
		global_position = Vector2(pl.center().x, ArenaConfig.MANDATE_P2_BACK_Y)
	# Terbang ke latar dulu, lalu retakan dibuka.
	if _barrage == null:
		if _t >= ArenaConfig.MANDATE_P2_BACK_FLY:
			_barrage = MandateP2Barrage.start(arena, boss, _rng)
		return
	if not is_instance_valid(_barrage):
		_barrage = null
		_next_attack()
		return
	if _barrage.advance(dt, pl):
		_barrage = null
		_next_attack()


# ------------------------------------------------------------------ bantu

## Pasang gambar dengan tinggi `size_px` di layar, dipusatkan.
func _show(tex: Texture2D, size_px: float) -> void:
	_sprite.texture = tex
	_sprite.modulate = Color.WHITE
	_sprite.z_index = 6
	_sprite.rotation = 0.0
	var h := maxf(float(tex.get_height()), 1.0)
	_sprite.scale = Vector2.ONE * (size_px / h)


func _player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.player_actor()


## Fase 2 berakhir (bos mati): buang bahaya, latar, kunci kamera, dan kendali Bara.
func shut_down() -> void:
	_clear_hazards()
	if dimension != null and is_instance_valid(dimension):
		dimension.queue_free()
	dimension = null
	if arena != null and is_instance_valid(arena):
		arena.unlock_camera()
	var pl := _player() as ArenaPlayer
	if pl != null and is_instance_valid(pl):
		pl.controls_locked = false
