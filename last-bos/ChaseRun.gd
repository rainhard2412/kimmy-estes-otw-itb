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
## BARIS (5 Des 2026 sesi 4, pemilik: "player bukan hanya kanan kiri tapi bisa
## naik turun juga untuk menghindari serangannya"): selain lajur, ada ROWS baris
## ketinggian berjarak ROW_GAP px DI SEKITAR garis dasar lorong yang naik.
## ATAS/BAWAH memindahkan baris. Jadi sekarang ada kisi LANES x ROWS tempat
## berdiri, dan serangan bisa menutup LAJUR (kolom) atau BARIS (ketinggian) —
## jauh lebih sulit daripada hanya kiri/kanan.
##
## Kamera mengikuti GARIS DASAR lorong (bukan Bara), jadi saat Bara pindah baris
## dia benar-benar bergerak di layar — kalau kamera mengikutinya, perpindahan
## baris tidak akan terlihat sama sekali.
##
## Serangan (dipilih acak, tidak pernah menutup SEMUA petak yang terjangkau):
##   LASER  satu-dua lajur disinari dari atas (amora_laser.gdshader)
##   AURA   ledakan aura di satu petak (aura_blast.gdshader)
##   WALL   dinding berlubang datang dari depan: Bara harus di lubangnya
##   BARIS  pita mendatar menutup satu/dua BARIS: Bara harus naik/turun
##   CATUR  (6 Des 2026) petak selang-seling menyala seperti papan catur: Bara
##          harus melangkah SATU petak lurus (dash dua petak justru mendarat di
##          petak yang sama-sama bahaya — dash bukan jawaban di sini)
##   KOMBO  (6 Des 2026) laser tegak + pita mendatar sekaligus: satu-satunya
##          petak aman ada di perpotongan lajur & baris yang kosong
##   INTI   (6 Des 2026) bola cahaya muncul di satu petak; diambil = kebal sesaat.
##          Letaknya sengaja agak keluar jalur: berisiko tapi menguntungkan
##
## Semua visual dari shader/kode. Tidak ada gambar.

signal escaped
## Satu serangan lorong dimulai (dipakai tes/foto): daftar lajur yang kena.
signal attack_started(lanes: Array)

enum Kind { LASER, AURA, WALL, ROW, CELLS }

var arena: LastBossArena = null
var boss: LastBoss = null

## Lajur Bara sekarang (0..LANES-1) dan lajur tujuan.
var lane := 0
var _lane_x := 0.0
## Baris Bara sekarang (0..ROWS-1) dan ketinggian terinterpolasinya.
var row := 0
var _row_off := 0.0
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
## INTI CAHAYA: petak (lajur, baris) tempat inti berada (-1 = tidak ada), sisa
## umurnya, dan hitung mundur sampai inti berikutnya.
var _orb_cell := Vector2i(-1, -1)
var _orb_life := 0.0
var _orb_next := 6.0
## Jumlah inti yang sudah diambil (tes / statistik).
var orbs_taken := 0
## Jumlah serangan per jenis yang sudah dimulai (tes: variasi gameplay).
var kind_counts := {}
## Lorong ini berada di DIMENSI PUTIH (latar putih): garis & partikel memakai
## warna GELAP supaya terbaca di atas putih (warna terang lama hilang di putih).
var white_dimension := true
## PORTAL KABUR di ujung lorong (asset/LastBoss/efekSerangan/portalkaburfase3.png).
## Mendekat seiring waktu; saat waktu habis Bara masuk ke dalamnya.
var _portal: Sprite2D = null
const PORTAL_TEX := preload("res://asset/LastBoss/efekSerangan/portalkaburfase3.png")
## Lebar portal di layar (px) saat sudah dekat.
const PORTAL_SIZE := 150.0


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
	# Mulai di baris tengah (garis dasar lorong).
	row = int(LastBossConfig.ROWS / 2)
	_row_off = row_offset(row)
	# Portal kabur: di ujung lorong, jauh di depan, makin dekat seiring waktu.
	_portal = Sprite2D.new()
	_portal.texture = PORTAL_TEX
	_portal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portal.z_index = -2   # di belakang serangan & Bara
	_portal.modulate.a = 0.0
	add_child(_portal)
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


## Geseran ketinggian baris `i` dari garis dasar lorong (px). Baris 0 = paling
## ATAS (lebih jauh ke depan), baris terakhir = paling BAWAH.
func row_offset(i: int) -> float:
	var mid := float(LastBossConfig.ROWS - 1) * 0.5
	return (float(i) - mid) * LastBossConfig.ROW_GAP


