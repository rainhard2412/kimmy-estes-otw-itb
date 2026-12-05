class_name GFase2Cube
extends ArenaEnemy
## Satu KOTAK PUTIH milik Timira. Turunan ArenaEnemy supaya peluru, tendangan
## dan ultimate Bara langsung bisa menghancurkannya (battle-new/ tidak diubah).
##
## Kotak tidak punya otak. Skill (skills/) yang menyuruhnya:
##   follow  menyusul `target_position` (jadi ruas TONGKAT)
##   fly     terbang lurus dengan `flight_velocity` (HUJAN, BARISAN), lenyap
##           sendiri kalau keluar arena atau melewati `fly_until`
##
## Dihancurkan Bara = skill itu kehilangan satu kotak. Tidak ada lumpuh di fase 2.
## Semua kotak diambil dari stok bersama (GFase2CubePool, maks GFase2Config.CUBE_MAX).

## Dihancurkan Bara (bukan dilepas bos). Dikirim SEBELUM `died`.
signal broken(cube: GFase2Cube)

var boss: Node = null

var target_position := Vector2.ZERO
var follow := false
var flight_velocity := Vector2.ZERO
## Kotak terbang berhenti/lenyap setelah melewati Y ini (hujan jatuh sampai
## titik bayangannya). INF = tidak dibatasi, hanya batas arena.
var fly_until_y := INF
## true = kotak ini sudah mendarat di titik hujan (lalu pecah sendiri).
var landed := false
## RUDAL: kalau > 0, kotak MENGEJAR Bara dengan belok maksimal sebanyak ini
## (radian/detik), dan lenyap sendiri setelah `homing_life` detik.
var homing_turn := 0.0
var homing_life := 0.0

## Menyentuh Bara = Bara kena damage.
var hostile := false
var touch_damage := GFase2Config.CUBE_TOUCH_DAMAGE
var touch_knockback := GFase2Config.CUBE_TOUCH_KNOCKBACK

var _touch_gap := 0.0
var _spin := 0.0
var _gone := false
## false = belum boleh jadi sasaran auto-aim (masih berkumpul di luar layar /
## sedang disusun jadi tongkat). Auto-aim Bara melewati kotak begini supaya
## peluru tidak terbuang menembak kotak yang belum jadi serangan.
var aimable := true


static func make(arena_node: BattleArena, owner_boss: Node, at: Vector2) -> GFase2Cube:
	var c := GFase2Cube.new()
	c.arena = arena_node
	c.boss = owner_boss
	c.position = at
	c.target_position = at
	return c


func _ready() -> void:
	# Sengaja TIDAK memanggil ArenaEnemy._ready (itu memasang pose Kapak & badan fisika).
	is_boss = false
	size_scale = 1.0
	kind = Kind.CHASER
	state = State.MOVE
	max_hp = GFase2Config.CUBE_HP
	hp = max_hp
	damage = 0
	score_value = GFase2Config.CUBE_SCORE
	radius = GFase2Art.CUBE_HALF + 1.0
	collision_layer = 0
	collision_mask = 0
	rig.texture_filter = GFase2Art.FILTER
	rig.add_pose(&"idle", [GFase2Art.cube()], 1.0, true, {})
	rig.play(&"idle")
	rig.scale = Vector2(0.3, 0.3)
	var t := create_tween()
	t.tween_property(rig, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT)
	_spin = randf_range(-3.0, 3.0)
	if arena != null and is_instance_valid(arena):
		arena.register_enemy(self)


func center() -> Vector2:
	return global_position


func is_targetable() -> bool:
	return is_alive() and not _gone and aimable


# ------------------------------------------------------------------ perintah dari skill

## Jadi ruas tongkat: menyusul `target_position`.
func set_follow(at: Vector2) -> void:
	follow = true
	flight_velocity = Vector2.ZERO
	target_position = at


## Terbang lurus. `until_y` = Y tempat kotak mendarat (hujan).
func launch(vel: Vector2, until_y := INF) -> void:
	follow = false
	flight_velocity = vel
	fly_until_y = until_y


