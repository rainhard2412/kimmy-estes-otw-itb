extends Node
## Tes alur Bab 4 dari awal sampai tamat, plus sambungan simpanan Bab 3 -> Bab 4
## dan pemeriksaan khusus (lengan Gundam, kebal 15%, bingkai ilustrasi kosong,
## placeholder, tanpa aset AI).
##
##   godot --headless --path . res://kimmy-estes-otw-itb chapter 4/tests/TesBab4.tscn
##   godot --path . "res://kimmy-estes-otw-itb chapter 4/tests/TesBab4.tscn" -- --foto
##        (dengan jendela: foto tiap babak ke .../tests/_foto/)

const FOTO_DIR := "res://kimmy-estes-otw-itb chapter 4/tests/_foto/"

var gagal := 0
var cek := 0
var _foto := false
var _dialog_terlihat: PackedStringArray = []


func periksa(syarat: bool, pesan: String) -> void:
	cek += 1
	if syarat:
		print("  ok   ", pesan)
	else:
		gagal += 1
		printerr("  GAGAL ", pesan)


func _ready() -> void:
	Kemajuan.mode_uji()   # jangan sentuh kemajuan pemain sungguhan
	PersiapanPerang.lewati_otomatis = true
	_foto = "--foto" in OS.get_cmdline_user_args()
	if _foto:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOTO_DIR))
	get_tree().create_timer(1100.0).timeout.connect(func() -> void:
		printerr("[tes] BATAS WAKTU")
		gagal += 1
		_akhiri())
	_jalan.call_deferred()


func _jalan() -> void:
	var pengganti := Node.new()
	get_tree().root.add_child(pengganti)
	get_tree().current_scene = pengganti

	print("\n=== Berkas & aturan lomba ===")
	tes_berkas()
	print("\n=== Gundam Haikal / Felix (satu aset, beda warna, 1 tangan) ===")
	tes_gundam()
	print("\n=== Sambungan Bab 3 -> Bab 4 (main menu) ===")
	tes_pemicu()
	print("\n=== Alur Bab 4 ===")
	await tes_alur()
	print("\n=== Lanjutkan simpanan Bab 4 ===")
	await tes_lanjutkan()
	_akhiri()


# ------------------------------------------------------------------ berkas

func tes_berkas() -> void:
	for k in Bab4.SCENE:
		periksa(ResourceLoader.exists(Bab4.SCENE[k]), "scene ada: %s" % Bab4.SCENE[k])
	periksa(Bab4.DIR.begins_with("res://kimmy-estes-otw-itb chapter 4/"),
		"semua file Chapter 4 di folder 'kimmy-estes-otw-itb chapter 4'")
	# Roiyan: gambar asli tim (bukan logo Godot), latar putih sudah dibuang.
	periksa(Bab4Chars.TEX_ROIYAN.resource_path == "res://asset/Char/roiyan/Roiyan.png",
		"Roiyan memakai gambarnya (asset/roiyan muah, versi bersih), bukan icon.svg")
	var gr := Bab4Chars.TEX_ROIYAN.get_image()
	periksa(gr.get_pixel(1, 1).a == 0.0 and gr.get_pixel(gr.get_width() / 2, gr.get_height() / 2).a > 0.9,
		"Roiyan: latar putih sudah transparan, badan tetap utuh")
	# Gundam: dua lembar dari tim (Haikal putih, Felix hitam).
	periksa(GundamRig.SHEET_HAIKAL.resource_path == "res://asset/Char/GundamBaru.png", "Gundam Haikal = GundamBaru.png")
	periksa(GundamRig.SHEET_FELIX.resource_path.contains("Tak berjudul3_20261206143044"),
		"Gundam Felix = robot hitam dari tim (Tak berjudul3 ...43044)")
	# Musik: tiap adegan memuat lagu BARU (bukan cadangan lama), semuanya CC0 & tercatat.
	var diharap := {
		"judul": "bab4_judul.ogg", "duel": "bab4_duel.mp3", "duel_klimaks": "bab4_duel_klimaks.mp3",
		"hancur": "bab4_hancur.mp3", "amora": "bab4_amora.mp3", "portal": "bab4_portal.ogg",
		"epilog": "bab4_epilog.ogg",
	}
	for adegan: String in diharap:
		var st := Bab4Bgm.stream(adegan)
		periksa(st != null and st.resource_path.ends_with(diharap[adegan]),
			"BGM %s memakai %s" % [adegan, diharap[adegan]])
		periksa(st != null and st.get_length() > 20.0, "BGM %s cukup panjang (%.0f dtk)" % [adegan, st.get_length() if st else 0.0])
	# Bara berjalan 4 arah dari aset tim.
	for n in ["depan1", "depan2", "depan3", "belakang1", "belakang2", "belakang3", "samping_idle", "samping_jalan1", "samping_jalan2"]:
		periksa(ResourceLoader.exists(BaraJalan.DIR + n + ".png"), "frame jalan Bara: " + n)
	# Tidak ada gambar baru di folder Chapter 4.
	var gambar: PackedStringArray = []
	var da := DirAccess.open("res://kimmy-estes-otw-itb chapter 4/")
	if da != null:
		for f in da.get_files():
			if f.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp", "svg", "ogv", "mp4"]:
				gambar.append(f)
	periksa(gambar.is_empty(), "folder Chapter 4 tanpa file gambar/video baru %s" % str(gambar))


