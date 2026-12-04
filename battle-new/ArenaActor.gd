class_name ArenaActor
extends CharacterBody2D
## Dasar semua yang bertarung di arena real-time: Bara (ArenaPlayer) dan musuh
## (ArenaEnemy). Mengurus HP, knockback, kebal sesaat, gerak dengan tabrakan
## ke asteroid, batas arena, dan rig animasi 3-frame (PoseAnimator).
##
## Titik asal node = KAKI karakter (supaya y-sort benar). Pusat badan untuk
## tabrakan / bidikan = center().
##
## Waktu: semua gerak memakai `world_delta(delta)`, yaitu delta yang sudah
## dikali skala waktu arena. Slow-mo ultimate dan hitstop otomatis berlaku.

signal died(actor: ArenaActor)
signal damaged(actor: ArenaActor, amount: int)

## Jarak dari kaki ke tengah badan (sprite sekitar 34px tinggi).
const CENTER_OFFSET := Vector2(0.0, -15.0)

## Layer fisika (sama dengan layer_names di project: 1 = Solid, 2 = Player).
const LAYER_SOLID := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4

## Arena tempat aktor ini bertarung. Diisi sebelum add_child.
var arena: BattleArena = null
var max_hp := 10
var hp := 10
## Radius badan (untuk serangan & proyektil).
var radius := 10.0
var dead := false
## Kecepatan dorongan karena kena serangan. Meluruh sendiri.
## true = tidak dijepit dinding arena (lihat _keep_inside_arena).
var free_of_walls := false
var knock := Vector2.ZERO
var rig: PoseAnimator

## Status sementara dari serangan (senjata Bara, nanti mungkin musuh juga).
##   DOT  : value = damage per detik (bakar / racun / darah, cuma beda warna)
##   SLOW : value = pengali kecepatan gerak (0.5 = setengah, 0.0 = beku)
##   STUN : tidak bisa bertindak (ArenaEnemy membekukan AI-nya). Bos kebal.
## Kena status yang sama lagi = durasinya diperbarui, nilainya diganti.
enum Status { DOT, SLOW, STUN }

var _invuln := 0.0
## Status -> {"time": sisa detik, "value": angka, "acc": sisa damage pecahan}.
var _statuses := {}


func _init() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	rig = PoseAnimator.new()
	add_child(rig)


## Pusat badan (global).
func center() -> Vector2:
	return global_position + CENTER_OFFSET


func is_alive() -> bool:
	return not dead and hp > 0


func is_invulnerable() -> bool:
	return _invuln > 0.0


## Kebal selama `seconds` (waktu dunia). Tidak memperpendek kebal yang sudah ada.
func grant_invuln(seconds: float) -> void:
	_invuln = maxf(_invuln, seconds)


## Skala waktu arena saat ini (1.0 normal, kecil saat slow-mo / hitstop).
func time_scale() -> float:
	if arena != null and is_instance_valid(arena):
		return arena.time_scale
	return 1.0


func world_delta(delta: float) -> float:
	return delta * time_scale()


## Kena serangan. Mengembalikan damage yang benar-benar masuk (0 = tidak kena).
## Kelas turunan menambah reaksi masing-masing lewat _on_hurt().
func hurt(amount: int, from_dir: Vector2, knockback: float) -> int:
	if not is_alive() or is_invulnerable() or amount <= 0:
		return 0
	var dealt := _modify_damage(amount)
	if dealt <= 0:
		return 0
	hp = maxi(hp - dealt, 0)
	if from_dir.length_squared() > 0.0001:
		knock += from_dir.normalized() * _modify_knockback(knockback)
	damaged.emit(self, dealt)
	_on_hurt(dealt, from_dir, knockback)
	if hp <= 0:
		_die()
	return dealt


## Override: ubah damage yang masuk (guard, armor).
func _modify_damage(amount: int) -> int:
	return amount


func _modify_knockback(force: float) -> float:
	return force


## Override: efek & pose saat kena.
func _on_hurt(_dealt: int, _from_dir: Vector2, _knockback: float) -> void:
	pass


# ------------------------------------------------------------------ status

## Tempel status selama `duration` detik waktu dunia. false = ditolak (sudah
## mati, durasi 0, atau aktor ini kebal status itu, mis. bos terhadap STUN).
func apply_status(kind: int, duration: float, value := 0.0) -> bool:
	if not is_alive() or duration <= 0.0 or _resists_status(kind):
		return false
	var s: Dictionary = _statuses.get(kind, {"time": 0.0, "acc": 0.0})
	s["time"] = maxf(float(s["time"]), duration)
	s["value"] = value
	_statuses[kind] = s
	return true


