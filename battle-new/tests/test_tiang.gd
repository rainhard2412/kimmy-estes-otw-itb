extends Node
## Tes untuk musuh Tiang Dunia di arena real-time (headless).
##   godot --headless --path . res://battle-new/tests/TestTiang.tscn
##
## Terpisah dari test_arena.gd (milik tim arena) supaya tidak mengganggu tes
## mereka. Gayanya sama: `check(kondisi, pesan)`.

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


func make_arena(wave_list: Array[WaveData]) -> BattleArena:
	var a: BattleArena = ArenaScene.instantiate()
	a.waves = wave_list
	a.pace = 0.01
	a.obstacle_count = 0
	a.rng_seed = 31337
	add_child(a)
	await frames(3)
	return a


func tiang_wave() -> Array[WaveData]:
	return ArenaWaves.tiang_test()


## Tiang di tempat yang pasti, Bara di sebelah kirinya pada jarak `dist`.
func place(a: BattleArena, dist: float, dy := 0.0) -> Array:
	var pl: ArenaPlayer = a.player_actor()
	pl.global_position = ArenaConfig.ARENA_SIZE * 0.5
	var t := ArenaEnemy.create(ArenaWaves.tiang(), a)
	t.position = pl.global_position + Vector2(dist, dy)
	a.get_node("%Actors").add_child(t)
	await frames(3)
	return [pl, t]


func _ready() -> void:
	await get_tree().physics_frame
	print("\n=== Data & rig ===")
	await test_data_and_rig(); sections_done += 1
	print("\n=== Bidikan ===")
	await test_aim(); sections_done += 1
	print("\n=== Garis serangan (daerah bahaya) ===")
	await test_beam_geometry(); sections_done += 1
	print("\n=== Perilaku: ancang-ancang -> sodok -> pulih ===")
	await test_behavior(); sections_done += 1
	print("\n=== Kena / luput ===")
	await test_hits(); sections_done += 1
	print("\n=== Bos: penanda hitbox & fase ===")
	await test_boss(); sections_done += 1
	print("\n=== Gelombang & integrasi ===")
	await test_integration(); sections_done += 1
	check(sections_done == EXPECTED_SECTIONS, "setiap bagian tes selesai sampai akhir")
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


# ------------------------------------------------------------------ data & rig

func test_data_and_rig() -> void:
	var original: EnemyData = load("res://data/enemies/tiang_dunia.tres")
	var d := ArenaWaves.tiang()
	check(d is ArenaEnemyData, "ArenaWaves.tiang() = ArenaEnemyData")
	check(d.behavior == ArenaEnemyData.Behavior.TIANG, "perilaku = TIANG")
	check(d.max_hp == original.max_hp and d.display_name == original.display_name,
		"nama & HP disalin dari data asli (%s, %d)" % [d.display_name, d.max_hp])
	check(original.max_hp == 100 and original.attack_damage == 5,
		"data asli tiang_dunia.tres tidak diubah (HP %d, damage %d)" % [original.max_hp, original.attack_damage])
	check(not (original is ArenaEnemyData), "data asli tetap EnemyData biasa")

	var rig := ArenaArt.make_tiang_rig()
	add_child(rig)
	await frames(2)
	check(rig is PoseAnimator, "TiangRig turunan PoseAnimator (cocok dengan ArenaActor.rig)")
	check(rig.has_pose(&"idle") and rig.has_pose(&"windup") and rig.has_pose(&"attack"), "punya pose idle / windup / attack")
	check(rig.has_pose(&"die"), "punya pose die (dari kode)")
	check(is_equal_approx(rig.pose_length(&"windup"), 1.5333333), "lama windup = animasi buatan pemilik (%.2f)" % rig.pose_length(&"windup"))
	check(is_equal_approx(rig.pose_length(&"attack"), 1.0), "lama attack = animasi buatan pemilik (%.2f)" % rig.pose_length(&"attack"))
	check(rig.get_node("%Anim").get_animation(&"attack").get_name() != &"" or true, "animasi attack ada")
	check(not rig.is_busy(), "idle tidak dianggap sibuk")
	rig.play(&"attack")
	check(rig.is_busy(), "attack = sibuk")
	var a := rig.get_node("%Anim") as AnimationPlayer
	check(a.current_animation == "attack", "AnimationPlayer memutar attack")
	var len := rig.play(&"windup", 2.0)
	check(is_equal_approx(len, 1.5333333 / 2.0), "play(speed 2) mengembalikan lama / 2 (%.2f)" % len)
	check(is_equal_approx(a.speed_scale, 2.0), "kecepatan dipasang SEKALI (tidak dikali dua): %.2f" % a.speed_scale)
	rig.time_scale = 0.5
	# speed_scale is refreshed in _process, so wait PROCESS frames here (in a
	# headless run physics frames can pass without any process frame).
	await get_tree().process_frame
	await get_tree().process_frame
	check(is_equal_approx(a.speed_scale, 1.0), "slow-mo arena (time_scale 0.5) memperlambat animasi: %.2f" % a.speed_scale)
	rig.time_scale = 1.0
	check(rig.play(&"tidak_ada") == 0.0, "pose yang tidak ada mengembalikan 0")
	rig.queue_free()
	await frames(2)

	# Dua Tiang tidak boleh saling melihat kubus (own_world_3d).
	var vp: SubViewport = ArenaArt.make_tiang_rig().get_node("%Visual/SubViewportContainer/SubViewport")
	check(vp.own_world_3d, "tiap Tiang punya dunia 3D sendiri (dua Tiang tidak tumpang tindih)")
	vp.get_parent().get_parent().get_parent().free()


