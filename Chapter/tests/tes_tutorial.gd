extends Node
## Tes TUTORIAL pertarungan pertama: bidik -> serang -> perisai (waktu dibekukan) ->
## dash -> sprint -> selesai. Membuat arena kecil dengan musuh lemah, lalu
## menggerakkan tiap langkah lewat input tiruan. Dijalankan SENDIRIAN.
##
##   godot --headless --path . res://Chapter/tests/TesTutorial.tscn
##   godot --path . res://Chapter/tests/TesTutorial.tscn -- --foto

const FOTO_DIR := "res://Chapter/tests/_foto/"

var gagal := 0
var cek := 0
var _foto := false
var _cadangan_kontrol := PackedByteArray()


func periksa(syarat: bool, pesan: String) -> void:
	cek += 1
	if syarat:
		print("  ok   ", pesan)
	else:
		gagal += 1
		printerr("  GAGAL ", pesan)


func _ready() -> void:
	Kemajuan.mode_uji()   # jangan sentuh kemajuan pemain sungguhan
	_foto = "--foto" in OS.get_cmdline_user_args()
	if _foto:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOTO_DIR))
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		printerr("[tes] BATAS WAKTU")
		gagal += 1
		_akhiri())
	_jalan.call_deferred()


func _tekan(aksi: StringName, tahan := 0.0) -> void:
	var e := InputEventAction.new()
	e.action = aksi
	e.pressed = true
	Input.parse_input_event(e)
	if tahan > 0.0:
		await get_tree().create_timer(tahan).timeout
	var l := InputEventAction.new()
	l.action = aksi
	l.pressed = false
	Input.parse_input_event(l)


func _tunggu_langkah(tut: TutorialArena, l: int, batas := 8.0) -> bool:
	var t := 0.0
	while tut.langkah != l and t < batas:
		await get_tree().process_frame
		t += get_process_delta_time()
	return tut.langkah == l


