extends Node
## Tes musuh baru di arena real-time: Dukun Penyembuh, Tombak, Mbah Bagas.
##   godot --headless --path . res://battle-new/tests/TestNewEnemies.tscn
## Terpisah dari test_arena.gd (milik tim arena). Gayanya sama: check(kondisi, pesan).
##
## Catatan penting: arena yang gelombangnya KOSONG langsung dianggap menang, dan
## saat menang time_scale jadi 0 (dunia berhenti). Jadi setiap tes memakai
## gelombang berisi musuh sungguhan lewat WaveSpawner, lalu musuhnya dipindah ke
## posisi yang diinginkan. Itu juga sekalian menguji jalur spawn yang asli.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

var failures := 0
var checks := 0
var sections_done := 0
const EXPECTED_SECTIONS := 15


func check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	await get_tree().physics_frame
	print("\n=== Data, pose & arah hadap ===")
	await test_data(); sections_done += 1
	print("\n=== Tombak: prediksi (matematika murni) ===")
	test_predict_math(); sections_done += 1
	print("\n=== Tombak: perilaku ===")
	await test_tombak(); sections_done += 1
	print("\n=== Mbah Bagas ===")
	await test_mbah(); sections_done += 1
	print("\n=== Dukun Penyembuh ===")
	await test_healer(); sections_done += 1
	print("\n=== Penimpa per-varian & angka aneh ===")
	await test_overrides(); sections_done += 1
	print("\n=== Gelombang ===")
	await test_waves(); sections_done += 1
	print("
=== A Cradle ===")
	await test_cradle(); sections_done += 1
	print("
=== A Cradle: serangan proyektil ===")
	await test_cradle_attacks(); sections_done += 1
	print("
=== A Cradle: attack_6 (laser) ===")
	await test_cradle_lasers(); sections_done += 1
	print("\n=== A Cradle: sub_attack ===")
	await test_cradle_sub_attack(); sections_done += 1
	print("
=== Mandate of Heaven ===")
	await test_mandate(); sections_done += 1
	print("\n=== Mandate: retakan kecil (laser & tentakel) ===")
	await test_mandate_batches(); sections_done += 1
	print("\n=== Mandate: tarikan & pusaran ===")
	await test_mandate_pull(); sections_done += 1
	print("\n=== Mandate: FASE 2 ===")
	await test_mandate_phase2(); sections_done += 1
	check(sections_done == EXPECTED_SECTIONS, "setiap bagian tes selesai sampai akhir")
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


# ------------------------------------------------------------------ bantu

## Arena dengan gelombang berisi `datas`. Menunggu semuanya muncul, lalu
## mengembalikan [arena, Bara, musuh...] (urutan musuh = urutan munculnya).
func arena_with(datas: Array, invincible := false) -> Array:
	var w := WaveData.new()
	var list: Array[EnemyData] = []
	for d in datas:
		list.append(d)
	w.enemies = list
	var wl: Array[WaveData] = [w]
	var a: BattleArena = ArenaScene.instantiate()
	a.waves = wl
	a.pace = 0.01
	a.obstacle_count = 0
	a.rng_seed = 4711
	a.invincible = invincible
	add_child(a)
	var guard := 0
	while a.living_enemies().size() < datas.size() and guard < 1200:
		guard += 1
		await get_tree().physics_frame
	var out: Array = [a, a.player_actor()]
	for e in a.living_enemies():
		out.append(e)
	return out


func kill_arena(a: Node) -> void:
	a.queue_free()
	await frames(2)


## Musuh "diparkir": tidak mengejar Bara selama tes (RECOVER yang sangat lama).
func park(e: ArenaEnemy) -> void:
	e.state = ArenaEnemy.State.RECOVER
	e._state_time = -100000.0
	e.velocity = Vector2.ZERO


## Musuh siap bergerak di posisi tertentu.
func place(e: ArenaEnemy, pos: Vector2) -> void:
	e.global_position = pos
	e.velocity = Vector2.ZERO
	e.knock = Vector2.ZERO
	e._invuln = 0.0
	e.state = ArenaEnemy.State.MOVE
	e._state_time = 0.0
	e.modulate.a = 1.0


# ------------------------------------------------------------------ data, pose, arah hadap

func test_data() -> void:
	for pair in [["healer", ArenaWaves.healer(), ArenaEnemy.Kind.HEALER],
			["tombak", ArenaWaves.tombak(), ArenaEnemy.Kind.TOMBAK],
			["mbah", ArenaWaves.mbah(), ArenaEnemy.Kind.MBAH]]:
		var e := ArenaEnemy.create(pair[1], null)
		check(e.kind == pair[2], "%s -> Kind yang benar" % pair[0])
		for pose in [&"idle", &"move", &"windup", &"attack", &"hurt", &"die"]:
			check(e.rig.has_pose(pose), "%s punya pose %s" % [pair[0], pose])
		e.free()
	# Data asli tetap EnemyData biasa (dipakai sistem lama juga).
	for path in ["res://data/enemies/healer.tres", "res://data/enemies/tombak.tres", "res://data/enemies/mbah_bagas.tres"]:
		var d: EnemyData = load(path)
		check(d != null and not (d is ArenaEnemyData), "%s = EnemyData biasa" % path.get_file())

	# Arah hadap diuji pada rig telanjang (tanpa AI yang mengganti pose tiap frame).
	var rig := PoseAnimator.new()
	add_child(rig)
	ArenaArt.apply_tombak_poses(rig)
	rig.facing_right = true
	rig.play(&"idle")
	var idle_right: bool = rig.sprite().flip_h
	rig.play(&"attack")
	var charge_right: bool = rig.sprite().flip_h
	check(idle_right and not charge_right,
		"Tombak menghadap kanan: gambar diam (aslinya menghadap kiri) dibalik, gambar serbu tidak")
	rig.facing_right = false
	rig.play(&"idle")
	check(not rig.sprite().flip_h, "Tombak menghadap kiri: gambar diam dipakai apa adanya")
	rig.play(&"attack")
	check(rig.sprite().flip_h, "Tombak menghadap kiri: gambar serbu dibalik")
	rig.queue_free()

	# Musuh lama tidak berubah perilakunya.
	var kr := PoseAnimator.new()
	add_child(kr)
	ArenaArt.apply_kapak_poses(kr)
	kr.facing_right = true
	kr.play(&"idle")
	check(not kr.sprite().flip_h, "Kapak menghadap kanan = tidak dibalik (seperti sebelumnya)")
	kr.facing_right = false
	kr.play(&"idle")
	check(kr.sprite().flip_h, "Kapak menghadap kiri = dibalik (seperti sebelumnya)")
	kr.queue_free()

	# Pivot: semua pose satu musuh harus punya tinggi badan mirip, kalau tidak
	# karakternya "melompat" saat ganti pose.
	var hr := PoseAnimator.new()
	add_child(hr)
	ArenaArt.apply_healer_poses(hr)
	var heights: Array[float] = []
	for pose in [&"idle", &"windup", &"attack"]:
		hr.play(pose)
		var tex := hr.current_texture()
		heights.append(tex.get_height() * hr.sprite().scale.y)
	var hmin: float = heights.min()
	var hmax: float = heights.max()
	check(hmax / maxf(hmin, 0.01) < 1.6, "pose dukun tinggi layarnya sebanding (%.0f..%.0f px)" % [hmin, hmax])
	hr.queue_free()
	await frames(2)


# ------------------------------------------------------------------ prediksi Tombak

func test_predict_math() -> void:
	var from := Vector2(0, 0)
	var at := Vector2(200, 0)
	var speed := 200.0   # waktu tempuh = 1 detik
	check(ArenaEnemy.predict_point(from, at, Vector2.ZERO, speed, 1.0) == at, "Bara diam -> bidik posisinya sekarang")
	check(ArenaEnemy.predict_point(from, at, Vector2(0, 50), speed, 0.0) == at, "prediksi 0 -> tanpa tebakan")
	# Bara di (200,0) lari ke bawah 50 px/dtk; waktu tempuh ~1 dtk -> memimpin ~50 px.
	# (Dihitung dua kali karena titik tebakan sedikit lebih jauh dari Bara, jadi
	# hasilnya sedikit di atas 50 — itu memang lebih tepat.)
	var p1 := ArenaEnemy.predict_point(from, at, Vector2(0, 50), speed, 1.0)
	check(is_equal_approx(p1.x, 200.0) and p1.y > 50.0 and p1.y < 53.0,
		"prediksi 1, Bara 50 px/dtk -> memimpin ~50 px searah larinya (%s)" % p1)
	var p_half := ArenaEnemy.predict_point(from, at, Vector2(0, 50), speed, 0.5)
	check(p_half.y > 24.0 and p_half.y < 27.0, "prediksi 0.5 -> sekitar setengahnya (%s)" % p_half)
	check(absf(p_half.y * 2.0 - p1.y) < 2.0, "prediksi sebanding dengan akurasi (0.5 x ~= separuh 1.0)")
	# Sisa ancang-ancang (delay) ikut dihitung: Bara masih berjalan selama itu.
	var p_delay := ArenaEnemy.predict_point(from, at, Vector2(0, 50), speed, 1.0, 0.5)
	check(p_delay.y > p1.y + 20.0, "delay 0.5 dtk -> tebakan +~25 px lebih jauh (%.0f vs %.0f)" % [p_delay.y, p1.y])
	var p_far := ArenaEnemy.predict_point(from, at, Vector2(0, 5000), speed, 1.0)
	check(p_far.distance_to(at) <= ArenaConfig.TOMBAK_PREDICTION_MAX_LEAD + 0.01,
		"tebakan dibatasi TOMBAK_PREDICTION_MAX_LEAD (%.0f)" % p_far.distance_to(at))
	check(ArenaEnemy.predict_point(from, at, Vector2(0, 50), 0.0, 1.0) == at, "kecepatan 0 -> aman")
	check(ArenaEnemy.predict_point(from, at, Vector2(0, 50), -5.0, 1.0) == at, "kecepatan negatif -> aman")
	check(ArenaEnemy.predict_point(from, at, Vector2(0, 50), speed, -1.0) == at, "prediksi negatif -> aman")
	var near := ArenaEnemy.predict_point(from, Vector2(100, 0), Vector2(0, 40), speed, 1.0)
	var far := ArenaEnemy.predict_point(from, Vector2(250, 0), Vector2(0, 40), speed, 1.0)
	check(far.y > near.y, "sasaran lebih jauh -> tebakan lebih jauh (%.0f > %.0f)" % [far.y, near.y])


# ------------------------------------------------------------------ Tombak

func test_tombak() -> void:
	var r := await arena_with([ArenaWaves.tombak()], true)
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var t: ArenaEnemy = r[2]
	check(t.kind == ArenaEnemy.Kind.TOMBAK, "Tombak muncul lewat WaveSpawner")
	pl.global_position = Vector2(300, 300)
	place(t, Vector2(430, 300))
	t._idle_timer = 0.0
	await frames(20)
	check(t.state == ArenaEnemy.State.MOVE, "Tombak berkeliling dulu (belum menyeruduk)")
	check(t.global_position.distance_to(pl.global_position) > 20.0, "Tombak menjaga jarak saat berkeliling")

	# Bara lari lurus ke bawah -> titik tebakan ada di depan arah larinya.
	t._idle_timer = ArenaConfig.TOMBAK_IDLE_TIME
	var locked := false
	var lock_aim := Vector2.ZERO
	var lock_point := Vector2.ZERO
	var bara_at_lock := Vector2.ZERO
	for i in 400:
		pl.global_position += Vector2(0, 1.0)      # 60 px/detik ke bawah
		pl.velocity = Vector2(0, 60)
		await get_tree().physics_frame
		if t.state == ArenaEnemy.State.WINDUP and t._aim_locked and not locked:
			locked = true
			lock_aim = t._aim
			lock_point = t.predicted_point
			bara_at_lock = pl.center()
			break
	check(locked, "Tombak ancang-ancang lalu mengunci bidikan")
	check(lock_point.y > bara_at_lock.y + 4.0,
		"titik tebakan ada DI DEPAN arah lari Bara (tebakan y %.0f > Bara %.0f)" % [lock_point.y, bara_at_lock.y])
	var straight := (bara_at_lock - t.center()).normalized()
	check(absf(lock_aim.angle_to(straight)) > 0.02, "arah serudukan memimpin, bukan lurus ke Bara")
	pl.global_position += Vector2(0, -90)
	await frames(3)
	check(t._aim.is_equal_approx(lock_aim) or t.state != ArenaEnemy.State.WINDUP, "setelah kunci, bidikan tidak berubah")
	await kill_arena(a)

	# Lari lurus = kena; berbalik setelah kunci = luput.
	for scenario in ["straight", "reverse"]:
		var r2 := await arena_with([ArenaWaves.tombak()])
		var a2: BattleArena = r2[0]
		var p2: ArenaPlayer = r2[1]
		var t2: ArenaEnemy = r2[2]
		p2.global_position = Vector2(300, 240)
		p2.hp = p2.max_hp
		p2._invuln = 0.0
		place(t2, Vector2(420, 300))
		t2._idle_timer = ArenaConfig.TOMBAK_IDLE_TIME
		# Hitung lewat Dictionary: lambda GDScript menyalin int (bukan referensi),
		# jadi `hits += 1` di dalam lambda tidak mengubah variabel di luar.
		var counter := {"hits": 0}
		p2.damaged.connect(func(_who: ArenaActor, _n: int) -> void: counter["hits"] += 1)
		var dir := Vector2(0, 1)
		var flipped := false
		for i in 500:
			if scenario == "reverse" and t2._aim_locked and not flipped:
				flipped = true
				dir = -dir
			p2.global_position += dir * 1.2
			p2.velocity = dir * 72.0
			await get_tree().physics_frame
			if t2.state == ArenaEnemy.State.RECOVER:
				break
		var hits: int = counter["hits"]
		if scenario == "straight":
			check(hits == 1, "Bara yang lari lurus tertebak dan kena tepat sekali (%d)" % hits)
		else:
			check(hits == 0, "Bara yang berbalik setelah kunci lolos (%d kena)" % hits)
		await kill_arena(a2)


# ------------------------------------------------------------------ Mbah Bagas

func test_mbah() -> void:
	var r := await arena_with([ArenaWaves.mbah()], true)
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var m: ArenaEnemy = r[2]
	check(m.kind == ArenaEnemy.Kind.MBAH, "Mbah Bagas muncul lewat WaveSpawner")
	pl.global_position = Vector2(480, 270)
	place(m, Vector2(520, 270))     # terlalu dekat

	var d0 := m.global_position.distance_to(pl.global_position)
	for i in 60:
		pl.global_position = Vector2(480, 270)
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
	var d1 := m.global_position.distance_to(pl.global_position)
	check(d1 > d0 + 10.0, "Bara terlalu dekat -> Mbah mundur (%.0f -> %.0f)" % [d0, d1])
	check(m.fireball == null, "selama harus mundur, belum mengisi bola api")

	# Jarak nyaman -> tenang -> mulai mengisi.
	place(m, pl.global_position + Vector2(135, 0))
	m.calm = 0.0
	var charged_at := -1
	for i in 400:
		pl.global_position = Vector2(480, 270)
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
		if m.state == ArenaEnemy.State.WINDUP and m.fireball != null:
			charged_at = i
			break
	check(charged_at >= 0, "di jarak nyaman, Mbah mulai mengisi bola api")
	check(absf(charged_at - m.calm_time * 60.0) < 15.0,
		"mulai setelah ~MBAH_CALM_TIME (%d frame, harapan ~%d)" % [charged_at, int(m.calm_time * 60.0)])

	# Bola membesar monoton, selama charge_time, lalu dilepas sekali.
	var sizes: Array[float] = []
	var charging := 0
	var released := false
	for i in 500:
		pl.global_position = Vector2(480, 270)
		await get_tree().physics_frame
		if m.fireball != null and is_instance_valid(m.fireball):
			sizes.append(m.fireball.current_radius())
			charging += 1
		elif charging > 0:
			released = true
			break
	var mono := true
	for i in range(1, sizes.size()):
		if sizes[i] < sizes[i - 1] - 0.001:
			mono = false
	check(sizes.size() > 10 and mono, "bola api terus membesar selama diisi (%d sampel)" % sizes.size())
	check(sizes.size() > 2 and sizes[0] < sizes[-1] * 0.6, "mulai kecil, berakhir besar (%.1f -> %.1f px)" % [sizes[0], sizes[-1]])
	check(sizes.size() > 2 and absf(sizes[-1] - m.fireball_radius) < 1.5, "ukuran akhir = radius penuh (%.1f)" % sizes[-1])
	check(absf(charging - m.fireball_charge_time * 60.0) < 10.0, "lama mengisi = charge_time (%d frame)" % charging)
	check(released and m.fireball == null, "setelah penuh, bola api dilepas dan tidak menempel lagi")
	var shots: Array[ArenaProjectile] = []
	for c in a.projectile_layer().get_children():
		if c is ArenaProjectile and (c as ArenaProjectile).team == ArenaProjectile.Team.ENEMY:
			shots.append(c)
	check(shots.size() == 1, "tepat satu bola api terbang (%d)" % shots.size())
	if shots.size() == 1:
		check(shots[0].sprite_texture != null, "proyektil memakai gambar bola api")
		check(absf(shots[0].radius - m.fireball_radius) < 1.5, "radius tabrakan = ukuran bola (%.1f)" % shots[0].radius)
		var to_pl := (pl.center() - shots[0].global_position).normalized()
		check(shots[0].velocity.normalized().dot(to_pl) > 0.9, "bola api diarahkan ke Bara")
	await kill_arena(a)

	# Bola api melukai Bara.
	var r2 := await arena_with([ArenaWaves.mbah()])
	var a2: BattleArena = r2[0]
	var p2: ArenaPlayer = r2[1]
	var m2: ArenaEnemy = r2[2]
	p2.global_position = Vector2(480, 270)
	p2.hp = p2.max_hp
	p2._invuln = 0.0
	place(m2, Vector2(480 + 135, 270))
	m2._start_fireball()
	var hp0 := p2.hp
	for i in 500:
		p2.global_position = Vector2(480, 270)
		await get_tree().physics_frame
		if p2.hp < hp0:
			break
	check(p2.hp < hp0, "bola api melukai Bara yang diam (-%d)" % (hp0 - p2.hp))
	await kill_arena(a2)

	# Bara mendekat saat mengisi -> pengisian batal, tanpa tembakan liar.
	var r3 := await arena_with([ArenaWaves.mbah()], true)
	var a3: BattleArena = r3[0]
	var p3: ArenaPlayer = r3[1]
	var m3: ArenaEnemy = r3[2]
	p3.global_position = Vector2(480, 270)
	place(m3, Vector2(480 + 135, 270))
	m3._start_fireball()
	await frames(8)
	check(m3.fireball != null, "sedang mengisi")
	p3.global_position = m3.global_position + Vector2(-25, 0)
	await frames(3)
	check(m3.fireball == null and m3.state == ArenaEnemy.State.MOVE, "Bara terlalu dekat -> bola padam, Mbah mundur lagi")
	var stray := 0
	for c in a3.projectile_layer().get_children():
		if c is ArenaProjectile:
			stray += 1
	check(stray == 0, "pengisian yang batal tidak menembakkan apa pun")

	# Mati saat mengisi: bola ikut hilang, tidak ada proyektil liar.
	p3.global_position = Vector2(200, 200)
	place(m3, Vector2(200 + 135, 200))
	m3._start_fireball()
	await frames(5)
	check(m3.fireball != null, "mengisi lagi")
	m3._invuln = 0.0
	m3.hurt(99999, Vector2.RIGHT, 0.0)
	await frames(3)
	check(m3.fireball == null, "mati saat mengisi -> bola ikut hilang")
	var stray2 := 0
	for c in a3.projectile_layer().get_children():
		if c is ArenaProjectile:
			stray2 += 1
	check(stray2 == 0, "tidak ada bola api liar setelah Mbah mati")
	await kill_arena(a3)

	# Langkah waktu kecil (slow-mo) = tumbuh lebih pelan.
	var fb := MbahFireball.new()
	fb.duration = 1.0
	fb.full_radius = 11.0
	add_child(fb)
	fb.advance(0.25)
	var slow := fb.progress
	fb.advance(0.5)
	check(slow < fb.progress and is_equal_approx(slow, 0.25), "progress bola mengikuti waktu yang diberikan (%.2f)" % slow)
	check(fb.advance(10.0), "advance mengembalikan true saat penuh")
	check(is_equal_approx(fb.progress, 1.0) and absf(fb.current_radius() - 11.0) < 0.01, "penuh = radius penuh")
	fb.queue_free()
	await frames(2)


# ------------------------------------------------------------------ Dukun Penyembuh

func test_healer() -> void:
	var r := await arena_with([ArenaWaves.healer(), ArenaWaves.KAPAK, ArenaWaves.brute()], true)
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var h: ArenaEnemy = null
	var k1: ArenaEnemy = null
	var k2: ArenaEnemy = null
	for i in range(2, r.size()):
		var e: ArenaEnemy = r[i]
		if e.kind == ArenaEnemy.Kind.HEALER:
			h = e
		elif e.is_boss:
			k2 = e
		else:
			k1 = e
	check(h != null and k1 != null and k2 != null, "dukun + 2 kawan muncul")
	pl.global_position = Vector2(120, 120)
	place(h, Vector2(500, 300))
	place(k1, Vector2(530, 300))
	place(k2, Vector2(820, 300))
	park(k1)
	park(k2)
	h._heal_cd = 0.0

	# Semua sehat: tidak ada sasaran, tetap di dekat kawanan.
	check(h.pick_heal_target() == null, "semua sehat -> tidak ada sasaran")
	var p0 := h.global_position
	await frames(40)
	check(h.global_position.distance_to(p0) < 70.0 and h.state == ArenaEnemy.State.MOVE,
		"semua sehat -> diam di dekat kawanan, tidak merapal (%.0f px)" % h.global_position.distance_to(p0))

	# Persen terendah menang, bukan HP mentah terendah.
	k1.hp = int(k1.max_hp * 0.62)
	k2.hp = int(k2.max_hp * 0.54)
	check(k2.hp > k1.hp, "kawan besar punya HP mentah lebih banyak (%d > %d)" % [k2.hp, k1.hp])
	check(h.pick_heal_target() == k2, "sasaran = persen HP terendah, bukan HP mentah terendah")

	# Mendatangi kawan yang jauh, lalu merapal setelah dekat.
	var d0 := h.center().distance_to(k2.center())
	var cast_seen := false
	for i in 900:
		await get_tree().physics_frame
		if h.state == ArenaEnemy.State.WINDUP:
			cast_seen = true
			break
	var d1 := h.center().distance_to(k2.center())
	check(d1 < d0 - 100.0, "dukun mendatangi kawan paling parah (%.0f -> %.0f)" % [d0, d1])
	check(cast_seen, "setelah dekat, dukun merapal")
	check(d1 <= ArenaConfig.HEALER_FOLLOW_RANGE + 12.0, "merapal di dalam jangkauan (%.0f px)" % d1)

	# Denyut menyembuhkan yang di dalam lingkaran saja.
	k1.global_position = h.global_position + Vector2(h.heal_radius + 80.0, 0.0)
	park(k1)
	var k2_before := k2.hp
	var k1_before := k1.hp
	for i in 400:
		await get_tree().physics_frame
		if h.state == ArenaEnemy.State.ATTACK:
			break
	await frames(2)
	var expected := mini(int(round(k2.max_hp * h.heal_percent)), k2.max_hp - k2_before)
	check(k2.hp == k2_before + expected,
		"kawan di lingkaran disembuhkan %d%% max HP (+%d, harapan +%d)" % [int(h.heal_percent * 100), k2.hp - k2_before, expected])
	check(k1.hp == k1_before, "kawan di LUAR lingkaran tidak ikut sembuh")
	check(h._heal_cd > 0.0, "setelah denyut ada jeda (cooldown)")

	# Batas max HP, tidak menyembuhkan diri sendiri / healer lain / yang mati.
	k2.hp = k2.max_hp - 1
	h.hp = 1
	k2.global_position = h.global_position + Vector2(18, 0)
	var healed := h.heal_pulse()
	check(k2.hp == k2.max_hp, "penyembuhan tidak melebihi max HP")
	check(healed == 1, "hanya HP yang benar-benar pulih dihitung (%d)" % healed)
	check(h.hp == 1, "dukun tidak menyembuhkan dirinya sendiri")
	check(h.receive_heal(0) == 0 and h.receive_heal(-5) == 0, "receive_heal 0 / negatif = 0")

	var h2 := ArenaEnemy.create(ArenaWaves.healer(), a)
	a.get_node("%Actors").add_child(h2)
	await frames(2)
	place(h2, h.global_position + Vector2(-18, 0))
	h2.hp = 1
	var dead := ArenaEnemy.create(ArenaWaves.KAPAK, a)
	a.get_node("%Actors").add_child(dead)
	await frames(2)
	place(dead, h.global_position + Vector2(0, 18))
	dead._invuln = 0.0
	dead.hurt(99999, Vector2.LEFT, 0.0)
	await frames(1)
	h.heal_pulse()
	check(h2.hp == 1, "dukun tidak menyembuhkan dukun lain")
	check(not dead.is_alive() and dead.receive_heal(10) == 0, "musuh mati tidak bisa disembuhkan")
	await kill_arena(a)

	# Sendirian: diam, tidak menyerang, dan tetap harus dibunuh.
	var rs := await arena_with([ArenaWaves.healer()])
	var a2: BattleArena = rs[0]
	var p2: ArenaPlayer = rs[1]
	var solo: ArenaEnemy = rs[2]
	p2.global_position = Vector2(200, 200)
	p2.hp = p2.max_hp
	place(solo, Vector2(420, 200))
	var s0 := solo.global_position
	await frames(120)
	check(solo.global_position.distance_to(s0) < 40.0,
		"sendirian: dukun diam di tempat (%.0f px)" % solo.global_position.distance_to(s0))
	check(p2.hp == p2.max_hp, "dukun tidak pernah melukai Bara")
	var shots := 0
	for c in a2.projectile_layer().get_children():
		if c is ArenaProjectile and (c as ArenaProjectile).team == ArenaProjectile.Team.ENEMY:
			shots += 1
	check(shots == 0, "dukun tidak menembak")
	# Bara mendekat: bergeser sedikit, bukan kabur.
	p2.global_position = solo.global_position + Vector2(-18, 0)
	var before := solo.global_position
	await frames(60)
	var moved := solo.global_position.distance_to(before)
	check(moved > 1.0 and moved < 90.0, "Bara mendekat -> dukun bergeser sedikit, tidak kabur (%.0f px)" % moved)
	await kill_arena(a2)


# ------------------------------------------------------------------ penimpa & angka aneh

func test_overrides() -> void:
	var d := ArenaWaves.tombak()
	d.prediction = 2.0
	d.charge_duration = 0.8
	var e := ArenaEnemy.create(d, null)
	check(is_equal_approx(e.prediction, 2.0), "prediction diisi -> dipakai (2.0)")
	check(is_equal_approx(e.charge_duration, 0.8), "charge_duration diisi -> dipakai")
	e.free()
	var e2 := ArenaEnemy.create(ArenaWaves.tombak(), null)
	check(is_equal_approx(e2.prediction, ArenaConfig.TOMBAK_PREDICTION), "prediction 0 -> default ArenaConfig")
	check(is_equal_approx(e2.charge_duration, ArenaConfig.TOMBAK_CHARGE_TIME), "charge_duration 0 -> default")
	e2.free()

	var dm := ArenaWaves.mbah()
	dm.charge_time = 0.5
	dm.calm_time = 0.3
	dm.fireball_radius = 20.0
	var m := ArenaEnemy.create(dm, null)
	check(is_equal_approx(m.fireball_charge_time, 0.5) and is_equal_approx(m.calm_time, 0.3)
		and is_equal_approx(m.fireball_radius, 20.0), "Mbah: charge_time / calm_time / fireball_radius bisa ditimpa")
	m.free()
	var m2 := ArenaEnemy.create(ArenaWaves.mbah(), null)
	check(is_equal_approx(m2.fireball_charge_time, ArenaConfig.MBAH_CHARGE_TIME)
		and is_equal_approx(m2.calm_time, ArenaConfig.MBAH_CALM_TIME), "Mbah: 0 -> default ArenaConfig")
	m2.free()

	var dh := ArenaWaves.healer()
	dh.heal_radius = 120.0
	dh.heal_percent = 0.5
	dh.heal_cooldown = 1.0
	dh.heal_cast_time = 0.4
	var h := ArenaEnemy.create(dh, null)
	check(is_equal_approx(h.heal_radius, 120.0) and is_equal_approx(h.heal_percent, 0.5)
		and is_equal_approx(h.heal_cooldown, 1.0), "Healer: radius / persen / cooldown bisa ditimpa")
	check(is_equal_approx(h._windup, 0.4), "Healer: lama merapal bisa ditimpa")
	h.free()
	var h2 := ArenaEnemy.create(ArenaWaves.healer(), null)
	check(is_equal_approx(h2.heal_radius, ArenaConfig.HEALER_HEAL_RADIUS), "Healer: 0 -> default ArenaConfig")
	h2.free()

	# Pengisian super singkat tetap bekerja (tidak macet).
	var fast := ArenaWaves.mbah()
	fast.charge_time = 0.1
	fast.calm_time = 0.05
	var r := await arena_with([fast], true)
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var mf: ArenaEnemy = r[2]
	pl.global_position = Vector2(300, 300)
	place(mf, Vector2(300 + 135, 300))
	var fired := false
	for i in 200:
		pl.global_position = Vector2(300, 300)
		pl.velocity = Vector2.ZERO
		await get_tree().physics_frame
		for c in a.projectile_layer().get_children():
			if c is ArenaProjectile:
				fired = true
		if fired:
			break
	check(fired, "pengisian 0.1 detik tetap menembak (tidak macet)")
	await kill_arena(a)


# ------------------------------------------------------------------ gelombang

func test_waves() -> void:
	check(ArenaWaves.standard().size() == 5, "standard() tetap 5 gelombang")
	for pair in [["healer_test", ArenaWaves.healer_test()], ["tombak_test", ArenaWaves.tombak_test()],
			["mbah_test", ArenaWaves.mbah_test()], ["trio_test", ArenaWaves.trio_test()]]:
		var wl: Array[WaveData] = pair[1]
		check(wl.size() == 1 and not wl[0].enemies.is_empty(), "%s berisi musuh" % pair[0])

	# Trio: ketiganya muncul, dan gelombang baru selesai kalau dukun ikut mati.
	var r := await arena_with([ArenaWaves.tombak(), ArenaWaves.mbah(), ArenaWaves.healer(), ArenaWaves.KAPAK], true)
	var a: BattleArena = r[0]
	var done := {}
	a.battle_finished.connect(func(res: Dictionary) -> void: done.merge(res))
	var kinds := {}
	for e: ArenaEnemy in a.living_enemies():
		kinds[e.kind] = true
	check(kinds.has(ArenaEnemy.Kind.HEALER) and kinds.has(ArenaEnemy.Kind.TOMBAK) and kinds.has(ArenaEnemy.Kind.MBAH),
		"gelombang trio memunculkan ketiganya")
	for e: ArenaEnemy in a.living_enemies():
		if e.kind != ArenaEnemy.Kind.HEALER:
			e._invuln = 0.0
			e.hurt(99999, Vector2.LEFT, 0.0)
	await frames(30)
	check(done.is_empty(), "gelombang belum selesai selama dukun masih hidup")
	for e: ArenaEnemy in a.living_enemies():
		e._invuln = 0.0
		e.hurt(99999, Vector2.LEFT, 0.0)
	for i in 600:
		if not done.is_empty():
			break
		await get_tree().physics_frame
	check(not done.is_empty() and bool(done.get("won", false)), "setelah dukun mati, gelombang menang")
	check(int(done.get("enemies_killed", 0)) == 4, "4 musuh terbunuh (%s)" % str(done.get("enemies_killed")))
	await kill_arena(a)


# ------------------------------------------------------------------ A Cradle

func _uniq(a: Array) -> Array:
	var out: Array = []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out


func test_cradle() -> void:
	var r := await arena_with([ArenaWaves.cradle()])
	var a: BattleArena = r[0]
	var pl: ArenaActor = r[1]
	var c: ArenaEnemy = r[2]
	check(c.kind == ArenaEnemy.Kind.CRADLE and c.rig is ACradleRig and c.is_boss, "A Cradle = Kind.CRADLE, rig tangan, bos")
	for pose in [&"idle", &"move", &"windup", &"attack", &"die"]:
		check(c.rig.has_pose(pose), "Cradle punya pose %s" % pose)
	var rig: ACradleRig = c.rig

	# Hitbox: kepala aman, tangan melukai.
	place(c, Vector2(480, 270))
	park(c)
	await frames(2)
	var head: Vector2 = rig.get_node("%Head").global_position
	pl.global_position = head - ArenaActor.CENTER_OFFSET
	pl._invuln = 0.0
	var hp0 := pl.hp
	await frames(3)
	check(pl.hp == hp0, "menyentuh KEPALA tidak melukai")
	# Tangan hanya melukai saat mencakar (ATTACK + serangan klaw); saat diparkir tidak.
	pl.global_position = rig.hand_center(true) - ArenaActor.CENTER_OFFSET
	pl._invuln = 0.0
	c._cradle_contact(pl)
	check(pl.hp == hp0, "tangan TIDAK melukai di luar serangan cakar")
	c.state = ArenaEnemy.State.ATTACK
	c._current_attack = &"attack"
	c._cradle_contact(pl)
	check(pl.hp < hp0, "menyentuh TANGAN saat mencakar melukai (%d -> %d)" % [hp0, pl.hp])
	park(c)

	# Cooldown serangan: jarak antar pemakaian serangan yang sama >= cooldown-nya
	# (default, atau angka khusus di CRADLE_ATTACK_COOLDOWN_OVERRIDE).
	var picks: Array[StringName] = []
	for i in 60:
		picks.append(c._pick_cradle_attack())
	var no_repeat := true
	for i in picks.size():
		for j in range(maxi(i - 10, 0), i):
			if picks[j] == picks[i] and i - j - 1 < c._attack_cooldown(picks[i]):
				no_repeat = false
	check(no_repeat, "cooldown serangan: tiap serangan menunggu cooldown-nya (default %d, ada penimpa per serangan)" % ArenaConfig.CRADLE_ATTACK_COOLDOWN)
	check(_uniq(picks).size() >= 4, "cooldown serangan: semua serangan tetap muncul (%d jenis)" % _uniq(picks).size())

	# Lengan tidak pernah melar.
	var arm: Node2D = rig.get_node("%ArmL")
	var s0 := arm.scale
	rig.play(&"windup")
	await frames(20)
	check(arm.scale.is_equal_approx(s0), "lengan tetap ukuran aslinya saat tangan bergerak")

	# Lengan bawah: pangkalnya SELALU tepat di ujung lengan atas (siku) dan
	# ukurannya tidak pernah berubah. Ujungnya mengenai pergelangan HANYA kalau
	# tangan masih dalam jangkauan dua ruas (tidak melar); kalau tangan lebih
	# jauh, lengan lurus menunjuk ke tangan (lihat cek "menjangkau" di bawah).
	var fore: Node2D = rig.get_node("%ForearmL")
	var fs0 := fore.scale
	var par := arm.get_parent() as Node2D
	var seg := ACradleRig.ARM_SEGMENT
	var worst_elbow := 0.0
	var worst_wrist_in_reach := 0.0
	var worst_straight := 0.0
	for pose in [&"idle", &"windup", &"attack", &"attack_4"]:
		rig.play(pose)
		for i in 12:
			await get_tree().physics_frame
			var sh: Vector2 = (rig.get_node("%ShoulderL") as Node2D).position
			var upper_end := arm.position + Vector2.from_angle(arm.rotation) * seg * absf(arm.scale.x)
			var fore_end := fore.position + Vector2.from_angle(fore.rotation) * seg * absf(fore.scale.x)
			var wrist: Vector2 = par.to_local(rig.get_node("%WristL").global_position)
			worst_elbow = maxf(worst_elbow, upper_end.distance_to(fore.position))
			var reach := seg * absf(arm.scale.x) + seg * absf(fore.scale.x)
			if sh.distance_to(wrist) <= reach - 1.0:
				# Dalam jangkauan: ujung lengan bawah harus menyentuh pergelangan.
				worst_wrist_in_reach = maxf(worst_wrist_in_reach, fore_end.distance_to(wrist))
			else:
				# Di luar jangkauan: lengan LURUS (siku di garis pundak->tangan),
				# jadi sudut lengan atas = sudut lengan bawah.
				worst_straight = maxf(worst_straight, absf(angle_difference(arm.rotation, fore.rotation)))
	check(fore.scale.is_equal_approx(fs0), "lengan bawah tetap ukuran aslinya")
	check(worst_elbow < 0.5, "lengan bawah selalu tersambung di siku (meleset %.2f px)" % worst_elbow)
	check(worst_wrist_in_reach < 1.0,
		"ujung lengan bawah di pergelangan saat tangan terjangkau (meleset %.2f px)" % worst_wrist_in_reach)
	check(worst_straight < 0.02,
		"saat tangan di luar jangkauan, lengan lurus menunjuk ke tangan (bengkok %.3f rad)" % worst_straight)

	# Siklus: mengitari -> angkat tangan -> mencakar mengejar sedikit lebih cepat dari Bara.
	pl.global_position = Vector2(480, 270)
	pl.hp = pl.max_hp
	a.invincible = true
	place(c, Vector2(480 + ArenaConfig.CRADLE_ORBIT_RANGE, 270 - ArenaActor.CENTER_OFFSET.y))
	force_cradle_attack(c, &"attack")   # paksa CAKARAN (pool acak kalau tidak)
	var seen := {}
	var top_speed := 0.0
	for i in 400:
		await get_tree().physics_frame
		seen[c.state] = true
		if c.state == ArenaEnemy.State.ATTACK:
			top_speed = maxf(top_speed, c.velocity.length())
		if seen.has(ArenaEnemy.State.RECOVER):
			break
	check(seen.has(ArenaEnemy.State.ATTACK), "Cradle mencakar")
	var want := ArenaConfig.PLAYER_MAX_SPEED * ArenaConfig.CRADLE_CLAW_SPEED_MULT
	check(top_speed > ArenaConfig.PLAYER_MAX_SPEED and top_speed <= want + 1.0,
		"saat mencakar ia mengejar sedikit lebih cepat dari Bara (%.0f, Bara %.0f)" % [top_speed, ArenaConfig.PLAYER_MAX_SPEED])

	# Tangan menghadap Bara.
	place(c, Vector2(380, 270))
	c._attack_cd = 99.0
	await frames(90)
	var to_pl := (pl.center() - rig.global_position).angle()
	var hands_dir: float = rig.get_node("%Aim").global_rotation + PI * 0.5
	check(absf(angle_difference(to_pl, hands_dir)) < 0.25, "tangannya menghadap Bara saat mengitari")
	await kill_arena(a)


## Paksa A Cradle melakukan serangan `atk`: masuk WINDUP, timpa pilihan acak,
## lalu mainkan ulang pose & hitung ulang _windup (seperti _enter(WINDUP) tapi
## dengan serangan yang kita tentukan). Dipakai tes attack_2 / attack_4 / claw.
func force_cradle_attack(c: ArenaEnemy, atk: StringName) -> void:
	var prev_side := c._laser_side
	c._attack_cd = 0.0
	c._enter(ArenaEnemy.State.WINDUP)   # pilihan acak di sini bisa membalik _laser_side
	c._current_attack = atk
	c._reset_cradle_attack()
	if atk == &"attack_6":
		c._laser_side = -prev_side   # tepat satu kali balik, apa pun pilihan acak _enter()
	var wp: StringName = c._cradle_windup_pose()
	c.rig.play(wp if wp != &"" else atk)
	c._windup = maxf(c.rig.pose_length(wp), 0.2) if wp != &"" else 0.0


func count_cradle_stars(a: BattleArena) -> int:
	var n := 0
	for x in a.get_node("%World/Projectiles").get_children():
		if x is CradleStar:
			n += 1
	return n


## attack_2 (sinar hitscan) & attack_4 (gerombolan bintang).
func test_cradle_attacks() -> void:
	# --- Uji murni garis sinar (tanpa arena): kena di garis, meleset di luar,
	# tidak kena di belakang pangkal.
	check(CradleBeam.hits(Vector2(0, 0), Vector2(1, 0), 10.0, Vector2(200, 4), 3.0, 2.0),
		"sinar: titik di garis kena")
	check(not CradleBeam.hits(Vector2(0, 0), Vector2(1, 0), 10.0, Vector2(200, 40), 3.0, 2.0),
		"sinar: titik jauh dari garis meleset")
	check(not CradleBeam.hits(Vector2(0, 0), Vector2(1, 0), 10.0, Vector2(-50, 0), 3.0, 2.0),
		"sinar: titik di belakang pangkal tidak kena")
	# Grace menguntungkan pemain: serempet tepat di tepi pita meleset.
	var edge := ArenaConfig.CRADLE_BEAM_HALF_WIDTH
	check(not CradleBeam.hits(Vector2(0, 0), Vector2(1, 0), edge, Vector2(100, edge), 0.0, ArenaConfig.CRADLE_HIT_GRACE),
		"sinar: grace mengurangi jangkauan (serempet tepi tidak kena)")

	var r := await arena_with([ArenaWaves.cradle()], true)
	var a: BattleArena = r[0]
	var pl: ArenaActor = r[1]
	var c: ArenaEnemy = r[2]
	var rig: ACradleRig = c.rig

	# --- attack_2: menembak PERSIS CRADLE_BEAM_SHOTS kali, bidikan baru dikunci
	# tiap tembakan (tangan terus menghadap Bara selama mengisi).
	pl.global_position = Vector2(480, 320)
	place(c, Vector2(480 + ArenaConfig.CRADLE_ORBIT_RANGE, 300))
	force_cradle_attack(c, &"attack_2")
	var max_shots := 0
	var saw_attack := false
	for i in 400:
		await get_tree().physics_frame
		max_shots = maxi(max_shots, c._shots_done)
		if c.state == ArenaEnemy.State.ATTACK:
			saw_attack = true
		if saw_attack and c.state == ArenaEnemy.State.RECOVER:
			break
	check(c._current_attack == &"attack_2", "attack_2 terpilih & tidak jatuh ke cakaran")
	check(max_shots == ArenaConfig.CRADLE_BEAM_SHOTS,
		"attack_2 menembak %d kali (dapat %d)" % [ArenaConfig.CRADLE_BEAM_SHOTS, max_shots])

	# Sinar mengikuti Bara: tembak dari satu posisi, lalu dari posisi lain,
	# arah terkunci (_beam_dir) harus ikut berubah.
	place(c, Vector2(300, 200))
	pl.global_position = Vector2(500, 200)
	force_cradle_attack(c, &"attack_2")
	while c._shots_done < 1:
		await get_tree().physics_frame
	var dir1 := c._beam_dir
	pl.global_position = Vector2(300, 480)   # pindah jauh
	while c._shots_done < 2:
		await get_tree().physics_frame
	var dir2 := c._beam_dir
	check(dir1.distance_to(dir2) > 0.1, "sinar membidik ulang posisi Bara tiap tembakan")

	# --- attack_4: jumlah bintang dalam rentang, terbelah kiri & kanan,
	# bertahan setelah serangan selesai, dan lenyap kalau Cradle mati.
	place(c, Vector2(480, 320))
	pl.global_position = Vector2(480, 360)
	force_cradle_attack(c, &"attack_4")
	var peak := 0
	var dirs: Array[Vector2] = []
	var hover_err := 0.0
	var hover_samples := 0
	var moved := false
	var burst_n := ArenaConfig.CRADLE_HEAD_BURST_COUNT
	for i in 400:
		await get_tree().physics_frame
		# Sebelum lepas = gerombolan saja; sesudahnya ledakan kepala ikut dihitung.
		peak = maxi(peak, count_cradle_stars(a) - (burst_n if c._swarm_flew else 0))
		# Setelah melesat (SNAP_TIME), Cradle HARUS persis di atas Bara, juga
		# setelah Bara pindah di tengah serangan (tanpa percepatan bertahap).
		if c.state == ArenaEnemy.State.ATTACK and c._state_time > ArenaConfig.CRADLE_SWARM_HOVER_SNAP_TIME + 0.02:
			var want := pl.center() - Vector2(0.0, ArenaConfig.CRADLE_SWARM_HOVER_ABOVE)
			hover_err = maxf(hover_err, c.center().distance_to(want))
			hover_samples += 1
			if not moved and c._state_time > 0.6:
				moved = true
				pl.global_position += Vector2(-120.0, 40.0)
		if c.state != ArenaEnemy.State.ATTACK and c._swarm_flew:
			break
	# Kumpulkan arah terbang bintang sesaat setelah lepas.
	var burst: Array[CradleStar] = []
	for x in a.get_node("%World/Projectiles").get_children():
		if x is CradleStar:
			if (x as CradleStar)._phase == CradleStar.Phase.STRAIGHT and (x as CradleStar)._life < 0.5:
				burst.append(x)   # ledakan kepala: langsung lurus
			else:
				dirs.append((x as CradleStar).velocity.normalized())
	check(burst.size() == burst_n, "ledakan kepala: %d bintang lurus (dapat %d)" % [burst_n, burst.size()])
	var burst_ok := true
	for st in burst:
		# Laju tetap = config (bintang yang mengejar akan melambat dulu).
		burst_ok = burst_ok and absf(st.velocity.length() - ArenaConfig.CRADLE_HEAD_BURST_SPEED) < 1.0
	check(burst_ok, "ledakan kepala: laju = CRADLE_HEAD_BURST_SPEED, tanpa homing")
	check(peak >= ArenaConfig.CRADLE_SWARM_COUNT.x and peak <= ArenaConfig.CRADLE_SWARM_COUNT.y,
		"attack_4 memunculkan %d..%d bintang (puncak %d)" % [ArenaConfig.CRADLE_SWARM_COUNT.x, ArenaConfig.CRADLE_SWARM_COUNT.y, peak])
	var aim_dir := Vector2.from_angle(rig.get_node("%Aim").global_rotation + PI * 0.5)
	var left := 0
	var right := 0
	for d in dirs:
		if d.cross(aim_dir) > 0.0: left += 1
		else: right += 1
	check(left > 0 and right > 0, "bintang terbelah ke kiri DAN kanan Cradle (kiri %d, kanan %d)" % [left, right])
	check(hover_samples > 0 and hover_err < 3.0,
		"attack_4: Cradle terkunci %d px di atas Bara, ikut pindah (meleset maks %.1f px)" % [int(ArenaConfig.CRADLE_SWARM_HOVER_ABOVE), hover_err])
	# Kipas radial: tiap bintang paling jauh SPREAD derajat dari arah samping,
	# dan satu sisi benar-benar melebar (bukan satu berkas lurus).
	var side_dir := aim_dir.orthogonal()
	var worst := 0.0
	var lo := INF
	var hi := -INF
	for d in dirs:
		var base := side_dir if d.dot(side_dir) > 0.0 else -side_dir
		var ang := rad_to_deg(base.angle_to(d))
		worst = maxf(worst, absf(ang))
		if d.dot(side_dir) > 0.0:
			lo = minf(lo, ang)
			hi = maxf(hi, ang)
	var spread := ArenaConfig.CRADLE_SWARM_SPREAD_DEGREES
	check(worst <= spread + 8.0 and hi - lo >= spread,
		"bintang menyebar radial dalam +/-%d derajat (maks %.0f, lebar satu sisi %.0f)" % [int(spread), worst, hi - lo])
	check(c.collision_mask == 0, "A Cradle menembus asteroid (tidak ada collision mask)")
	# Bintang bertahan setelah serangan selesai (Cradle sudah tidak menyerang).
	check(count_cradle_stars(a) > 0 and c.state != ArenaEnemy.State.ATTACK,
		"bintang tetap terbang setelah serangan selesai")
	# Tangan tidak melukai selama attack_4 (Bara ditaruh tepat di telapak), tapi
	# masih melukai saat cakaran (kontrol: tesnya bisa gagal).
	a.invincible = false   # arena tes ini kebal; HP harus bisa turun di sini
	# --- attack_5: BURSTS ledakan, tiap ledakan COUNT bintang, dan ledakan
	# berikutnya diputar setengah celah (menutup celah yang sebelumnya).
	for x in a.get_node("%World/Projectiles").get_children():
		if x is CradleStar: x.queue_free()
	await frames(1)
	c._swarm_stars.clear()
	place(c, Vector2(480, 320))
	pl.global_position = Vector2(480, 460)
	force_cradle_attack(c, &"attack_5")
	var ring_angles: Array = []   # sudut bintang pertama tiap ledakan
	var first_at := -1.0
	var last_n := 0
	for i in 600:
		await get_tree().physics_frame
		if c._swarm_stars.size() > last_n:
			if last_n == 0:
				first_at = c._cradle.anim_position() if c.state == ArenaEnemy.State.ATTACK else -1.0
			ring_angles.append(c._swarm_stars[last_n].velocity.angle())
			last_n = c._swarm_stars.size()
		if c.state == ArenaEnemy.State.RECOVER:
			break
	var rn := ArenaConfig.CRADLE_RING_COUNT
	var any_hum := false
	for st in c._swarm_stars:
		any_hum = any_hum or (is_instance_valid(st) and st.hum)
	check(not any_hum and last_n > 0, "attack_5: bintang ledakan tanpa dengung (bunyinya dari play_burst_sfx)")
	check(ring_angles.size() == ArenaConfig.CRADLE_RING_BURSTS and last_n == rn * ArenaConfig.CRADLE_RING_BURSTS,
		"attack_5: %d ledakan x %d bintang (dapat %d ledakan, %d bintang)" % [ArenaConfig.CRADLE_RING_BURSTS, rn, ring_angles.size(), last_n])
	# Pergeseran antar ledakan = CRADLE_RING_ROTATION (-1 = setengah celah).
	# Dibandingkan modulo satu celah, karena bintang pertama tiap ledakan bisa
	# jatuh di "jari" mana saja dari lingkarannya.
	var rot := ArenaConfig.CRADLE_RING_ROTATION
	var step := deg_to_rad(rot) if rot >= 0.0 else PI / float(rn)
	var gap := TAU / float(rn)
	var alt_ok := ring_angles.size() >= 3
	for i in range(1, ring_angles.size()):
		var diff := fposmod(float(ring_angles[i]) - float(ring_angles[i - 1]) - step + gap * 0.5, gap) - gap * 0.5
		alt_ok = alt_ok and absf(diff) < 0.01
	check(alt_ok, "attack_5: tiap ledakan berputar sebesar CRADLE_RING_ROTATION dari sebelumnya")
	var mark := c._cradle.marker_time(&"attack_5", &"start_shoot")
	check(first_at >= mark and first_at < mark + 0.05,
		"attack_5: ledakan pertama tepat di penanda start_shoot (%.3f, penanda %.3f)" % [first_at, mark])

	# Bintang lurus yang sudah terbang (mis. dari attack_5) TIDAK boleh ikut
	# berubah jadi mengejar saat Cradle memulai attack_4.
	var old_stars: Array[CradleStar] = []
	for x in a.get_node("%World/Projectiles").get_children():
		if x is CradleStar and not (x as CradleStar).is_held():
			old_stars.append(x)
	check(old_stars.size() > 0, "ada bintang lurus lama sebelum attack_4")
	place(c, Vector2(480, 320))
	pl.global_position = Vector2(480, 360)
	force_cradle_attack(c, &"attack_4")
	for i in 600:
		await get_tree().physics_frame
		if c._swarm_flew:
			break
	var still_straight := true
	for st in old_stars:
		if is_instance_valid(st):
			still_straight = still_straight and st._phase == CradleStar.Phase.STRAIGHT
	check(still_straight, "bintang lurus lama tetap lurus saat attack_4 dimulai")

	# Kepala memakai sheet "menyerang" hanya selama pose serangan.
	var head: Sprite2D = rig.get_node("%Head")
	rig.play(&"attack_2_windup")
	var t_windup := head.texture
	rig.play(&"attack_4")
	var t_atk := head.texture
	rig.play(&"idle")
	check(t_atk == ArenaArt.cradle_head_attack_texture() and t_windup != t_atk
		and head.texture == t_windup, "kepala ganti ke sheet menyerang saat menyerang saja")
	for atk: StringName in [&"attack_4", &"attack"]:
		place(c, Vector2(480, 320))
		pl.global_position = Vector2(480, 360)
		force_cradle_attack(c, atk)
		await frames(2)
		pl._invuln = 0.0
		pl.global_position += c._cradle.hand_center(true) - pl.center()
		var hp_before := pl.hp
		c._cradle_contact(pl)
		if atk == &"attack":
			check(pl.hp == hp_before, "tangan TIDAK melukai saat windup cakaran")
			c.state = ArenaEnemy.State.ATTACK
			c._cradle_contact(pl)
			check(pl.hp < hp_before, "tangan melukai saat cakaran (attack)")
		else:
			check(pl.hp == hp_before, "tangan tidak melukai saat %s" % atk)
	a.invincible = true
	# Cradle mati -> semua bintangnya ikut hilang (maksimal setelah beberapa frame).
	c._invuln = 0.0
	c.hurt(99999, Vector2.LEFT, 0.0)
	await frames(5)
	check(count_cradle_stars(a) == 0, "semua bintang lenyap saat Cradle mati")
	await kill_arena(a)



## sub_attack: tengah jeda sehabis serangan, bintang besar menyebar searah bidikan lengan.
func test_cradle_sub_attack() -> void:
	var r := await arena_with([ArenaWaves.cradle()], true)
	var a: BattleArena = r[0]
	var pl: ArenaActor = r[1]
	var c: ArenaEnemy = r[2]
	if not c._cradle.has_pose(&"sub_attack"):
		check(false, "animasi sub_attack ada di ACradleModel.tscn")
		await kill_arena(a)
		return
	# Lemparan peluang: ada yang kena & ada yang tidak (peluang 0..1, bukan 0 / 1).
	var yes := 0
	for i in 60:
		c._enter(ArenaEnemy.State.RECOVER)
		if c._sub_pending:
			yes += 1
	check(yes > 0 and yes < 60, "sub_attack: lemparan peluang tiap serangan selesai (%d/60 kena)" % yes)

	# Dipaksa kena; Bara jauh supaya Cradle tidak mencakar selama diuji.
	place(c, Vector2(480, 150))
	pl.global_position = Vector2(480, 450)
	pl.velocity = Vector2.ZERO
	c._attack_cd = ArenaConfig.CRADLE_COOLDOWN * (1.0 - ArenaConfig.CRADLE_SUB_ATTACK_AT) + 0.2
	c._sub_pending = true
	await frames(2)
	check(not c._sub_active, "sub_attack: belum mulai sebelum separuh jeda")
	c._attack_cd = ArenaConfig.CRADLE_COOLDOWN * (1.0 - ArenaConfig.CRADLE_SUB_ATTACK_AT) - 0.01
	var mark := c._cradle.marker_time(&"sub_attack", &"start_spawn_star")
	var started := false
	var early := false
	var seen: Array[CradleStar] = []
	var first_speed := 0.0
	var last_speed := 0.0
	var max_dev := 0.0
	var dev_samples := 0
	for i in 200:
		await get_tree().physics_frame
		started = started or c._sub_active
		var n := 0
		for x in a.projectile_layer().get_children():
			if x is CradleStar and (x as CradleStar)._phase == CradleStar.Phase.RAMP:
				n += 1
				var st := x as CradleStar
				if not seen.has(st):
					seen.append(st)
					if seen.size() == 1:
						first_speed = st.velocity.length()
						if c._cradle.anim_position() < mark:
							early = true
					var aim := c._cradle.aim_direction()
					max_dev = maxf(max_dev, absf(rad_to_deg(aim.angle_to(st.velocity))))
					dev_samples += 1
				elif st == seen[0]:
					last_speed = st.velocity.length()
		if not c._sub_active and started:
			break
	check(started, "sub_attack: mulai di tengah jeda")
	check(seen.size() >= 5, "sub_attack: memunculkan bintang besar (%d)" % seen.size())
	check(not early, "sub_attack: bintang baru muncul setelah penanda start_spawn_star")
	var half := ArenaConfig.CRADLE_SUB_FAN_DEGREES * 0.5
	check(dev_samples > 0 and max_dev <= half + 15.0,
		"sub_attack: bintang menyebar dalam kipas searah bidikan lengan (simpangan maks %.0f derajat, kipas +-%.0f)" % [max_dev, half])
	check(last_speed > first_speed * 3.0,
		"sub_attack: laju bintang naik eksponensial (%.0f -> %.0f px/dtk)" % [first_speed, last_speed])
	check(seen.size() > 0 and seen[0].radius == ArenaConfig.CRADLE_SUB_STAR_RADIUS and seen[0].max_life == ArenaConfig.CRADLE_SUB_STAR_LIFE,
		"sub_attack: bintang diperbesar & umurnya dari config")
	check(not c._sub_active, "sub_attack: selesai (animasi habis) dan Cradle kembali bebas menyerang")

	# Bara menempel di Cradle saat sub_attack mulai: Cradle mundur ke ~STANDOFF.
	place(c, Vector2(480, 270))
	pl.global_position = c.center() + Vector2(0, 30) - ArenaActor.CENTER_OFFSET
	pl.velocity = Vector2.ZERO
	c._attack_cd = 0.4
	c._sub_pending = true
	var far := 0.0
	for i in 90:
		await get_tree().physics_frame
		pl.velocity = Vector2.ZERO
		if c._sub_active:
			far = maxf(far, c.center().distance_to(pl.center()))
	check(far >= ArenaConfig.CRADLE_SUB_STANDOFF - 10.0 and far <= ArenaConfig.CRADLE_SUB_STANDOFF + 50.0,
		"sub_attack: Cradle menjauh ~%d px dari Bara (dapat %.0f)" % [int(ArenaConfig.CRADLE_SUB_STANDOFF), far])
	await kill_arena(a)


## attack_6: empat laser dari samping Bara, bidikan menebak gerak Bara.
func test_cradle_lasers() -> void:
	# --- Uji murni lebar laser: istirahat tipis, melebar saat tell, penuh saat tembak.
	var l := CradleLaser.new()
	l.half_width = 12.0
	l.rest_half_width = 1.5
	l.linger = 0.4
	add_child(l)
	await frames(1)
	l.tell(0.0)
	l.advance(0.0)
	var w_rest := l.current_half_width()
	l.tell(1.0)
	l.advance(0.0)
	var w_tell := l.current_half_width()
	l.tell(0.5)
	l.advance(0.0)
	check(l.current_half_width() > 11.0,
		"laser: tell melebar cepat (eksponen), separuh tell sudah hampir penuh (%.1f)" % l.current_half_width())
	l.fire()
	l.advance(0.0)
	var w_fire := l.current_half_width()
	check(absf(w_rest - 1.5) < 0.2 and w_tell > w_rest * 3.0 and w_fire >= w_tell,
		"laser: tipis saat istirahat (%.1f), melebar saat tell (%.1f), penuh saat tembak (%.1f)" % [w_rest, w_tell, w_fire])
	check(l.is_firing(), "laser menyala setelah fire()")
	l.advance(l.linger + 0.01)
	check(not l.is_firing(), "laser surut sendiri setelah linger")
	l.queue_free()
	await frames(1)

	var r := await arena_with([ArenaWaves.cradle()], true)
	var a: BattleArena = r[0]
	var pl: ArenaActor = r[1]
	var c: ArenaEnemy = r[2]
	if not c._cradle.has_pose(&"attack_6_shoot"):
		check(false, "animasi attack_6_shoot ada di ACradleModel.tscn")
		await kill_arena(a)
		return

	# Sisi BERGANTIAN: kanan Bara, lalu kiri, lalu kanan.
	c._laser_side = -1.0   # mulai dari keadaan awal (serangan pertama -> kanan)
	var sides: Array[float] = []
	for i in 3:
		place(c, Vector2(300, 300))
		pl.global_position = Vector2(480, 300)
		pl.velocity = Vector2.ZERO
		force_cradle_attack(c, &"attack_6")
		await frames(1)
		sides.append(c._laser_side)
	check(sides.size() == 3 and sides[0] > 0.0 and sides[1] < 0.0 and sides[2] > 0.0,
		"attack_6 berganti sisi tiap serangan (kanan, kiri, kanan)")

	# Posisi terkunci di samping Bara (setinggi Bara) sejak ancang-ancang, dan
	# ikut Bara yang bergerak.
	place(c, Vector2(200, 200))
	pl.global_position = Vector2(480, 300)
	pl.velocity = Vector2.ZERO
	c._laser_side = -1.0
	force_cradle_attack(c, &"attack_6")
	var side := c._laser_side
	var lock_err := 0.0
	var samples := 0
	var moved := false
	var shots_at: Array[float] = []
	var last_shots := 0
	var fire_anim_at := -1.0
	var homing_seen := 0
	for i in 900:
		await get_tree().physics_frame
		if c.state == ArenaEnemy.State.ATTACK and c._shots_done > last_shots:
			if last_shots == 0:
				fire_anim_at = c._cradle.anim_position()
			shots_at.append(c._state_time)
			last_shots = c._shots_done
			for st in c._swarm_stars:
				if is_instance_valid(st) and st._phase == CradleStar.Phase.HOME:
					homing_seen += 1
		# Selama tell Cradle sengaja DIAM (garis bidiknya harus beku), jadi yang
		# diperiksa hanya saat ia bebas mengikuti Bara.
		if c._laser_locked == Vector2.INF and c._laser_snap_t > ArenaConfig.CRADLE_LASER_SNAP_TIME + 0.02 				and (c.state == ArenaEnemy.State.WINDUP or c.state == ArenaEnemy.State.ATTACK):
			var want := pl.center() + Vector2(side * ArenaConfig.CRADLE_LASER_SIDE_DISTANCE, 0.0)
			lock_err = maxf(lock_err, c.center().distance_to(want))
			samples += 1
			if not moved and c._laser_snap_t > 0.8:
				moved = true
				pl.global_position += Vector2(-60.0, 70.0)
		if c.state == ArenaEnemy.State.RECOVER:
			break
	check(samples > 0 and lock_err < 3.0,
		"attack_6: terkunci %d px di samping Bara & ikut pindah (meleset maks %.1f px)" % [int(ArenaConfig.CRADLE_LASER_SIDE_DISTANCE), lock_err])
	check(shots_at.size() == ArenaConfig.CRADLE_LASER_SHOTS,
		"attack_6 menembak %d kali (dapat %d)" % [ArenaConfig.CRADLE_LASER_SHOTS, shots_at.size()])
	var mark := c._cradle.marker_time(&"attack_6_shoot", &"start_shoot")
	check(fire_anim_at >= mark and fire_anim_at < mark + 0.08,
		"attack_6: tembakan pertama di penanda start_shoot (%.3f, penanda %.3f)" % [fire_anim_at, mark])
	var gap_ok := shots_at.size() >= 2
	for i in range(1, shots_at.size()):
		gap_ok = gap_ok and absf((shots_at[i] - shots_at[i - 1]) - ArenaConfig.CRADLE_LASER_INTERVAL) < 0.05
	check(gap_ok, "attack_6: jeda antar tembakan = CRADLE_LASER_INTERVAL")
	# Satu siklus animasi = satu interval, jadi penanda lewat tiap INTERVAL detik.
	check(absf(c._cradle.pose_length(&"attack_6_shoot") / c._cradle_attack_speed() - ArenaConfig.CRADLE_LASER_INTERVAL) < 0.001,
		"attack_6: siklus animasi diputar = CRADLE_LASER_INTERVAL")
	check(c._laser == null or not is_instance_valid(c._laser), "garis bidik hilang setelah serangan selesai")
	check(homing_seen > 0, "attack_6: tembakan melepas bintang besar yang mengejar Bara pelan-pelan")

	# Bidikan: mengikuti Bara saat belum terkunci, lalu MENEBAK saat tell mulai.
	pl.global_position = Vector2(480, 300)
	c._laser_locked = Vector2.INF
	c._vel_avg = Vector2(0.0, 120.0)
	# Belum terkunci: garis bidik menunjuk TEBAKAN (bukan Bara apa adanya), jadi
	# ia sudah miring ke arah gerak Bara sebelum membeku.
	check(c._laser_aim_point(pl) == c._laser_predict(pl),
		"attack_6: sebelum terkunci, garis bidik mengikuti tebakan posisi Bara")
	var lead := c._laser_predict(pl).y - pl.center().y
	var want_lead := 120.0 * ArenaConfig.CRADLE_LASER_TELL_TIME * ArenaConfig.CRADLE_LASER_LEAD_SCALE
	check(absf(lead - want_lead) < 1.0,
		"attack_6: tebakan = kecepatan x TELL_TIME (%.0f px ke bawah)" % lead)
	# Terkunci: titik bidik TIDAK ikut Bara lagi (itu yang membuat belok terakhir lolos).
	c._laser_locked = c._laser_predict(pl)
	var frozen := c._laser_aim_point(pl)
	pl.global_position += Vector2(0.0, -90.0)
	check(c._laser_aim_point(pl) == frozen, "attack_6: bidikan beku selama tell (Bara pindah, garis tetap)")
	c._laser_locked = Vector2.INF
	c._vel_avg = Vector2.ZERO
	check(absf(c._laser_aim_point(pl).y - pl.center().y) < 1.0,
		"attack_6: Bara diam -> bidikan tepat ke Bara")
	# Tangan & garis laser SELALU searah persis (garis dibaca dari tangan).
	c._laser_track(1.0 / 60.0, pl)
	check(c._laser_dir.angle_to(c._cradle.aim_direction()) == 0.0,
		"attack_6: garis laser searah persis dengan cakar")

	# Setelah menembak tangan DIAM; baru membidik lagi saat mulai mengisi.
	c._laser_hold = true
	c._laser_locked = Vector2.INF
	pl.global_position = Vector2(480, 300)
	c._vel_avg = Vector2.ZERO
	c._laser_track(1.0 / 60.0, pl)
	var held_dir := c._cradle.aim_direction()
	# Bara bergerak vertikal: titik tebakan tidak lagi setinggi Cradle, jadi
	# bidikan yang hidup PASTI miring (Cradle sendiri selalu ikut tinggi Bara).
	c._vel_avg = Vector2(0.0, 160.0)
	for i in 10:
		c._laser_track(1.0 / 60.0, pl)
	check(c._cradle.aim_direction().angle_to(held_dir) == 0.0,
		"attack_6: tangan diam setelah menembak (tidak ikut Bara)")
	c._laser_hold = false
	for i in 10:
		c._laser_track(1.0 / 60.0, pl)
	check(absf(c._cradle.aim_direction().angle_to(held_dir)) > 0.01,
		"attack_6: tangan membidik lagi saat mengisi tembakan berikutnya")

	# Laser MENEMBUS dodge: dash tidak menyelamatkan, tapi kebal setelah kena pukul tetap.
	a.invincible = false
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	pl.grant_invuln(1.0)   # seperti sedang dash
	var hp0 := pl.hp
	check(pl.is_invulnerable() and not pl.is_hurt_invulnerable(), "dash = kebal biasa, bukan kebal kena pukul")
	a.on_enemy_piercing_hit(c, 8, Vector2.LEFT, 0.0)
	check(pl.hp < hp0, "laser menembus kebal dash")
	var hp1 := pl.hp
	a.on_enemy_piercing_hit(c, 8, Vector2.LEFT, 0.0)
	check(pl.hp == hp1, "laser tidak menembus kebal setelah kena pukul (tidak dobel)")
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	a.invincible = true

	# Tangan tidak melukai selama attack_6 (Cradle sangat dekat Bara).
	a.invincible = false
	place(c, Vector2(200, 300))
	pl.global_position = Vector2(480, 300)
	c._laser_side = -1.0
	force_cradle_attack(c, &"attack_6")
	await frames(2)
	pl._invuln = 0.0
	pl.global_position += c._cradle.hand_center(true) - pl.center()
	var hp_before := pl.hp
	c._cradle_contact(pl)
	check(pl.hp == hp_before, "tangan tidak melukai selama attack_6")
	a.invincible = true
	await kill_arena(a)


# ------------------------------------------------------------------ Mandate of Heaven

func test_mandate() -> void:
	# Urutan frame retakan: 1,2 lalu tahan 3 selama HOLD_3, lalu 4,5 dan tahan 6.
	var step := ArenaConfig.MANDATE_CRACK_FRAME_TIME
	var h3 := ArenaConfig.MANDATE_CRACK_HOLD_3
	check(ArenaEnemy._mandate_crack_frame(0.0) == 0 and ArenaEnemy._mandate_crack_frame(step * 1.5) == 1,
		"retakan mulai di frame 1, lalu frame 2")
	check(ArenaEnemy._mandate_crack_frame(step * 2.0 + 0.01) == 2
		and ArenaEnemy._mandate_crack_frame(step * 2.0 + h3 - 0.01) == 2, "tahan frame 3 selama %.1f dtk" % h3)
	check(ArenaEnemy._mandate_crack_frame(step * 2.0 + h3 + 0.01) == 3, "lalu frame 4")
	check(ArenaEnemy._mandate_crack_frame(ArenaEnemy._mandate_windup_time() - 0.01) == 5,
		"tahan frame 6 sampai pecah")
	check(is_equal_approx(ArenaEnemy._mandate_windup_time(),
		step * 5.0 + h3 + ArenaConfig.MANDATE_CRACK_HOLD_6), "lama retakan = 5 langkah + dua tahanan")

	var r := await arena_with([ArenaWaves.mandate()])
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var m: ArenaEnemy = r[2]
	check(m.kind == ArenaEnemy.Kind.MANDATE and m.rig is MandateRig and m.is_boss, "Mandate = Kind.MANDATE, MandateRig, bos")
	var rig: MandateRig = m.rig
	# Muncul pertama: dekat Bara, langsung retak.
	var tries := 0
	while m.state == ArenaEnemy.State.SPAWNING and tries < 200:
		tries += 1
		await get_tree().physics_frame
	check(m.state == ArenaEnemy.State.WINDUP, "setelah muncul langsung retak (WINDUP)")
	var d0 := m.center().distance_to(pl.center())
	check(d0 <= ArenaConfig.MANDATE_FIRST_OFFSET_MAX + 30.0, "retakan pertama di dekat Bara (%.0f px)" % d0)
	check(rig.crack_index() >= 0 and not rig.is_shatter_shown(), "retakan tampak, lubang belum")
	m._invuln = 0.0
	check(m.is_invulnerable() and m.hurt(50, Vector2.LEFT, 0.0) == 0, "retakan TIDAK bisa dilukai")

	# Pecah pertama: Bara masih di dalam -> kena, layar putih.
	a.invincible = false
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	pl.grant_invuln(1.0)   # seperti dash: tetap kena (yang menyelamatkan hanya keluar lingkaran)
	pl.global_position += m.center() - pl.center()
	var hp0 := pl.hp
	m._state_time = ArenaEnemy._mandate_windup_time()
	await frames(2)
	check(pl.hp < hp0, "pecah mengenai Bara di dalam lingkaran, walau sedang dash (%d -> %d)" % [hp0, pl.hp])
	check(m.state == ArenaEnemy.State.ATTACK and rig.is_shatter_shown(), "lubang pecah tampak setelah pecah")
	check(a._white != null and a._white.modulate.a > 0.9, "pecah pertama = layar putih")
	var glass := 0
	for n in a.fx_layer().get_children():
		if n is MandateGlass:
			glass += 1
	check(glass == 0, "pecah pertama TIDAK memakai kaca pecah")
	m._invuln = 0.0
	check(not m.is_invulnerable() and m.hurt(5, Vector2.LEFT, 0.0) > 0, "lubang pecah bisa dilukai")

	# Pupil menatap Bara, tapi tidak pernah keluar dari lubang.
	pl._invuln = 10.0
	pl._hurt_invuln = 10.0
	pl.global_position = m.center() + Vector2(400.0, 0.0) - ArenaActor.CENTER_OFFSET
	await frames(40)
	var po := rig.pupil_offset()
	check(po.x > MandateRig.PUPIL_RANGE.x * 0.8, "pupil menoleh ke Bara (kanan): %s" % str(po))
	var e := Vector2(po.x / MandateRig.PUPIL_RANGE.x, po.y / MandateRig.PUPIL_RANGE.y)
	check(e.length() <= 1.001, "pupil tetap di dalam lubang (%.3f)" % e.length())
	pl.global_position = m.center() + Vector2(-300.0, -300.0) - ArenaActor.CENTER_OFFSET
	await frames(40)
	po = rig.pupil_offset()
	e = Vector2(po.x / MandateRig.PUPIL_RANGE.x, po.y / MandateRig.PUPIL_RANGE.y)
	check(po.x < 0.0 and po.y < 0.0 and e.length() <= 1.001, "pupil ikut ke kiri-atas, tetap di lubang (%s)" % str(po))

	# Memudar (mata menunggu rentetan retakan kecil selesai), lalu retakan
	# berikutnya di titik TEBAKAN.
	if m._mandate_batch != null:
		m._mandate_batch.queue_free()
		m._mandate_batch = null
	m._mandate_batch_started = true
	m._state_time = ArenaConfig.MANDATE_SHATTER_TIME
	await frames(2)
	check(m.state == ArenaEnemy.State.RECOVER, "setelah beberapa saat: memudar")
	await frames(10)
	check(m.modulate.a < 1.0, "lubang memudar (alpha %.2f)" % m.modulate.a)
	pl.global_position = Vector2(480, 300)
	m._vel_avg = Vector2(100.0, 0.0)
	m._state_time = ArenaConfig.MANDATE_FADE_TIME
	await frames(1)
	m._vel_avg = Vector2(100.0, 0.0)
	await frames(1)
	check(m.state == ArenaEnemy.State.WINDUP and not rig.is_shatter_shown(), "retakan baru muncul")
	var want := pl.center() + Vector2(100.0, 0.0) * ArenaConfig.MANDATE_PREDICT_TIME
	check(m.center().distance_to(want) < 12.0, "retakan baru di depan arah lari Bara (%.0f px dari tebakan)" % m.center().distance_to(want))

	# Pecah kedua: Bara sudah keluar -> tidak kena, kaca pecah (bukan layar putih).
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	pl.global_position = m.center() + Vector2(0.0, ArenaConfig.MANDATE_STRIKE_RADIUS + pl.radius + 8.0) - ArenaActor.CENTER_OFFSET
	var hp1 := pl.hp
	var white_before := a._white.modulate.a
	m._state_time = ArenaEnemy._mandate_windup_time()
	await frames(2)
	check(pl.hp == hp1, "Bara di luar lingkaran tidak kena")
	glass = 0
	for n in a.fx_layer().get_children():
		if n is MandateGlass:
			glass += 1
	check(glass == 1, "pecah berikutnya = kaca pecah (shader)")
	check(a._white.modulate.a <= white_before + 0.001, "pecah berikutnya tidak memutihkan layar")
	check(ArenaEnemy.mandate_hits(Vector2.ZERO, Vector2(ArenaConfig.MANDATE_STRIKE_RADIUS + 9.0, 0.0), 9.0)
		and not ArenaEnemy.mandate_hits(Vector2.ZERO, Vector2(ArenaConfig.MANDATE_STRIKE_RADIUS + 9.5, 0.0), 9.0),
		"daerah kena = lingkaran retakan + badan Bara")
	a.invincible = true
	await kill_arena(a)


# ------------------------------------------------------------------ Mandate: retakan kecil

func fractures_of(a: BattleArena) -> Array:
	var out: Array = []
	for n in a.fx_layer().get_children():
		if n is MandateBatch:
			out.append(n)
	return out


func test_mandate_batches() -> void:
	# --- murni: pilihan fase, tata letak, waktu, bentuk daerah kena ---
	# --- murni: pilihan rentetan (tidak lagi digerbang HP), tata letak, waktu, daerah kena ---
	check(ArenaEnemy.mandate_pick_batch(ArenaConfig.MANDATE_TENTACLE_CHANCE + 0.01) == MandateBatch.Kind.LASER
		and ArenaEnemy.mandate_pick_batch(0.99) == MandateBatch.Kind.LASER,
		"lemparan >= peluang tentakel: laser")
	check(ArenaEnemy.mandate_pick_batch(0.0) == MandateBatch.Kind.TENTACLE
		and ArenaEnemy.mandate_pick_batch(ArenaConfig.MANDATE_TENTACLE_CHANCE - 0.01) == MandateBatch.Kind.TENTACLE,
		"lemparan < peluang tentakel: tentakel (berlaku sejak rentetan pertama)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var counts := {}
	var arena_rect := Rect2(Vector2.ZERO, ArenaConfig.ARENA_SIZE)
	var aimed := true
	var inside := true
	var angle_spread := 0.0
	for k in 300:
		var aim := Vector2(rng.randf_range(60.0, 900.0), rng.randf_range(60.0, 480.0))
		var lay := MandateBatch.laser_layout(aim, rng)
		counts[lay.size()] = true
		var angs: Array[float] = []
		for slot in lay:
			inside = inside and arena_rect.has_point(slot["pos"])
			# dir menunjuk ke titik bidik; sinar harus melewatinya
			var rel: Vector2 = aim - slot["pos"]
			aimed = aimed and absf(rel.cross(slot["dir"])) < 0.01 and rel.dot(slot["dir"]) > 0.0
			angs.append((slot["pos"] - aim).angle())
		angs.sort()
		var biggest := 0.0
		for i in angs.size():
			var nxt := angs[(i + 1) % angs.size()] + (TAU if i == angs.size() - 1 else 0.0)
			biggest = maxf(biggest, nxt - angs[i])
		angle_spread += biggest
	check(counts.keys().min() >= 8 and counts.keys().max() <= 12 and counts.size() >= 4,
		"laser: 8-12 retakan, jumlahnya bervariasi (%s)" % str(counts.keys()))
	check(aimed, "semua laser membidik titik tempat Bara berdiri")
	check(inside, "semua retakan laser di dalam arena")
	check(angle_spread / 300.0 > TAU / 8.0, "sudut sporadis (celah terbesar rata-rata %.0f deg, bukan merata)" % rad_to_deg(angle_spread / 300.0))

	var slots := MandateBatch.tentacle_slots()
	check(slots.size() == 4 and slots[0]["offset"].y < 0.0 and slots[1]["offset"].x > 0.0
		and slots[2]["offset"].y > 0.0 and slots[3]["offset"].x < 0.0, "tentakel: urutan utara -> timur -> selatan -> barat (searah jarum jam)")
	var through := true
	for slot in slots:
		through = through and absf((slot["offset"] as Vector2).normalized().dot(slot["dir"])) > 0.999 \
			and (slot["offset"] as Vector2).dot(slot["dir"]) < 0.0
	check(through, "tentakel lurus sepanjang sumbunya, melewati Bara")
	var slot_t := MandateBatch.tentacle_slot_time()
	check(is_equal_approx(slot_t, 0.9), "satu tusukan = 0,2 + 0,35 + 0,35 = %.2f dtk" % slot_t)
	check(is_equal_approx(MandateBatch.telegraph_start(0), ArenaConfig.MANDATE_FRACTURE_OPEN_TIME),
		"garis peringatan pertama muncul begitu retakan terbuka penuh")
	check(is_equal_approx(MandateBatch.tentacle_start(0) - MandateBatch.telegraph_start(0), 0.9),
		"garis peringatan pertama selama 0,9 dtk")
	for i in range(1, 4):
		check(is_equal_approx(MandateBatch.telegraph_start(i), MandateBatch.tentacle_start(i - 1)),
			"garis peringatan #%d muncul begitu tusukan sebelumnya MULAI memanjang" % (i + 1))
	check(MandateBatch.tentacle_extension(0.0) == 0.0 and MandateBatch.tentacle_extension(0.2) == 1.0
		and MandateBatch.tentacle_extension(0.5) == 1.0 and MandateBatch.tentacle_extension(0.9) == 0.0
		and MandateBatch.tentacle_extension(0.725) > 0.0 and MandateBatch.tentacle_extension(0.725) < 1.0,
		"tentakel: memanjang 0,2 -> bertahan 0,35 -> menarik 0,35")
	check(absf(MandateBatch.tentacle_total_time() - 5.4 - ArenaConfig.MANDATE_FRACTURE_CLOSE_TIME + 0.4 - 0.0) < 0.7,
		"satu rentetan tentakel sekitar 5,4 dtk + menutup (%.2f)" % MandateBatch.tentacle_total_time())

	# Daerah kena tentakel: tipis di pangkal, meruncing, tidak melewati panjangnya.
	var len := ArenaConfig.MANDATE_TENTACLE_LENGTH
	var half := ArenaConfig.MANDATE_TENTACLE_WIDTH * 0.5 * ArenaConfig.MANDATE_TENTACLE_HIT_WIDTH
	check(MandateBatch.tentacle_hits(Vector2.ZERO, Vector2.RIGHT, len, Vector2(100.0, half + 9.0 - 0.1), 9.0)
		and not MandateBatch.tentacle_hits(Vector2.ZERO, Vector2.RIGHT, len, Vector2(100.0, half + 9.0 + 0.5), 9.0),
		"daerah kena = 60%% lebar gambar (%.1f px setengah lebar)" % half)
	check(not MandateBatch.tentacle_hits(Vector2.ZERO, Vector2.RIGHT, len, Vector2(len + 30.0, 0.0), 9.0)
		and MandateBatch.tentacle_hits(Vector2.ZERO, Vector2.RIGHT, len, Vector2(len - 2.0, 0.0), 9.0),
		"tentakel hanya melukai sepanjang panjangnya")
	check(not MandateBatch.tentacle_hits(Vector2.ZERO, Vector2.RIGHT, len, Vector2(len * 0.95, half * 0.9 + 9.0), 9.0, 0.0)
		and MandateBatch.tentacle_hits(Vector2.ZERO, Vector2.RIGHT, len, Vector2(len * 0.2, half * 0.9 + 9.0 - 1.0), 9.0),
		"ujung meruncing: lebih tipis daripada pangkal")

	# --- laser: simulasi, hanya LAPORAN (tidak mengubah apa pun) ---
	await test_laser_solvability_report()

	# --- jalan di arena ---
	var r := await arena_with([ArenaWaves.mandate()])
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var m: ArenaEnemy = r[2]
	a.invincible = false
	var tries := 0
	while m.state == ArenaEnemy.State.SPAWNING and tries < 200:
		tries += 1
		await get_tree().physics_frame

	# Bunyi: retak diputar saat retakan muncul; pecah diputar redam.
	var found := func(stream: AudioStream) -> bool:
		return a.fx_layer().get_children().any(func(n: Node) -> bool:
			return n is AudioStreamPlayer and n.stream == stream)
	check(found.call(ArenaConfig.MANDATE_SFX_CRACK), "retakan pertama (saat muncul) memutar portal-cracking")
	check(ArenaConfig.MANDATE_SFX_TP_DB < ArenaConfig.MANDATE_SFX_CRACK_DB, "portal tp lebih pelan daripada bunyi lain")
	for n in a.fx_layer().get_children():
		if n is AudioStreamPlayer:
			n.queue_free()

	# Pecah -> portal tp; setelah jeda -> rentetan laser (HP penuh = fase 1).
	pl.global_position = Vector2(480, 300)
	m._state_time = ArenaEnemy._mandate_windup_time()
	await frames(2)
	check(found.call(ArenaConfig.MANDATE_SFX_TP), "pecah memutar portal tp")
	check(fractures_of(a).is_empty(), "rentetan belum muncul sebelum jeda MANDATE_BATCH_DELAY")
	m._state_time = ArenaConfig.MANDATE_BATCH_DELAY
	await frames(2)
	var batches := fractures_of(a)
	check(batches.size() == 1 and (batches[0] as MandateBatch).kind == MandateBatch.Kind.LASER, "fase 1: rentetan = laser")
	var b: MandateBatch = batches[0]
	check(b.fractures.size() >= 8 and b.fractures.size() <= 12, "%d retakan laser" % b.fractures.size())
	check(m.state == ArenaEnemy.State.ATTACK, "mata tetap sampai rentetan selesai")
	# Retakan membuka: frame 1..4 lalu 5 terbuka penuh; laser tampil sebagai garis peringatan.
	var f0: MandateFracture = b.fractures[0]
	check(f0.laser != null and f0.laser.core_color.get_luminance() < 0.05 and f0.laser.opaque_core,
		"laser: inti hitam (opaque_core), bukan putih")
	await frames(10)
	check(f0.frame_index() < 4 and f0.lane_alpha > 0.0 and f0.lane_length >= CradleLaser.LENGTH and not f0.laser.visible,
		"membuka: belum frame 5, garis peringatan sepanjang sinar sudah tampak (sinar belum)")
	var a1 := f0.lane_alpha
	await frames(15)
	check(f0.lane_alpha > a1 and f0.lane_alpha <= 1.0, "garis peringatan makin terang selama membuka")
	# Tidak mengikuti Bara: arah terkunci.
	var dir0 := f0.dir
	pl.global_position = Vector2(200, 100)
	await frames(10)
	check(f0.dir == dir0, "laser tidak mengikuti Bara (arah terkunci)")
	# Menembak saat frame 5: bunyi 1x untuk seluruh rentetan.
	var shots := 0
	var guard := 0
	while not b._fired and guard < 200:
		guard += 1
		await get_tree().physics_frame
	await frames(2)
	for n in a.fx_layer().get_children():
		if n is AudioStreamPlayer and n.stream == ArenaConfig.MANDATE_SFX_LASER:
			shots += 1
	check(b._fired and f0.frame_index() == 4, "menembak saat retakan di frame 5")
	check(f0.lane_alpha == 0.0 and f0.laser.visible, "saat menembak garis peringatan diganti sinar")
	check(shots == 1, "satu bunyi laser per rentetan (%d)" % shots)
	# Menembus dash: Bara tepat di sinar & sedang dash-kebal -> tetap kena; kebal pukul -> tidak.
	b.set_process(false)
	b.queue_free()
	await frames(2)

	# Uji tembak langsung (dikendalikan): letakkan Bara tepat di jalur sinar.
	m._mandate_batch = null
	var pos_aim := Vector2(480, 300)
	pl.global_position = pos_aim - ArenaActor.CENTER_OFFSET
	var bb := MandateBatch.start(a, m, MandateBatch.Kind.LASER, pl, _rng())
	bb.fractures[0].global_position = pos_aim + Vector2(0.0, -120.0)
	bb.fractures[0].dir = Vector2.DOWN
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	pl.grant_invuln(1.0)   # seperti sedang dash
	var hp0 := pl.hp
	bb._fire_lasers(pl)
	check(pl.hp < hp0, "laser MENEMBUS kebal dash (%d -> %d)" % [hp0, pl.hp])
	var hp1 := pl.hp
	bb._fired = false
	bb._fire_lasers(pl)
	check(pl.hp == hp1, "kebal setelah kena pukul: satu rentetan paling banyak 1x kena")
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	bb.fractures[0].global_position = pos_aim + Vector2(60.0, -120.0)   # sinar lewat di samping
	bb._fired = false
	var hp2 := pl.hp
	for i in range(1, bb.fractures.size()):
		bb.fractures[i].global_position = Vector2(-9000.0, -9000.0)
		bb.fractures[i].dir = Vector2.UP
	bb._fire_lasers(pl)
	check(pl.hp == hp2, "sinar yang lewat di samping tidak melukai")
	bb.queue_free()
	await frames(2)

	# Fase 2 + tentakel: rentetan 4 retakan di empat penjuru, mengikuti Bara.
	a.invincible = true
	m.hp = int(m.max_hp * 0.4)
	m._mandate_batch = null
	pl.global_position = Vector2(480, 270)
	var tb := MandateBatch.start(a, m, MandateBatch.Kind.TENTACLE, pl, _rng())
	check(tb.fractures.size() == 4, "tentakel: empat retakan")
	var d := ArenaConfig.MANDATE_TENTACLE_DISTANCE
	var ok_pos := true
	for i in 4:
		ok_pos = ok_pos and tb.fractures[i].global_position.distance_to(pl.center() + (MandateBatch.tentacle_slots()[i]["offset"] as Vector2)) < 1.0
	check(ok_pos, "empat retakan tepat di utara/timur/selatan/barat Bara, %.0f px" % d)
	# Kecepatan ikut: KEEMPAT retakan memakai pasangan fast/slow yang sama, sesuai
	# tentakel yang sedang giliran (utara/selatan: vertikal cepat; timur/barat: horizontal cepat).
	var vmax := ArenaConfig.PLAYER_MAX_SPEED
	var dtm := 0.1
	var fast := ArenaConfig.MANDATE_TENTACLE_FOLLOW_FAST * vmax * dtm
	var slow := ArenaConfig.MANDATE_TENTACLE_FOLLOW_SLOW * vmax * dtm
	check(ArenaConfig.MANDATE_TENTACLE_FOLLOW_SLOW < 1.0 and ArenaConfig.MANDATE_TENTACLE_FOLLOW_FAST > 1.0,
		"sumbu lambat < kecepatan Bara < sumbu cepat")
	for attacker in 4:
		tb.t = MandateBatch.tentacle_start(attacker) + 0.05
		var vertical := attacker == 0 or attacker == 2
		# Bara melompat jauh ke diagonal: tiap retakan bergerak sekencang yang diizinkan.
		var befores: Array[Vector2] = []
		for f in tb.fractures:
			befores.append(f.global_position)
		pl.global_position = Vector2(480, 270) + Vector2(150.0, 120.0) * (1.0 if attacker % 2 == 0 else -1.0)
		tb.advance(dtm, pl)
		check(tb.attacker_index() == attacker, "giliran %d: attacker_index benar" % attacker)
		for i in 4:
			var mv := tb.fractures[i].global_position - befores[i]
			var along_fast := absf(mv.y) if vertical else absf(mv.x)
			var across_slow := absf(mv.x) if vertical else absf(mv.y)
			# Sumbu yang terkunci (lajur peringatan) boleh diam; yang bergerak tidak boleh
			# melampaui batasnya. Salah satu retakan yang bebas harus mencapai batas itu.
			check(along_fast <= fast + 0.01 and across_slow <= slow + 0.01,
				"giliran %d, retakan %d: sumbu searah tentakel <= cepat (%.1f/%.1f), melintang <= lambat (%.1f/%.1f)" % [attacker, i, along_fast, fast, across_slow, slow])
		var reached_fast := false
		var reached_slow := false
		for i in 4:
			var mv := tb.fractures[i].global_position - befores[i]
			reached_fast = reached_fast or absf(vertical_pick(mv, vertical, true) - fast) < 0.05
			reached_slow = reached_slow or absf(vertical_pick(mv, vertical, false) - slow) < 0.05
		check(reached_fast and reached_slow, "giliran %d: retakan benar-benar bergerak sebesar batas cepat (%.1f) dan lambat (%.1f)" % [attacker, fast, slow])
	# Bisa disetel: angka dari data bos dipakai batch (bukan konstanta saja).
	var old_fast := m.tentacle_follow_fast
	var old_slow := m.tentacle_follow_slow
	m.tentacle_follow_fast = 2.0
	m.tentacle_follow_slow = 0.5
	check(is_equal_approx(tb.follow_speed(&"fast"), 2.0 * vmax) and is_equal_approx(tb.follow_speed(&"slow"), 0.5 * vmax),
		"kecepatan tentakel bisa disetel dari data bos (fast/slow)")
	m.tentacle_follow_fast = old_fast
	m.tentacle_follow_slow = old_slow
	var td := ArenaEnemyData.new()
	td.tentacle_follow_slow = 0.6
	var te := ArenaEnemy.create(td, a)
	check(is_equal_approx(te.tentacle_follow_slow, 0.6) and is_equal_approx(te.tentacle_follow_fast, ArenaConfig.MANDATE_TENTACLE_FOLLOW_FAST),
		"ArenaEnemyData: nilai diisi dipakai, 0 = default ArenaConfig")
	te.free()
	check(ArenaWaves.MANDATE is ArenaEnemyData and ArenaWaves.mandate().tentacle_follow_fast >= 0.0,
		"data bos Mandate = ArenaEnemyData (bisa disetel di Inspector)")
	# Garis peringatan: hanya yang berikutnya.
	tb.t = 0.0
	tb.advance(0.01, pl)
	check(not tb.fractures[0].lane_alpha > 0.0, "sebelum retakan terbuka penuh: belum ada garis peringatan")
	tb.t = ArenaConfig.MANDATE_FRACTURE_OPEN_TIME + 0.05
	tb.advance(0.01, pl)
	check(tb.fractures[0].lane_alpha > 0.0 and tb.fractures[1].lane_alpha == 0.0
		and tb.fractures[2].lane_alpha == 0.0 and tb.fractures[3].lane_alpha == 0.0,
		"hanya utara yang punya garis peringatan (giliran pertama)")
	tb.t = MandateBatch.tentacle_start(0) + 0.05
	tb.advance(0.01, pl)
	check(tb.fractures[0].lane_alpha == 0.0 and tb.fractures[1].lane_alpha > 0.0,
		"utara mulai menusuk: garisnya hilang, garis timur sudah muncul")
	tb.t = MandateBatch.tentacle_start(0) + 0.6
	tb.advance(0.01, pl)
	check(tb.fractures[0].lane_alpha == 0.0 and tb.fractures[1].lane_alpha > 0.0,
		"garis utara tidak kembali, timur masih menunggu gilirannya")
	check(tb.fractures[0].tentacle_len > 0.0 and tb.fractures[2].tentacle_len == ArenaConfig.MANDATE_TENTACLE_PEEK,
		"yang tidak giliran hanya mengintip (%.0f px)" % tb.fractures[2].tentacle_len)
	tb.queue_free()
	await frames(2)

	# Tentakel melukai biasa: dash menyelamatkan.
	a.invincible = false
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	pl.global_position = Vector2(480, 300)
	var tb2 := MandateBatch.start(a, m, MandateBatch.Kind.TENTACLE, pl, _rng())
	tb2.advance(0.0, pl)
	tb2.t = MandateBatch.tentacle_start(0) + ArenaConfig.MANDATE_TENTACLE_EXTEND + 0.05
	var hp3 := pl.hp
	pl.grant_invuln(1.0)   # dash
	tb2.advance(0.01, pl)
	check(pl.hp == hp3, "tentakel: dash menyelamatkan")
	pl._invuln = 0.0
	tb2.t = MandateBatch.tentacle_start(0) + ArenaConfig.MANDATE_TENTACLE_EXTEND + 0.1
	tb2.advance(0.01, pl)
	check(pl.hp < hp3, "tentakel melukai kalau tidak dash (%d -> %d)" % [hp3, pl.hp])
	var hp4 := pl.hp
	pl._invuln = 0.0
	pl._hurt_invuln = 0.0
	tb2.advance(0.01, pl)
	check(pl.hp == hp4, "satu tusukan melukai sekali")
	tb2.queue_free()
	await frames(2)

	# Cukup berjalan kaki (tanpa dash) untuk menghindari seluruh rentetan tentakel.
	a.invincible = false
	test_tentacle_walk_dodge(a, pl, m)

	# Mati: rentetan lenyap.
	var lb := MandateBatch.start(a, m, MandateBatch.Kind.LASER, pl, _rng())
	m._mandate_batch = lb
	a.invincible = true
	m._invuln = 0.0
	m.hurt(99999, Vector2.LEFT, 0.0)
	await frames(3)
	check(not is_instance_valid(lb) or lb.is_queued_for_deletion(), "bos mati: retakan kecil lenyap")
	await kill_arena(a)


func _rng() -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = 99
	return g


## LAPORAN saja (tidak gagal, tidak mengubah angka): dari ribuan rentetan laser
## acak, berapa persen yang punya titik aman yang bisa dicapai Bara dalam waktu
## membuka. Dua skenario: jalan kaki saja, dan jalan + dash.
func test_laser_solvability_report() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var t_open := ArenaConfig.MANDATE_FRACTURE_OPEN_TIME
	var walk := ArenaConfig.PLAYER_MAX_SPEED * t_open
	var dash := ArenaConfig.DASH_SPEED * ArenaConfig.DASH_TIME
	var clearance := ArenaConfig.MANDATE_LASER_HALF_WIDTH + ArenaConfig.PLAYER_RADIUS - ArenaConfig.CRADLE_HIT_GRACE
	var n := 3000
	var ok_walk := 0
	var ok_dash := 0
	var ok_mid_dash := 0
	for k in n:
		var aim := Vector2(rng.randf_range(80.0, 880.0), rng.randf_range(80.0, 460.0))
		var lay := MandateBatch.laser_layout(aim, rng)
		var best := 1e9   # jarak terdekat ke titik aman
		for ang_i in 72:
			var dir := Vector2.from_angle(TAU * ang_i / 72.0)
			for step: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
				var cand: Vector2 = aim + dir * (walk + dash) * step
				if not Rect2(Vector2(10, 40), ArenaConfig.ARENA_SIZE - Vector2(20, 50)).has_point(cand):
					continue
				var safe := true
				for slot in lay:
					if CradleBeam.hits(slot["pos"], slot["dir"], ArenaConfig.MANDATE_LASER_HALF_WIDTH, cand, ArenaConfig.PLAYER_RADIUS, ArenaConfig.CRADLE_HIT_GRACE):
						safe = false
						break
				if safe:
					best = minf(best, (walk + dash) * step)
		if best <= walk:
			ok_walk += 1
		if best <= walk + dash:
			ok_dash += 1
		if best <= dash + walk * 0.5:
			ok_mid_dash += 1
	print("  [LAPORAN] %d rentetan laser acak, opening %.2f dtk, setengah lebar %.1f px (kelonggaran badan %.1f px)" % [n, t_open, ArenaConfig.MANDATE_LASER_HALF_WIDTH, clearance])
	print("  [LAPORAN]   jalan kaki saja (%.0f px): %.1f%% punya titik aman terjangkau" % [walk, 100.0 * ok_walk / n])
	print("  [LAPORAN]   jalan + dash (%.0f px): %.1f%%" % [walk + dash, 100.0 * ok_dash / n])
	print("  [LAPORAN]   target >= 95%%: %s (hanya laporan, angka tidak diubah otomatis)" % ("TERCAPAI" if ok_dash * 100 >= 95 * n else "BELUM"))
	checks += 1   # satu "pemeriksaan" supaya terhitung selesai



## Pemain "berjalan kaki saja": tiap lajur tentakel baru ia ketahui `react` detik
## SETELAH garis peringatannya muncul; sejak itu ia melangkah menjauh dari lajur
## yang mengancam (selama masih dalam jangkauan bahaya + sedikit kelonggaran) dengan
## kecepatan maksimum, tanpa dash. Seluruh rentetan harus lewat tanpa kena.
func test_tentacle_walk_dodge(a: BattleArena, pl: ArenaPlayer, m: ArenaEnemy) -> void:
	var dt := 1.0 / 60.0
	var margin := 8.0
	var clearance := ArenaConfig.MANDATE_TENTACLE_WIDTH * 0.5 * ArenaConfig.MANDATE_TENTACLE_HIT_WIDTH 		+ pl.radius - ArenaConfig.CRADLE_HIT_GRACE
	var arena_rect := Rect2(Vector2(14, 40), ArenaConfig.ARENA_SIZE - Vector2(28, 54))
	for react in [0.3, 0.45]:
		for side in [1.0, -1.0]:
			for start in [Vector2(480, 270), Vector2(300, 200), Vector2(700, 360)]:
				pl._invuln = 0.0
				pl._hurt_invuln = 0.0
				pl.hp = pl.max_hp
				pl.global_position = start - ArenaActor.CENTER_OFFSET
				var tb := MandateBatch.start(a, m, MandateBatch.Kind.TENTACLE, pl, _rng())
				var guard := 0
				while not tb.done and guard < 2000:
					guard += 1
					var away := Vector2.ZERO
					for i in 4:
						var f := tb.fractures[i]
						var known: bool = tb.t >= MandateBatch.telegraph_start(i) + react 							and tb.t < MandateBatch.tentacle_start(i) + MandateBatch.tentacle_slot_time()
						if not known:
							continue
						var rel := pl.center() - f.global_position
						var lateral := rel - f.dir * rel.dot(f.dir)
						if lateral.length() < clearance + margin:
							# Menyamping ke sisi yang lebih lapang (ke arah tengah arena), bukan
							# ke sudut: pemain sungguhan tidak lari ke pojok.
							var perp := Vector2(-f.dir.y, f.dir.x)
							var open_side := signf(perp.dot(ArenaConfig.ARENA_SIZE * 0.5 - pl.center()))
							away += (lateral.normalized() if lateral.length() > 0.5
								else perp * (open_side if open_side != 0.0 else side))
					if away != Vector2.ZERO:
						var np := pl.global_position + away.normalized() * ArenaConfig.PLAYER_MAX_SPEED * dt
						pl.global_position = Vector2(clampf(np.x, arena_rect.position.x, arena_rect.end.x),
							clampf(np.y, arena_rect.position.y, arena_rect.end.y))
					tb.advance(dt, pl)

				check(pl.hp == pl.max_hp, "tentakel: bisa dihindari HANYA dengan berjalan (reaksi %.2f dtk, mulai %s, sisi %+d, HP %d/%d)" % [react, str(start), int(side), pl.hp, pl.max_hp])
				if is_instance_valid(tb):
					tb.queue_free()


## Komponen gerak `mv` pada sumbu searah tentakel (cepat) atau melintang (lambat).
func vertical_pick(mv: Vector2, vertical: bool, along: bool) -> float:
	return absf(mv.y) if vertical == along else absf(mv.x)


# ------------------------------------------------------------------ Mandate: tarikan & pusaran

func test_mandate_pull() -> void:
	var R := ArenaConfig.MANDATE_PULL_RADIUS
	# murni: arah/kekuatan
	check(ArenaEnemy.mandate_pull_accel(R + 1.0, 5.0, 40.0) == 0.0, "tarikan: di luar jangkauan = 0")
	check(ArenaEnemy.mandate_pull_accel(R * 0.5, 0.0, 40.0) == 0.0, "tarikan: baru muncul = 0 (menguat bertahap)")
	var near := ArenaEnemy.mandate_pull_accel(R * 0.2, 9.0, 40.0)
	var far := ArenaEnemy.mandate_pull_accel(R * 0.8, 9.0, 40.0)
	check(near > far and far > 0.0, "tarikan: makin dekat makin kuat (%.0f > %.0f)" % [near, far])
	check(ArenaEnemy.mandate_pull_accel(R * 0.5, 9.0, 80.0) > ArenaEnemy.mandate_pull_accel(R * 0.5, 9.0, 40.0) * 1.9,
		"tarikan: sebanding dengan pull_force (bisa disetel)")
	# di arena
	var r := await arena_with([ArenaWaves.mandate()], true)
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var m: ArenaEnemy = r[2]
	var tries := 0
	while m.state == ArenaEnemy.State.SPAWNING and tries < 200:
		tries += 1
		await get_tree().physics_frame
	var vx: MandateVortex = m._mandate_vortex
	check(vx != null and is_instance_valid(vx) and vx.emitting and vx.get_parent() == a.fx_layer(), "retakan terbentuk memunculkan pusaran (pemancar partikel)")
	check(vx.texture == ArenaArt.cradle_star_texture() and vx.emission_shape != CPUParticles2D.EMISSION_SHAPE_POINT,
		"pusaran memakai bintang Cradle sebagai partikel")
	check(vx.emission_sphere_radius >= 1.5 * maxf(ArenaConfig.MANDATE_STRIKE_RADIUS * 2.0, ArenaConfig.MANDATE_SHATTER_SIZE),
		"area muncul (%.0f px) jauh lebih besar dari retakan (%.0f px) dan lubang pecah (%.0f px)" % [vx.emission_sphere_radius, ArenaConfig.MANDATE_STRIKE_RADIUS * 2.0, ArenaConfig.MANDATE_SHATTER_SIZE])
	check(vx.radial_accel_max < 0.0 and (vx.orbit_velocity_min != 0.0 or vx.orbit_velocity_max != 0.0), "partikel ditarik ke pusat sambil berputar")
	await frames(40)
	check(vx.amount > 0 and vx.get_child_count() >= 0, "pusaran berjalan")
	# Bara diam di jangkauan: tertarik mendekat.
	m._mandate_age = 5.0
	var c := m.center()
	pl.global_position = c + Vector2(100.0, 0.0) - ArenaActor.CENTER_OFFSET
	pl.velocity = Vector2.ZERO
	pl.knock = Vector2.ZERO
	var d0 := pl.center().distance_to(c)
	await frames(30)
	var d1 := pl.center().distance_to(c)
	check(d1 < d0 - 2.0, "Bara diam tertarik ke pusat retakan (%.0f -> %.0f px)" % [d0, d1])
	# Bara di luar jangkauan: tidak tertarik.
	pl.global_position = c + Vector2(R + 60.0, 0.0) - ArenaActor.CENTER_OFFSET
	pl.knock = Vector2.ZERO
	var px := pl.global_position
	await frames(20)
	check(pl.global_position.distance_to(px) < 0.5, "di luar jangkauan tidak tertarik")
	# Tarikan "sedikit": Bara bisa berjalan menjauh melawannya (kecepatan maks > tarikan).
	var terminal := ArenaConfig.MANDATE_PULL_SPEED
	check(terminal < ArenaConfig.PLAYER_MAX_SPEED, "tarikan bawaan (%.0f px/s) lebih lemah dari lari Bara (%.0f)" % [terminal, ArenaConfig.PLAYER_MAX_SPEED])
	# Setelah pecah: tarikan berhenti, pusaran habis.
	pl.global_position = c + Vector2(100.0, 0.0) - ArenaActor.CENTER_OFFSET
	pl.knock = Vector2.ZERO
	m._state_time = ArenaEnemy._mandate_windup_time()
	await frames(2)
	var vortex := vx   # sudah dibuang saat pecah; m._mandate_vortex kini null
	pl.knock = Vector2.ZERO
	var after := pl.global_position
	await frames(2)
	check(not is_instance_valid(vortex) or vortex.is_queued_for_deletion() or not vortex.emitting,
		"pecah: pusaran dan partikelnya dibuang seketika")
	await frames(20)
	check(m.state == ArenaEnemy.State.ATTACK and pl.global_position.distance_to(after) < 0.5, "setelah pecah tidak ada tarikan lagi")
	check(m._mandate_vortex == null and not a.fx_layer().get_children().any(func(n: Node) -> bool: return n is MandateVortex and not n.is_queued_for_deletion()),
		"tidak ada sisa pusaran di arena setelah pecah")
	# Bisa disetel dari data.
	var td := ArenaEnemyData.new()
	td.pull_force = 75.0
	var te := ArenaEnemy.create(td, a)
	check(is_equal_approx(te.pull_force, 75.0) and is_equal_approx(ArenaEnemy.create(ArenaEnemyData.new(), a).pull_force, ArenaConfig.MANDATE_PULL_SPEED),
		"pull_force dari data dipakai; 0 = default ArenaConfig")
	te.free()
	await kill_arena(a)


## Tunggu sampai `cond` true (atau batas frame habis). true = tercapai.
func wait_until(cond: Callable, max_frames := 1200) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func test_mandate_phase2() -> void:
	# --- murni: tata letak barrage di SELURUH arena, waktu tembakan, ujung dash ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var arena_rect := Rect2(Vector2.ZERO, ArenaConfig.ARENA_SIZE)
	var lay := MandateP2Barrage.layout(rng)
	var all_in := true
	var far := 0.0
	for p in lay:
		all_in = all_in and arena_rect.has_point(p)
		far = maxf(far, p.distance_to(ArenaConfig.ARENA_SIZE * 0.5))
	check(lay.size() >= ArenaConfig.MANDATE_P2_BARRAGE_COUNT.x and lay.size() <= ArenaConfig.MANDATE_P2_BARRAGE_COUNT.y,
		"barrage: jumlah retakan dalam rentang (%d)" % lay.size())
	check(all_in and far > 250.0, "barrage: retakan di mana saja di arena, termasuk jauh (%.0f px)" % far)
	check(MandateP2Barrage.volley_time(1) - MandateP2Barrage.volley_time(0)
		== ArenaConfig.MANDATE_P2_BARRAGE_INTERVAL, "barrage: jeda antar tembakan tetap")
	var from := Vector2(-300.0, 270.0)
	var end := MandatePhase2._end_inside(from, Vector2.RIGHT)
	check(is_equal_approx(end.x, ArenaConfig.ARENA_SIZE.x - ArenaConfig.MANDATE_P2_DASH_END_INSET),
		"dash: berhenti END_INSET di dalam tepi seberang (x=%.0f)" % end.x)
	check(MandatePhase2._mode_for(MandatePhase2.Attack.EDGEBALL) == MandateDimension.Mode.KALEIDOSCOPE
		and MandatePhase2._mode_for(MandatePhase2.Attack.DASH) == MandateDimension.Mode.TWISTED
		and MandatePhase2._mode_for(MandatePhase2.Attack.BARRAGE) == MandateDimension.Mode.VORTEX,
		"tiap serangan punya latarnya sendiri")

	# --- arena: HP habis pertama kali = TIDAK mati, masuk fase 2 dengan HP penuh ---
	var r := await arena_with([ArenaWaves.mandate()], true)
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var m: ArenaEnemy = r[2]
	a.obstacle_count = 0
	await wait_until(func() -> bool: return m.state == ArenaEnemy.State.WINDUP)
	m._state_time = ArenaEnemy._mandate_windup_time()
	await frames(2)   # pecah: lubang tampak = bisa dilukai
	m._invuln = 0.0
	var died := [false]
	m.died.connect(func(_x: ArenaActor) -> void: died[0] = true)
	m.hurt(m.max_hp + 50, Vector2.LEFT, 0.0)
	check(not died[0] and m.is_alive() and not m.dead, "HP habis pertama kali: Mandate TIDAK mati")
	check(m.hp == m.max_hp, "fase 2 mulai dengan HP penuh (%d/%d)" % [m.hp, m.max_hp])
	check(m._mandate_p2 != null, "fase 2 dimulai (MandatePhase2 dibuat)")
	var p2: MandatePhase2 = m._mandate_p2
	await frames(2)
	check(p2.shifting and pl.controls_locked, "ganti dimensi: Bara tanpa kendali")
	check(not pl.try_dash(), "ganti dimensi: dash TIDAK bisa dipakai")
	m._invuln = 0.0
	check(m.is_invulnerable() and m.hurt(10, Vector2.LEFT, 0.0) == 0, "ganti dimensi: bos tidak bisa dilukai")
	check(a.obstacles().is_empty(), "asteroid dibuang saat masuk dimensi")
	check(p2.dimension != null and p2.dimension.mode == MandateDimension.Mode.KALEIDOSCOPE or p2.attack == MandatePhase2.Attack.EDGEBALL,
		"serangan pertama = edgeball")

	# Bara ditarik ke pusat gambar, lalu layar hitam, lalu dimensi kosong.
	var reached := await wait_until(func() -> bool: return not p2.shifting)
	check(reached, "ganti dimensi selesai")
	check(not pl.controls_locked, "setelah ganti dimensi Bara dapat kendali lagi")
	check(pl.center().distance_to(ArenaConfig.ARENA_SIZE * 0.5) < 12.0,
		"Bara ditarik ke pusat Mandate (%.0f px)" % pl.center().distance_to(ArenaConfig.ARENA_SIZE * 0.5))
	check(p2.dimension.mode == MandateDimension.Mode.KALEIDOSCOPE, "latar edgeball = kaleidoskop")

	# Edgeball: dua bola, keduanya bisa dipukul (HP bersama).
	await wait_until(func() -> bool: return p2.step == MandatePhase2.Step.ATTACK)
	check(p2._orbs.size() == 2, "edgeball: dua bola")
	var left := p2._orbs[0].global_position
	var right := p2._orbs[1].global_position
	check(left.x < 200.0 and right.x > ArenaConfig.ARENA_SIZE.x - 200.0 and is_equal_approx(left.y, right.y),
		"edgeball: terkunci kiri & kanan setinggi sama")
	pl.global_position = right + Vector2(-40.0, 0.0) - ArenaActor.CENTER_OFFSET
	check(m.center().distance_to(right) < 1.0, "edgeball: bola terdekat ke Bara = sasaran (kanan)")
	pl.global_position = left + Vector2(40.0, 0.0) - ArenaActor.CENTER_OFFSET
	check(m.center().distance_to(left) < 1.0, "edgeball: pindah ke kiri = sasaran bola kiri")
	m._invuln = 0.0
	var hp1 := m.hp
	check(m.hurt(5, Vector2.LEFT, 0.0) > 0 and m.hp < hp1, "edgeball: bola bisa dipukul, HP bos berkurang")

	# Proyektil: tidak berbahaya saat muncul, berbahaya setelah menetap.
	await wait_until(func() -> bool: return not p2._projectiles.is_empty())
	var pr: MandateP2Projectile = p2._projectiles[0]
	check(not pr.is_dangerous() and pr.scale.x < 0.5, "proyektil: muncul kecil dari latar, belum melukai")
	await wait_until(func() -> bool: return not is_instance_valid(pr) or pr.is_dangerous(), 200)
	check(not is_instance_valid(pr) or pr.is_dangerous(), "proyektil: setelah menetap jadi berbahaya")

	# Habiskan edgeball cepat: buang semua proyektil yang tersisa -> serangan berikutnya.
	p2._spawned = p2._to_spawn
	for q in p2._projectiles:
		if is_instance_valid(q):
			q.queue_free()
	p2._projectiles.clear()
	await wait_until(func() -> bool: return p2.attack == MandatePhase2.Attack.DASH)
	check(p2.attack == MandatePhase2.Attack.DASH, "urutan tetap: edgeball -> dash")
	check(p2._projectiles.is_empty() and p2._orbs.is_empty(), "ganti dimensi membuang semua bahaya")
	await wait_until(func() -> bool: return not p2.shifting)
	check(p2.dimension.mode == MandateDimension.Mode.TWISTED, "latar dash = garis terpelintir")

	# Dash: arah terkunci, ujung dash membalik warna dimensi.
	await wait_until(func() -> bool: return p2.step == MandatePhase2.Step.ATTACK and p2._dash_running)
	var locked := p2._dash_dir
	pl.global_position += Vector2(80.0, 60.0)   # Bara pindah: dash tidak boleh membelok
	await frames(3)
	check(p2._dash_dir == locked, "dash: arah terkunci, tidak mengejar")
	var inv0 := p2.dimension.is_inverted()
	await wait_until(func() -> bool: return p2._dash_index >= 1, 600)
	check(p2.dimension.is_inverted() != inv0, "ujung dash: warna dimensi terbalik")

	# Lewati sisa dash -> barrage.
	await wait_until(func() -> bool: return p2.attack == MandatePhase2.Attack.BARRAGE, 2400)
	check(p2.attack == MandatePhase2.Attack.BARRAGE, "urutan tetap: dash -> barrage")
	await wait_until(func() -> bool: return not p2.shifting)
	check(not p2.dimension.is_inverted(), "ganti dimensi memulihkan warna normal")
	check(p2.dimension.mode == MandateDimension.Mode.VORTEX, "latar barrage = pusaran")
	await wait_until(func() -> bool: return p2.step == MandatePhase2.Step.ATTACK)
	await frames(2)
	pl.global_position = Vector2(300.0, 400.0)
	await frames(2)
	check(is_equal_approx(p2.global_position.x, pl.center().x), "barrage: X bos terpaku pada X Bara")
	m._invuln = 0.0
	check(m.hurt(5, Vector2.LEFT, 0.0) > 0, "barrage: bos di latar tetap bisa dipukul")

	# Fase 2 habis = mati sungguhan, semua bahaya dan kunci dibersihkan.
	m._invuln = 0.0
	m.hurt(m.max_hp + 50, Vector2.LEFT, 0.0)
	check(died[0] and m.dead, "HP fase 2 habis: Mandate mati sungguhan")
	check(not pl.controls_locked, "setelah mati: kendali Bara tidak terkunci")
	await kill_arena(a)
