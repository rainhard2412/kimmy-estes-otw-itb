class_name GBossBlock
extends ArenaEnemy
## Satu balok milik Good Boy. Turunan ArenaEnemy supaya SEMUA serangan Bara
## yang sudah ada (peluru auto-aim, tendangan, ultimate drum) otomatis bisa
## mengenainya tanpa mengubah battle-new/ sama sekali.
##
## Balok tidak punya otak. Yang menggerakkannya adalah kepala (GBossHead) dan
## kreasi yang sedang dipakai (moves/): mereka menulis `target_position` +
## `target_rotation` tiap frame, balok menyusul dengan halus. Jadi satu balok
## bisa jadi bilah pedang, mata kapak, dinding tameng, jeruji kurungan,
## bumerang, atau gigi gasing tanpa kode yang berbeda.
##
## Keadaan khusus:
##   assembling  baru dirakit: membesar, kebal, tidak menyakiti
##   inert       terkapar (bos sedang lumpuh): abu-abu, bukan target, tidak menyakiti
##   free_flight dilempar sebagai bumerang: terbang sendiri lalu pulang

## Dipecahkan Bara (bukan dibubarkan bos). Dikirim SEBELUM `died`.
signal destroyed_by_player(block: GBossBlock)

var block_shape: StringName = &"cube"
var boss: GBossHead = null

## Ditulis kepala / kreasi tiap frame (koordinat global).
var target_position := Vector2.ZERO
var target_rotation := 0.0
## Seberapa cepat balok menyusul target. Besar = kaku (pedang saat ditebaskan),
## kecil = mengalir (balok cadangan mengitari kepala).
var follow_rate := GBossConfig.BLOCK_FOLLOW_RATE
var max_speed := GBossConfig.BLOCK_MAX_SPEED

## true = sedang jadi bagian serangan: menyentuh Bara = Bara kena damage.
var hostile := false
var touch_damage := 0
var touch_knockback := 0.0
var touch_cooldown := GBossConfig.CAGE_TOUCH_COOLDOWN
## true = bagian dari kreasi yang sedang dipakai (diberi garis tepi tipis,
## supaya pemain tahu: pecahkan SEMUA yang bergaris -> bos lumpuh).
var in_formation := false

var free_flight := false
var flight_velocity := Vector2.ZERO

## Setengah ukuran kotak balok di layar (sebelum diputar).
var half_size := Vector2(5.0, 5.0)
var assembling := 0.0
var inert := false

var _touch_gap := 0.0
var _assemble_total := 0.0
var _flight_home := false
var _flight_dist := 0.0
var _flight_max := 0.0
## true = dibubarkan bos (bukan dipecah Bara): tidak dihitung untuk lumpuh.
var _by_boss := false


## Buat balok (belum masuk tree). Posisi awal = `at`.
static func make(shape_name: StringName, head: GBossHead, arena_node: BattleArena, at: Vector2,
		rot := 0.0, assemble_time := 0.0) -> GBossBlock:
	var b := GBossBlock.new()
	b.block_shape = shape_name
	b.boss = head
	b.arena = arena_node
	b.position = at
	b.rotation = rot
	b.target_position = at
	b.target_rotation = rot
	b.assembling = assemble_time
	b._assemble_total = assemble_time
	return b


func _ready() -> void:
	# Sengaja TIDAK memanggil ArenaEnemy._ready (itu memasang pose Kapak,
	# badan fisika, dan efek muncul milik musuh biasa).
	is_boss = false
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	max_hp = GBossConfig.BLOCK_HP
	hp = max_hp
	damage = 0
	score_value = GBossConfig.BLOCK_SCORE
	half_size = GBossArt.block_size(block_shape) * 0.5
	# Peluru & tendangan Bara memakai lingkaran: rata-rata setengah sisi,
	# supaya balok panjang tidak terasa terlalu "gemuk".
	radius = (half_size.x + half_size.y) * 0.5 + 1.0
	collision_layer = 0   # tembus asteroid & Bara; tabrakan dihitung sendiri
	collision_mask = 0

	rig.texture_filter = GBossArt.FILTER
	rig.add_pose(&"idle", [GBossArt.block_frame(block_shape)], 1.0, true, {})
	rig.play(&"idle")
	if assembling > 0.0:
		rig.scale = Vector2(0.15, 0.15)
	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)


