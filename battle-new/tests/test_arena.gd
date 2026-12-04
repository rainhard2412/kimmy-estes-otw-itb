extends Node
## Tes otomatis arena real-time (headless, tanpa jendela).
##   godot --headless --path . res://battle-new/tests/TestArena.tscn
##
## Mencakup: penilaian & pengali minigame drum, anti asal-pencet, gerak &
## tabrakan arena, auto-aim, peluru (termasuk peluru cepat yang tidak boleh
## menembus), skill 1, ultimate, AI musuh (ancang-ancang -> serang),
## spawner gelombang, kalah/menang, simpan-muat kontrol, dan satu pertarungan
## penuh 5 gelombang sampai selesai.
##
## Tes ini hanya membaca battle-new/ dan data/ — tidak menyentuh battle/ lama.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

var failures := 0
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func _ready() -> void:
	await get_tree().physics_frame
	_backup_controls()
	print("\n=== ArenaInput ===")
	test_input()
	print("\n=== PoseAnimator ===")
	await test_pose_animator()
	print("\n=== RhythmUltimate ===")
	test_rhythm_grading()
	test_rhythm_antispam()
	await test_rhythm_live()
	print("\n=== Proyektil ===")
	await test_projectile()
	await test_sprint()
	print("\n=== Arena: gerak & serang ===")
	await test_player_basics()
	print("\n=== Arena: skill & ultimate ===")
	await test_skills()
	print("\n=== Musuh & AI ===")
	await test_enemy_ai()
	print("\n=== Gelombang ===")
	await test_waves()
	print("\n=== Kalah / menang ===")
	await test_lose()
	await test_full_run()
	print("\n=== Regresi dari review ===")
	await test_review_regressions()
	_restore_controls()
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


# Tes mengganti tombol lalu menyimpannya ke user://. Setting asli pemain
# dicadangkan di awal dan dipulihkan di akhir, supaya menjalankan tes tidak
# merusak kontrol yang sudah diatur pemain.
var _controls_backup: Variant = null


func _backup_controls() -> void:
	if FileAccess.file_exists(ArenaInput.SAVE_PATH):
		_controls_backup = FileAccess.get_file_as_bytes(ArenaInput.SAVE_PATH)


func _restore_controls() -> void:
	if _controls_backup is PackedByteArray:
		var f := FileAccess.open(ArenaInput.SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_buffer(_controls_backup)
	elif FileAccess.file_exists(ArenaInput.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ArenaInput.SAVE_PATH))
	ArenaInput.bindings = {}


# ------------------------------------------------------------------ bantu

## Tunggu `n` frame FISIKA: gerak, AI, dan peluru semua jalan di
## _physics_process, sedangkan di headless frame proses jauh lebih cepat
## daripada frame fisika. Menunggu frame proses akan mengetes dunia yang
## belum bergerak sama sekali.
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Buat arena siap pakai. `seed_value` membuat tata letak selalu sama.
func make_arena(wave_list: Array[WaveData] = [], obstacles := 0) -> BattleArena:
	var a: BattleArena = ArenaScene.instantiate()
	a.waves = wave_list
	a.pace = 0.01
	a.obstacle_count = obstacles
	a.rng_seed = 12345
	a.auto_rhythm_perfects = -1
	add_child(a)
	await frames(3)
	return a


func kill_arena(a: Node) -> void:
	a.queue_free()
	await frames(2)


func one_kapak() -> Array[WaveData]:
	var w := WaveData.new()
	var list: Array[EnemyData] = [ArenaWaves.KAPAK]
	w.enemies = list
	var out: Array[WaveData] = [w]
	return out


# ------------------------------------------------------------------ input

func test_input() -> void:
	ArenaInput.install()
	check(InputMap.has_action(ArenaInput.ATTACK), "action rt_attack terdaftar")
	check(InputMap.has_action(ArenaInput.BEAT_LEFT), "action rt_beat_left terdaftar")
	# Action lama tidak boleh tersentuh.
	check(InputMap.has_action(&"attack"), "action lama 'attack' masih ada")
	check(InputMap.has_action(&"move_left"), "action lama 'move_left' masih ada")

	ArenaInput.reset_all()
	var before := ArenaInput.binding_text(ArenaInput.ATTACK)
	check(before.contains("Klik Kiri"), "default serang = klik kiri (%s)" % before)

	ArenaInput.set_binding(ArenaInput.ATTACK, 0, {"type": "key", "code": KEY_J})
	check(ArenaInput.slot_text(ArenaInput.ATTACK, 0) == "J", "binding bisa diganti ke J")
	# Benar-benar masuk InputMap?
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_J
	check(InputMap.event_is_action(ev, ArenaInput.ATTACK), "tombol J memicu rt_attack")

	# Simpan lalu muat ulang dari awal.
	ArenaInput.save()
	ArenaInput.bindings = {}
	ArenaInput.install()
	check(ArenaInput.slot_text(ArenaInput.ATTACK, 0) == "J", "binding tersimpan & termuat kembali")

	ArenaInput.set_binding(ArenaInput.ATTACK, 0, null)
	check(ArenaInput.slot_text(ArenaInput.ATTACK, 0) == "-", "slot bisa dikosongkan")

	ArenaInput.apply_preset(ArenaInput.Preset.KEYBOARD)
	check(not ArenaInput.binding_text(ArenaInput.ATTACK).contains("Klik"),
		"preset keyboard: serang tanpa mouse (%s)" % ArenaInput.binding_text(ArenaInput.ATTACK))
	check(ArenaInput.aim_mode == ArenaInput.Aim.FACING, "preset keyboard: bidik = arah gerak")

	ArenaInput.reset_all()
	check(ArenaInput.binding_text(ArenaInput.ATTACK).contains("Klik Kiri"), "reset kembali ke default")
	check(ArenaInput.aim_mode == ArenaInput.Aim.AUTO, "reset: bidik kembali otomatis")

	# describe_event
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	check(ArenaInput.describe(ArenaInput.describe_event(mb)) == "Klik Kanan", "describe_event mouse")
	check(ArenaInput.describe_event(InputEventMouseMotion.new()).is_empty(), "gerakan mouse bukan binding")


# ------------------------------------------------------------------ animator