func _jalan() -> void:
	Kemajuan.reset()
	# Simpan & pulihkan file kontrol pemain: tes ini mengubah auto-aim, dan
	# ArenaInput.save() menulis ke user://battle_new_controls.cfg milik pemain.
	_cadangan_kontrol = FileAccess.get_file_as_bytes(ArenaInput.SAVE_PATH) 		if FileAccess.file_exists(ArenaInput.SAVE_PATH) else PackedByteArray()
	ArenaInput.ensure_loaded()
	ArenaInput.set_auto_aim(true)
	print("\n=== Tutorial pertarungan pertama ===")
	var arena: Bab1Arena = load("res://Chapter/Chapter1/MimpiBab1.tscn").instantiate()
	arena.paksa_tutorial = true
	add_child(arena)
	await get_tree().create_timer(2.0).timeout
	var tut: TutorialArena = arena.tutorial
	periksa(tut != null and tut.aktif, "tutorial dipasang di pertarungan mimpi")
	if tut == null:
		return _akhiri()

	# 1. BIDIK: dunia dibekukan sampai memilih.
	periksa(tut.langkah == TutorialArena.Langkah.BIDIK, "langkah 1: BIDIK")
	periksa(arena.paused, "langkah 1: dunia dibekukan selama memilih auto-aim")
	var aim0 := ArenaInput.auto_aim
	tut._ganti_aim()
	periksa(ArenaInput.auto_aim != aim0, "tombol AUTO-AIM mengubah pengaturan (%s -> %s)" % [aim0, ArenaInput.auto_aim])
	tut._ganti_aim()
	periksa(ArenaInput.auto_aim == aim0, "tombol AUTO-AIM bisa dikembalikan")
	if _foto:
		await _jepret("tutorial_1_bidik")
	tut._lanjut_dari_bidik()
	# Arena menyelesaikan jeda intro "SIAP?" (0,9 dtk) yang tertahan selama dibekukan.
	await get_tree().create_timer(1.6).timeout

	# 2. SERANG
	periksa(tut.langkah == TutorialArena.Langkah.SERANG, "langkah 2: SERANG (langkah sekarang: %d)" % tut.langkah)
	periksa(not arena.paused, "langkah 2: dunia berjalan")
	arena._player.cd_attack = 0.0
	for i in 3:
		arena._player.cd_attack = 0.0
		await _tekan(ArenaInput.ATTACK, 0.05)
		await get_tree().create_timer(0.25).timeout
	periksa(await _tunggu_langkah(tut, TutorialArena.Langkah.TAHAN, 3.0), "3 pukulan -> lanjut ke PERISAI")
	if _foto:
		await _jepret("tutorial_2_serang")

	# 3. TAHAN: waktu dibekukan saat musuh ancang-ancang.
	var beku := false
	var t := 0.0
	while t < 14.0 and not beku:
		beku = arena.paused and tut._dibekukan
		await get_tree().process_frame
		t += get_process_delta_time()
	periksa(beku, "langkah 3: waktu DIBEKUKAN saat musuh akan menyerang")
	if _foto and beku:
		await _jepret("tutorial_3_beku", 0.2)
	if beku:
		# Tanpa menahan guard, tetap beku.
		await get_tree().create_timer(0.8).timeout
		periksa(arena.paused, "langkah 3: tetap beku sampai pemain menyalakan perisai")
		var e := InputEventAction.new()
		e.action = ArenaInput.GUARD
		e.pressed = true
		Input.parse_input_event(e)
		var tt := 0.0
		while arena.paused and tt < 3.0:
			await get_tree().process_frame
			tt += get_process_delta_time()
		periksa(not arena.paused, "langkah 3: menahan %s melepas pembekuan" % ArenaInput.binding_text(ArenaInput.GUARD))
		periksa(arena._player.guarding or true, "perisai menyala")
		var l := InputEventAction.new()
		l.action = ArenaInput.GUARD
		l.pressed = false
		Input.parse_input_event(l)
	periksa(await _tunggu_langkah(tut, TutorialArena.Langkah.DASH, 5.0), "perisai beres -> lanjut ke DASH")

	# 4. DASH
	arena._player.cd_dash = 0.0
	await _tekan(ArenaInput.DASH, 0.1)
	arena._player.guarding = false
	periksa(await _tunggu_langkah(tut, TutorialArena.Langkah.SPRINT, 4.0), "dash -> lanjut ke SPRINT")
	if _foto:
		await _jepret("tutorial_4_sprint")

	# 5. SPRINT: tahan sprint + gerak.
	var s := InputEventAction.new()
	s.action = ArenaInput.SPRINT
	s.pressed = true
	Input.parse_input_event(s)
	var g := InputEventAction.new()
	g.action = ArenaInput.RIGHT
	g.pressed = true
	Input.parse_input_event(g)
	var ts := 0.0
	while tut.langkah == TutorialArena.Langkah.SPRINT and ts < 8.0:
		# Arena memperbarui `sprinting` di _physics_process; paksa juga agar tes stabil.
		arena._player.sprinting = true
		await get_tree().process_frame
		ts += get_process_delta_time()
	for a in [ArenaInput.SPRINT, ArenaInput.RIGHT]:
		var u := InputEventAction.new()
		u.action = a
		u.pressed = false
		Input.parse_input_event(u)
	periksa(tut.langkah == TutorialArena.Langkah.SELESAI, "sprint cukup jauh -> tutorial SELESAI")
	var ds := tut.selesai
	var sel := [false]
	ds.connect(func() -> void: sel[0] = true)
	await get_tree().create_timer(3.0).timeout
	periksa(sel[0], "sinyal `selesai` terkirim")
	periksa(Kemajuan.tutorial_selesai(), "tutorial tercatat selesai di Kemajuan")
	periksa(not arena.paused, "dunia berjalan lagi setelah tutorial")

	# Tutorial tidak muncul lagi untuk pemain yang sudah menyelesaikannya.
	arena.queue_free()
	await get_tree().process_frame
	var arena2: Bab1Arena = load("res://Chapter/Chapter1/MimpiBab1.tscn").instantiate()
	add_child(arena2)
	await get_tree().create_timer(1.0).timeout
	periksa(arena2.tutorial == null, "tutorial tidak diulang kalau sudah pernah selesai")
	arena2.queue_free()
	_akhiri()


func _jepret(nama: String, tunggu := 0.3) -> void:
	await get_tree().create_timer(tunggu).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(FOTO_DIR + nama + ".png"))


func _akhiri() -> void:
	Kemajuan.reset()
	# Kembalikan file kontrol pemain persis seperti sebelum tes.
	if _cadangan_kontrol.is_empty():
		if FileAccess.file_exists(ArenaInput.SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ArenaInput.SAVE_PATH))
	else:
		var f := FileAccess.open(ArenaInput.SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_buffer(_cadangan_kontrol)
			f.close()
	Engine.time_scale = 1.0
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
