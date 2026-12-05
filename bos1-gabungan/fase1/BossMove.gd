class_name GBossMove
extends RefCounted
## Dasar semua KREASI Good Boy. Satu kreasi = satu cara bos memakai baloknya:
## pedang, kapak, tameng, kurungan, bumerang, gasing.
##
## Kreasi tidak punya node sendiri. Dia meminjam balok dari kepala, menulis
## `target_position` + `target_rotation` balok itu tiap frame, lalu
## mengembalikan yang masih hidup saat selesai. Jadi menambah kreasi baru
## cukup satu file di moves/ tanpa menyentuh kepala atau balok.
##
## SIKLUS
##   start()           sekali: pinjam balok, tentukan bentuk
##   tick(dt)          tiap frame: gerakkan balok, periksa kena
##   draw_telegraph()  gambar tanda serangan (dipanggil overlay kepala)
##   cancel()          dipotong (bos lumpuh / mati): balok dibebaskan
##
## ATURAN: ancang-ancang TIDAK boleh bisa dibatalkan oleh pukulan Bara. Kalau
## bisa, spam serangan dasar membuat bos tidak pernah menyerang (pelajaran dari
## musuh lama, lihat battle-new/HANDOFF.md).

## Nama untuk banner & statistik otak.
var id: StringName = &"move"
var label := "KREASI"
var boss: GBossHead = null
var arena: BattleArena = null
## true = kreasi sudah habis, kepala boleh berpikir lagi.
var finished := false
## Balok yang dipinjam kreasi ini.
var blocks: Array[GBossBlock] = []
## Arah bidik (terkunci setelah GBossConfig.AIM_LOCK_AT).
var aim := Vector2.RIGHT
var aim_locked := false
## Lama ancang-ancang & kemajuannya 0..1 (dipakai tanda serangan).
var windup := 0.6
var time := 0.0
## true kalau kreasi ini sudah menyentuh Bara (dipakai otak untuk belajar).
var landed := false

var _rng: RandomNumberGenerator = null


func setup(head: GBossHead) -> void:
	boss = head
	arena = head.arena
	_rng = head.rng()


func rng() -> RandomNumberGenerator:
	return _rng if _rng != null else RandomNumberGenerator.new()


## Berapa balok yang dibutuhkan kreasi ini. Otak tidak akan memilih kreasi
## yang baloknya tidak cukup.
func blocks_needed() -> int:
	return 1


## Berapa balok yang DIINGINKAN (dipinjam sebanyak ini kalau cadangan cukup).
## Default = sama dengan kebutuhan minimum.
func blocks_wanted() -> int:
	return blocks_needed()


## true = kreasi ini mati kalau baloknya habis (pedang tanpa bilah = batal).
## Tameng & kurungan juga true. Hanya kreasi tanpa balok yang false.
func needs_blocks() -> bool:
	return true


func blocks_left() -> int:
	var n := 0
	for b in blocks:
		if is_instance_valid(b) and b.is_alive():
			n += 1
	return n


## Override: dipanggil sekali saat kreasi dimulai (balok sudah dipinjam).
func _on_start() -> void:
	pass


## Override: satu langkah kreasi.
func _on_tick(_dt: float) -> void:
	pass


## Override: tanda serangan, digambar di ruang LOKAL kepala.
func _on_draw(_c: CanvasItem) -> void:
	pass


## Override: bersihkan sisa (mis. kembalikan balok ke cadangan).
func _on_end() -> void:
	pass


# ------------------------------------------------------------------ dipanggil kepala

func start(borrowed: Array[GBossBlock]) -> void:
	blocks = borrowed
	for b in blocks:
		if is_instance_valid(b):
			b.in_formation = true
	aim = aim_to_player()
	_on_start()


func tick(dt: float) -> void:
	if finished:
		return
	time += dt
	# Bidikan mengikuti Bara sampai terkunci, lalu diam (pemain masih punya
	# waktu untuk menghindar — sama seperti musuh lama).
	if not aim_locked:
		if time / maxf(windup, 0.01) >= GBossConfig.AIM_LOCK_AT:
			aim_locked = true
		else:
			aim = aim_to_player()
	_on_tick(dt)


func draw_telegraph(c: CanvasItem) -> void:
	if not finished:
		_on_draw(c)


## Selesai normal.
func finish() -> void:
	if finished:
		return
	finished = true
	_on_end()
	_release()


## Dipotong karena bos lumpuh / mati.
func cancel() -> void:
	if finished:
		return
	finished = true
	_on_end()
	_release()


func _release() -> void:
	var alive: Array = []
	for b in blocks:
		if is_instance_valid(b) and b.is_alive():
			b.in_formation = false
			b.hostile = false
			b.touch_damage = 0
			alive.append(b)
	if boss != null and is_instance_valid(boss):
		boss.return_blocks(alive)
	blocks.clear()


## Dipanggil kepala kalau salah satu balok kreasi ini hancur.
func on_block_lost(b: GBossBlock) -> void:
	blocks.erase(b)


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


## Kemajuan ancang-ancang 0..1.
func windup_ratio() -> float:
	return clampf(time / maxf(windup, 0.01), 0.0, 1.0)


## Balok hidup di kreasi ini (aman untuk di-loop).
func live_blocks() -> Array[GBossBlock]:
	var out: Array[GBossBlock] = []
	for b in blocks:
		if is_instance_valid(b) and b.is_alive():
			out.append(b)
	return out


## Pasang sifat "menyakiti" ke semua balok kreasi ini.
func set_hostile(on: bool, dmg := 0, kb := 0.0, cooldown := 0.6) -> void:
	for b in live_blocks():
		b.hostile = on
		b.touch_damage = dmg
		b.touch_knockback = kb
		b.touch_cooldown = cooldown


## Lukai Bara satu kali lewat jalur arena (efek & bunyi konsisten).
func hit_player(dmg: int, dir: Vector2, kb: float) -> int:
	if boss == null or not is_instance_valid(boss):
		return 0
	var dealt := boss.hit_player(dmg, dir, kb)
	if dealt > 0:
		landed = true
	return dealt


## Bara sedang berada dalam lingkaran ini?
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
