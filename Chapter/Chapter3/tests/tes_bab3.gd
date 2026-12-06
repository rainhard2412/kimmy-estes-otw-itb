extends Node
## Tes alur Bab 3 dari awal sampai tamat, plus sambungan simpanan Bab 2 -> Bab 3.
##
##   godot --headless --path . res://Chapter/Chapter3/tests/TesBab3.tscn
##   godot --path . res://Chapter/Chapter3/tests/TesBab3.tscn -- --foto
##        (dengan jendela: foto layar tiap babak ke Chapter/Chapter3/tests/_foto/)
##
## Dialog dimajukan otomatis, pertarungan & pengejaran dipercepat. Yang
## diperiksa: tiap babak muncul berurutan, dialog naskah tampil, titik simpan
## tertulis di babak yang benar, Bab 2 tamat menawarkan Bab 3 di main menu,
## dan tidak ada babak yang macet.

const FOTO_DIR := "res://Chapter/Chapter3/tests/_foto/"

var gagal := 0
var cek := 0
var _foto := false
var _n := 0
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
	get_tree().create_timer(420.0).timeout.connect(func() -> void:
		printerr("[tes] BATAS WAKTU")
		gagal += 1
		_akhiri())
	_jalan.call_deferred()


func _jalan() -> void:
	var pengganti := Node.new()
	get_tree().root.add_child(pengganti)
	get_tree().current_scene = pengganti

	print("\n=== Sambungan Bab 2 -> Bab 3 (main menu) ===")
	await tes_pemicu_bab3()

	print("\n=== Alur Bab 3 ===")
	await tes_alur()

	print("\n=== Lanjutkan simpanan Bab 3 ===")
	await tes_lanjutkan()

	_akhiri()


# ------------------------------------------------------------------ pemicu Bab 3

## Simpanan "bab 2 tamat" harus menawarkan LANJUT ke Bab 3 di main menu.
func tes_pemicu_bab3() -> void:
	GameSave.hapus()
	ShipStory.reset()
	Bab2Story.reset()
	Bab3Story.reset()
	periksa(BabFlow.ringkasan_simpanan() == "", "tanpa simpanan: tidak ada tawaran LANJUT")

	# Bab 2 di tengah jalan: masih Bab 2.
	Bab2.simpan(Bab2.LORONG)
	periksa(BabFlow.ringkasan_simpanan().contains("BAB 2"), "simpanan bab 2: LANJUT ke Bab 2")

	# Bab 2 TAMAT: inilah pemicu Bab 3.
	Bab2.simpan(Bab2.TAMAT)
	var ring := BabFlow.ringkasan_simpanan()
	periksa(ring.contains("BAB 3"), "bab 2 tamat: LANJUT menawarkan BAB 3 (%s)" % ring)
	periksa(BabFlow.scene_simpanan() == Bab3.SCENE[Bab3.JUDUL],
		"bab 2 tamat: scene simpanan = layar judul Bab 3")

	# Tas Bara dari Bab 2 harus terbawa ke Bab 3.
	var besi := Inventory.item("serpihan_kala")
	if besi != null:
		Inventory.clear()
		Inventory.add(besi, 4)
		Bab2.simpan(Bab2.TAMAT)
		Inventory.clear()
		BabFlow._pulihkan_tas(GameSave.muat())
		periksa(Inventory.count(besi) == 4, "tas Bab 2 terbawa ke Bab 3 (%d)" % Inventory.count(besi))

	GameSave.hapus()
	Inventory.clear()


# ------------------------------------------------------------------ alur penuh