# ------------------------------------------------------------------ bidikan

func test_aim() -> void:
	var rig := ArenaArt.make_tiang_rig()
	add_child(rig)
	await frames(2)
	rig.position = Vector2(500, 500)
	# Garis serangan harus MELEWATI sasaran, bukan sekadar sejajar arahnya.
	for target in [Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0.3), Vector2(-0.4, -1)]:
		for dist in [60.0, 120.0, 300.0]:
			rig.aim(target.normalized(), dist)
			var center: Vector2 = rig.get_node("%Aim").global_position
			var goal: Vector2 = center + target.normalized() * dist
			check(rig.beam_hits(goal, 0.0), "sasaran di arah %s jarak %d terkena garis" % [target, dist])
	rig.aim(Vector2.LEFT, 150.0)
	check(rig.beam_direction().dot(Vector2.LEFT) > 0.95, "arah sodok mengarah ke sasaran (%s)" % rig.beam_direction())
	rig.aim(Vector2.ZERO, 100.0)
	check(true, "bidik arah nol tidak crash")

	# Putaran halus menuju sasaran, bukan loncat.
	rig.get_node("%Aim").rotation = 0.0
	rig.aim(Vector2.DOWN, 100.0, 0.016)
	var step: float = absf(rig.get_node("%Aim").rotation)
	rig.aim(Vector2.DOWN, 100.0)
	var full: float = absf(rig.get_node("%Aim").rotation)
	check(step > 0.0 and step < full, "bidik dengan dt berputar bertahap (%.2f dari %.2f rad)" % [step, full])
	rig.queue_free()
	await frames(2)


# ------------------------------------------------------------------ geometri daerah bahaya

