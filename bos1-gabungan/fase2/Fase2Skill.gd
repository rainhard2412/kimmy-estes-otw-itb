class_name GFase2Skill
extends RefCounted
## Dasar semua SKILL Timira (fase 2). Pola sama dengan GBossMove fase 1,
## supaya menambah skill baru cukup satu file di skills/.
##
## SIKLUS
##   start()           sekali: ambil kotak / pasang bentuk
##   tick(dt)          tiap frame
##   draw_telegraph()  tanda serangan (digambar overlay kepala, ruang LOKAL)
##   cancel()          dipotong (bos pindah bentuk / mati)
##
## ATURAN: ancang-ancang TIDAK boleh dibatalkan pukulan Bara. Kalau bisa, spam
## serangan dasar membuat bos tidak pernah menyerang (pelajaran battle-new).

var id: StringName = &"skill"
var label := "SKILL"
var boss: GFase2Head = null
var arena: BattleArena = null
## true = skill selesai, otak boleh berpikir lagi.
var finished := false
## Arah bidik (terkunci setelah GFase2Config.AIM_LOCK_AT).
var aim := Vector2.RIGHT
var aim_locked := false
## Lama ancang-ancang & umur skill.
var windup := 0.8
var time := 0.0
## true kalau skill ini sudah mengenai Bara (dipakai otak untuk belajar).
var landed := false

var _rng: RandomNumberGenerator = null


func setup(head: GFase2Head) -> void:
	boss = head
	arena = head.arena
	_rng = head.rng()
	label = String(GFase2Config.SKILL_LABELS.get(id, "SKILL"))


func rng() -> RandomNumberGenerator:
	return _rng if _rng != null else RandomNumberGenerator.new()


## Berapa kotak putih yang dibutuhkan skill ini (0 = tidak pakai kotak).
## Otak tidak memilih skill yang kotaknya tidak cukup di stok.
func cubes_needed() -> int:
	return 0


## Override: dipanggil sekali saat skill dimulai.
func _on_start() -> void:
	pass


func _on_tick(_dt: float) -> void:
	pass


func _on_draw(_c: CanvasItem) -> void:
	pass


func _on_end() -> void:
	pass


# ------------------------------------------------------------------ dipanggil kepala

func start() -> void:
	label = String(GFase2Config.SKILL_LABELS.get(id, label))
	aim = aim_to_player()
	_on_start()


func tick(dt: float) -> void:
	if finished:
		return
	time += dt
	# Bidikan mengikuti Bara sampai terkunci, lalu diam: pemain masih punya
	# waktu menghindar (sama seperti musuh lama & fase 1).
	if not aim_locked:
		if time / maxf(windup, 0.01) >= GFase2Config.AIM_LOCK_AT:
			aim_locked = true
		else:
			aim = aim_to_player()
	_on_tick(dt)


func draw_telegraph(c: CanvasItem) -> void:
	if not finished:
		_on_draw(c)


func finish() -> void:
	if finished:
		return
	finished = true
	_on_end()


## Dipotong (pindah bentuk / bos mati).
func cancel() -> void:
	if finished:
		return
	finished = true
	_on_end()


# ------------------------------------------------------------------ alat bantu

func head_pos() -> Vector2:
	return boss.global_position if boss != null and is_instance_valid(boss) else Vector2.ZERO


func player_pos() -> Vector2:
	return boss.player_center() if boss != null and is_instance_valid(boss) else Vector2.ZERO


func aim_to_player() -> Vector2:
	var to := player_pos() - head_pos()
	return to.normalized() if to.length() > 0.5 else aim


func player_distance() -> float:
	return head_pos().distance_to(player_pos())


func windup_ratio() -> float:
	return clampf(time / maxf(windup, 0.01), 0.0, 1.0)


## Bentuk B sedang aktif?
func is_b() -> bool:
	return boss != null and is_instance_valid(boss) and boss.is_form_b()


## Ambil kotak dari stok bersama (maks 50 hidup).
func take_cubes(count: int, at: Vector2) -> Array[GFase2Cube]:
	if boss == null or not is_instance_valid(boss) or boss.cubes == null:
		var empty: Array[GFase2Cube] = []
		return empty
	return boss.cubes.take(count, at)


## Lukai Bara satu kali lewat jalur arena (efek, bunyi, kebal ikut arena).
func hit_player(dmg: int, dir: Vector2, kb: float) -> int:
	if boss == null or not is_instance_valid(boss):
		return 0
	var dealt := boss.hit_player(dmg, dir, kb)
	if dealt > 0:
		landed = true
	return dealt


func player_in_circle(at: Vector2, r: float) -> bool:
	var pl: ArenaActor = arena.player_actor() if arena != null and is_instance_valid(arena) else null
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return false
	return pl.center().distance_to(at) <= r + pl.radius


## Bunyi bos dari file (lihat BossSfx.gd). Diam saja kalau arena bukan arena bos.
func cue(cue_name: String, pitch := 1.0, vol := 0.0) -> void:
	GBossSfx.cue(arena, cue_name, pitch, vol)


func sfx() -> ArenaSfx:
	return arena.sfx() if arena != null and is_instance_valid(arena) else null
