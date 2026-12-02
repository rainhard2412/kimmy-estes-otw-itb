extends Node
## Tes UI pertarungan baru (ArenaHudBaru) dan Endless Mode.
##
##   godot --headless --path . res://Chapter/tests/TesUiEndless.tscn
##   godot --path . res://Chapter/tests/TesUiEndless.tscn -- --foto
##
## Yang diperiksa:
##   - UI baru terpasang di kedua pertarungan Bab 1 (mimpi & perang) dan di
##     Endless, serta HUD lama disembunyikan (tidak dobel gambar).
##   - UI baru tidak error walau TANPA bos (bar bos diganti panel gelombang).
##   - Panel gelombang menampilkan nomor gelombang yang benar.
##   - Endless: gelombang disambung terus (tidak pernah "menang"), musuh &
##     skor menguat, skor tertinggi tercatat, dan kalah = selesai.

const FOTO_DIR := "res://Chapter/tests/_foto/"

var gagal := 0
var cek := 0
var _foto := false


func periksa(syarat: bool, pesan: String) -> void:
	cek += 1
	if syarat:
		print("  ok   ", pesan)
	else:
		gagal += 1
		printerr("  GAGAL ", pesan)


func _ready() -> void:
	_foto = "--foto" in OS.get_cmdline_user_args()
	if _foto:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOTO_DIR))
	get_tree().create_timer(180.0).timeout.connect(func() -> void:
		printerr("[tes] BATAS WAKTU")
		gagal += 1
		_akhiri())
	_jalan.call_deferred()


func _jalan() -> void:
	var pengganti := Node.new()
	get_tree().root.add_child(pengganti)
	get_tree().current_scene = pengganti

	print("\n=== UI baru di pertarungan Bab 1 ===")
	await tes_ui_bab1()

	print("\n=== Endless Mode ===")
	await tes_endless()

	_akhiri()


# ------------------------------------------------------------------ UI Bab 1

func tes_ui_bab1() -> void:
	GameState.story_mode = true
	ShipStory.reset()
	for babak in ["MimpiBab1", "PerangBab1"]:
		var path := "res://Chapter/Chapter1/%s.tscn" % babak
		var arena: BattleArena = load(path).instantiate()
		get_tree().root.add_child(arena)
		await _tunggu(1.6)

		var hud_baru := _cari(arena, "ArenaHudBaru") as ArenaHudBaru
		periksa(hud_baru != null, "%s: UI baru terpasang" % babak)
		if hud_baru == null:
			arena.queue_free()
			continue
		var hud_lama := arena.get("_hud") as ArenaHud
		periksa(hud_lama != null and not hud_lama.visible,
			"%s: HUD lama disembunyikan (tidak dobel)" % babak)
		periksa(hud_baru.boss == null, "%s: tanpa bos (panel gelombang yang dipakai)" % babak)
		periksa(hud_baru.arena == arena, "%s: UI baru menunjuk arenanya" % babak)
		# Gambar beberapa frame: kalau _draw error, Godot akan menjeritkan errornya.
		await _tunggu(0.8)
		periksa(hud_baru.is_visible_in_tree(), "%s: UI baru tergambar" % babak)
		await _jepret("ui_%s" % babak.to_lower())

		# Panel gelombang harus menyebut gelombang yang sedang jalan.
		var idx: int = hud_baru._wave_index()
		periksa(idx >= 0 and idx < arena.waves.size(),
			"%s: panel gelombang membaca gelombang %d/%d" % [babak, idx + 1, arena.waves.size()])
		arena.queue_free()
		await _tunggu(0.4)


# ------------------------------------------------------------------ Endless

func tes_endless() -> void:
	GameState.high_score = 0
	var arena: BattleArena = load("res://Chapter/Endless/EndlessArena.tscn").instantiate()
	get_tree().root.add_child(arena)
	await _tunggu(1.6)

	periksa(not GameState.story_mode, "endless: story_mode dimatikan (kalah = selesai)")
	var hud_baru := _cari(arena, "ArenaHudBaru") as ArenaHudBaru
	periksa(hud_baru != null, "endless: UI baru terpasang")
	var awal := arena.waves.size()
	periksa(awal >= 3, "endless: gelombang awal disiapkan (%d)" % awal)
	periksa(hud_baru != null and hud_baru.endless,
		"endless: panel gelombang tanpa total (mode endless)")
	await _jepret("ui_endless")

	# Bersihkan beberapa gelombang: daftarnya harus terus bertambah.
	var terlewati := 0
	var t := 0.0
	while terlewati < 4 and t < 70.0 and not arena._over:
		for e in arena.living_enemies():
			e.hurt(9999, Vector2.RIGHT, 0.0)
		await _tunggu(0.15)
		t += 0.15
		var idx: int = arena._spawner.current
		if idx > terlewati:
			terlewati = idx
	periksa(terlewati >= 3, "endless: beberapa gelombang terlewati (%d)" % terlewati)
	periksa(arena.waves.size() > awal,
		"endless: gelombang disambung terus (%d -> %d)" % [awal, arena.waves.size()])
	periksa(not arena._over, "endless: tidak pernah 'menang'")
	periksa(arena.score > 0, "endless: skor bertambah (%d)" % arena.score)
	periksa(GameState.high_score > 0, "endless: skor tertinggi tercatat (%d)" % GameState.high_score)

	# Musuh gelombang jauh harus lebih kuat daripada gelombang awal.
	var hp_awal := 0
	for e in arena.waves[0].enemies:
		hp_awal += e.max_hp
	var hp_akhir := 0
	for e in arena.waves[arena.waves.size() - 1].enemies:
		hp_akhir += e.max_hp
	periksa(hp_akhir > hp_awal, "endless: gelombang makin berat (HP %d -> %d)" % [hp_awal, hp_akhir])

	# Kalah = benar-benar selesai (tidak ditolong Haikal seperti Story Mode).
	var bara: ArenaPlayer = arena._player
	bara.hurt(9999, Vector2.RIGHT, 0.0)
	await _tunggu(1.2)
	periksa(arena._over and arena.state == BattleArena.State.LOSE,
		"endless: HP habis = kalah, bukan ditolong")
	arena.queue_free()
	await _tunggu(0.3)


# ------------------------------------------------------------------ bantuan

func _cari(di: Node, kelas: String) -> Node:
	var ada := di.find_children("*", kelas, true, false)
	return ada[0] if not ada.is_empty() else null


func _tunggu(detik: float) -> void:
	await get_tree().create_timer(detik).timeout


func _jepret(nama: String) -> void:
	if not _foto:
		return
	await _tunggu(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path(FOTO_DIR + nama + ".png"))


func _akhiri() -> void:
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