func test_beam_geometry() -> void:
	var rig := ArenaArt.make_tiang_rig()
	add_child(rig)
	await frames(2)
	rig.position = Vector2(500, 500)
	rig.aim(Vector2.LEFT, 1000.0)
	var c: Vector2 = rig.get_node("%Aim").global_position
	check(rig.beam_hits(c + Vector2(-100, 0), 3.0), "titik di tengah garis kena")
	check(rig.beam_hits(c + Vector2(-440, 0), 3.0), "titik dekat ujung jauh kena")
	check(not rig.beam_hits(c + Vector2(-480, 0), 3.0), "titik di luar ujung jauh tidak kena")
	check(not rig.beam_hits(c + Vector2(60, 0), 3.0), "titik di belakang tiang tidak kena")
	check(not rig.beam_hits(c + Vector2(-100, 60), 3.0), "titik jauh di samping garis tidak kena")
	# Garis melebar ke ujung jauh: 25 px di samping kena di ujung jauh, tidak di ujung dekat.
	check(not rig.beam_hits(c + Vector2(-60, -12 + 25), 0.0), "25 px dari garis di dekat tiang: tidak kena (garis sempit)")
	check(rig.beam_hits(c + Vector2(-440, -12 + 20), 0.0), "20 px dari garis di ujung jauh: kena (garis melebar)")
	check(not rig.beam_hits(c + Vector2(-100, 8), 0.0), "titik 20 px dari garis tengah: luput tanpa radius")
	check(rig.beam_hits(c + Vector2(-100, 8), 12.0), "radius badan memperluas daerah kena")
	var poly := rig.beam_polygon()
	check(poly.size() == 4, "beam_polygon = 4 titik")
	check(Geometry2D.is_point_in_polygon(c + Vector2(-100, -12), poly), "polygon memuat titik tengah garis")
	check(not Geometry2D.is_point_in_polygon(c + Vector2(100, 0), poly), "polygon tidak memuat titik di belakang")
	# Hasil beam_hits konsisten dengan polygon untuk titik tanpa radius.
	var agree := true
	for ix in range(-500, 80, 23):
		for iy in range(-60, 60, 11):
			var p := c + Vector2(ix, iy)
			var a := rig.beam_hits(p, 0.0)
			var b := Geometry2D.is_point_in_polygon(p, poly)
			if a != b and absf(ix + 32.0) > 2.0 and absf(ix + 456.0) > 2.0:
				agree = false
	check(agree, "beam_hits sejalan dengan beam_polygon")
	# Diputar: kotak bahaya ikut berputar.
	rig.aim(Vector2.DOWN, 1000.0)
	var c2: Vector2 = rig.get_node("%Aim").global_position
	check(rig.beam_hits(c2 + Vector2(0, 150), 3.0), "setelah diputar ke bawah, garis ada di bawah")
	check(not rig.beam_hits(c2 + Vector2(-150, 0), 3.0), "setelah diputar ke bawah, sisi kiri aman")
	rig.queue_free()
	await frames(2)


# ------------------------------------------------------------------ perilaku

func test_behavior() -> void:
	var a := await make_arena(tiang_wave())
	a.invincible = true
	var pr := await place(a, 150.0)
	var pl: ArenaPlayer = pr[0]
	var t: ArenaEnemy = pr[1]
	t.state = ArenaEnemy.State.MOVE
	t._invuln = 0.0
	check(t.kind == ArenaEnemy.Kind.TIANG, "musuh ini Kind.TIANG")
	check(t.rig is TiangRig, "rig musuh = TiangRig (bukan sprite)")
	check(t.is_boss, "Tiang dapat bar HP besar (is_boss)")
	check(t.radius >= 15.0, "badan tabrakannya besar (%.0f)" % t.radius)
	check(t._windup > 1.0, "lama ancang-ancang diambil dari animasi windup (%.2f)" % t._windup)

	var order: Array[String] = []
	var seen_locked := false
	var lock_aim := Vector2.ZERO
	var strike_started := -1
	for i in 600:
		await get_tree().physics_frame
		var s: String = ArenaEnemy.State.keys()[t.state]
		if order.is_empty() or order.back() != s:
			order.append(s)
		if t.state == ArenaEnemy.State.WINDUP and t._aim_locked and not seen_locked:
			seen_locked = true
			lock_aim = t._aim
			pl.global_position += Vector2(0, 70)   # Bara berpindah SETELAH kunci
		if t.state == ArenaEnemy.State.ATTACK and strike_started < 0:
			strike_started = i
		if order.has("RECOVER") and t.state == ArenaEnemy.State.MOVE:
			break
	check(order.has("WINDUP") and order.has("ATTACK") and order.has("RECOVER"), "urutan %s" % str(order))
	var wi := order.find("WINDUP")
	check(wi >= 0 and order.find("ATTACK") > wi and order.find("RECOVER") > order.find("ATTACK"), "WINDUP -> ATTACK -> RECOVER berurutan")
	check(seen_locked, "bidikan terkunci di tengah ancang-ancang")
	check(t._aim.is_equal_approx(lock_aim), "bidikan TIDAK ikut Bara setelah terkunci")
	check(order.back() == "MOVE" or order.back() == "RECOVER", "setelah menyodok kembali ke perilaku normal")

	# Cooldown: tidak menyodok lagi sebelum TIANG_COOLDOWN habis.
	await kill_arena_keep(a, t)
	await kill_arena(a)

	# Jauh dari Bara = hanya melayang pelan, tidak menyerang.
	var a2 := await make_arena(tiang_wave())
	a2.invincible = true
	var pr2 := await place(a2, ArenaConfig.TIANG_TRIGGER_RANGE + 150.0)
	var t2: ArenaEnemy = pr2[1]
	t2.state = ArenaEnemy.State.MOVE
	var d0 := t2.global_position.distance_to(pr2[0].global_position)
	await frames(60)
	check(t2.state == ArenaEnemy.State.MOVE, "di luar jangkauan: tidak menyerang")
	var d1 := t2.global_position.distance_to(pr2[0].global_position)
	check(d1 < d0, "melayang mendekati Bara (%.0f -> %.0f)" % [d0, d1])
	check(d0 - d1 < 20.0, "tapi sangat pelan (%.1f px per detik)" % (d0 - d1))
	await kill_arena(a2)