## Garis dasar lorong (y dunia) — ikut naik bersama scroll. Kamera mengikuti
## garis ini, bukan Bara, supaya perpindahan baris terlihat di layar.
func baseline_y() -> float:
	return _run_y


## Ketinggian (y dunia) baris `i` sekarang.
func row_y(i: int) -> float:
	return _run_y + row_offset(i)


## Baris terdekat dari ketinggian y dunia.
func row_at(y: float) -> int:
	var mid := float(LastBossConfig.ROWS - 1) * 0.5
	var i := int(round((y - _run_y) / LastBossConfig.ROW_GAP + mid))
	return clampi(i, 0, LastBossConfig.ROWS - 1)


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
	_tick_portal()
	_tick_attacks(dt)
	_tick_orb(dt)
	_prune()
	queue_redraw()

	if _t >= LastBossConfig.FLEE_TIME:
		_finish()


## PORTAL KABUR di ujung lorong: muncul samar di paruh akhir lalu MEMBESAR &
## mendekat, jadi pemain melihat ke mana dia berlari. Tepat di akhir (FLEE_TIME)
## Bara masuk ke dalamnya.
func _tick_portal() -> void:
	if _portal == null or not is_instance_valid(_portal):
		return
	var p := pressure()
	# Mulai terlihat di 55% perjalanan.
	var k := clampf((p - 0.55) / 0.45, 0.0, 1.0)
	_portal.modulate.a = k * 0.95
	if k <= 0.0:
		return
	# Dari jauh di depan (atas) mendekat ke ketinggian Bara.
	var ahead := lerpf(520.0, 60.0, k)
	_portal.global_position = Vector2(_center_x, _run_y - ahead)
	var want := PORTAL_SIZE * lerpf(0.35, 1.0, k)
	var s := want / float(maxi(PORTAL_TEX.get_width(), 1))
	_portal.scale = Vector2.ONE * s
	_portal.rotation = _t * 0.5


## Kiri/kanan = pindah lajur, ATAS/BAWAH = pindah baris (satu tekan = satu
## petak). Dash melompati satu petak tambahan ke arah terakhir yang ditekan —
## tetap berguna, jadi pemain tidak merasa lumpuh.
func _read_input() -> void:
	if Input.is_action_just_pressed(ArenaInput.LEFT):
		lane = maxi(lane - 1, 0)
	elif Input.is_action_just_pressed(ArenaInput.RIGHT):
		lane = mini(lane + 1, LastBossConfig.LANES - 1)
	# ATAS = ke depan (baris lebih kecil), BAWAH = ke belakang.
	if Input.is_action_just_pressed(ArenaInput.UP):
		row = maxi(row - 1, 0)
	elif Input.is_action_just_pressed(ArenaInput.DOWN):
		row = mini(row + 1, LastBossConfig.ROWS - 1)
	if Input.is_action_just_pressed(ArenaInput.DASH):
		# Dash melompati satu petak tambahan ke arah yang sedang ditekan
		# (mendatar lebih diutamakan; kalau tidak ada, tegak).
		var dx := 0
		if Input.is_action_pressed(ArenaInput.LEFT):
			dx = -1
		elif Input.is_action_pressed(ArenaInput.RIGHT):
			dx = 1
		var dy := 0
		if Input.is_action_pressed(ArenaInput.UP):
			dy = -1
		elif Input.is_action_pressed(ArenaInput.DOWN):
			dy = 1
		if dx != 0:
			lane = clampi(lane + dx * 2, 0, LastBossConfig.LANES - 1)
		if dy != 0:
			row = clampi(row + dy * 2, 0, LastBossConfig.ROWS - 1)
		if dx != 0 or dy != 0:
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
		arena.show_hint("KIRI/KANAN & ATAS/BAWAH menghindar — DASH lompat dua petak!", 4.0)