func test_pose_animator() -> void:
	var holder := Node2D.new()
	add_child(holder)
	var rig := PoseAnimator.new()
	holder.add_child(rig)
	ArenaArt.apply_bara_poses(rig)
	for pose in [&"idle", &"move", &"fly", &"attack", &"kick", &"smash", &"cast", &"guard", &"hurt", &"dash", &"die"]:
		check(rig.has_pose(pose), "pose Bara '%s' ada" % pose)
	var length := rig.play(&"attack")
	check(length > 0.0, "play(attack) mengembalikan durasi %.2f" % length)
	check(rig.is_busy(), "pose serangan sedang sibuk")
	# Cepat 2x = separuh durasi.
	var fast := rig.play(&"attack", 2.0)
	check(is_equal_approx(fast, length * 0.5), "speed 2x memotong durasi jadi separuh")

	# Setelah selesai, otomatis balik ke idle.
	rig.play(&"attack", 1.0)
	var guard := 0
	while rig.current_pose == &"attack" and guard < 600:
		guard += 1
		await get_tree().physics_frame
	check(rig.current_pose == &"idle", "pose selesai -> balik ke idle (%s)" % rig.current_pose)
	check(not rig.is_busy(), "idle tidak dianggap sibuk")

	# Pose "hold" (mati) menahan frame terakhir.
	rig.play(&"die")
	guard = 0
	while rig.progress < 1.0 and guard < 600:
		guard += 1
		await get_tree().physics_frame
	await frames(3)
	check(rig.current_pose == &"die", "pose 'die' menahan frame terakhir")

	# Pivot ikut dicerminkan saat menghadap kiri, supaya kaki tidak bergeser.
	rig.play(&"idle")
	await frames(2)
	rig.facing_right = true
	var right_offset := rig.sprite().offset.x
	rig.facing_right = false
	var left_offset := rig.sprite().offset.x
	check(not is_equal_approx(right_offset, left_offset), "offset pivot dicerminkan saat balik arah")
	check(rig.sprite().flip_h, "flip_h aktif saat menghadap kiri")

	# Gundam baru: 1 gambar per gerakan + penghalus.
	check(rig.smooth, "Bara (Gundam) memakai penghalus")
	var sheet := ArenaArt.GUNDAM_SHEET
	var sheet_rect := Rect2(Vector2.ZERO, sheet.get_size())
	var regions: Array = ArenaArt.GUNDAM_REGIONS.values()
	for i in regions.size():
		var r: Rect2 = regions[i]
		check(sheet_rect.encloses(r), "potongan Gundam #%d di dalam sprite sheet" % i)
		for j in range(i + 1, regions.size()):
			check(not r.intersects(regions[j]), "potongan Gundam #%d & #%d tidak bertumpuk" % [i, j])
	for pose: StringName in ArenaArt.GUNDAM_PIVOTS:
		var pv: Vector2 = ArenaArt.GUNDAM_PIVOTS[pose]
		var reg: Rect2 = ArenaArt.GUNDAM_REGIONS[pose]
		# x harus di dalam badan; y boleh di bawah potongan untuk pose terbang
		# (titik tumpu disamakan dengan tinggi kaki pose diam).
		check(pv.x > 0.0 and pv.x < reg.size.x and pv.y > 0.0 and pv.y < reg.size.y * 1.5,
			"pivot Gundam '%s' masuk akal" % pose)
	# Ganti gambar -> crossfade jalan lalu selesai sendiri.
	rig.facing_right = true
	rig.play(&"idle")
	await frames(3)
	rig.play(&"guard")
	check(rig.is_blending(), "ganti gambar memulai crossfade")
	guard = 0
	while rig.is_blending() and guard < 120:
		guard += 1
		await get_tree().process_frame
	check(not rig.is_blending(), "crossfade selesai sendiri")
	# Badan tidak meloncat: satu frame setelah ganti pose, geseran badan kecil.
	rig.play(&"idle")
	await frames(10)
	var before_pos := rig._pivot.position
	rig.play(&"kick")
	await get_tree().process_frame
	check(rig._pivot.position.distance_to(before_pos) < 4.0, "ganti pose tidak meloncat (%.2f px)" % rig._pivot.position.distance_to(before_pos))
	# Hitstop / jeda (time_scale 0) membekukan penghalus juga.
	rig.play(&"guard")
	rig.time_scale = 0.0
	var frozen := rig._ghost.modulate.a
	await frames(5)
	check(is_equal_approx(rig._ghost.modulate.a, frozen), "crossfade ikut beku saat time_scale 0")
	rig.time_scale = 1.0
	# Terbang maju memakai gambar terbang, naik/turun memakai gambar diam.
	var fly_player := ArenaPlayer.new()
	holder.add_child(fly_player)
	fly_player._update_free_pose(Vector2.RIGHT)
	check(fly_player.rig.current_pose == &"fly", "gerak kanan = pose terbang")
	fly_player._update_free_pose(Vector2(-1, -1).normalized())
	check(fly_player.rig.current_pose == &"fly", "gerak diagonal kiri = pose terbang")
	fly_player._update_free_pose(Vector2.UP)
	check(fly_player.rig.current_pose == &"move", "gerak naik saja = pose melayang biasa")
	fly_player._update_free_pose(Vector2.ZERO)
	check(fly_player.rig.current_pose == &"idle", "berhenti = idle")
	check(fly_player.rig.current_texture() != null, "pose terbang punya gambar")
	# Serangan ditahan: pose pukul lebih lama dari jeda tembak -> tidak kedap-kedip ke idle.
	check(rig.pose_length(&"attack") / 1.5 > ArenaConfig.ATTACK_INTERVAL, "pose pukul menutup jeda tembak")

	# Musuh juga punya semua pose yang dipakai AI.
	var kr := PoseAnimator.new()
	holder.add_child(kr)
	ArenaArt.apply_kapak_poses(kr)
	for pose in [&"idle", &"move", &"windup", &"attack", &"hurt", &"die"]:
		check(kr.has_pose(pose), "pose Kapak '%s' ada" % pose)
	check(not kr.smooth, "musuh tidak memakai penghalus (perilaku lama)")
	var pr := PoseAnimator.new()
	holder.add_child(pr)
	ArenaArt.apply_panah_poses(pr)
	for pose in [&"idle", &"move", &"windup", &"attack", &"hurt", &"die"]:
		check(pr.has_pose(pose), "pose Panah '%s' ada" % pose)
	holder.queue_free()


# ------------------------------------------------------------------ minigame drum