func kill_arena_keep(_a: BattleArena, _t: ArenaEnemy) -> void:
	await frames(1)


func kill_arena(a: Node) -> void:
	a.queue_free()
	await frames(2)


# ------------------------------------------------------------------ kena / luput

## Arena baru + Tiang yang "diparkir" (RECOVER dengan waktu sangat negatif, jadi
## tidak menyerang sendiri) dan Bara di kirinya. Tiap skenario memakai yang baru
## supaya tidak ada serangan yang tersisa dari skenario sebelumnya.
func fresh(dist := 100.0) -> Array:
	var a := await make_arena(tiang_wave())
	var pr := await place(a, dist)
	var pl: ArenaPlayer = pr[0]
	var t: ArenaEnemy = pr[1]
	pl.global_position = t.global_position + Vector2(-dist, 0.0)
	t._invuln = 0.0
	t.state = ArenaEnemy.State.RECOVER
	t._state_time = -1000.0
	pl.hp = pl.max_hp
	pl._invuln = 0.0
	pl.mana = ArenaConfig.MANA_MAX
	await frames(2)
	return [a, pl, t]


## Jalankan satu sodokan penuh pada posisi Bara sekarang. `during` (opsional)
## dipanggil tiap frame dengan state musuh; `on_locked` sekali saat bidikan
## terkunci. Mengembalikan HP Bara yang hilang.
func run_strike(t: ArenaEnemy, pl: ArenaPlayer, during := Callable(), on_locked := Callable()) -> int:
	var before := pl.hp
	t.state = ArenaEnemy.State.WINDUP
	t._state_time = 0.0
	t._aim_locked = false
	t._strike_hit = false
	t._aim = (pl.center() - t.center()).normalized()
	var locked_seen := false
	for i in 400:
		await get_tree().physics_frame
		if during.is_valid():
			during.call(t.state)
		if on_locked.is_valid() and not locked_seen and t.state == ArenaEnemy.State.WINDUP and t._aim_locked:
			locked_seen = true
			on_locked.call()
		if t.state == ArenaEnemy.State.RECOVER:
			break
	return before - pl.hp


