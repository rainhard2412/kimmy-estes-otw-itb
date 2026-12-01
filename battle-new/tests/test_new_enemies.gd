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
const EXPECTED_SECTIONS := 7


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