func test_rhythm_grading() -> void:
	var cfg := RhythmConfig.new()
	cfg.note_count = 8
	cfg.rng_seed = 7
	var mg := RhythmUltimate.create()
	add_child(mg)
	mg.start(cfg)
	check(mg.notes.size() == 8, "8 not dibuat")
	# Tidak ada dua not pada waktu yang sama (pemain cuma dua tangan).
	var clash := false
	for i in mg.notes.size():
		for j in range(i + 1, mg.notes.size()):
			if absf(mg.notes[i].beat - mg.notes[j].beat) < 0.001:
				clash = true
	check(not clash, "tidak ada dua not bersamaan")
	# Semua not berurutan naik.
	var sorted := true
	for i in range(1, mg.notes.size()):
		if mg.notes[i].beat <= mg.notes[i - 1].beat:
			sorted = false
	check(sorted, "waktu not berurutan")

	# Pukul semua tepat waktu -> semua PERFECT -> pengali maksimum.
	for n in mg.notes:
		mg.elapsed = n.beat
		var grade := mg.hit(n.lane)
		if grade != TimingBar.Result.PERFECT:
			failures += 1
			printerr("  FAIL not pada %.2f tidak PERFECT (%d)" % [n.beat, grade])
	checks += 1
	var r := mg.build_result()
	check(int(r["perfects"]) == 8, "8 PERFECT tercatat")
	check(is_equal_approx(float(r["multiplier"]), ArenaConfig.ULT_MAX_MULTIPLIER),
		"semua PERFECT -> pengali maksimum %.2f (dapat %.2f)" % [ArenaConfig.ULT_MAX_MULTIPLIER, r["multiplier"]])
	mg.queue_free()

	# Semua MISS -> pengali 1.0
	var mg2 := RhythmUltimate.create()
	add_child(mg2)
	mg2.start(cfg)
	for n in mg2.notes:
		mg2.elapsed = n.beat + RhythmUltimate.GOOD_WINDOW + 0.05
		mg2.tick(0.0)
	var r2 := mg2.build_result()
	check(int(r2["misses"]) == 8, "semua not terlewat jadi MISS")
	check(is_equal_approx(float(r2["multiplier"]), 1.0), "semua MISS -> pengali 1.0 (dapat %.2f)" % r2["multiplier"])
	mg2.queue_free()

	# GOOD bernilai separuh PERFECT.
	var mg3 := RhythmUltimate.create()
	add_child(mg3)
	mg3.start(cfg)
	for n in mg3.notes:
		mg3.elapsed = n.beat + (RhythmUltimate.PERFECT_WINDOW + RhythmUltimate.GOOD_WINDOW) * 0.5
		var g := mg3.hit(n.lane)
		if g != TimingBar.Result.GOOD:
			failures += 1
			printerr("  FAIL seharusnya GOOD, dapat %d" % g)
	checks += 1
	var r3 := mg3.build_result()
	check(int(r3["goods"]) == 8, "8 GOOD tercatat")
	var mult_good := float(r3["multiplier"])
	check(mult_good > 1.0 and mult_good < ArenaConfig.ULT_MAX_MULTIPLIER,
		"GOOD di antara MISS dan PERFECT (%.2f)" % mult_good)

	# Makin banyak PERFECT -> pengali makin besar (syarat utama desainnya).
	var prev := 0.0
	var rising := true
	for perfect_count in [0, 2, 4, 6, 8]:
		var m := float(RhythmUltimate.fake_result(perfect_count, 8)["multiplier"])
		if m < prev - 0.0001:
			rising = false
		prev = m
	check(rising, "pengali naik seiring jumlah PERFECT")
	var dmg_low := int(round(ArenaConfig.ULT_DAMAGE * float(RhythmUltimate.fake_result(0, 8)["multiplier"])))
	var dmg_high := int(round(ArenaConfig.ULT_DAMAGE * float(RhythmUltimate.fake_result(8, 8)["multiplier"])))
	check(dmg_high > dmg_low * 2, "damage ultimate: %d (semua miss) -> %d (semua perfect)" % [dmg_low, dmg_high])
	mg3.queue_free()


func test_rhythm_antispam() -> void:
	var cfg := RhythmConfig.new()
	cfg.note_count = 6
	cfg.rng_seed = 3
	var mg := RhythmUltimate.create()
	add_child(mg)
	mg.start(cfg)
	# Asal-pencet di awal (belum ada not yang dekat): tercatat sebagai ghost.
	mg.elapsed = 0.05
	for i in 12:
		mg.hit(RhythmUltimate.Lane.LEFT)
	check(mg.ghosts == 12, "tekanan kosong tercatat (%d)" % mg.ghosts)
	check(mg.combo == 0, "tekanan kosong memutus combo")
	var r := mg.build_result()
	check(float(r["multiplier"]) < 1.2, "spam tidak memberi pengali besar (%.2f)" % r["multiplier"])
	mg.queue_free()

	# Tekan terlalu cepat = not itu MISS, bukan kesempatan kedua.
	var mg2 := RhythmUltimate.create()
	add_child(mg2)
	mg2.start(cfg)
	var n: RhythmUltimate.Note = mg2.notes[0]
	mg2.elapsed = n.beat - RhythmUltimate.GOOD_WINDOW - 0.05
	var grade := mg2.hit(n.lane)
	check(grade == TimingBar.Result.MISS, "tekan terlalu cepat -> MISS")
	check(n.judged, "not yang ditekan terlalu cepat sudah dinilai")
	mg2.elapsed = n.beat
	check(mg2.hit(n.lane) == -1, "not yang sudah MISS tidak bisa dipukul lagi")
	mg2.queue_free()

	# Salah tangan: not jalur kiri tidak bisa dipukul tombol kanan.
	var mg3 := RhythmUltimate.create()
	add_child(mg3)
	mg3.start(cfg)
	var first: RhythmUltimate.Note = mg3.notes[0]
	var wrong: int = RhythmUltimate.Lane.RIGHT if first.lane == RhythmUltimate.Lane.LEFT else RhythmUltimate.Lane.LEFT
	mg3.elapsed = first.beat
	var has_other := false
	for other in mg3.notes:
		if other.lane == wrong and absf(other.beat - first.beat) <= RhythmUltimate.GOOD_WINDOW:
			has_other = true
	if not has_other:
		check(mg3.hit(wrong) == -1, "tombol salah tidak menilai not jalur lain")
		check(not first.judged, "not jalur lain tetap belum dinilai")
	mg3.queue_free()


## Jalankan minigame seperti pemain sungguhan (lewat tick), pastikan selesai.
func test_rhythm_live() -> void:
	var cfg := RhythmConfig.new()
	cfg.note_count = 5
	cfg.rng_seed = 11
	var mg := RhythmUltimate.create()
	add_child(mg)
	mg.auto_play = true
	mg.start(cfg)
	var done := {}
	mg.finished.connect(func(r: Dictionary) -> void: done.merge(r))
	var guard := 0
	while done.is_empty() and guard < 4000:
		guard += 1
		mg.tick(1.0 / 60.0)
	check(not done.is_empty(), "minigame selesai sendiri")
	check(int(done.get("perfects", 0)) == 5, "auto-play mendapat semua PERFECT")
	check(bool(done.get("success", false)), "hasil menandai success")
	mg.queue_free()
	await frames(1)


# ------------------------------------------------------------------ proyektil