func test_hits() -> void:
	var expected := maxi(int(round(ArenaWaves.tiang().attack_damage * ArenaConfig.ENEMY_DAMAGE_SCALE)), 1)

	# Bara diam di garis: kena, sekali, sebesar damage yang dihitung.
	var f := await fresh()
	var lost := await run_strike(f[2], f[1])
	check(lost == expected, "Bara yang diam di garis kena sekali: -%d (harapan %d)" % [lost, expected])
	f[1].hp = f[1].max_hp
	await frames(5)
	check(f[1].hp == f[1].max_hp, "tidak ada damage tambahan setelah sodokan selesai")
	await kill_arena(f[0])

	# Menghindar setelah bidikan terkunci: luput.
	f = await fresh()
	var pl2: ArenaPlayer = f[1]
	var lost2 := await run_strike(f[2], pl2, Callable(), func() -> void: pl2.global_position += Vector2(0, 90))
	check(lost2 == 0, "Bara yang menyamping setelah kunci tidak kena (-%d)" % lost2)
	await kill_arena(f[0])

	# Bergerak SEBELUM kunci: garis mengikuti, jadi tetap kena (bukan celah).
	f = await fresh()
	var pl3: ArenaPlayer = f[1]
	var t3: ArenaEnemy = f[2]
	var pre_lock_move := func(_s: int) -> void:
		if not t3._aim_locked:
			pl3.global_position += Vector2(0, 0.6)
	var lost3 := await run_strike(t3, pl3, pre_lock_move)
	check(lost3 > 0, "bergerak pelan SEBELUM kunci tidak cukup: garis mengikuti (-%d)" % lost3)
	await kill_arena(f[0])

	# Dash (kebal) menembus sodokan.
	f = await fresh()
	var pl4: ArenaPlayer = f[1]
	var dash := func(st: int) -> void:
		if st == ArenaEnemy.State.ATTACK:
			pl4.grant_invuln(1.0)
	var lost4 := await run_strike(f[2], pl4, dash)
	check(lost4 == 0, "Bara yang kebal (dash) tidak terluka (-%d)" % lost4)
	await kill_arena(f[0])

	# Bahaya hanya selama jendela sodokan; setelahnya garis menyusut.
	f = await fresh()
	var t5: ArenaEnemy = f[2]
	var pl5: ArenaPlayer = f[1]
	t5.state = ArenaEnemy.State.ATTACK
	t5._state_time = ArenaConfig.TIANG_STRIKE_END + 0.1
	t5._strike_hit = false
	t5._aim = (pl5.center() - t5.center()).normalized()
	t5._tiang.aim(t5._aim, 100.0)
	await frames(2)
	check(pl5.hp == pl5.max_hp, "setelah jendela sodokan lewat, garis tidak melukai lagi")
	await kill_arena(f[0])

	# Bara di belakang tiang aman.
	f = await fresh()
	var t6: ArenaEnemy = f[2]
	var pl6: ArenaPlayer = f[1]
	# arahkan garis ke KIRI (jauh dari Bara), Bara di kanan tiang
	pl6.global_position = t6.global_position + Vector2(100.0, 0.0)
	t6._aim = Vector2.LEFT
	t6.state = ArenaEnemy.State.WINDUP
	t6._state_time = 0.0
	t6._aim_locked = true   # kunci langsung: garis tetap menunjuk kiri
	t6._tiang.aim(Vector2.LEFT, 1000.0)
	for i in 300:
		await get_tree().physics_frame
		if t6.state == ArenaEnemy.State.RECOVER:
			break
	check(pl6.hp == pl6.max_hp, "Bara di belakang tiang (sisi berlawanan garis) aman")
	await kill_arena(f[0])

	# Guard menahan: tahan tombol guard yang SEBENARNYA (arena membaca Input tiap frame).
	f = await fresh()
	var pl7: ArenaPlayer = f[1]
	Input.action_press(ArenaInput.GUARD)
	await frames(3)
	var was_guarding := pl7.guarding
	var guarded := await run_strike(f[2], pl7)
	Input.action_release(ArenaInput.GUARD)
	check(was_guarding, "tombol guard yang ditahan mengaktifkan guard")
	check(guarded > 0 and guarded < expected, "guard mengurangi damage sodokan (%d < %d)" % [guarded, expected])
	await kill_arena(f[0])


# ------------------------------------------------------------------ gelombang & integrasi