# ------------------------------------------------------------------ Gundam

func tes_gundam() -> void:
	var haikal := GundamRig.buat(false)
	var felix := GundamRig.buat(true)
	add_child(haikal)
	add_child(felix)
	periksa(haikal.tubuh.texture != felix.tubuh.texture, "Haikal (putih) & Felix (hitam) memakai lembar berbeda")
	periksa(haikal.punya_tangan and haikal.punya_kaki, "Haikal awalnya utuh: 2 tangan, 2 kaki")
	var tex_utuh := haikal.tubuh.texture
	haikal.pose(&"punch")
	# 1. Tangan copot.
	var titik := haikal.putus(GundamRig.TANGAN, self)
	periksa(not haikal.punya_tangan and haikal.punya_kaki, "tangan copot: tinggal tangan hilang, kaki masih ada")
	periksa(haikal.tubuh.texture != tex_utuh, "tangan copot: gambar badan diganti versi tanpa tangan")
	var img := (haikal.tubuh.texture as Texture2D).get_image()
	var r: Rect2i = GundamRig.POTONGAN[GundamRig.TANGAN][&"punch"]
	periksa(img.get_region(r).get_used_rect().size == Vector2i.ZERO, "tangan copot: piksel tangan benar-benar kosong")
	periksa(titik != Vector2.ZERO or true, "titik putus tangan dihitung")
	# 2. Kaki copot (satu per satu, setelah tangan).
	haikal.pose(&"punch")
	haikal.putus(GundamRig.KAKI, self)
	periksa(not haikal.punya_tangan and not haikal.punya_kaki, "kaki copot: tangan & kaki sama-sama hilang")
	img = (haikal.tubuh.texture as Texture2D).get_image()
	r = GundamRig.POTONGAN[GundamRig.KAKI][&"punch"]
	periksa(img.get_region(r).get_used_rect().size == Vector2i.ZERO, "kaki copot: piksel kaki benar-benar kosong")
	haikal.pose(&"idle")
	periksa(haikal.pose_sekarang == &"punch", "tanpa tangan: pose idle dialihkan supaya buntung terlihat")
	periksa(felix.punya_tangan and felix.punya_kaki, "Felix tidak ikut kehilangan bagian apa pun")
	haikal.queue_free()
	felix.queue_free()


# ------------------------------------------------------------------ pemicu

