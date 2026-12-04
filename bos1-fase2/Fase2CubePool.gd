class_name Fase2CubePool
extends RefCounted
## STOK KOTAK PUTIH bersama. Permintaan desain pemilik: maksimal 50 kotak putih
## muncul BERSAMAAN, dipakai semua skill kotak (hujan, tongkat, barisan).
##
## Semua skill meminta kotak lewat `take()`. Kalau stok tidak cukup, otak tidak
## akan memilih skill itu (lihat Fase2Brain) — jadi bos tidak pernah "macet"
## menunggu kotak.

var arena: BattleArena = null
var boss: Node = null
var _alive: Array[Fase2Cube] = []


func _init(arena_node: BattleArena, owner_boss: Node) -> void:
	arena = arena_node
	boss = owner_boss


## Berapa kotak masih bisa dimunculkan sekarang.
func room() -> int:
	_prune()
	return maxi(Fase2Config.CUBE_MAX - _alive.size(), 0)


func live_count() -> int:
	_prune()
	return _alive.size()


func live_cubes() -> Array[Fase2Cube]:
	_prune()
	return _alive.duplicate()


## Buat `count` kotak di posisi `at` (dipanggil skill). Mengembalikan yang
## berhasil dibuat — bisa lebih sedikit kalau stok tipis.
func take(count: int, at: Vector2) -> Array[Fase2Cube]:
	var out: Array[Fase2Cube] = []
	if arena == null or not is_instance_valid(arena):
		return out
	var layer: Node = arena.call("actors_layer") if arena.has_method("actors_layer") else arena
	var n := mini(count, room())
	for i in n:
		var c := Fase2Cube.make(arena, boss, at)
		_alive.append(c)
		layer.add_child(c)
		out.append(c)
	return out


## Semua kotak lenyap (bos kalah / pindah bentuk).
func clear_all() -> void:
	for c in _alive:
		if is_instance_valid(c) and c.is_alive():
			c.vanish()
	_alive.clear()


func _prune() -> void:
	var keep: Array[Fase2Cube] = []
	for c in _alive:
		if is_instance_valid(c) and not c.dead:
			keep.append(c)
	_alive = keep