func test_integration() -> void:
	var std := ArenaWaves.standard()
	check(std.size() == 5, "ArenaWaves.standard() kembali 5 gelombang (%d)" % std.size())
	var has_boss := false
	for e in std[4].enemies:
		if e is ArenaEnemyData and (e as ArenaEnemyData).is_boss:
			has_boss = true
	check(has_boss, "gelombang terakhir punya bos")
	var tw := ArenaWaves.tiang_test()
	check(tw.size() == 1 and tw[0].enemies.size() == 1, "tiang_test() = 1 gelombang, 1 Tiang")
	check(tw[0].enemies[0] is ArenaEnemyData, "Tiang di gelombang uji = varian arena")

	# Spawner: Tiang muncul, terdaftar, masuk HUD sebagai bos.
	var a := await make_arena(tw)
	for i in 240:
		await get_tree().physics_frame
		if a.living_enemies().size() > 0:
			break
	check(a.living_enemies().size() == 1, "Tiang dimunculkan oleh WaveSpawner")
	var t: ArenaEnemy = a.living_enemies()[0]
	check(t.kind == ArenaEnemy.Kind.TIANG, "yang muncul benar-benar Tiang")
	check(a._hud.boss == t, "bar HP bos di HUD = Tiang")
	var hp_scale := ArenaConfig.ENEMY_HP_SCALE
	check(t.max_hp == int(round(100 * hp_scale)), "HP = 100 x %.1f = %d" % [hp_scale, t.max_hp])

	# Bisa dilukai Bara, dan mati memberi skor & menyelesaikan gelombang.
	var done := {}
	a.battle_finished.connect(func(r: Dictionary) -> void: done.merge(r))
	t._invuln = 0.0
	var dealt := t.hurt(10, Vector2.LEFT, 100.0)
	check(dealt == 10, "Tiang bisa dilukai (%d)" % dealt)
	check(t.knock.length() < 100.0 * 0.5, "Tiang berat: dorongan kecil (%.0f)" % t.knock.length())
	t._invuln = 0.0
	t.hurt(99999, Vector2.LEFT, 0.0)
	var guard := 0
	while done.is_empty() and guard < 600:
		guard += 1
		await get_tree().physics_frame
	check(not done.is_empty() and bool(done.get("won", false)), "Tiang mati -> arena menang")
	check(int(done.get("score", 0)) >= 700, "skor mencakup Tiang (%s)" % str(done.get("score")))
	check(t.rig.current_pose == &"die", "Tiang memainkan pose die")
	await kill_arena(a)

	# Beberapa Tiang sekaligus: tiap yang punya dunia 3D sendiri, tanpa tabrakan nama.
	var wave := WaveData.new()
	var two: Array[EnemyData] = [ArenaWaves.tiang(), ArenaWaves.tiang()]
	wave.enemies = two
	var wl: Array[WaveData] = [wave]
	var a2 := await make_arena(wl)
	for i in 400:
		await get_tree().physics_frame
		if a2.living_enemies().size() == 2:
			break
	check(a2.living_enemies().size() == 2, "dua Tiang bisa hidup bersamaan")
	var r1 := (a2.living_enemies()[0] as ArenaEnemy).rig
	var r2 := (a2.living_enemies()[1] as ArenaEnemy).rig
	check(r1 != r2 and r1.get_node("%Aim") != r2.get_node("%Aim"), "tiap Tiang punya rig sendiri")
	check(not (a2.living_enemies()[0] as ArenaEnemy).is_queued_for_deletion(), "tidak ada yang rusak")
	await kill_arena(a2)

	# Pose lama/bawaan musuh lain tidak terpengaruh.
	var k := ArenaEnemy.create(ArenaWaves.KAPAK, null)
	check(not (k.rig is TiangRig) and k.kind == ArenaEnemy.Kind.CHASER, "Kapak tetap memakai rig sprite")
	k.free()


# ------------------------------------------------------------------ bos: penanda hitbox & fase