## Origin balok = pusatnya (bukan kaki seperti karakter).
func center() -> Vector2:
	return global_position


## Balok yang bisa ditarget & dilukai (bukan terkapar, bukan sedang dirakit).
func is_targetable() -> bool:
	return is_alive() and not inert and assembling <= 0.0


func is_invulnerable() -> bool:
	return inert or assembling > 0.0 or super.is_invulnerable()


## Mulai dirakit ulang (setelah lumpuh): kebal & membesar lagi.
func reassemble(seconds: float) -> void:
	inert = false
	assembling = maxf(seconds, 0.01)
	_assemble_total = assembling
	modulate = Color.WHITE
	rig.scale = Vector2(0.6, 0.6)


## Terkapar saat bos lumpuh: jatuh ke `at`, abu-abu, tidak bisa apa-apa.
func go_inert(at: Vector2) -> void:
	inert = true
	hostile = false
	in_formation = false
	free_flight = false
	target_position = at
	target_rotation = rotation + randf_range(-1.2, 1.2)
	follow_rate = 5.0
	modulate = Color(0.55, 0.55, 0.62, 0.65)


# ------------------------------------------------------------------ bumerang

## Lempar balok: terbang lurus sejauh `max_dist`, lalu pulang ke kepala.
func boomerang(dir: Vector2, speed: float, max_dist: float, dmg: int, kb: float) -> void:
	free_flight = true
	flight_velocity = dir.normalized() * speed
	_flight_dist = 0.0
	_flight_max = max_dist
	_flight_home = false
	hostile = true
	touch_damage = dmg
	touch_knockback = kb
	touch_cooldown = 0.5


func is_flying() -> bool:
	return free_flight


func _tick_flight(dt: float) -> void:
	var step := flight_velocity * dt
	global_position += step
	_flight_dist += step.length()
	rotation += dt * 10.0
	if not _flight_home and (_flight_dist >= _flight_max or _at_edge()):
		_flight_home = true
	if _flight_home:
		if boss == null or not is_instance_valid(boss) or not boss.is_alive():
			free_flight = false
			return
		var to := boss.global_position - global_position
		flight_velocity = flight_velocity.move_toward(
			to.normalized() * GBossConfig.THROW_RETURN_SPEED, 700.0 * dt)
		if to.length() < 20.0:
			# Tertangkap lagi: jadi cadangan.
			free_flight = false
			flight_velocity = Vector2.ZERO
			target_position = global_position
			boss.return_blocks([self])


func _at_edge() -> bool:
	var size := ArenaConfig.ARENA_SIZE
	var p := global_position
	return p.x <= 6.0 or p.y <= 6.0 or p.x >= size.x - 6.0 or p.y >= size.y - 6.0


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_touch_gap = maxf(_touch_gap - dt, 0.0)
	knock = Vector2.ZERO   # balok tidak terdorong; kreasi yang menentukan posisinya

	if assembling > 0.0:
		assembling = maxf(assembling - dt, 0.0)
		var t := 1.0 - assembling / maxf(_assemble_total, 0.001)
		var s := lerpf(0.15, 1.0, ease(t, 0.35))
		rig.scale = Vector2(s, s)
		if assembling <= 0.0:
			rig.scale = Vector2.ONE
			rig.flash(Color(3.0, 3.0, 3.0), 0.1)

	if free_flight:
		_tick_flight(dt)
	else:
		# Menyusul target, dibatasi kecepatan maksimal supaya balok tidak
		# "teleport" saat kreasi berganti bentuk.
		var k := 1.0 - exp(-follow_rate * dt)
		var step := (target_position - global_position) * k
		var limit := max_speed * dt
		if step.length() > limit:
			step = step.normalized() * limit
		global_position += step
		rotation = lerp_angle(rotation, target_rotation, k)
	_keep_in_bounds()

	if hostile and not inert and assembling <= 0.0 and _touch_gap <= 0.0:
		_try_touch_player()
	_overlay.queue_redraw()


func _keep_in_bounds() -> void:
	var size := ArenaConfig.ARENA_SIZE
	var p := global_position
	p.x = clampf(p.x, 4.0, size.x - 4.0)
	p.y = clampf(p.y, 4.0, size.y - 4.0)
	global_position = p