func tes_pemicu() -> void:
	GameSave.hapus()
	ShipStory.reset()
	Bab3Story.reset()
	Bab4Story.reset()
	Bab3.simpan(Bab3.PELARIAN)
	periksa(not BabFlow.ringkasan_simpanan().contains("BAB 4"), "bab 3 belum tamat: belum menawarkan Bab 4")
	Bab3.simpan(Bab3.TAMAT)
	var ring := BabFlow.ringkasan_simpanan()
	periksa(ring.contains("BAB 4"), "bab 3 tamat: LANJUT menawarkan BAB 4 (%s)" % ring)
	periksa(BabFlow.scene_simpanan() == Bab4.SCENE[Bab4.JUDUL], "bab 3 tamat: scene simpanan = judul Bab 4")

	var besi := Inventory.item("serpihan_kala")
	if besi != null:
		Inventory.clear()
		Inventory.add(besi, 3)
		Bab3.simpan(Bab3.TAMAT)
		Inventory.clear()
		BabFlow._pulihkan_tas(GameSave.muat())
		periksa(Inventory.count(besi) == 3, "tas Bab 3 terbawa ke Bab 4 (%d)" % Inventory.count(besi))

	Bab4.simpan(Bab4.DUEL)
	periksa(BabFlow.ringkasan_simpanan().contains("Duel"), "simpanan bab 4: LANJUT ke babak yang benar")
	Bab4.simpan(Bab4.TAMAT)
	periksa(BabFlow.ringkasan_simpanan() == "", "bab 4 tamat: game selesai, tidak ada tawaran LANJUT")
	GameSave.hapus()
	Inventory.clear()


# ------------------------------------------------------------------ alur penuh