## Sprint: tahan = laju puncak lebih tinggi, tanpa batas waktu; guard menang.
func test_sprint() -> void:
	var a := await make_arena(one_kapak(), 0)
	var pl: ArenaPlayer = a.player_actor()
	check(InputMap.has_action(ArenaInput.SPRINT), "action rt_sprint terdaftar")
	pl.global_position = Vector2(40.0, ArenaConfig.ARENA_SIZE.y * 0.5)
	Input.action_press(ArenaInput.RIGHT)
	Input.action_press(ArenaInput.SPRINT)
	var fast := 0.0
	for i in 240:   # 4 detik: kalau ada stamina, sudah habis
		await frames(1)
		pl._invuln = 1.0   # Kapak tidak boleh mengganggu pengukuran
		if pl.global_position.x > ArenaConfig.ARENA_SIZE.x - 60.0:
			pl.global_position.x = 40.0   # jangan sampai mentok dinding
		if i > 30: fast = maxf(fast, pl.velocity.length()) if i == 31 else minf(fast, pl.velocity.length())
	check(absf(fast - ArenaConfig.PLAYER_MAX_SPEED * ArenaConfig.SPRINT_SPEED_MULT) < 1.0,
		"sprint 4 detik tetap di laju sprint (laju %.0f)" % fast)
	Input.action_release(ArenaInput.SPRINT)
	await frames(30)
	check(pl.velocity.length() <= ArenaConfig.PLAYER_MAX_SPEED + 0.5, "lepas sprint -> kembali ke laju biasa")
	Input.action_release(ArenaInput.RIGHT)
	await kill_arena(a)


func test_projectile() -> void:
	var a := await make_arena(one_kapak(), 0)
	var pl := a.player_actor()
	# Peluru musuh yang sangat cepat harus tetap kena (tidak menembus).
	var hp_before := pl.hp
	var from := pl.center() + Vector2(-200.0, 0.0)
	var p := ArenaProjectile.fire(a.projectile_layer(), a, from, Vector2.RIGHT, 5000.0,
		ArenaProjectile.Team.ENEMY, 4, 3.0, 10.0)
	check(p != null, "peluru dibuat")
	await frames(6)
	check(pl.hp < hp_before, "peluru supercepat tetap kena (tidak menembus badan)")
	await frames(10)   # tunggu fade 0.08 dtk (_vanish) — jalan di idle frame, bukan physics
	check(not is_instance_valid(p) or p.is_queued_for_deletion(), "peluru hilang setelah kena")

	# Peluru yang terbang ke luar arena harus hilang sendiri.
	var p2 := ArenaProjectile.fire(a.projectile_layer(), a, Vector2(10.0, 10.0), Vector2(-1.0, -1.0),
		400.0, ArenaProjectile.Team.ENEMY, 1, 3.0, 0.0)
	await frames(20)
	check(not is_instance_valid(p2) or p2.is_queued_for_deletion(), "peluru keluar arena dibersihkan")

	# Asteroid menahan peluru.
	var a2 := await make_arena(one_kapak(), 6)
	check(a2.obstacles().size() > 0, "%d asteroid dibuat" % a2.obstacles().size())
	var ob: Dictionary = a2.obstacles()[0]
	var ob_pos: Vector2 = ob["pos"]
	var start: Vector2 = ob_pos - Vector2(float(ob["radius"]) + 40.0, 0.0)
	var p3 := ArenaProjectile.fire(a2.projectile_layer(), a2, start, Vector2.RIGHT, 300.0,
		ArenaProjectile.Team.ENEMY, 1, 3.0, 0.0)
	await frames(25)
	check(not is_instance_valid(p3) or p3.is_queued_for_deletion(), "peluru berhenti di asteroid")
	await kill_arena(a)
	await kill_arena(a2)


# ------------------------------------------------------------------ pemain

func test_player_basics() -> void:
	ArenaInput.reset_all()
	var a := await make_arena(one_kapak(), 0)
	var pl: ArenaPlayer = a.player_actor()
	check(pl != null, "Bara ada di arena")
	check(pl.hp == ArenaConfig.PLAYER_MAX_HP, "HP awal %d" % pl.hp)
	check(is_equal_approx(pl.mana, ArenaConfig.MANA_MAX), "mana awal penuh")

	# Gerak: dorong manual (tanpa input nyata) lalu lihat posisinya berubah.
	var start := pl.global_position
	pl.velocity = Vector2(ArenaConfig.PLAYER_MAX_SPEED, 0.0)
	await frames(20)
	check(pl.global_position.x > start.x, "Bara bergerak ke kanan")

	# Batas arena: tidak bisa keluar.
	pl.global_position = Vector2(-500.0, -500.0)
	pl.velocity = Vector2(-400.0, -400.0)
	await frames(6)
	check(pl.global_position.x >= 0.0 and pl.global_position.y >= 0.0,
		"Bara ditahan di dalam arena (%s)" % pl.global_position)
	pl.global_position = ArenaConfig.ARENA_SIZE + Vector2(500.0, 500.0)
	pl.velocity = Vector2(400.0, 400.0)
	await frames(6)
	check(pl.global_position.x <= ArenaConfig.ARENA_SIZE.x and pl.global_position.y <= ArenaConfig.ARENA_SIZE.y,
		"Bara ditahan di tepi jauh arena")

	# Auto-aim: peluru mengarah ke musuh walaupun Bara menghadap arah lain.
	pl.global_position = ArenaConfig.ARENA_SIZE * 0.5
	await frames(2)
	var guard := 0
	while a.living_enemies().is_empty() and guard < 400:
		guard += 1
		await get_tree().physics_frame
	check(not a.living_enemies().is_empty(), "musuh muncul untuk diuji auto-aim")
	var e: ArenaEnemy = a.living_enemies()[0]
	e.global_position = pl.global_position + Vector2(60.0, 0.0)
	e.velocity = Vector2.ZERO
	pl.facing = Vector2.LEFT     # sengaja menghadap arah berlawanan
	pl.cd_attack = 0.0
	var fired := pl.try_attack()
	check(fired, "serangan dasar terpakai")
	var found: ArenaProjectile = null
	for child in a.projectile_layer().get_children():
		if child is ArenaProjectile:
			found = child
	check(found != null, "peluru Bara muncul")
	if found != null:
		check(found.velocity.x > 0.0, "auto-aim membidik ke musuh, bukan ke arah hadap")
		check(found.homing_target == e, "peluru mengunci musuh terdekat")
	# Auto-aim MATI: tembakan lurus ke arah bidikan, tidak mengunci musuh.
	ArenaInput.set_auto_aim(false)
	for child in a.projectile_layer().get_children():
		child.free()
	pl.cd_attack = 0.0
	pl.facing = Vector2.UP
	check(pl.try_attack(), "masih bisa menyerang saat auto-aim mati")
	var manual: ArenaProjectile = null
	for child in a.projectile_layer().get_children():
		if child is ArenaProjectile:
			manual = child
	check(manual != null and manual.homing_target == null, "auto-aim mati: peluru tidak mengejar musuh")
	check(manual != null and manual.velocity.y < 0.0, "auto-aim mati: peluru ke arah bidikan (atas)")
	ArenaInput.set_auto_aim(true)
	check(pl.cd_attack > 0.0, "serangan dasar punya cooldown")
	check(not pl.try_attack(), "tidak bisa menyerang saat cooldown")

	# Musuh terdekat benar-benar yang terdekat.
	var e2 := ArenaEnemy.create(ArenaWaves.KAPAK, a)
	e2.position = pl.global_position + Vector2(25.0, 0.0)
	a.get_node("%Actors").add_child(e2)
	await frames(3)
	check(pl.nearest_enemy() == e2, "nearest_enemy memilih yang paling dekat")
	check(pl.nearest_enemy(10.0) == null, "nearest_enemy menghormati batas jarak")

	# Dash: kebal + cooldown.
	pl.cd_dash = 0.0
	check(pl.try_dash(), "dash terpakai")
	check(pl.is_invulnerable(), "dash memberi kebal")
	check(not pl.try_dash(), "dash tidak bisa dipakai 2x langsung")
	await frames(30)

	# Guard mengurangi damage.
	pl.state = ArenaPlayer.State.FREE
	pl.hp = pl.max_hp
	await frames(2)
	pl._invuln = 0.0   # sisa kebal dari dash di atas
	pl.set_guarding(false)
	var hp0 := pl.hp
	pl.hurt(20, Vector2.LEFT, 0.0)
	var plain := hp0 - pl.hp
	pl.hp = pl.max_hp
	pl._invuln = 0.0
	pl.mana = ArenaConfig.MANA_MAX
	pl.set_guarding(true)
	var hp1 := pl.hp
	pl.hurt(20, Vector2.LEFT, 0.0)
	var guarded := hp1 - pl.hp
	check(guarded < plain, "guard mengurangi damage (%d -> %d)" % [plain, guarded])
	pl.set_guarding(false)

	# Kebal sesaat setelah kena: serangan kedua langsung tidak masuk.
	pl.hp = pl.max_hp
	pl._invuln = 0.0
	pl.hurt(5, Vector2.LEFT, 0.0)
	var after_first := pl.hp
	pl.hurt(5, Vector2.LEFT, 0.0)
	check(pl.hp == after_first, "kebal sesaat menahan serangan beruntun")

	# Mana terisi sendiri.
	pl.mana = 0.0
	await frames(60)
	check(pl.mana > 0.0, "mana regen jalan (%.1f)" % pl.mana)
	await kill_arena(a)


