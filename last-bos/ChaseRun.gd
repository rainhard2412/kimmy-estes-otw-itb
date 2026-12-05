class_name LastBossChase
extends Node2D
## LORONG KABUR — fase 3 bagian akhir. Kamera NAIK terus sementara Bara
## menyusuri lorong lurus; Amora menembaki dari belakang dan Bara harus pindah
## LAJUR untuk menghindar.
##
## Serangannya TIDAK bisa dibalas: arena sudah keluar dari State.FIGHT, jadi
## semua tombol serang mati (lihat LastBossArena.begin_flee). Yang tersisa hanya
## menghindar — itu inti rasa "frustrasi lalu kabur".
##
## LAJUR: ada LANES lajur berjarak LANE_GAP px, berpusat di x lorong. Bara
## "ditempel" ke lajurnya (posisi x diinterpolasi), jadi pemain menekan
## kiri/kanan untuk PINDAH LAJUR, bukan bergerak bebas. Ini membuat serangan
## mudah dibaca: satu serangan = satu/dua lajur tertutup.
##
## Serangan (dipilih acak, tidak pernah menutup SEMUA lajur):
##   LASER  satu-dua lajur disinari dari atas (amora_laser.gdshader)
##   AURA   ledakan aura di satu lajur (aura_blast.gdshader)
##   WALL   dinding berlubang datang dari depan: Bara harus di lubangnya
##
## Semua visual dari shader/kode. Tidak ada gambar.

signal escaped
## Satu serangan lorong dimulai (dipakai tes/foto): daftar lajur yang kena.
signal attack_started(lanes: Array)

enum Kind { LASER, AURA, WALL }

var arena: LastBossArena = null
var boss: LastBoss = null

## Lajur Bara sekarang (0..LANES-1) dan lajur tujuan.
var lane := 0
var _lane_x := 0.0
## Ketinggian Bara di lorong (dunia). Disimpan sendiri, bukan dibaca dari Bara,
## supaya input atas/bawah atau dorongan kena serangan tidak menggesernya.
var _run_y := 0.0
## Sumbu tengah lorong (x dunia) — tetap, karena lorongnya "lurus terus".
var _center_x := 0.0
## Berapa jauh lorong sudah ditempuh (px). Dipakai kamera & latar.
var scrolled := 0.0
var _t := 0.0
var _next_attack := 1.2
var _rng := RandomNumberGenerator.new()
var _done := false
## Serangan yang masih hidup.
var _strikes: Array[LastBossChaseStrike] = []
## Sudah pernah menekan tombol serang? (untuk pesan "tidak ada gunanya")
var _tried_attack := false
var _hint_shown := false


static func make(arena_node: LastBossArena, boss_node: LastBoss, seed_value := 0) -> LastBossChase:
	var c := LastBossChase.new()
	c.arena = arena_node
	c.boss = boss_node
	if seed_value != 0:
		c._rng.seed = seed_value
	else:
		c._rng.randomize()
	return c


func _ready() -> void:
	z_index = 5
	# Jalan SETELAH Bara di tiap frame fisika: Bara masih memproses inputnya
	# sendiri (atas/bawah/kiri/kanan), lalu lorong menimpa posisinya ke lajur.
	# Tanpa ini Bara bisa melayang keluar lajur dengan tombol atas/bawah.
	process_physics_priority = 100
	var pl := _player()
	_center_x = ArenaConfig.ARENA_SIZE.x * 0.5
	# Mulai dari lajur terdekat ke posisi Bara sekarang.
	if pl != null:
		lane = lane_at(pl.center().x)
		_run_y = pl.global_position.y
	else:
		lane = int(LastBossConfig.LANES / 2)
	_lane_x = lane_x(lane)
	set_physics_process(true)


func _player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	var pl := arena.player_actor()
	return pl if pl != null and is_instance_valid(pl) else null


## Posisi x (dunia) lajur `i`.
func lane_x(i: int) -> float:
	var mid := float(LastBossConfig.LANES - 1) * 0.5
	return _center_x + (float(i) - mid) * LastBossConfig.LANE_GAP


## Lajur terdekat dari posisi x dunia.
func lane_at(x: float) -> int:
	var mid := float(LastBossConfig.LANES - 1) * 0.5
	var i := int(round((x - _center_x) / LastBossConfig.LANE_GAP + mid))
	return clampi(i, 0, LastBossConfig.LANES - 1)


## Seberapa jauh fase ini sudah berjalan (0..1). Dipakai menaikkan tekanan.
func pressure() -> float:
	return clampf(_t / maxf(LastBossConfig.FLEE_TIME, 0.01), 0.0, 1.0)


func scroll_speed() -> float:
	return lerpf(LastBossConfig.SCROLL_SPEED, LastBossConfig.SCROLL_SPEED_END, pressure())


func is_done() -> bool:
	return _done