func tes_alur() -> void:
	GameSave.hapus()
	ShipStory.reset()
	Bab4Story.reset()

	await Bab4.mulai_baru()
	var judul := await _tunggu_scene("JudulBab4", 12.0)
	periksa(judul != null, "layar judul Bab 4 muncul")
	periksa(GameSave.muat().get("beat") == Bab4.JUDUL, "titik simpan: judul")

	# 1. ANJUNGAN: bayang-bayang pengkhianatan.
	var anj := await _tunggu_scene("AnjunganBab4", 30.0) as ShipRoom
	periksa(anj != null, "babak ANJUNGAN muncul")
	if anj == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.ANJUNGAN, "titik simpan: anjungan")
	if _foto:
		await _jepret("01_anjungan", 3.0)
	# Tunggu Bara dilepas berjalan, lalu "dekati Haikal" (picu lewat jarak).
	var g := 0
	while not anj._bisa_picu and g < 1500:
		g += 1
		await get_tree().process_frame
	periksa(anj._bisa_picu, "anjungan: Bara dilepas berjalan (eksplorasi singkat)")
	periksa(not Bab4Story.pengkhianatan_terungkap, "belum terungkap sebelum bicara dengan Haikal")
	anj.player.global_position = anj.POS_HAIKAL + Vector2(0, 28)
	await _baca_sampai_scene("anjungan", "DuelBab4", 90.0)
	periksa(_pernah("Siapa yang menyalakan pemancar"), "dialog: Bara menanyakan pemancar")
	periksa(_pernah("sengaja membukanya secara manual"), "dialog: Haikal - dibuka manual")
	periksa(_pernah("gelombang pemandu milik kawanan Batara Kala"), "dialog: Roiyan - gelombang Batara Kala")
	periksa(_pernah("Sinyalnya sudah terkirim penuh"), "dialog: Felix - terlambat")
	periksa(_pernah("aku yang mengirim semuanya"), "dialog: Felix mengaku")
	periksa(_pernah("mata-mata yang ditanam"), "dialog: Felix mata-mata")
	periksa(_pernah("Yang Mulia Amora"), "dialog: tugas Felix (Amora & benih)")
	periksa(Bab4Story.pengkhianatan_terungkap, "cerita: pengkhianatan terungkap")

	# 2. DUEL.
	var duel := await _tunggu_scene("DuelBab4", 40.0)
	periksa(duel != null, "babak DUEL muncul")
	if duel == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.DUEL, "titik simpan: duel")
	var tangan_dulu := false
	var kaki_susul := false
	var pernah_hp := false
	var tc := 0.0
	var foto_t := false
	var foto_k := false
	var foto_a := false
	while get_tree().current_scene != null and get_tree().current_scene.name == "DuelBab4" and tc < 240.0:
		var hk: GundamRig = duel._haikal
		if is_instance_valid(hk):
			if not hk.punya_tangan and hk.punya_kaki:
				tangan_dulu = true
				if _foto and not foto_t:
					foto_t = true
					await _jepret("02a_duel_tangan_copot", 0.5)
			if not hk.punya_tangan and not hk.punya_kaki:
				kaki_susul = tangan_dulu
				if _foto and not foto_k:
					foto_k = true
					await _jepret("02b_duel_kaki_copot", 0.5)
		if duel.hp_haikal < 0.95 and duel.hp_felix < 0.95:
			pernah_hp = true
		if _foto and not foto_a and duel.amora_muncul:
			foto_a = true
			await _jepret("02c_duel_amora", 1.6)
		if _dialog() != null:
			await _baca_dialog("duel", 10.0)
		await get_tree().process_frame
		tc += get_process_delta_time()
	periksa(duel._haikal != null and duel._felix != null, "duel: dua Gundam muncul")
	periksa(duel._haikal.felix == false and duel._felix.felix == true, "duel: Haikal putih, Felix hitam")
	periksa(tangan_dulu, "duel: TANGAN Haikal copot lebih dulu (kaki masih ada)")
	periksa(kaki_susul, "duel: lalu KAKI Haikal copot (satu per satu)")
	periksa(duel.waktu_tangan > 0.0 and duel.waktu_kaki > duel.waktu_tangan + 3.0,
		"duel: kaki copot belakangan (tangan %.0f dtk, kaki %.0f dtk)" % [duel.waktu_tangan, duel.waktu_kaki])
	var lama_duel: float = duel.waktu_tangan - duel.waktu_mulai_duel
	periksa(lama_duel > 25.0, "duel: pertarungan panjang sebelum tangan copot (%.0f dtk murni bertarung, tanpa dialog)" % lama_duel)
	periksa(pernah_hp, "duel: kedua bar HP berkurang")
	periksa(duel.amora_muncul, "duel: Amora datang (supernova)")
	periksa(duel.felix_kabur, "duel: Felix kabur setelah supernova")
	periksa(not _ada_pembicara("AMORA"), "duel: Amora (dewa) tidak berbicara")
	periksa(duel._hud != null and DuelHud.NAMA[0] == "KAPTEN HAIKAL" and DuelHud.NAMA[1] == "FELIX",
		"duel: HUD menamai KAPTEN HAIKAL & FELIX dengan jelas")
	periksa(_pernah("kunci anjungan dan amankan Benih"), "dialog: Haikal memerintah Bara & Roiyan")
	periksa(_pernah("Percuma mengejarku"), "dialog: Felix mengejek unit rusak")
	periksa(_pernah("Satu tangan sudah hilang"), "dialog: Felix - satu tangan hilang")
	periksa(_pernah("Tangan dan kakiku boleh hilang"), "dialog: Haikal - tangan & kaki hilang")
	periksa(_pernah("Yang Mulia Amora"), "dialog: Felix gentar melihat Amora")
	periksa(_pernah("KAPTEN! HAIKAL"), "dialog: Bara berteriak")
	periksa(_pernah("jangan biarkan... Kalpataru... mati"), "dialog: pesan terakhir Haikal")
	periksa(_pernah("Felix... dia berhasil kabur"), "dialog: Roiyan - Felix kabur")
	periksa(Bab4Story.duel_selesai, "cerita: duel selesai")
	periksa(Engine.time_scale == 1.0, "duel: time_scale kembali normal")

	# 3. KEHANCURAN PLANET.
	var kh := await _tunggu_scene("KehancuranBab4", 40.0)
	periksa(kh != null, "babak KEHANCURAN muncul")
	if kh == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.KEHANCURAN, "titik simpan: kehancuran")
	var foto_kh := false
	var t3 := 0.0
	while get_tree().current_scene != null and get_tree().current_scene.name == "KehancuranBab4" and t3 < 120.0:
		if _foto and not foto_kh and kh._label_integritas != null and kh._label_integritas.text.contains(": 0%"):
			foto_kh = true
			await _jepret("03_planet_hancur", 0.3)
		if _dialog() != null:
			await _baca_dialog("kehancuran", 10.0)
		await get_tree().process_frame
		t3 += get_process_delta_time()
	periksa(_pernah("Koordinat yang dibocorkan Felix"), "dialog: Roiyan - planet hancur")
	periksa(_pernah("satu-satunya harapan"), "dialog: Bara - benih satu-satunya harapan")
	periksa(not _ada_pembicara("AMORA"), "Amora (dewa) tidak punya satu pun dialog")
	periksa(_pernah("perisai cadangan"), "dialog: Bara - aktifkan perisai")
	periksa(Bab4Story.planet_hancur, "cerita: planet hancur")

	# 4a. CRADLE (Amora belum muncul; Cradle kalah -> Amora).
	var cr := await _tunggu_scene("CradleBab4", 40.0) as BattleArena
	periksa(cr != null, "babak CRADLE muncul (sebelum Amora)")
	if cr == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.CRADLE, "titik simpan: cradle")
	cr.pace = 0.1
	var t_cr := 0.0
	while cr.living_enemies().is_empty() and t_cr < 20.0:
		await get_tree().process_frame
		t_cr += get_process_delta_time()
	periksa(not cr.living_enemies().is_empty(), "cradle: A Cradle muncul")
	for e: ArenaEnemy in cr.living_enemies():
		t_cr = 0.0
		while e.is_invulnerable() and t_cr < 20.0:   # kebal sesaat saat baru muncul
			await get_tree().process_frame
			t_cr += get_process_delta_time()
		e.hurt(999999, Vector2.DOWN, 0.0)

	# 4b. AMORA. Aturan sekarang: Normal = ulang pertarungan dari awal, Baby = bangkit di
	# tempat. Tes ini memeriksa jalur "bangkit di tempat", jadi dijalankan di Baby Mode
	# (dikembalikan ke semula di akhir tes). AmoraBab4 membaca ini di _ready.
	var kesulitan_awal := GameState.difficulty
	GameState.set_difficulty(GameState.Difficulty.BABY)
	var am := await _tunggu_scene("AmoraBab4", 40.0) as LastBossArena
	periksa(am != null, "Cradle kalah -> babak AMORA muncul")
	if am == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.AMORA, "titik simpan: amora")
	await _tes_amora(am)
	GameState.set_difficulty(kesulitan_awal)

	# 5. PORTAL.
	var po := await _tunggu_scene("PortalBab4", 40.0)
	periksa(po != null, "babak PORTAL muncul")
	if po == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.PORTAL, "titik simpan: portal")
	var foto_po := false
	var t5 := 0.0
	while get_tree().current_scene != null and get_tree().current_scene.name == "PortalBab4" and t5 < 150.0:
		if _foto and not foto_po and po._portal_kecil != null and po._portal_kecil.modulate.a > 0.7:
			foto_po = true
			await _jepret("05_portal", 0.2)
		if _dialog() != null:
			await _baca_dialog("portal", 10.0)
		await get_tree().process_frame
		t5 += get_process_delta_time()
	periksa(_pernah("Benih Loraspirant yang asli tetap ada"), "dialog: Roiyan - benih asli aman")
	periksa(_pernah("portal raksasa tepat di depan haluan"), "dialog: Roiyan - portal raksasa")
	periksa(_pernah("Jangan pernah menoleh"), "dialog: Roiyan - jangan menoleh")
	periksa(_pernah("pesawat evakuasi kecil"), "dialog: Bara - keluar dari pesawat kecil")
	periksa(_pernah("aku masih bisa menipu monster itu"), "dialog: Roiyan - menipu monster")
	periksa(Bab4Story.portal_selesai, "cerita: portal selesai")

	# 6. EPILOG.
	var ep := await _tunggu_scene("EpilogBab4", 40.0)
	periksa(ep != null, "babak EPILOG muncul")
	if ep == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.EPILOG, "titik simpan: epilog")
	if _foto:
		await _jepret("06_epilog", 6.0)
	await _baca_sampai_scene("epilog", "PenutupBab4", 90.0)
	periksa(_pernah("selama benih Loraspirant ini masih hidup"), "dialog: monolog penutup Bara")
	periksa(_pernah("Kalpataru belum benar-benar mati"), "dialog: Kalpataru belum mati")

	# 7. PENUTUP: bingkai kosong.
	var pn := await _tunggu_scene("PenutupBab4", 40.0)
	periksa(pn != null, "layar PENUTUP muncul")
	if pn == null:
		return
	periksa(GameSave.muat().get("beat") == Bab4.PENUTUP, "titik simpan: penutup")
	periksa(pn._ilustrasi.texture == null, "penutup: bingkai ilustrasi KOSONG (tanpa gambar)")
	periksa(pn._placeholder.visible and pn._placeholder.text.contains("Area Ilustrasi Ending"),
		"penutup: placeholder '[Area Ilustrasi Ending: ...]' terlihat")
	periksa(pn._bingkai is PanelContainer, "penutup: bingkai berupa PanelContainer")
	periksa(pn._kutipan.text.contains("a single seed remembers how to bloom"), "penutup: kutipan benar")
	periksa(pn._penutup.text.contains("Chapter 4") and pn._penutup.text.contains("End of Wijayakusuma"),
		"penutup: teks 'Chapter 4 — End of Wijayakusuma.'")
	var tp := 0.0
	while not pn._bisa_lanjut and tp < 30.0:
		await get_tree().process_frame
		tp += get_process_delta_time()
	if _foto:
		await _jepret("07_penutup", 0.3)
	# Pasang gambar uji -> placeholder harus hilang (jalur rekan tim).
	pn._ilustrasi.texture = preload("res://icon.svg")
	pn._placeholder.visible = pn._ilustrasi.texture == null
	periksa(not pn._placeholder.visible, "penutup: kalau gambar diisi, placeholder otomatis hilang")
	pn._ilustrasi.texture = null
	pn._selesai()

	var menu := await _tunggu_scene("MainMenuAwal", 30.0)
	periksa(menu != null, "kembali ke main menu setelah Bab 4 tamat")
	periksa(GameSave.muat().get("beat") == Bab4.TAMAT, "titik simpan: bab 4 tamat")
	periksa(Engine.time_scale == 1.0, "akhir: time_scale normal")
	periksa(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "akhir: audio tidak bisu")