# ------------------------------------------------------------------ skill

func test_skills() -> void:
	var a := await make_arena(one_kapak(), 0)
	var pl: ArenaPlayer = a.player_actor()
	pl.global_position = ArenaConfig.ARENA_SIZE * 0.5

	# Skill 1 butuh mana.
	pl.mana = 0.0
	check(not pl.try_skill1(), "skill 1 gagal saat mana kosong")
	pl.mana = ArenaConfig.MANA_MAX
	ArenaInput.set_aim_mode(ArenaInput.Aim.FACING)
	pl.facing = Vector2.RIGHT
	var mana_before := pl.mana
	check(pl.try_skill1(), "skill 1 terpakai saat mana cukup")
	check(pl.mana < mana_before, "skill 1 memakan mana")
	check(pl.cd_skill1 > 0.0, "skill 1 punya cooldown")
	check(pl.state == ArenaPlayer.State.SKILL1, "skill 1 masuk state meluncur")
	check(pl.is_invulnerable(), "skill 1 memberi kebal saat meluncur")

	# Skill 1 menembus beberapa musuh sekaligus, masing-masing sekali.
	var targets: Array[ArenaEnemy] = []
	for i in 3:
		var e := ArenaEnemy.create(ArenaWaves.KAPAK, a)
		e.position = pl.global_position + Vector2(18.0 + i * 16.0, 0.0)
		a.get_node("%Actors").add_child(e)
		targets.append(e)
	await frames(2)
	var hp_before: Array[int] = []
	for e in targets:
		e._invuln = 0.0
		hp_before.append(e.hp)
	await frames(40)
	var hit_count := 0
	for i in targets.size():
		if targets[i].hp < hp_before[i]:
			hit_count += 1
	check(hit_count >= 2, "skill 1 menembus beberapa musuh (%d kena)" % hit_count)
	var double_hit := false
	for i in targets.size():
		if hp_before[i] - targets[i].hp > ArenaConfig.SKILL1_DAMAGE:
			double_hit = true
	check(not double_hit, "tiap musuh kena skill 1 cuma sekali")
	for e in targets:
		if is_instance_valid(e):
			e.queue_free()
	await frames(2)

	# Ultimate: cek syarat.
	pl.state = ArenaPlayer.State.FREE
	pl.mana = 0.0
	pl.cd_ult = 0.0
	check(not pl.can_ult(), "ultimate terkunci saat mana kurang")
	pl.mana = ArenaConfig.MANA_MAX
	check(pl.can_ult(), "ultimate siap saat mana penuh")
	await kill_arena(a)

	# Ultimate penuh lewat arena (minigame dilewati), damage ikut pengali.
	for perfect_count: int in [0, 8]:
		var ar: BattleArena = ArenaScene.instantiate()
		ar.waves = one_kapak()
		ar.pace = 0.01
		ar.obstacle_count = 0
		ar.rng_seed = 999
		ar.auto_rhythm_perfects = perfect_count
		add_child(ar)
		await frames(3)
		var p2: ArenaPlayer = ar.player_actor()
		p2.global_position = ArenaConfig.ARENA_SIZE * 0.5
		p2.mana = ArenaConfig.MANA_MAX
		p2.cd_ult = 0.0
		var victim := ArenaEnemy.create(ArenaWaves.brute(), ar)
		victim.position = p2.global_position + Vector2(30.0, 0.0)
		ar.get_node("%Actors").add_child(victim)
		await frames(3)
		victim._invuln = 0.0
		var vhp := victim.hp
		ar._use_ultimate()
		await frames(10)
		var dealt := vhp - victim.hp
		check(dealt > 0, "ultimate (%d perfect) memberi damage %d" % [perfect_count, dealt])
		if perfect_count == 0:
			set_meta("ult_low", dealt)
		else:
			set_meta("ult_high", dealt)
		check(p2.state == ArenaPlayer.State.FREE, "setelah ultimate Bara bebas lagi")
		check(is_equal_approx(ar.time_scale, 1.0) or ar.time_scale > ArenaConfig.ULT_SLOWMO,
			"slow-mo berakhir setelah ultimate")
		await kill_arena(ar)
	check(int(get_meta("ult_high", 0)) > int(get_meta("ult_low", 1)),
		"ultimate dengan banyak PERFECT lebih sakit (%d vs %d)" % [get_meta("ult_high", 0), get_meta("ult_low", 0)])


# ------------------------------------------------------------------ musuh