# ------------------------------------------------------------------ geometri

## Titik di kotak balok (yang ikut berputar) paling dekat ke `point`.
func closest_point(point: Vector2) -> Vector2:
	var local := (point - global_position).rotated(-rotation)
	local.x = clampf(local.x, -half_size.x, half_size.x)
	local.y = clampf(local.y, -half_size.y, half_size.y)
	return global_position + local.rotated(rotation)


func overlaps_circle(at: Vector2, r: float) -> bool:
	return closest_point(at).distance_squared_to(at) <= r * r


# ------------------------------------------------------------------ menyentuh Bara

func _try_touch_player() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var pl: ArenaActor = arena.player_actor()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return
	if not overlaps_circle(pl.center(), pl.radius):
		return
	_touch_gap = touch_cooldown
	var dir := pl.center() - global_position
	if free_flight and flight_velocity.length() > 1.0:
		dir = flight_velocity   # bumerang mendorong searah terbangnya
	dir = dir.normalized() if dir.length() > 0.1 else Vector2.RIGHT
	if boss != null and is_instance_valid(boss):
		boss.hit_player(touch_damage, dir, touch_knockback)


# ------------------------------------------------------------------ kena / hancur

## Damage ke balok dibatasi, supaya ultimate tidak langsung menghapus semuanya.
func _modify_damage(amount: int) -> int:
	return mini(amount, GBossConfig.BLOCK_MAX_HIT)


func _modify_knockback(_force: float) -> float:
	return 0.0


func _on_hurt(_dealt: int, from_dir: Vector2, _knockback: float) -> void:
	rig.flash()
	rig.shake(1.4)
	# Tergeser sedikit lalu ditarik kreasinya lagi: terasa "kena" tanpa
	# merusak bentuk kreasi.
	if from_dir.length_squared() > 0.0001:
		global_position += from_dir.normalized() * 2.5


func _die() -> void:
	if dead:
		return
	dead = true
	hp = 0
	state = State.DEAD
	hostile = false
	free_flight = false
	if not _by_boss:
		destroyed_by_player.emit(self)
	died.emit(self)
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.DEATH, global_position, Vector2.UP, radius / 11.0)
	set_physics_process(false)
	var t := create_tween()
	t.tween_property(rig, "scale", Vector2(1.35, 0.5), 0.07)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.14)
	t.tween_callback(queue_free)


## Lenyap tanpa skor & tanpa sinyal `died` (bos kalah: baloknya ikut runtuh).
func crumble() -> void:
	if dead:
		return
	_by_boss = true
	dead = true
	hp = 0
	hostile = false
	free_flight = false
	set_physics_process(false)
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.DEATH, global_position, Vector2.UP, radius / 14.0)
	var t := create_tween()
	t.tween_interval(randf_range(0.0, 0.35))
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)


# ------------------------------------------------------------------ garis tepi & bar HP mini

func _draw_overlay() -> void:
	if dead or assembling > 0.0 or inert:
		return
	# Garis tepi kreasi: kotak tipis yang ikut berputar bersama balok.
	if in_formation:
		var pulse := 0.45 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
		_overlay.draw_rect(Rect2(-half_size - Vector2(1, 1), half_size * 2.0 + Vector2(2, 2)),
			Color(1.0, 0.95, 0.5, pulse), false, 1.0)
	if hp >= max_hp:
		return
	# Bar HP digambar tegak walau balok berputar.
	_overlay.draw_set_transform(Vector2.ZERO, -rotation)
	var w := maxf(radius * 1.5, 8.0)
	var at := Vector2(-w * 0.5, -radius - 5.0)
	_overlay.draw_rect(Rect2(at - Vector2(1, 1), Vector2(w + 2.0, 4.0)), Color(0.04, 0.02, 0.06, 0.85))
	var ratio := float(hp) / float(maxi(max_hp, 1))
	_overlay.draw_rect(Rect2(at, Vector2(w * ratio, 2.0)),
		Color(0.45, 1.0, 0.5) if ratio > 0.5 else Color(1.0, 0.7, 0.2))
	_overlay.draw_set_transform(Vector2.ZERO, 0.0)