## Bara ditempel ke petak (lajur x baris) dan ikut naik bersama lorong.
func _move_player(dt: float) -> void:
	var pl := _player()
	if pl == null:
		return
	var want_x := lane_x(lane)
	_lane_x = move_toward(_lane_x, want_x,
		(LastBossConfig.LANE_GAP / maxf(LastBossConfig.LANE_SHIFT, 0.01)) * dt)
	var want_off := row_offset(row)
	_row_off = move_toward(_row_off, want_off,
		(LastBossConfig.ROW_GAP / maxf(LastBossConfig.ROW_SHIFT, 0.01)) * dt)
	# Garis dasar lorong terbang ke atas; Bara duduk di baris-nya relatif itu.
	# Kamera mengikuti garis dasar (lihat LastBossArena._update_camera), jadi
	# geseran baris benar-benar terlihat di layar.
	_run_y -= scroll_speed() * dt
	pl.global_position = Vector2(_lane_x, _run_y + _row_off)
	pl.velocity = Vector2.ZERO
	pl.knock = Vector2.ZERO
	# Tanpa ini batas arena menahan Bara: lorong memang keluar dari arena.
	pl.free_of_walls = true
	pl.rig.lean = clampf((want_x - _lane_x) / LastBossConfig.LANE_GAP, -1.0, 1.0) * 0.5


## Amora membayang di belakang (bawah layar), ikut naik — terasa dikejar.
## Mengikuti garis dasar (bukan Bara), supaya tidak ikut naik-turun saat Bara
## pindah baris.
func _chase_boss(_dt: float) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	boss.global_position = Vector2(_center_x, _run_y + LastBossConfig.PHASE3_CHASE_BEHIND)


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
	var telegraph := lerpf(LastBossConfig.LANE_TELEGRAPH, LastBossConfig.LANE_TELEGRAPH_END, p)
	# PAPAN CATUR: petak selang-seling. Paritas dipilih acak; langkah lurus satu
	# petak SELALU pindah paritas, jadi jalan selamat selalu ada.
	if p >= LastBossConfig.CHASE_CELLS_FROM and _rng.randf() < LastBossConfig.CHASE_CELLS_CHANCE:
		_launch(Kind.CELLS, [_rng.randi_range(0, 1)], telegraph + 0.2)
		return
	# KOMBO: laser tegak + pita mendatar bersamaan.
	if p >= LastBossConfig.CHASE_COMBO_FROM and _rng.randf() < LastBossConfig.CHASE_COMBO_CHANCE:
		var combo := plan_combo(lane, row)
		_launch(Kind.LASER, combo["lanes"], telegraph + 0.15)
		_launch(Kind.ROW, combo["rows"], telegraph + 0.15)
		return
	# BARIS: pita mendatar menutup satu/dua BARIS — memaksa naik/turun. Sejak
	# awal sudah muncul (bukan hanya di akhir) supaya atas/bawah benar-benar
	# dipakai, dan makin sering seiring tekanan.
	if _rng.randf() < lerpf(0.22, 0.38, p):
		var rows := _pick_rows(1 if p < 0.55 else _rng.randi_range(1, 2))
		if not rows.is_empty():
			_launch(Kind.ROW, rows, telegraph)
			return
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
	_launch(kind, block, telegraph)


func _launch(kind: Kind, block: Array, telegraph: float) -> void:
	kind_counts[kind] = int(kind_counts.get(kind, 0)) + 1
	var s := LastBossChaseStrike.make(self, kind, block, telegraph)
	# AURA mengunci ke BARIS Bara saat ini (ledakan di satu petak, bukan satu
	# lajur penuh) — jadi bisa dihindari dengan pindah lajur ATAU baris.
	s.row_hint = row
	add_child(s)
	_strikes.append(s)
	attack_started.emit(block)
	var sfx := arena.sfx()
	if sfx != null:
		sfx.tick()


## Pilih `count` BARIS untuk ditutup, SELALU menyisakan minimal satu baris aman
## yang bisa dicapai Bara (+-2 baris = semua baris, karena dash lompat dua).
## Sama seperti `_pick_lanes`: tanpa jaminan ini kabur jadi tidak adil.
func _pick_rows(count: int) -> Array:
	var n := LastBossConfig.ROWS
	count = clampi(count, 1, n - 1)
	var reachable: Array = []
	for d in [-2, -1, 0, 1, 2]:
		var i: int = row + int(d)
		if i >= 0 and i < n:
			reachable.append(i)
	var all: Array = []
	for i in n:
		all.append(i)
	for _try in 20:
		all.shuffle()
		var pick: Array = all.slice(0, count)
		for i: int in reachable:
			if not pick.has(i):
				return pick
	return [all[0]]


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

# ------------------------------------------------------------------ KOMBO & INTI CAHAYA