func tes_alur() -> void:
	GameSave.hapus()
	ShipStory.reset()
	Bab3Story.reset()

	# Mulai dari layar judul (seperti pemain menekan LANJUT dari Bab 2 tamat).
	await Bab3.mulai_baru()
	var judul := await _tunggu_scene("JudulBab3", 12.0)
	periksa(judul != null, "layar judul Bab 3 muncul")
	periksa(GameSave.muat().get("beat") == Bab3.JUDUL, "titik simpan: judul")

	# 1-2. ANJUNGAN: Roiyan keluar, menitipkan benih.
	var anjungan := await _tunggu_scene("AnjunganBab3", 30.0)
	periksa(anjungan != null, "babak ANJUNGAN muncul")
	periksa(GameSave.muat().get("beat") == Bab3.ANJUNGAN, "titik simpan: anjungan")
	if _foto:
		await _jepret("01_anjungan", 1.5)
	# Adegan 1 & 2 punya beberapa kotak dialog dengan animasi di antaranya,
	# jadi dibaca terus sampai babak berikutnya (PELARIAN) terbuka.
	await _baca_sampai_scene("anjungan", "PelarianBab3", 90.0)
	periksa(_pernah("SIAPA ITU"), "dialog: Haikal membentak")
	periksa(_pernah("aku Roiyan") or _pernah("kru ke-5"), "dialog: Roiyan memperkenalkan diri")
	periksa(_pernah("benih terakhir Kalpataru"), "dialog: Roiyan menitipkan benih")
	periksa(_pernah("aku titip benih ini ke kamu"), "dialog: titip benih ke Bara")
	periksa(Bab3Story.benih_dititipkan, "cerita: benih sudah dititipkan")

	# 3. PELARIAN: pengejaran di sabuk asteroid (dipercepat).
	var pelarian := await _tunggu_scene("PelarianBab3", 40.0) as Node2D
	periksa(pelarian != null, "babak PELARIAN muncul")
	if pelarian == null:
		return
	periksa(GameSave.muat().get("beat") == Bab3.PELARIAN, "titik simpan: pelarian")
	await _baca_dialog("pelarian_awal", 20.0)
	periksa(_pernah("pegang kemudi") or _pernah("Batara Kala nempel"), "dialog: pengarahan kemudi")
	# Tunggu sampai gameplay jalan, lalu pangkas waktunya biar cepat lolos.
	var g := 0
	while not pelarian.sedang_jalan() and g < 300:
		g += 1
		await get_tree().process_frame
	periksa(pelarian.sedang_jalan(), "pelarian: gameplay jalan")
	periksa(pelarian.lambung() > 0.0, "pelarian: lambung mulai penuh")
	if _foto:
		await _jepret("02_pelarian", 1.0)
	pelarian.sisakan_waktu(1.0)   # langsung lolos
	# Dialog penutup pelarian lalu pindah ke BOS.
	await _baca_sampai_scene("pelarian_akhir", "BosBab3", 30.0)
	periksa(_pernah("sektor berikutnya") or _pernah("Batara Kala masih"), "dialog: lolos pengejaran")

	# 4. BOS: tekad Bara + pertarungan (fase 1 saja).
	var bos := await _tunggu_scene("BosBab3", 40.0) as BossArena
	periksa(bos != null, "babak BOS muncul")
	if bos == null:
		return
	periksa(GameSave.muat().get("beat") == Bab3.BOS, "titik simpan: bos")
	periksa(not bos.phase2_enabled, "bos: fase 2 DIMATIKAN (bos 2 belum ada)")
	bos.pace = 0.08
	bos.invincible = true
	# Pembuka 4A punya beberapa kotak dialog diselingi animasi (mesin meledak,
	# benih diamankan, WAHANA meluncur): baca terus sampai bos benar-benar
	# bertarung.
	var t0 := Time.get_ticks_msec()
	while (bos.boss == null or bos.boss.phase != BossHead.Phase.FIGHT) \
			and (Time.get_ticks_msec() - t0) < 60000:
		if _dialog() != null:
			await _baca_dialog("bos_pembuka", 10.0)
		await get_tree().physics_frame
	periksa(_pernah("izinkan aku berkorban"), "dialog: Bara minta berkorban")
	periksa(_pernah("Jangan, Bara"), "dialog: Haikal melarang")
	periksa(bos.boss != null, "bos: Batara Kala muncul & bertarung")
	if _foto:
		await _jepret("03_bos", 1.0)
	if bos.boss != null:
		bos.boss.guard_angle = NAN
		bos.boss._invuln = 0.0
		# Turunkan HP persis di bawah ambang 15%, biar _process memicu laser.
		bos.boss.hp = maxi(int(bos.boss.max_hp * 0.14), 1)
	# Dialog laser lalu pindah ke PENGORBANAN.
	await _baca_sampai_scene("laser", "PengorbananBab3", 40.0)
	periksa(_pernah("laser pemusnah") or _pernah("Sasarannya KAPAL") or _pernah("ngincer kapal"),
		"dialog: bos menyiapkan laser pemusnah ke kapal")

	# 5. PENGORBANAN: Reyhan menabrak bos.
	var kor := await _tunggu_scene("PengorbananBab3", 30.0)
	periksa(kor != null, "babak PENGORBANAN muncul")
	if kor == null:
		return
	periksa(GameSave.muat().get("beat") == Bab3.PENGORBANAN, "titik simpan: pengorbanan")
	# Adegan penuh dengan slow-motion & sunyi; dibaca sampai EPILOG.
	await _baca_sampai_scene("pengorbanan", "EpilogBab3", 60.0)
	periksa(_pernah("Bara, minggir"), "dialog: Reyhan 'Bara, minggir!'")
	periksa(_pernah("Reyhan, jangan"), "dialog: Bara 'Reyhan, jangan!'")
	periksa(_pernah("jangan mengorbankan diri"), "dialog: Haikal melarang Reyhan")
	periksa(Engine.time_scale == 1.0, "pengorbanan: time_scale kembali normal")
	periksa(Bab3Story.reyhan_gugur, "cerita: Reyhan gugur")

	# 6. EPILOG: jaket Reyhan + foto penutup.
	var epilog := await _tunggu_scene("EpilogBab3", 40.0) as ShipRoom
	periksa(epilog != null, "babak EPILOG muncul")
	if epilog == null:
		return
	periksa(GameSave.muat().get("beat") == Bab3.EPILOG, "titik simpan: epilog")
	# Dialog pembuka epilog, lalu Bara dapat kendali bebas.
	await _baca_dialog("epilog_awal", 25.0)
	periksa(_pernah("sunyi sekali") or _pernah("ke anjungan dulu"), "dialog: Bara di anjungan sunyi")
	# Paksa periksa jaket (tidak perlu menyetir Bara di tes).
	await _tunggu(0.6)
	epilog._periksa_jaket(null)
	# Dialog jaket, lalu layar penutup (dolly out + foto) sampai main menu.
	await _baca_sampai_scene("jaket", "MainMenuAwal", 60.0)
	periksa(_pernah("Jaket Reyhan") and _pernah("masih hangat"), "dialog: 'Jaket Reyhan... masih hangat.'")
	periksa(Bab3Story.jaket_diperiksa, "cerita: jaket sudah diperiksa")

	# Kembali ke main menu setelah Bab 3 tamat.
	var menu := await _tunggu_scene("MainMenuAwal", 30.0)
	periksa(menu != null, "kembali ke main menu setelah Bab 3 tamat")
	periksa(GameSave.muat().get("beat") == Bab3.TAMAT, "titik simpan: bab 3 tamat")
	periksa(Engine.time_scale == 1.0, "akhir: time_scale normal")
	periksa(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "akhir: audio tidak bisu")