## RUDAL: meluncur mengejar Bara (sedikit homing), lenyap setelah `life` detik.
func launch_homing(vel: Vector2, turn: float, life: float) -> void:
	follow = false
	flight_velocity = vel
	fly_until_y = INF
	homing_turn = turn
	homing_life = life


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	rig.time_scale = time_scale()
	_invuln = maxf(_invuln - dt, 0.0)
	_touch_gap = maxf(_touch_gap - dt, 0.0)
	knock = Vector2.ZERO

	if follow:
		var k := 1.0 - exp(-GFase2Config.CUBE_FOLLOW * dt)
		var step := (target_position - global_position) * k
		var limit := GFase2Config.CUBE_MAX_SPEED * dt
		if step.length() > limit:
			step = step.normalized() * limit
		global_position += step
	elif flight_velocity != Vector2.ZERO:
		# RUDAL: belok pelan ke arah Bara, lalu lenyap saat umurnya habis.
		if homing_turn > 0.0:
			homing_life -= dt
			if homing_life <= 0.0:
				shatter()
				return
			var pl: ArenaActor = arena.player_actor() if arena != null and is_instance_valid(arena) else null
			if pl != null and pl.is_alive():
				var to := pl.center() - global_position
				if to.length() > 1.0:
					var want := to.angle()
					var cur := flight_velocity.angle()
					var turn := homing_turn * dt
					var diff := angle_difference(cur, want)
					flight_velocity = Vector2.from_angle(cur + clampf(diff, -turn, turn)) \
						* flight_velocity.length()
		global_position += flight_velocity * dt
		rotation += _spin * dt
		if global_position.y >= fly_until_y and flight_velocity.y > 0.0:
			global_position.y = fly_until_y
			landed = true
			shatter()
			return
		if _outside():
			vanish()
			return

	if hostile and _touch_gap <= 0.0:
		_try_touch()


func _outside() -> bool:
	var s := ArenaConfig.ARENA_SIZE
	var p := global_position
	var m := 40.0
	return p.x < -m or p.y < -m - 60.0 or p.x > s.x + m or p.y > s.y + m


func overlaps_circle(at: Vector2, r: float) -> bool:
	return global_position.distance_to(at) <= GFase2Art.CUBE_HALF + r


func _try_touch() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var pl: ArenaActor = arena.player_actor()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return
	if not overlaps_circle(pl.center(), pl.radius):
		return
	_touch_gap = GFase2Config.CUBE_TOUCH_COOLDOWN
	var dir := flight_velocity if flight_velocity.length() > 1.0 else pl.center() - global_position
	dir = dir.normalized() if dir.length() > 0.1 else Vector2.DOWN
	if boss != null and is_instance_valid(boss) and boss.has_method("hit_player"):
		boss.call("hit_player", touch_damage, dir, touch_knockback)


# ------------------------------------------------------------------ kena / hancur

func _modify_damage(amount: int) -> int:
	return mini(amount, GFase2Config.CUBE_MAX_HIT)


func _modify_knockback(_force: float) -> float:
	return 0.0


func _on_hurt(_dealt: int, from_dir: Vector2, _knockback: float) -> void:
	rig.flash()
	rig.shake(1.2)
	if from_dir.length_squared() > 0.0001:
		global_position += from_dir.normalized() * 2.0


## Dihancurkan Bara: skor + pecahan.
func _die() -> void:
	if dead:
		return
	dead = true
	hp = 0
	state = State.DEAD
	hostile = false
	broken.emit(self)
	died.emit(self)
	GBossSfx.cue(arena, "f2_kotak_pecah", randf_range(0.9, 1.2))
	_burst(1.0)


## Pecah sendiri (hujan mendarat): tanpa skor, tanpa `died`.
func shatter() -> void:
	if dead:
		return
	_mark_gone()
	if homing_turn > 0.0:
		GBossSfx.cue(arena, "f2_rudal_meledak", 1.0, -4.0)
	elif landed:
		GBossSfx.cue(arena, "f2_hujan_jatuh", randf_range(0.9, 1.1), -7.0)
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		ArenaFx.ring(arena.fx_layer(), global_position, 12.0, Color(1, 1, 1, 0.8), 0.3)
	_burst(0.7)


## Lenyap diam-diam (keluar arena / bos kalah).
func vanish() -> void:
	if dead:
		return
	_mark_gone()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)


func _mark_gone() -> void:
	_gone = true
	dead = true
	hp = 0
	state = State.DEAD
	hostile = false
	set_physics_process(false)


func _burst(size: float) -> void:
	set_physics_process(false)
	if arena != null and is_instance_valid(arena) and arena.is_inside_tree():
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.DEATH, global_position, Vector2.UP, 0.5 * size)
	var t := create_tween()
	t.tween_property(rig, "scale", Vector2(1.4, 0.5), 0.07)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.14)
	t.tween_callback(queue_free)


func _draw_overlay() -> void:
	pass