func has_status(kind: int) -> bool:
	return _statuses.has(kind)


func is_stunned() -> bool:
	return _statuses.has(Status.STUN)


## Pengali kecepatan gerak dari SLOW (1.0 kalau tidak sedang lambat).
func move_speed_mult() -> float:
	var s: Dictionary = _statuses.get(Status.SLOW, {})
	return clampf(float(s.get("value", 1.0)), 0.0, 1.0)


## Override: tolak status tertentu (ArenaEnemy: bos menolak STUN).
func _resists_status(_kind: int) -> bool:
	return false


func _tick_statuses(dt: float) -> void:
	if _statuses.is_empty():
		return
	var dot: Dictionary = _statuses.get(Status.DOT, {})
	if not dot.is_empty() and is_alive():
		dot["acc"] = float(dot["acc"]) + float(dot["value"]) * dt
		var n := floori(float(dot["acc"]))
		if n > 0:
			dot["acc"] = float(dot["acc"]) - n
			# shortcut: DOT langsung ke HP, tidak lewat hurt() (tanpa knockback,
			# kebal, angka damage, statistik damage_dealt). Ganti kalau perlu tampil.
			hp = maxi(hp - n, 0)
			damaged.emit(self, n)
			if hp <= 0:
				_die()
	for kind in _statuses.keys():
		_statuses[kind]["time"] = float(_statuses[kind]["time"]) - dt
		if float(_statuses[kind]["time"]) <= 0.0:
			_statuses.erase(kind)


## Override: animasi mati. Panggil super._die() supaya sinyal terkirim.
func _die() -> void:
	if dead:
		return
	dead = true
	_statuses.clear()
	collision_layer = 0
	collision_mask = 0
	died.emit(self)


## Gerak satu langkah dengan tabrakan ke asteroid (meluncur di permukaannya),
## lalu jaga tetap di dalam arena. `dt` = waktu dunia.
func step_motion(dt: float, knock_drag := 7.0) -> void:
	_invuln = maxf(_invuln - dt, 0.0)
	_tick_statuses(dt)
	rig.time_scale = time_scale()
	# SLOW memperlambat gerak sendiri; dorongan serangan tetap utuh.
	var motion := (velocity * move_speed_mult() + knock) * dt
	if motion.length_squared() > 0.000001:
		var col := move_and_collide(motion)
		if col != null:
			var n := col.get_normal()
			velocity = velocity.slide(n)
			knock = knock.slide(n)
			var rest := col.get_remainder().slide(n)
			if rest.length_squared() > 0.000001:
				move_and_collide(rest)
	knock *= exp(-knock_drag * dt)
	if knock.length_squared() < 1.0:
		knock = Vector2.ZERO
	_keep_inside_arena()


## Sudah berada di dalam arena (dengan kelonggaran radius)?
func is_inside_arena() -> bool:
	var size := ArenaConfig.ARENA_SIZE
	var m := radius + 2.0
	var p := global_position
	return p.x >= m and p.x <= size.x - m and p.y >= m + 22.0 and p.y <= size.y - m


## Arena berdinding: aktor tidak bisa keluar, kecepatan ke arah dinding dibuang.
## Kecuali kalau `free_of_walls` true (A Cradle saat attack_6: sengaja boleh
## keluar layar supaya posisinya selalu tepat di samping Bara).
func _keep_inside_arena() -> void:
	if free_of_walls:
		return
	var size := ArenaConfig.ARENA_SIZE
	var m := radius + 2.0
	var p := global_position
	# Kaki di origin, badan ke atas: batas atas butuh ruang untuk tinggi badan.
	var top := m + 22.0
	if p.x < m:
		p.x = m
		velocity.x = maxf(velocity.x, 0.0)
		knock.x = absf(knock.x) * 0.4
	elif p.x > size.x - m:
		p.x = size.x - m
		velocity.x = minf(velocity.x, 0.0)
		knock.x = -absf(knock.x) * 0.4
	if p.y < top:
		p.y = top
		velocity.y = maxf(velocity.y, 0.0)
		knock.y = absf(knock.y) * 0.4
	elif p.y > size.y - m:
		p.y = size.y - m
		velocity.y = minf(velocity.y, 0.0)
		knock.y = -absf(knock.y) * 0.4
	global_position = p


## Pasang badan tabrakan (lingkaran di sekitar pinggang).
func _make_body_shape(r: float, y := -9.0) -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = r
	shape.shape = circle
	shape.position = Vector2(0.0, y)
	add_child(shape)
