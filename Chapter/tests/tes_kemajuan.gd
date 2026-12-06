extends Node
## Tes sistem kemajuan & menu: bab terkunci/terbuka, fitur terkunci, panel MULAI
## STORY (Normal/Baby Mode), Baby Mode di arena. Dijalankan SENDIRIAN (file
## simpanan & kemajuan dipakai bersama tes lain).
##
##   godot --headless --path . res://Chapter/tests/TesKemajuan.tscn
##   godot --path . res://Chapter/tests/TesKemajuan.tscn -- --foto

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
	Kemajuan.mode_uji()   # jangan sentuh kemajuan pemain sungguhan
	_foto = "--foto" in OS.get_cmdline_user_args()
	if _foto:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOTO_DIR))
	_jalan.call_deferred()


func _jalan() -> void:
	Kemajuan.reset()
	GameSave.hapus()
	print("\n=== Kemajuan bab ===")
	tes_kemajuan()
	print("\n=== Kunci TAS/MERAKIT di kapal ===")
	tes_kunci_kapal()
	print("\n=== Baby Mode ===")
	tes_baby()
	print("\n=== Menu: kunci & panel cerita ===")
	await tes_menu()
	print("\n=== Alur: tamat bab -> terbuka ===")
	await tes_alur_tamat()
	Kemajuan.reset()
	GameSave.hapus()
	GameState.set_difficulty(GameState.Difficulty.NORMAL)
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)


func tes_kemajuan() -> void:
	periksa(Kemajuan.bab_terbuka(1), "Bab 1 selalu terbuka")
	periksa(not Kemajuan.bab_terbuka(2), "Bab 2 terkunci di awal")
	periksa(not Kemajuan.bab_terbuka(3) and not Kemajuan.bab_terbuka(4), "Bab 3 & 4 terkunci di awal")
	periksa(not Kemajuan.senjata_terbuka() and not Kemajuan.combat_terbuka(), "senjata/rakit & COMBAT terkunci di awal")
	Kemajuan.tandai_tamat(1)
	periksa(Kemajuan.bab_terbuka(2) and not Kemajuan.bab_terbuka(3), "Bab 1 tamat -> hanya Bab 2 terbuka")
	periksa(not Kemajuan.senjata_terbuka(), "Bab 1 tamat: senjata/rakit masih terkunci (baru di Bab 2)")
	Kemajuan.tandai_tamat(2)
	periksa(Kemajuan.bab_terbuka(3) and not Kemajuan.bab_terbuka(4), "Bab 2 tamat -> Bab 3 terbuka")
	periksa(Kemajuan.senjata_terbuka() and Kemajuan.combat_terbuka() and Kemajuan.koleksi_terbuka(),
		"Bab 2 tamat -> senjata/rakit, COMBAT, COLLECTION terbuka")
	Kemajuan.tandai_tamat(3)
	periksa(Kemajuan.bab_terbuka(4), "Bab 3 tamat -> Bab 4 terbuka")
	periksa(Kemajuan.bab_tertinggi() == 4, "bab tertinggi = 4")
	# Bertahan setelah dimuat ulang dari file.
	Kemajuan._sudah_muat = false
	periksa(Kemajuan.bab_tamat(1) and Kemajuan.bab_tamat(3), "kemajuan tersimpan ke file")
	Kemajuan.reset()
	periksa(not Kemajuan.bab_terbuka(2), "reset: Bab 2 terkunci lagi")
	periksa(BabFlow.scene_bab(4) == Bab1.SCENE[Bab1.JUDUL], "Bab 4 dipilih saat terkunci -> jatuh ke bab terbuka")


func tes_kunci_kapal() -> void:
	Kemajuan.reset()
	var hud := ShipMenuHud.new()
	hud.player = ShipPlayer.new()
	periksa(not ShipMenuHud.fitur_terbuka(), "kapal: TAS/MERAKIT terkunci di Chapter 1")
	hud._build()
	hud.open_inventory()
	hud.open_crafting()
	periksa(hud.current == ShipMenuHud.Tab.NONE, "kapal: TAS/MERAKIT tidak bisa dibuka saat terkunci")
	Kemajuan.buka_sementara()
	periksa(ShipMenuHud.fitur_terbuka(), "kapal: terbuka begitu Felix mengajari merakit (Bab 2)")
	Kemajuan.tutup_sementara()
	periksa(not ShipMenuHud.fitur_terbuka(), "kapal: mulai Bab 1 dari awal menutup lagi")
	Kemajuan.tandai_tamat(1)
	periksa(not ShipMenuHud.fitur_terbuka(), "kapal: Bab 1 tamat belum cukup")
	Kemajuan.tandai_tamat(2)
	periksa(ShipMenuHud.fitur_terbuka(), "kapal: Bab 2 tamat -> terbuka permanen")
	hud.player.free()
	hud.free()
	Kemajuan.reset()