## Serangan yang masih hidup (tes/foto).
func strikes() -> Array[LastBossChaseStrike]:
	return _strikes


func _physics_process(delta: float) -> void:
	if _done or arena == null or not is_instance_valid(arena):
		return
	# Fase ini berjalan di waktu NYATA: arena memakai State.INTRO (time_scale 1),
	# tapi kalau nanti ada hitstop kita tidak ingin lorong ikut tersendat.
	var dt := delta
	_t += dt
	scrolled += scroll_speed() * dt

	_read_input()
	_move_player(dt)
	_chase_boss(dt)
	_tick_attacks(dt)
	_prune()
	queue_redraw()

	if _t >= LastBossConfig.FLEE_TIME:
		_finish()


## Kiri/kanan = pindah lajur (satu tekan = satu lajur). Dash dipakai untuk
## pindah DUA lajur sekaligus — tetap berguna, jadi pemain tidak merasa lumpuh.
func _read_input() -> void:
	if Input.is_action_just_pressed(ArenaInput.LEFT):
		lane = maxi(lane - 1, 0)
	elif Input.is_action_just_pressed(ArenaInput.RIGHT):
		lane = mini(lane + 1, LastBossConfig.LANES - 1)
	if Input.is_action_just_pressed(ArenaInput.DASH):
		# Dash melompati satu lajur tambahan ke arah terakhir yang ditekan.
		var dir := 0
		if Input.is_action_pressed(ArenaInput.LEFT):
			dir = -1
		elif Input.is_action_pressed(ArenaInput.RIGHT):
			dir = 1
		if dir != 0:
			lane = clampi(lane + dir * 2, 0, LastBossConfig.LANES - 1)
			var s := arena.sfx()
			if s != null:
				s.dash()
	if not _tried_attack and (Input.is_action_just_pressed(ArenaInput.ATTACK) \
			or Input.is_action_just_pressed(ArenaInput.SKILL1) \
			or Input.is_action_just_pressed(ArenaInput.ULT)):
		_tried_attack = true
		arena.show_hint("serangan tidak ada artinya... TERUS LARI!", 2.5)
	if not _hint_shown and _t > 0.5:
		_hint_shown = true
		arena.show_hint("KIRI/KANAN pindah lajur — DASH lompat dua lajur!", 4.0)


## Bara ditempel ke lajurnya dan ikut naik bersama lorong.
func _move_player(dt: float) -> void:
	var pl := _player()
	if pl == null:
		return
	var want_x := lane_x(lane)
	_lane_x = move_toward(_lane_x, want_x,
		(LastBossConfig.LANE_GAP / maxf(LastBossConfig.LANE_SHIFT, 0.01)) * dt)
	# Bara terbang ke atas bersama lorong; posisi y-nya tetap di layar karena
	# kamera ikut naik (lihat LastBossArena._update_camera saat chase aktif).
	_run_y -= scroll_speed() * dt
	pl.global_position = Vector2(_lane_x, _run_y)
	pl.velocity = Vector2.ZERO
	pl.knock = Vector2.ZERO
	# Tanpa ini batas arena menahan Bara: lorong memang keluar dari arena.
	pl.free_of_walls = true
	pl.rig.lean = clampf((want_x - _lane_x) / LastBossConfig.LANE_GAP, -1.0, 1.0) * 0.5


## Amora membayang di belakang (bawah layar), ikut naik — terasa dikejar.
func _chase_boss(_dt: float) -> void:
	var pl := _player()
	if pl == null or boss == null or not is_instance_valid(boss):
		return
	boss.global_position = Vector2(_center_x,
		pl.global_position.y + LastBossConfig.PHASE3_CHASE_BEHIND)


# ------------------------------------------------------------------ serangan

func _tick_attacks(dt: float) -> void:
	_next_attack -= dt
	if _next_attack > 0.0:
		return
	var p := pressure()
	var gap_a: Vector2 = LastBossConfig.LANE_ATTACK_GAP
	var gap_b: Vector2 = LastBossConfig.LANE_ATTACK_GAP_END
	_next_attack = _rng.randf_range(lerpf(gap_a.x, gap_b.x, p), lerpf(gap_a.y, gap_b.y, p))
	_spawn_attack()


func _spawn_attack() -> void:
	var pl := _player()
	if pl == null:
		return
	var p := pressure()
	# Makin ke akhir makin banyak lajur tertutup, tapi SELALU menyisakan jalan.
	var max_block := 1 if p < 0.35 else (2 if p < 0.75 else 3)
	var block := _pick_lanes(_rng.randi_range(1, max_block))
	if block.is_empty():
		return
	var kind: Kind = Kind.LASER
	var roll := _rng.randf()
	if roll < 0.25:
		kind = Kind.AURA
		block = block.slice(0, 1)   # aura selalu satu lajur
	elif roll < 0.45 and p > 0.35:
		kind = Kind.WALL
	var telegraph := lerpf(LastBossConfig.LANE_TELEGRAPH, LastBossConfig.LANE_TELEGRAPH_END, p)
	var s := LastBossChaseStrike.make(self, kind, block, telegraph)
	add_child(s)
	_strikes.append(s)
	attack_started.emit(block)
	var sfx := arena.sfx()
	if sfx != null:
		sfx.tick()


