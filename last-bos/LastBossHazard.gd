class_name LastBossHazard
extends Node2D
## Dasar semua serangan Bos Terakhir yang hidup sendiri di arena: batu planet,
## bola mata merah, portal hitam, pilar petir. Semuanya digambar lewat kode
## (kecuali batu, yang memakai sprite asteroid yang sudah ada).
##
## Waktu memakai `arena.time_scale`, jadi jeda, hitstop, dan slow-mo ultimate
## otomatis ikut berlaku.

var arena: BattleArena = null
var boss: LastBoss = null
## Lama hidup (detik waktu dunia).
var age := 0.0

var _gone := false


func _physics_process(delta: float) -> void:
	if _gone:
		return
	var dt := delta
	if arena != null and is_instance_valid(arena):
		dt *= arena.time_scale
	age += dt
	_tick(dt)
	queue_redraw()


## Override: satu langkah.
func _tick(_dt: float) -> void:
	pass


func is_gone() -> bool:
	return _gone


## Hilang dengan memudar (tanpa melukai lagi).
func fizzle(seconds := 0.2) -> void:
	if _gone:
		return
	_gone = true
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, maxf(seconds, 0.01))
	t.tween_callback(queue_free)


## Bara (null kalau tidak ada / sudah mati).
func player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	var pl := arena.player_actor()
	if pl == null or not pl.is_alive():
		return null
	return pl


## Bara yang bisa kena sekarang (hidup dan tidak sedang kebal, mis. dash).
func hittable_player() -> ArenaActor:
	var pl := player()
	if pl == null or pl.is_invulnerable():
		return null
	return pl


## Lukai Bara lewat jalur bos (bunyi, efek, angka damage ikut arena).
func hit_player(dmg: int, dir: Vector2, kb: float) -> int:
	if boss != null and is_instance_valid(boss):
		return boss.hit_player(dmg, dir, kb)
	if arena != null and is_instance_valid(arena) and dmg > 0:
		var pl := player()
		if pl == null:
			return 0
		var before := pl.hp
		arena.on_enemy_projectile_hit(dmg, dir, kb)
		return maxi(before - pl.hp, 0)
	return 0


func sfx() -> ArenaSfx:
	return arena.sfx() if arena != null and is_instance_valid(arena) else null


func fx_layer() -> Node2D:
	return arena.fx_layer() if arena != null and is_instance_valid(arena) else null


func last_arena() -> LastBossArena:
	return arena as LastBossArena