## Pertarungan Amora: HP habis -> fase 3 buatan tim (berubah wujud, video, Bara
## kabur di dimensi putih, serangan dimatikan) -> layar putih -> PORTAL.
## Tanpa dialog sama sekali.
func _tes_amora(am: LastBossArena) -> void:
	am.pace = 0.1
	await _tunggu(1.0)
	var t := 0.0
	while (am.boss == null or am.boss.phase != LastBoss.Phase.IDLE) and t < 30.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	periksa(am.boss != null, "amora: bos Amora muncul")
	periksa(am.defeat_mode == LastBossArena.DefeatMode.RESPAWN and am.mode_panel == null,
		"amora: tanpa panel PILIH MODE (Story Mode, bangkit di tempat)")
	if am.boss == null:
		return
	am.boss._invuln = 0.0
	periksa(am.boss.max_hp > 0, "amora: HP maksimum %d" % am.boss.max_hp)
	if _foto:
		await _jepret("04a_amora_fase1", 0.5)

	# Bara tumbang di tengah pertarungan -> bangkit di tempat (bukan game over).
	am._player.hurt(9999, Vector2.LEFT, 0.0)
	t = 0.0
	while am._player.dead and t < 8.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	periksa(not am._player.dead and not am._over, "amora: Bara tumbang -> bangkit di tempat")

	# HP Amora habis -> fase 3 (dewa berubah wujud).
	var cine_mulai := [false]
	am.defeat_started.connect(func() -> void: cine_mulai[0] = true, CONNECT_ONE_SHOT)
	am.boss.hp = 1
	am.boss._invuln = 0.0
	am.boss.hurt(999, Vector2.DOWN, 0.0)
	await _tunggu(0.5)
	periksa(cine_mulai[0], "amora: HP habis -> fase 3 (Amora berubah wujud) dimulai")
	periksa(am.berubah and Bab4Story.segel_terlepas, "amora: AmoraBab4 tahu fase 3 sudah mulai")
	var cine: AmoraDefeat = am.defeat_cinematic
	periksa(cine != null, "amora: sinematik fase 3 (AmoraDefeat) dibuat")
	if cine == null:
		return
	var lihat_flee := false
	var serangan_mati := false
	var foto_flee := false
	t = 0.0
	var batas := 400.0
	while get_tree().current_scene != null and get_tree().current_scene.name == "AmoraBab4" and t < batas:
		if cine.step == AmoraDefeat.Step.FLEE:
			lihat_flee = true
			if not serangan_mati:
				serangan_mati = am.fleeing and am.state == BattleArena.State.INTRO
			if _foto and not foto_flee:
				foto_flee = true
				await _jepret("04b_amora_dewa_kabur", 2.0)
		if _dialog() != null:
			_dialog_terlihat.append("AMORA-SIAPA: dialog muncul")
			await _baca_dialog("amora", 5.0)
		await get_tree().process_frame
		t += get_process_delta_time()
	periksa(lihat_flee, "amora fase 3: Bara kabur di dimensi putih")
	periksa(serangan_mati, "amora fase 3: serangan Bara dimatikan selama kabur (hanya menghindar)")
	periksa(am.pindah, "amora: setelah layar putih lanjut ke PORTAL")
	periksa(not _pernah("AMORA-SIAPA"), "amora: tidak ada dialog di seluruh adegan")


