class_name WaveSpawner
extends Node
## Mengatur gelombang musuh: memunculkan musuh satu per satu dengan jeda
## (bukan sekaligus — biar tidak ada "tembok musuh" yang langsung mengepung),
## memastikan musuh muncul jauh dari Bara dan tidak di dalam asteroid, lalu
## memberi tahu arena saat gelombang selesai.
##
## Sinyal:
##   wave_started(index, wave)  sebelum musuh pertama muncul (untuk banner)
##   enemy_spawned(enemy)
##   wave_cleared(index)        semua musuh gelombang ini mati
##   all_cleared()              gelombang terakhir selesai

signal wave_started(index: int, wave: WaveData)
signal enemy_spawned(enemy: ArenaEnemy)
signal wave_cleared(index: int)
signal all_cleared()

## Jeda antar musuh dalam satu gelombang (detik waktu dunia).
const SPAWN_GAP := 0.55
## Musuh pertama muncul setelah banner gelombang sempat terbaca.
const FIRST_DELAY := 1.0

var waves: Array[WaveData] = []
var arena: BattleArena = null
var current := -1
## Musuh yang masih menunggu giliran muncul pada gelombang ini.
var pending: Array[EnemyData] = []
var running := false

var _timer := 0.0
var _alive := 0
var _rng := RandomNumberGenerator.new()


func setup(arena_node: BattleArena, list: Array[WaveData], rng_seed := 0) -> void:
	arena = arena_node
	waves = list
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()


func wave_count() -> int:
	return waves.size()


## Mulai gelombang berikutnya. Mengembalikan false kalau sudah habis.
func next_wave() -> bool:
	if current >= waves.size():
		return false   # sudah selesai; all_cleared sudah pernah dikirim
	current += 1
	if current >= waves.size():
		running = false
		all_cleared.emit()
		return false
	var w := waves[current]
	pending.clear()
	for e in w.enemies:
		if e != null:
			pending.append(e)
	_alive = 0
	_timer = FIRST_DELAY
	running = true
	wave_started.emit(current, w)
	if pending.is_empty():
		# Gelombang kosong (data salah): jangan macet, langsung anggap selesai.
		push_warning("WaveSpawner: gelombang %d tidak punya musuh" % (current + 1))
		_finish_wave()
	return true


## Jumlah musuh gelombang ini yang masih hidup + belum muncul.
func remaining() -> int:
	return _alive + pending.size()


func tick(dt: float) -> void:
	if not running or pending.is_empty():
		return
	_timer -= dt
	if _timer > 0.0:
		return
	_timer = SPAWN_GAP
	var data: EnemyData = pending.pop_front()
	_spawn(data)


func _spawn(data: EnemyData) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var e := ArenaEnemy.create(data, arena)
	e.position = _spawn_point(e.radius)
	e.set_meta("spawn_pos", e.position)   # untuk tes & debug
	_alive += 1
	e.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
	enemy_spawned.emit(e)


func _on_enemy_died(_actor: ArenaActor) -> void:
	_alive = maxi(_alive - 1, 0)
	if running and _alive == 0 and pending.is_empty():
		_finish_wave()


func _finish_wave() -> void:
	running = false
	wave_cleared.emit(current)
	# Gelombang terakhir: langsung umumkan menang (tanpa menunggu next_wave()).
	if current >= waves.size() - 1:
		current = waves.size()
		all_cleared.emit()


## Sudah tidak ada gelombang lagi?
func is_finished() -> bool:
	return current >= waves.size()


## Titik muncul: di dalam arena, jauh dari Bara, tidak di asteroid, dan
## sebisa mungkin di luar layar (atau di tepinya) supaya terasa datang.
func _spawn_point(r: float) -> Vector2:
	var size := ArenaConfig.ARENA_SIZE
	var m := ArenaConfig.SPAWN_MARGIN + r
	var player_pos := size * 0.5
	var pl: ArenaActor = arena.player_actor()
	if pl != null:
		player_pos = pl.global_position
	var view := Vector2(320.0, 180.0)
	var best := Vector2(m, m + 22.0)
	var best_score := -INF
	for i in 24:
		var p := Vector2(_rng.randf_range(m, size.x - m), _rng.randf_range(m + 22.0, size.y - m))
		var d := p.distance_to(player_pos)
		if d < ArenaConfig.SPAWN_MIN_DISTANCE:
			continue
		var blocked := false
		for ob: Dictionary in arena.obstacles():
			if p.distance_to(ob["pos"]) < float(ob["radius"]) + r + 8.0:
				blocked = true
				break
		if blocked:
			continue
		# Nilai: lebih suka sedikit di luar layar (tidak terlalu jauh juga).
		var off := Vector2(absf(p.x - player_pos.x) - view.x * 0.5, absf(p.y - player_pos.y) - view.y * 0.5)
		var outside := maxf(off.x, off.y)
		var score := -absf(outside - 30.0) + _rng.randf() * 20.0
		if score > best_score:
			best_score = score
			best = p
	return best