func tes_baby() -> void:
	GameState.set_difficulty(GameState.Difficulty.NORMAL)
	periksa(GameState.player_damage(10) == 10, "Normal: damage tidak berubah")
	GameState.set_difficulty(GameState.Difficulty.BABY)
	periksa(GameState.is_baby(), "Baby Mode aktif")
	periksa(GameState.player_damage(10) == 4, "Baby: damage 10 -> 4 (%d)" % GameState.player_damage(10))
	periksa(GameState.player_damage(1) == 1, "Baby: damage minimal 1")
	periksa(GameState.player_damage(0) == 0, "Baby: damage 0 tetap 0")
	var a := ArenaPlayer.new()
	var hp0 := a.max_hp
	BabyMode.terapkan_hp(a)
	periksa(a.max_hp == int(round(hp0 * GameState.BABY_HP_MULT)), "Baby: HP Bara %d -> %d" % [hp0, a.max_hp])
	a.free()
	GameState.set_difficulty(GameState.Difficulty.NORMAL)
	var b := ArenaPlayer.new()
	var hp1 := b.max_hp
	BabyMode.terapkan_hp(b)
	periksa(b.max_hp == hp1, "Normal: HP Bara tidak berubah")
	b.free()


func tes_menu() -> void:
	var menu: Control = load("res://MainMenuAwal.tscn").instantiate()
	get_tree().root.add_child(menu)
	await get_tree().create_timer(1.0).timeout
	menu._intro_playing = false
	menu._phase = menu.Phase.IDLE
	menu._on_start_pressed()
	await get_tree().create_timer(0.8).timeout
	var c2: Button = menu.get_node("ModePanel/StoryButton/Chapter2Button")
	var c3: Button = menu.get_node("ModePanel/StoryButton/Chapter3Button")
	var c4: Button = menu.get_node("ModePanel/StoryButton/Chapter4Button")
	periksa(not menu._chapter1_button.disabled, "menu: Chapter 1 terbuka")
	periksa(c2.disabled and c3.disabled and c4.disabled, "menu: Chapter 2-4 terkunci di awal")
	periksa(menu._endless_button.disabled, "menu: COMBAT terkunci di awal")
	periksa(menu._crafting_button.disabled and menu._collection_button.disabled, "menu: CRAFTING & COLLECTION terkunci di awal")
	if _foto:
		await _jepret("kunci_awal")

	# Bab 1 & 2 tamat -> menu dibuka lagi.
	Kemajuan.tandai_tamat(1)
	Kemajuan.tandai_tamat(2)
	menu._segarkan_kunci()
	periksa(not c2.disabled and not c3.disabled, "menu: tamat Bab 2 -> Chapter 2 & 3 terbuka")
	periksa(c4.disabled, "menu: Chapter 4 masih terkunci")
	periksa(not menu._endless_button.disabled, "menu: COMBAT terbuka setelah Bab 2")
	periksa(not menu._crafting_button.disabled and not menu._collection_button.disabled, "menu: CRAFTING & COLLECTION terbuka setelah Bab 2")

	# Panel MULAI STORY.
	menu._choose_mode(true)
	await get_tree().create_timer(0.5).timeout
	var p: PanelCerita = menu._panel_cerita
	periksa(p != null and p.visible, "menu: kartu STORY membuka panel MULAI STORY")
	if p != null:
		periksa(p._btn_diff.size() == 2, "panel: ada pilihan NORMAL MODE & BABY MODE")
		periksa(p._btn_diff[0].text == "NORMAL MODE" and p._btn_diff[1].text == "BABY MODE", "panel: teks tombol kesulitan")
		periksa(p._btn_bab.has(1) and p._btn_bab.has(4), "panel: tombol Bab 1-4 ada")
		periksa(not p._btn_bab.has(0), "panel: tanpa simpanan tidak ada tombol LANJUT")
		p._pilih_bab(4)
		periksa(p._bab == 1, "panel: Bab 4 terkunci tidak bisa dipilih")
		p._pilih_bab(3)
		periksa(p._bab == 3, "panel: Bab 3 terbuka bisa dipilih")
		p._pilih_diff(GameState.Difficulty.BABY)
		if _foto:
			await _jepret("panel_cerita")
		var hasil := []
		p.dipilih.connect(func(b: int, l: bool, d: int) -> void: hasil.assign([b, l, d]))
		p._mulai()
		periksa(hasil == [3, false, GameState.Difficulty.BABY], "panel: MULAI mengirim (bab 3, baru, Baby)")
	menu.queue_free()
	await get_tree().process_frame


func tes_alur_tamat() -> void:
	# Bab*.lanjut(TAMAT) harus mencatat kemajuan. Pakai pengganti scene supaya
	# SceneManager tidak benar-benar pindah.
	Kemajuan.reset()
	for n in [1, 2, 3, 4]:
		Kemajuan.tandai_tamat(n)
		periksa(Kemajuan.bab_tamat(n), "tandai_tamat(%d) tercatat" % n)
	Kemajuan.reset()
	# Kode Bab*.lanjut memanggil Kemajuan.tandai_tamat(BAB): cek teksnya.
	for f in ["res://Chapter/Chapter1/Bab1.gd", "res://Chapter/Chapter2/Bab2.gd",
			"res://Chapter/Chapter3/Bab3.gd", "res://kimmy-estes-otw-itb chapter 4/Bab4.gd"]:
		var isi := FileAccess.get_file_as_string(f)
		periksa(isi.contains("Kemajuan.tandai_tamat(BAB)"), "%s mencatat kemajuan saat tamat" % f.get_file())


func _jepret(nama: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path(FOTO_DIR + "kemajuan_" + nama + ".png"))