## Pilih `count` lajur untuk ditutup, SELALU menyisakan minimal satu lajur aman
## yang bisa dicapai Bara (tetangga lajurnya sekarang). Tanpa jaminan ini fase
## kabur jadi tidak adil — pemain kena tanpa bisa berbuat apa-apa.
func _pick_lanes(count: int) -> Array:
	var n := LastBossConfig.LANES
	count = clampi(count, 1, n - 1)
	# Lajur yang masih bisa dicapai Bara selama tanda bahaya: sekarang +-2
	# (dash melompat dua lajur).
	var reachable: Array = []
	for d in [-2, -1, 0, 1, 2]:
		var i: int = lane + int(d)
		if i >= 0 and i < n:
			reachable.append(i)
	var all: Array = []
	for i in n:
		all.append(i)
	for _try in 20:
		all.shuffle()
		var pick: Array = all.slice(0, count)
		# Masih ada lajur yang bisa dicapai DAN tidak kena?
		var safe_exists := false
		for i: int in reachable:
			if not pick.has(i):
				safe_exists = true
				break
		if safe_exists:
			return pick
	# Mustahil sampai sini (count <= n-1), tapi aman: tutup satu lajur saja.
	return [all[0]]


func _prune() -> void:
	_strikes = _strikes.filter(func(s: Variant) -> bool:
		return is_instance_valid(s) and not (s as LastBossChaseStrike).finished)


func _finish() -> void:
	if _done:
		return
	_done = true
	var pl := _player()
	if pl != null:
		pl.free_of_walls = false
	for s in _strikes:
		if is_instance_valid(s):
			s.queue_free()
	_strikes.clear()
	escaped.emit()


# ------------------------------------------------------------------ gambar lorong

## Lorong digambar lewat kode: dinding energi di kedua sisi + garis lajur yang
## mengalir ke bawah (memberi rasa KECEPATAN), semua bergerak bersama `scrolled`.
func _draw() -> void:
	var pl := _player()
	if pl == null:
		return
	var n := LastBossConfig.LANES
	var left := lane_x(0) - LastBossConfig.LANE_GAP * 0.5
	var right := lane_x(n - 1) + LastBossConfig.LANE_GAP * 0.5
	var y0 := pl.global_position.y - 260.0
	var y1 := pl.global_position.y + 220.0

	# Garis lajur: putus-putus yang mengalir ke bawah.
	for i in n:
		var x := lane_x(i)
		var is_mine := i == lane
		var col := Color(0.55, 0.35, 0.95, 0.16)
		if is_mine:
			col = Color(0.9, 0.75, 1.0, 0.3)
		# Potongan garis bergerak: offset mengikuti scrolled.
		var seg := 26.0
		var off := fposmod(scrolled, seg * 2.0)
		var y := y0 - off
		while y < y1:
			draw_line(to_local(Vector2(x, y)), to_local(Vector2(x, y + seg)), col, 1.0)
			y += seg * 2.0

	# Dinding energi di kedua sisi (keluar lajur = masuk dinding).
	for wx in [left, right]:
		var a := 0.5 + 0.2 * sin(_t * 5.0 + wx * 0.05)
		draw_line(to_local(Vector2(wx, y0)), to_local(Vector2(wx, y1)),
			Color(1.2, 0.5, 1.4, a * 0.5), 3.0)
		draw_line(to_local(Vector2(wx, y0)), to_local(Vector2(wx, y1)),
			Color(2.0, 1.6, 2.4, a), 1.0)

	# Bintang/partikel yang melesat ke bawah: penanda kecepatan.
	for i in 28:
		var h := fposmod(float(i) * 97.3, 1.0)
		var x := lerpf(left + 6.0, right - 6.0, h)
		var speed := 1.4 + fposmod(float(i) * 0.41, 1.0) * 1.6
		var y := y0 + fposmod(float(i) * 61.7 + scrolled * speed, y1 - y0)
		var len_ := 6.0 + speed * 5.0
		draw_line(to_local(Vector2(x, y)), to_local(Vector2(x, y + len_)),
			Color(1.0, 0.9, 1.0, 0.3), 1.0)

	# Penanda lajur Bara: panah kecil di bawahnya (membantu membaca posisi).
	var mx := lane_x(lane)
	var my := pl.global_position.y + 16.0
	draw_circle(to_local(Vector2(mx, my)), 2.5, Color(1.6, 1.4, 2.0, 0.8))