## Rencana KOMBO (laser tegak + pita mendatar) dari petak (lajur `at_lane`, baris
## `at_row`). Kembalikan {"lanes": [...], "rows": [...]}. DIJAMIN ada petak aman
## (lajur tidak tertutup DAN baris tidak tertutup) dalam jangkauan +-2 lajur/baris.
## Tanpa jaminan ini kombo bisa menutup semua petak yang terjangkau (tidak adil).
func plan_combo(at_lane: int, at_row: int) -> Dictionary:
	var nl := LastBossConfig.LANES
	var nr := LastBossConfig.ROWS
	var lanes_all: Array = []
	for i in nl:
		lanes_all.append(i)
	var rows_all: Array = []
	for i in nr:
		rows_all.append(i)
	for _try in 40:
		lanes_all.shuffle()
		rows_all.shuffle()
		var bl: Array = lanes_all.slice(0, _rng.randi_range(1, 2))
		var br: Array = rows_all.slice(0, 1)
		if combo_safe_exists(at_lane, at_row, bl, br):
			return {"lanes": bl, "rows": br}
	# Cadangan pasti aman: satu lajur & satu baris yang bukan petak Bara sekarang.
	return {"lanes": [(at_lane + 1) % nl], "rows": [(at_row + 1) % nr]}


## Ada petak (lajur, baris) dalam jangkauan Bara yang lolos dari lajur `bl` DAN
## baris `br`? (jangkauan = +-2, karena dash melompat dua petak.)
static func combo_safe_exists(at_lane: int, at_row: int, bl: Array, br: Array) -> bool:
	for dl in [-2, -1, 0, 1, 2]:
		var l: int = at_lane + int(dl)
		if l < 0 or l >= LastBossConfig.LANES or bl.has(l):
			continue
		for dr in [-2, -1, 0, 1, 2]:
			var r: int = at_row + int(dr)
			if r < 0 or r >= LastBossConfig.ROWS or br.has(r):
				continue
			return true
	return false


## Inti cahaya: muncul di satu petak dekat Bara (+-1 lajur, +-1 baris, bukan
## petaknya sekarang), hidup beberapa detik. Bara yang berdiri di petak itu
## mengambilnya -> kebal ORB_INVULN detik.
func _tick_orb(dt: float) -> void:
	if _orb_cell.x >= 0:
		_orb_life -= dt
		if lane == _orb_cell.x and row == _orb_cell.y and _lane_x == lane_x(lane) \
				and absf(_row_off - row_offset(row)) < 1.0:
			_take_orb()
		elif _orb_life <= 0.0:
			_orb_cell = Vector2i(-1, -1)
		return
	_orb_next -= dt
	if _orb_next > 0.0:
		return
	var rng := LastBossConfig.ORB_EVERY
	_orb_next = _rng.randf_range(rng.x, rng.y)
	var cands: Array[Vector2i] = []
	for dl in [-1, 0, 1]:
		for dr in [-1, 0, 1]:
			var l: int = lane + int(dl)
			var r: int = row + int(dr)
			if (dl == 0 and dr == 0) or l < 0 or l >= LastBossConfig.LANES \
					or r < 0 or r >= LastBossConfig.ROWS:
				continue
			cands.append(Vector2i(l, r))
	if cands.is_empty():
		return
	_orb_cell = cands[_rng.randi_range(0, cands.size() - 1)]
	_orb_life = 4.0


func _take_orb() -> void:
	_orb_cell = Vector2i(-1, -1)
	orbs_taken += 1
	var pl := _player()
	if pl != null:
		pl.grant_invuln(LastBossConfig.ORB_INVULN)
	if arena != null and is_instance_valid(arena):
		arena.show_hint("INTI CAHAYA! kebal sesaat", 1.5)
		var s := arena.sfx()
		if s != null:
			s.ult()


## Posisi inti di dunia (null-safe: ZERO kalau tidak ada).
func orb_world_pos() -> Vector2:
	if _orb_cell.x < 0:
		return Vector2.ZERO
	return Vector2(lane_x(_orb_cell.x), row_y(_orb_cell.y))