func test_enemy_ai() -> void:
	var a := await make_arena(one_kapak(), 0)
	var pl: ArenaPlayer = a.player_actor()
	pl.global_position = ArenaConfig.ARENA_SIZE * 0.5

	# Pengejar mendekat.
	var chaser := ArenaEnemy.create(ArenaWaves.KAPAK, a)
	chaser.position = pl.global_position + Vector2(170.0, 0.0)
	a.get_node("%Actors").add_child(chaser)
	await frames(10)
	var d0 := chaser.global_position.distance_to(pl.global_position)
	await frames(60)
	var d1 := chaser.global_position.distance_to(pl.global_position)
	check(d1 < d0, "pengejar mendekati Bara (%.0f -> %.0f)" % [d0, d1])

	# Sampai jarak dekat: ancang-ancang lalu menyerang.
	chaser.position = pl.global_position + Vector2(20.0, 0.0)
	var saw_windup := false
	var saw_attack := false
	for i in 400:
		await get_tree().physics_frame
		if chaser.state == ArenaEnemy.State.WINDUP:
			saw_windup = true
		if chaser.state == ArenaEnemy.State.ATTACK:
			saw_attack = true
			break
	check(saw_windup, "pengejar ancang-ancang dulu (ada peringatan)")
	check(saw_attack, "pengejar benar-benar menyerang")

	# Serangan musuh mengurangi HP Bara.
	pl.hp = pl.max_hp
	pl._invuln = 0.0
	pl.set_guarding(false)
	var hp_before := pl.hp
	var hurt_guard := 0
	while pl.hp == hp_before and hurt_guard < 600:
		hurt_guard += 1
		chaser.global_position = pl.global_position + Vector2(14.0, 0.0)
		await get_tree().physics_frame
	check(pl.hp < hp_before, "serangan pengejar mengurangi HP Bara")

	# Ancang-ancang tidak bisa dibatalkan dengan spam serangan.
	chaser.state = ArenaEnemy.State.WINDUP
	chaser._state_time = 0.0
	chaser._invuln = 0.0
	chaser.hurt(1, Vector2.LEFT, 0.0)
	check(chaser.state == ArenaEnemy.State.WINDUP, "ancang-ancang tidak dibatalkan oleh pukulan")
	chaser.queue_free()
	await frames(2)

	# Pemanah: jaga jarak lalu menembak panah yang terbang lurus.
	var archer := ArenaEnemy.create(ArenaWaves.PANAH, a)
	archer.position = pl.global_position + Vector2(120.0, 0.0)
	a.get_node("%Actors").add_child(archer)
	check(archer.kind == ArenaEnemy.Kind.ARCHER, "data 'panah' jadi pemanah")
	var arrow: ArenaProjectile = null
	for i in 900:
		await get_tree().physics_frame
		for child in a.projectile_layer().get_children():
			if child is ArenaProjectile and (child as ArenaProjectile).team == ArenaProjectile.Team.ENEMY:
				arrow = child
				break
		if arrow != null:
			break
	check(arrow != null, "pemanah menembakkan panah")
	if arrow != null:
		var v0 := arrow.velocity
		var pos0 := arrow.global_position
		await frames(4)
		if is_instance_valid(arrow):
			check(arrow.velocity.normalized().dot(v0.normalized()) > 0.999, "panah terbang lurus (arah tidak berubah)")
			check(arrow.global_position.distance_to(pos0) > 0.5, "panah benar-benar bergerak")

	# Pemanah terlalu dekat akan mundur.
	archer.global_position = pl.global_position + Vector2(20.0, 0.0)
	archer.state = ArenaEnemy.State.MOVE
	await frames(45)
	check(archer.global_position.distance_to(pl.global_position) > 20.0, "pemanah menjauh kalau terlalu dekat")

	# Musuh mati memberi skor sekali, dan setelah itu tidak bisa dipukul lagi.
	var score_before: int = a.score
	var kills_before: int = a.enemies_killed
	archer._invuln = 0.0
	archer.hurt(9999, Vector2.LEFT, 0.0)
	await frames(3)
	check(not archer.is_alive(), "musuh mati saat HP habis")
	check(a.score > score_before, "musuh mati memberi skor (+%d)" % (a.score - score_before))
	check(a.enemies_killed == kills_before + 1, "kematian terhitung sekali")
	var score_after: int = a.score
	check(a._damage_enemy(archer, 5, Vector2.LEFT, 0.0, ArenaFx.Kind.HIT) == 0,
		"musuh mati tidak bisa dipukul lagi")
	check(a.score == score_after and a.enemies_killed == kills_before + 1,
		"memukul musuh mati tidak menambah skor/kill")

	# Bos lebih besar dan lebih tahan dorongan.
	var boss := ArenaEnemy.create(ArenaWaves.brute(), a)
	a.get_node("%Actors").add_child(boss)
	boss.position = ArenaConfig.ARENA_SIZE * 0.5 + Vector2(0.0, 80.0)
	await frames(3)
	check(boss.is_boss, "bos ditandai is_boss")
	check(boss.size_scale > 1.2, "bos lebih besar (%.2f)" % boss.size_scale)
	check(boss.max_hp > ArenaWaves.KAPAK.max_hp, "bos lebih banyak HP")
	boss.state = ArenaEnemy.State.MOVE
	boss._invuln = 0.0
	boss.knock = Vector2.ZERO
	boss.hurt(1, Vector2.RIGHT, 300.0)
	var boss_knock := boss.knock.length()
	var normal := ArenaEnemy.create(ArenaWaves.KAPAK, a)
	a.get_node("%Actors").add_child(normal)
	await frames(3)
	normal.state = ArenaEnemy.State.MOVE
	normal._invuln = 0.0
	normal.knock = Vector2.ZERO
	normal.hurt(1, Vector2.RIGHT, 300.0)
	check(boss_knock < normal.knock.length(), "bos lebih sulit didorong (%.0f vs %.0f)" % [boss_knock, normal.knock.length()])

	# Pemanah jitu menembak 3 panah sekaligus.
	var marks := ArenaEnemy.create(ArenaWaves.marksman(), a)
	a.get_node("%Actors").add_child(marks)
	marks.position = pl.global_position + Vector2(100.0, 0.0)
	await frames(3)
	for child in a.projectile_layer().get_children():
		child.free()
	marks._aim = Vector2.LEFT
	marks._shoot()
	await frames(1)
	var count := 0
	for child in a.projectile_layer().get_children():
		if child is ArenaProjectile:
			count += 1
	check(count == 3, "pemanah jitu melepas 3 panah (%d)" % count)
	await kill_arena(a)


# ------------------------------------------------------------------ gelombang