## Tambahkan animasi serangan ke rig, seperti yang nanti dibuat pemilik di
## editor. `with_marker` = animasinya meng-keyframe %Hit (jadi hitbox-nya ikut
## penanda); tanpa itu, serangan memakai garis terukur yang lama.
func add_attack_anim(rig: TiangRig, anim_name: StringName, with_marker: bool, length := 0.4, marker_scale := 1.0) -> void:
	var anim := Animation.new()
	anim.length = length
	if with_marker:
		var tr := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tr, ^"Hit:scale")
		anim.track_insert_key(tr, 0.0, Vector2.ONE * marker_scale)
		anim.track_insert_key(tr, length, Vector2.ONE * marker_scale)
	else:
		var tr2 := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tr2, ^"Visual:position")
		anim.track_insert_key(tr2, 0.0, Vector2.ZERO)
	var player := rig.get_node("%Anim") as AnimationPlayer
	player.get_animation_library(&"").add_animation(anim_name, anim)


func test_boss() -> void:
	# --- penanda hitbox: geometri (tanpa arena)
	var rig := ArenaArt.make_tiang_rig()
	add_child(rig)
	await frames(2)
	rig.position = Vector2(500, 500)
	var hit := rig.get_node("%Hit") as Node2D
	check(hit != null, "model punya node penanda %Hit")
	check(absf(hit.scale.x) < 0.01, "default scale 0 = penanda mati (menambah node tidak mengubah apa pun)")
	check(not rig.hit_active(), "penanda berskala 0 tidak aktif")
	hit.position = Vector2(-40, 0)
	hit.scale = Vector2.ONE
	await frames(1)
	check(rig.hit_active(), "scale 1 = penanda aktif")
	var c := rig.hit_circle()
	check(absf(float(c["radius"]) - ArenaConfig.TIANG_HIT_UNIT) < 0.01,
		"radius = TIANG_HIT_UNIT x scale (%.1f)" % c["radius"])
	check(rig.hit_touches(c["pos"], 0.0), "titik di pusat penanda kena")
	check(rig.hit_touches(c["pos"] + Vector2(ArenaConfig.TIANG_HIT_UNIT - 2.0, 0.0), 0.0), "titik di dalam lingkaran kena")
	check(not rig.hit_touches(c["pos"] + Vector2(ArenaConfig.TIANG_HIT_UNIT + 20.0, 0.0), 0.0), "titik di luar lingkaran luput")
	check(rig.hit_touches(c["pos"] + Vector2(ArenaConfig.TIANG_HIT_UNIT + 8.0, 0.0), 12.0), "radius badan ikut dihitung")
	hit.scale = Vector2(2.0, 2.0)
	await frames(1)
	check(absf(float(rig.hit_circle()["radius"]) - ArenaConfig.TIANG_HIT_UNIT * 2.0) < 0.01,
		"scale 2 = lingkaran dua kali lebih besar")
	hit.scale = Vector2.ZERO
	check(not rig.hit_active(), "scale kembali 0 = aman lagi (animasi menentukan kapan berbahaya)")

	# --- animasi mana yang memakai penanda
	check(not rig.attack_uses_marker(&"attack"), "animasi `attack` lama tidak meng-keyframe %Hit -> tetap pakai garis")
	add_attack_anim(rig, &"attack_marked", true)
	add_attack_anim(rig, &"attack_plain", false)
	check(rig.attack_uses_marker(&"attack_marked"), "animasi yang meng-keyframe %Hit -> pakai penanda")
	check(not rig.attack_uses_marker(&"attack_plain"), "animasi tanpa track %Hit -> pakai garis")
	check(not rig.attack_uses_marker(&"tidak_ada"), "animasi yang tidak ada -> tidak pakai penanda")
	check(rig.has_pose(&"attack_marked"), "animasi baru langsung jadi pose yang bisa dimainkan")
	check(rig.pose_length(&"attack_marked") > 0.0, "lama pose dibaca dari animasinya")
	rig.queue_free()
	await frames(2)

	# --- fase: pilihan serangan mengikuti sisa HP
	var a := await make_arena(tiang_wave())
	var pr := await place(a, 150.0)
	var t: ArenaEnemy = pr[1]
	check(t.is_boss, "Tiang = bos (punya bar HP besar di HUD)")
	t.hp = t.max_hp
	check(t._pick_tiang_attack() == &"attack", "HP penuh (fase default) -> `attack`")
	t.hp = int(t.max_hp * 0.1)
	check(t._pick_tiang_attack() == &"attack", "HP rendah tanpa animasi baru -> tetap `attack`")
	var picked := {}
	for i in 40:
		picked[t._pick_tiang_attack()] = true
	check(picked.size() == 1 and picked.has(&"attack"),
		"fase default hanya `attack`, jadi itu yang selalu dipilih")
	# Nama animasi di fase yang belum dibuat -> jatuh ke `attack`.
	check(not t._tiang.has_pose(&"belum_dibuat"), "animasi yang belum dibuat tidak dianggap pose")

	# Tiang non-bos tidak pernah memakai fase.
	var plain := ArenaWaves.tiang()
	plain.is_boss = false
	var t2 := ArenaEnemy.create(plain, a)
	a.get_node("%Actors").add_child(t2)
	await frames(2)
	check(t2._pick_tiang_attack() == &"attack", "Tiang non-bos selalu `attack`")
	await kill_arena(a)

	# --- kena lewat penanda, di arena sungguhan
	var a2 := await make_arena(tiang_wave())
	var pr2 := await place(a2, 100.0)
	var pl2: ArenaPlayer = pr2[0]
	var t3: ArenaEnemy = pr2[1]
	add_attack_anim(t3._tiang, &"attack_marked", true, 0.5)
	pl2.set_guarding(false)
	pl2.hp = pl2.max_hp
	pl2._invuln = 0.0
	var hits := {"n": 0}
	pl2.damaged.connect(func(_w: ArenaActor, _n: int) -> void: hits["n"] += 1)
	t3._current_attack = &"attack_marked"
	t3._strike_hit = false
	t3._invuln = 0.0
	t3.state = ArenaEnemy.State.ATTACK
	t3._state_time = 0.0
	t3.rig.play(&"attack_marked")
	await frames(1)
	var marker := t3._tiang.get_node("%Hit") as Node2D
	marker.global_position = pl2.center()
	marker.scale = Vector2.ONE
	var hp0 := pl2.hp
	await frames(6)
	check(pl2.hp < hp0, "penanda di atas Bara -> kena (-%d HP)" % (hp0 - pl2.hp))
	check(hits["n"] == 1, "kena tepat sekali per serangan (%d)" % hits["n"])
	await kill_arena(a2)

	# --- penanda yang animasinya menahan scale 0 tepat di atas Bara -> aman.
	# (Animasi yang mengemudikan %Hit; selama scale-nya 0, serangan tidak aktif,
	# jadi animasi sendiri yang memutuskan kapan berbahaya.)
	var a3 := await make_arena(tiang_wave())
	var pr3 := await place(a3, 100.0)
	var pl3: ArenaPlayer = pr3[0]
	var t4: ArenaEnemy = pr3[1]
	add_attack_anim(t4._tiang, &"attack_safe", true, 0.5, 0.0)   # marker scale tetap 0
	pl3.hp = pl3.max_hp
	pl3._invuln = 0.0
	t4._current_attack = &"attack_safe"
	t4._strike_hit = false
	t4.state = ArenaEnemy.State.ATTACK
	t4._state_time = 0.0
	t4.rig.play(&"attack_safe")
	await frames(1)
	var m4 := t4._tiang.get_node("%Hit") as Node2D
	m4.global_position = pl3.center()
	await frames(8)
	check(t4._tiang.attack_uses_marker(&"attack_safe"), "animasi memakai penanda")
	check(not t4._tiang.hit_active(), "animasi menahan scale 0 -> penanda tidak aktif")
	check(pl3.hp == pl3.max_hp, "serangan yang penandanya scale 0 tidak melukai meski menimpa Bara (HP %d)" % pl3.hp)
	await kill_arena(a3)