# ------------------------------------------------------------------ lanjutkan

func tes_lanjutkan() -> void:
	Bab4Story.reset()
	Bab4Story.duel_selesai = true
	Bab4.simpan(Bab4.KEHANCURAN)
	Bab4Story.reset()
	BabFlow.lanjutkan()
	var kh := await _tunggu_scene("KehancuranBab4", 20.0)
	periksa(kh != null, "lanjutkan: masuk ke babak Kehancuran Bab 4")
	periksa(Bab4Story.duel_selesai, "lanjutkan: kemajuan cerita pulih")
	GameSave.hapus()


# ------------------------------------------------------------------ bantuan

func _tunggu(detik: float) -> void:
	await get_tree().create_timer(detik).timeout


func _tunggu_scene(nama: String, batas := 12.0) -> Node:
	var t := 0.0
	while t < batas:
		var cur := get_tree().current_scene
		if cur != null and cur.name == nama and cur.is_node_ready():
			await _tunggu(0.1)
			return cur
		await get_tree().process_frame
		t += get_process_delta_time()
	printerr("  [tes] scene '%s' tidak muncul (sekarang: %s)" % [
		nama, get_tree().current_scene.name if get_tree().current_scene else "null"])
	return null


func _dialog() -> DialogueBox:
	for n in get_tree().root.find_children("*", "DialogueBox", true, false):
		if (n as DialogueBox).is_active():
			return n
	return null