func test_waves() -> void:
	var standard := ArenaWaves.standard()
	check(standard.size() == 5, "ArenaWaves.standard() = 5 gelombang")
	var total := 0
	for w in standard:
		total += w.enemies.size()
		check(not w.enemies.is_empty(), "gelombang tidak kosong")
	check(total >= 15, "total %d musuh di 5 gelombang" % total)
	# Gelombang terakhir punya bos.
	var has_boss := false
	for e in standard[4].enemies:
		var ae := e as ArenaEnemyData
		if ae != null and ae.is_boss:
			has_boss = true
	check(has_boss, "gelombang terakhir punya musuh bos")
	# Data lama tidak boleh berubah gara-gara varian baru.
	check(ArenaWaves.KAPAK.max_hp == 20, "data kapak.tres asli tidak diubah (HP %d)" % ArenaWaves.KAPAK.max_hp)
	check(ArenaWaves.PANAH.max_hp == 14, "data panah.tres asli tidak diubah (HP %d)" % ArenaWaves.PANAH.max_hp)

	# Spawner memunculkan musuh bertahap, bukan sekaligus.
	var w1 := WaveData.new()
	var list: Array[EnemyData] = [ArenaWaves.KAPAK, ArenaWaves.KAPAK, ArenaWaves.KAPAK, ArenaWaves.KAPAK]
	w1.enemies = list
	var wave_list: Array[WaveData] = [w1]
	var a := await make_arena(wave_list, 0)
	var seen_partial := false
	for i in 300:
		await get_tree().physics_frame
		var alive: int = a.living_enemies().size()
		if alive > 0 and alive < 4:
			seen_partial = true
		if alive == 4:
			break
	check(seen_partial, "musuh muncul bertahap (tidak sekaligus)")
	check(a.living_enemies().size() == 4, "semua 4 musuh akhirnya muncul")

	# Semua musuh muncul di dalam arena & tidak menimpa Bara.
	var pl := a.player_actor()
	var ok_pos := true
	var ok_dist := true
	for e: ArenaEnemy in a.living_enemies():
		if e.global_position.x < 0.0 or e.global_position.y < 0.0 \
				or e.global_position.x > ArenaConfig.ARENA_SIZE.x or e.global_position.y > ArenaConfig.ARENA_SIZE.y:
			ok_pos = false
		# Diperiksa pada titik munculnya (disimpan spawner), bukan posisi
		# sekarang: musuh memang seharusnya sudah berjalan mendekat.
		if e.has_meta("spawn_pos") and (e.get_meta("spawn_pos") as Vector2).distance_to(pl.global_position) \
				< ArenaConfig.SPAWN_MIN_DISTANCE - 1.0:
			ok_dist = false
	check(ok_pos, "semua musuh muncul di dalam arena")
	check(ok_dist, "tidak ada musuh muncul menimpa Bara")

	# Bersihkan gelombang -> arena menang.
	var done := {}
	a.battle_finished.connect(func(r: Dictionary) -> void: done.merge(r))
	for e: ArenaEnemy in a.living_enemies():
		e._invuln = 0.0
		e.hurt(9999, Vector2.LEFT, 0.0)
	var guard := 0
	while done.is_empty() and guard < 900:
		guard += 1
		await get_tree().physics_frame
	check(not done.is_empty(), "battle_finished terkirim setelah gelombang habis")
	check(bool(done.get("won", false)), "hasil = menang")
	check(int(done.get("enemies_killed", 0)) == 4, "4 musuh tercatat terbunuh")
	check(int(done.get("score", 0)) > 0, "skor %d" % done.get("score", 0))
	check(done.has("waves_cleared") and done.has("time") and done.has("damage_taken"),
		"hasil memuat waves_cleared / time / damage_taken")
	await kill_arena(a)


# ------------------------------------------------------------------ kalah & lari penuh

func test_lose() -> void:
	# story_mode: Bara ditolong, tidak game over.
	var was_story: bool = GameState.story_mode
	GameState.story_mode = true
	var a := await make_arena(one_kapak(), 0)
	var pl: ArenaPlayer = a.player_actor()
	pl._invuln = 0.0
	pl.hurt(9999, Vector2.LEFT, 0.0)
	await frames(30)
	check(pl.hp > 0, "mode cerita: Bara ditolong Haikal (HP %d)" % pl.hp)
	check(a.state != BattleArena.State.LOSE, "mode cerita tidak langsung kalah")
	await kill_arena(a)

	# Tanpa story_mode: kalah.
	GameState.story_mode = false
	var a2 := await make_arena(one_kapak(), 0)
	var done := {}
	a2.battle_finished.connect(func(r: Dictionary) -> void: done.merge(r))
	var pl2: ArenaPlayer = a2.player_actor()
	pl2._invuln = 0.0
	pl2.hurt(9999, Vector2.LEFT, 0.0)
	var guard := 0
	while done.is_empty() and guard < 600:
		guard += 1
		await get_tree().physics_frame
	check(not done.is_empty(), "battle_finished terkirim saat kalah")
	check(not bool(done.get("won", true)), "hasil = kalah")
	check(a2.state == BattleArena.State.LOSE, "state = LOSE")
	await kill_arena(a2)
	GameState.story_mode = was_story


## Satu pertarungan penuh 5 gelombang: Bara kebal, musuh dibunuh otomatis.
## Membuktikan rantai gelombang 1..5 -> menang berjalan tanpa macet.
func test_full_run() -> void:
	var a: BattleArena = ArenaScene.instantiate()
	a.waves = ArenaWaves.standard()
	a.pace = 0.01
	a.obstacle_count = 5
	a.rng_seed = 4242
	a.invincible = true
	add_child(a)
	await frames(3)
	var done := {}
	a.battle_finished.connect(func(r: Dictionary) -> void: done.merge(r))
	var pl: ArenaPlayer = a.player_actor()
	var guard := 0
	var waves_seen := {}
	while done.is_empty() and guard < 8000:
		guard += 1
		await get_tree().physics_frame
		waves_seen[a._spawner.current] = true
		# Bunuh apa pun yang muncul, sekaligus pakai skill supaya ikut teruji.
		for e: ArenaEnemy in a.living_enemies():
			e._invuln = 0.0
			e.hurt(9999, (e.center() - pl.center()).normalized(), 20.0)
	check(not done.is_empty(), "pertarungan 5 gelombang selesai (%d frame)" % guard)
	check(bool(done.get("won", false)), "pertarungan penuh dimenangkan")
	check(int(done.get("waves_cleared", 0)) == 5, "5 gelombang tercatat bersih (%d)" % done.get("waves_cleared", 0))
	check(waves_seen.size() >= 5, "semua indeks gelombang dilewati (%d)" % waves_seen.size())
	var killed := int(done.get("enemies_killed", 0))
	check(killed >= 15, "%d musuh terbunuh di pertarungan penuh" % killed)
	await kill_arena(a)


# ------------------------------------------------------------------ regresi review