# ------------------------------------------------------------------ lanjutkan

## Simpan di PELARIAN, lalu lanjutkan: harus masuk lagi ke pelarian.
func tes_lanjutkan() -> void:
	Bab3Story.reset()
	Bab3Story.benih_dititipkan = true
	Bab3.simpan(Bab3.PELARIAN)
	Bab3Story.reset()

	BabFlow.lanjutkan()
	var pelarian := await _tunggu_scene("PelarianBab3", 20.0)
	periksa(pelarian != null, "lanjutkan: masuk ke pelarian Bab 3")
	periksa(Bab3Story.benih_dititipkan, "lanjutkan: kemajuan cerita pulih")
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
		print("  [tes] tidak ada dialog: ", tag)
		return
	var terakhir := -1
	var habis := 0.0
	while is_instance_valid(box) and box.is_active() and habis < batas:
		if box._index != terakhir and box._index < box._lines.size():
			terakhir = box._index
			var baris: Dictionary = box._lines[terakhir]
			var teks := "%s: %s" % [baris.get("name", ""), baris.get("text", "")]
			_dialog_terlihat.append(teks)
			print("    [%s] %s" % [tag, teks])
			await _tunggu(0.12)
			box._advance()
			await _tunggu(0.02)
			box._advance()
		await get_tree().process_frame
		habis += get_process_delta_time()
	await _tunggu(0.1)
	if _dialog() != null:
		await _baca_dialog(tag, maxf(batas - habis, 1.0))


## Baca semua dialog (meski ada jeda adegan di antaranya) sampai scene berganti.
func _baca_sampai_scene(tag: String, nama: String, batas := 40.0) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < batas:
		var cur := get_tree().current_scene
		if cur != null and cur.name == nama:
			return
		if _dialog() != null:
			await _baca_dialog(tag, 10.0)
		await get_tree().process_frame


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
	_n += 1
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path(FOTO_DIR + nama + ".png"))


func _akhiri() -> void:
	GameSave.hapus()
	Engine.time_scale = 1.0
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