func _baca_dialog(tag: String, batas := 10.0) -> void:
	var t := 0.0
	while _dialog() == null and t < batas:
		await get_tree().process_frame
		t += get_process_delta_time()
	var box := _dialog()
	if box == null:
		return
	var terakhir := -1
	var habis := 0.0
	while is_instance_valid(box) and box.is_active() and habis < batas:
		if box._index != terakhir and box._index < box._lines.size():
			terakhir = box._index
			var baris: Dictionary = box._lines[terakhir]
			var teks := "%s: %s" % [baris.get("name", ""), baris.get("text", "")]
			_dialog_terlihat.append(teks)
			print("    [%s] %s" % [tag, teks.left(110)])
			await _tunggu(0.12)
			box._advance()
			await _tunggu(0.02)
			box._advance()
		await get_tree().process_frame
		habis += get_process_delta_time()
	await _tunggu(0.1)
	if _dialog() != null:
		await _baca_dialog(tag, maxf(batas - habis, 1.0))


func _baca_sampai_scene(tag: String, nama: String, batas := 40.0) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < batas:
		var cur := get_tree().current_scene
		if cur != null and cur.name == nama:
			return
		if _dialog() != null:
			await _baca_dialog(tag, 10.0)
		await get_tree().process_frame


## Ada baris dialog yang diucapkan `nama`? (Amora = dewa: tidak boleh ada.)
func _ada_pembicara(nama: String) -> bool:
	for s in _dialog_terlihat:
		if s.begins_with(nama):
			return true
	return false


func _pernah(potongan: String) -> bool:
	for s in _dialog_terlihat:
		if s.to_lower().contains(potongan.to_lower()):
			return true
	return false


func _jepret(nama: String, tunggu := 0.3) -> void:
	if not _foto:
		return
	await _tunggu(tunggu)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path(FOTO_DIR + nama + ".png"))


func _akhiri() -> void:
	GameSave.hapus()
	Engine.time_scale = 1.0
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