func has_orb() -> bool:
	return _orb_cell.x >= 0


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
	var n := LastBossConfig.LANES
	var left := lane_x(0) - LastBossConfig.LANE_GAP * 0.5
	var right := lane_x(n - 1) + LastBossConfig.LANE_GAP * 0.5
	# Digambar relatif GARIS DASAR (bukan Bara): Bara bergeser naik/turun antar
	# baris, dan lorongnya sendiri tidak ikut bergeser.
	var y0 := _run_y - 260.0
	var y1 := _run_y + 220.0

	# Di DIMENSI PUTIH warna terang lama hilang di latar putih: pakai ungu tua.
	var wd := white_dimension
	var lane_col := Color(0.35, 0.2, 0.6, 0.28) if wd else Color(0.55, 0.35, 0.95, 0.16)
	var lane_mine := Color(0.45, 0.15, 0.75, 0.55) if wd else Color(0.9, 0.75, 1.0, 0.3)

	# Garis lajur: putus-putus yang mengalir ke bawah.
	for i in n:
		var x := lane_x(i)
		var is_mine := i == lane
		var col := lane_mine if is_mine else lane_col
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
		if wd:
			draw_line(to_local(Vector2(wx, y0)), to_local(Vector2(wx, y1)),
				Color(0.5, 0.1, 0.55, a * 0.5), 3.0)
			draw_line(to_local(Vector2(wx, y0)), to_local(Vector2(wx, y1)),
				Color(0.85, 0.2, 0.9, a), 1.0)
		else:
			draw_line(to_local(Vector2(wx, y0)), to_local(Vector2(wx, y1)),
				Color(1.2, 0.5, 1.4, a * 0.5), 3.0)
			draw_line(to_local(Vector2(wx, y0)), to_local(Vector2(wx, y1)),
				Color(2.0, 1.6, 2.4, a), 1.0)

	# Bintang/partikel yang melesat ke bawah: penanda kecepatan.
	var streak := Color(0.3, 0.2, 0.5, 0.32) if wd else Color(1.0, 0.9, 1.0, 0.3)
	for i in 28:
		var h := fposmod(float(i) * 97.3, 1.0)
		var x := lerpf(left + 6.0, right - 6.0, h)
		var speed := 1.4 + fposmod(float(i) * 0.41, 1.0) * 1.6
		var y := y0 + fposmod(float(i) * 61.7 + scrolled * speed, y1 - y0)
		var len_ := 6.0 + speed * 5.0
		draw_line(to_local(Vector2(x, y)), to_local(Vector2(x, y + len_)), streak, 1.0)

	# Penanda PETAK Bara: titik di lajur + garis baris, membantu membaca posisi
	# sekarang ada dua sumbu (lajur & baris).
	var mx := lane_x(lane)
	var my := _run_y + _row_off
	var mark_col := Color(0.5, 0.1, 0.7, 0.9) if wd else Color(1.6, 1.4, 2.0, 0.8)
	draw_circle(to_local(Vector2(mx, my + 16.0)), 2.5, mark_col)

	# Garis BARIS: tiga ketinggian tempat Bara bisa berdiri. Yang sedang dipakai
	# lebih terang. Tanpa ini pemain tidak tahu ada sumbu atas/bawah.
	for i in LastBossConfig.ROWS:
		var ry := _run_y + row_offset(i)
		var mine := i == row
		var rc: Color
		if wd:
			rc = Color(0.45, 0.15, 0.75, 0.5) if mine else Color(0.35, 0.25, 0.6, 0.22)
		else:
			rc = Color(0.85, 0.7, 1.0, 0.22) if mine else Color(0.55, 0.4, 0.9, 0.1)
		# Putus-putus mendatar, tidak sampai menutupi lorong.
		var seg2 := 18.0
		var x := left + 4.0
		while x < right - 4.0:
			draw_line(to_local(Vector2(x, ry)), to_local(Vector2(x + seg2 * 0.5, ry)), rc, 1.0)
			x += seg2

	# INTI CAHAYA: bola terang berdenyut + cincin, hilang pelan di akhir umurnya.
	if _orb_cell.x >= 0:
		var oc := to_local(orb_world_pos())
		var blink := 1.0 if _orb_life > 1.2 else (0.4 + 0.6 * absf(sin(_t * 18.0)))
		var pr := 6.0 + 1.5 * sin(_t * 8.0)
		draw_circle(oc, pr * 2.2, Color(1.0, 0.85, 0.3, 0.18 * blink))
		draw_circle(oc, pr, Color(1.0, 0.95, 0.6, 0.95 * blink))
		draw_arc(oc, pr * 1.8, 0.0, TAU, 24, Color(0.9, 0.6, 0.1, 0.9 * blink), 1.2)