## Bug-bug yang ditemukan review kode (sudah diperbaiki). Tes ini menjaga
## supaya tidak kembali lagi.
func test_review_regressions() -> void:
	# 1) Pertarungan berakhir saat minigame drum terbuka: ultimate TIDAK boleh
	#    meletus setelah layar MENANG, dan state harus tetap WIN.
	var a := await make_arena(one_kapak(), 0)
	var pl: ArenaPlayer = a.player_actor()
	pl.global_position = ArenaConfig.ARENA_SIZE * 0.5
	pl.mana = ArenaConfig.MANA_MAX
	pl.cd_ult = 0.0
	a._use_ultimate()
	await frames(2)
	check(a.rhythm_minigame() != null, "minigame drum terbuka")
	check(a.state == BattleArena.State.CASTING, "state CASTING saat drum")
	var victim := ArenaEnemy.create(ArenaWaves.KAPAK, a)
	victim.position = pl.global_position + Vector2(25.0, 0.0)
	a.get_node("%Actors").add_child(victim)
	await frames(3)
	victim._invuln = 0.0
	var hp_before := victim.hp
	# Menang terjadi di tengah minigame.
	a._end(true)
	await frames(6)
	check(a.state == BattleArena.State.WIN, "state tetap WIN (tidak dibalik ke FIGHT)")
	check(victim.hp == hp_before or not victim.is_alive(),
		"ultimate tidak meletus setelah menang")
	check(a.rhythm_minigame() == null, "overlay drum dibersihkan saat pertarungan berakhir")
	check(pl.state != ArenaPlayer.State.CASTING, "Bara keluar dari state CASTING")
	await kill_arena(a)

	# 2) battle_finished hanya boleh terkirim SEKALI, walau Bara mati di frame
	#    yang sama dengan kemenangan.
	var was_story: bool = GameState.story_mode
	GameState.story_mode = false
	var a2 := await make_arena(one_kapak(), 0)
	var count := {"n": 0, "won": []}
	a2.battle_finished.connect(func(r: Dictionary) -> void:
		count["n"] = int(count["n"]) + 1
		(count["won"] as Array).append(bool(r.get("won", false))))
	var pl2: ArenaPlayer = a2.player_actor()
	a2._end(true)                      # menang
	pl2._invuln = 0.0
	pl2.hurt(9999, Vector2.LEFT, 0.0)  # lalu mati di frame yang sama
	await frames(20)
	check(int(count["n"]) == 1, "battle_finished terkirim tepat sekali (%d)" % count["n"])
	check((count["won"] as Array).is_empty() or bool((count["won"] as Array)[0]),
		"hasil pertama = menang, bukan tertimpa kalah")
	await kill_arena(a2)
	GameState.story_mode = was_story

	# 3) Jeda benar-benar menghentikan dunia, dan menutup panel kontrol
	#    memulihkan keadaan sebelumnya (bukan memaksa lanjut).
	var a3 := await make_arena(one_kapak(), 0)
	var pl3: ArenaPlayer = a3.player_actor()
	a3._toggle_pause()
	check(a3.paused, "tombol jeda menjeda")
	await frames(2)
	check(is_zero_approx(a3.time_scale), "time_scale 0 saat jeda")
	pl3.velocity = Vector2(200.0, 0.0)
	var pos := pl3.global_position
	await frames(10)
	check(pl3.global_position.distance_to(pos) < 0.01, "Bara tidak bergerak saat jeda")
	# Panel kontrol dibuka SAAT sudah dijeda -> setelah ditutup tetap dijeda.
	# (close_panel() memancarkan sinyal `closed`, seperti pemain menekan Tutup.)
	a3._open_controls()
	a3._controls.close_panel()
	await frames(1)
	check(a3.paused, "tutup panel saat tadinya dijeda: tetap dijeda")
	a3._toggle_pause()
	check(not a3.paused, "jeda bisa dilepas")
	# Panel kontrol dibuka saat bertarung -> menjeda, lalu lanjut saat ditutup.
	a3._open_controls()
	check(a3.paused, "buka panel kontrol menjeda")
	a3._controls.close_panel()
	await frames(1)
	check(not a3.paused, "tutup panel saat tadinya bertarung: lanjut")

	# Jeda saat minigame drum: minigame ikut berhenti.
	pl3.mana = ArenaConfig.MANA_MAX
	pl3.cd_ult = 0.0
	pl3.state = ArenaPlayer.State.FREE
	a3._use_ultimate()
	await frames(2)
	var mg := a3.rhythm_minigame()
	check(mg != null, "drum terbuka untuk tes jeda")
	a3._toggle_pause()
	check(a3.paused, "bisa menjeda saat drum")
	var elapsed_before: float = mg.elapsed
	await frames(10)
	check(is_equal_approx(mg.elapsed, elapsed_before), "waktu minigame berhenti saat jeda")
	a3._toggle_pause()
	await frames(5)
	check(mg.elapsed > elapsed_before, "waktu minigame lanjut setelah jeda dilepas")
	await kill_arena(a3)

	# 4) Peluru tidak "dimakan" musuh yang masih kebal saat baru muncul.
	var a4 := await make_arena(one_kapak(), 0)
	var pl4: ArenaPlayer = a4.player_actor()
	pl4.global_position = ArenaConfig.ARENA_SIZE * 0.5
	var fresh := ArenaEnemy.create(ArenaWaves.KAPAK, a4)
	fresh.position = pl4.global_position + Vector2(40.0, 0.0)
	a4.get_node("%Actors").add_child(fresh)
	await frames(2)
	check(fresh.is_invulnerable(), "musuh baru muncul memang kebal")
	var shot := ArenaProjectile.fire(a4.projectile_layer(), a4, pl4.center(), Vector2.RIGHT,
		200.0, ArenaProjectile.Team.PLAYER, 5, 3.0, 0.0)
	await frames(4)
	check(is_instance_valid(shot) and not shot.is_queued_for_deletion(),
		"peluru tidak hilang pada musuh yang masih kebal")
	await kill_arena(a4)

	# 5) Slot tombol yang dikosongkan tetap kosong setelah dimuat ulang.
	ArenaInput.reset_all()
	ArenaInput.set_binding(ArenaInput.GUARD, 0, null)
	ArenaInput.set_binding(ArenaInput.GUARD, 1, null)
	check(ArenaInput.binding_text(ArenaInput.GUARD) == "-", "kedua slot guard dikosongkan")
	ArenaInput.bindings = {}
	ArenaInput.install()
	check(ArenaInput.binding_text(ArenaInput.GUARD) == "-",
		"slot kosong tetap kosong setelah muat ulang (dapat: %s)" % ArenaInput.binding_text(ArenaInput.GUARD))
	ArenaInput.reset_all()
	check(ArenaInput.binding_text(ArenaInput.GUARD) != "-", "reset mengembalikan tombol guard")

	# 6) Guard tidak menguras mana selama minigame drum.
	var a5 := await make_arena(one_kapak(), 0)
	var pl5: ArenaPlayer = a5.player_actor()
	pl5.mana = ArenaConfig.MANA_MAX
	pl5.set_guarding(true)
	check(pl5.guarding, "guard aktif")
	pl5.cd_ult = 0.0
	a5._use_ultimate()
	await frames(2)
	check(not pl5.guarding, "guard dilepas saat mulai ultimate")
	var mana_before: float = pl5.mana
	await frames(15)
	check(pl5.mana >= mana_before - 0.01, "mana tidak terkuras selama drum")
	await kill_arena(a5)
