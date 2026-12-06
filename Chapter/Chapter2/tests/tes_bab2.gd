extends Node
## Tes alur Bab 2 dari awal sampai tamat, plus sambungan simpanan Bab 1 -> Bab 2.
##
##   godot --headless --path . res://Chapter/Chapter2/tests/TesBab2.tscn
##   godot --path . res://Chapter/Chapter2/tests/TesBab2.tscn -- --foto
##        (dengan jendela: foto layar tiap babak ke Chapter/Chapter2/tests/_foto/)
##
## Dialog dimajukan otomatis, minigame diselesaikan lewat kodenya, pertarungan
## dipercepat. Yang diperiksa: tiap babak muncul berurutan, dialog naskah
## tampil, titik simpan tertulis di babak yang benar, Bab 1 tamat menawarkan
## Bab 2 di main menu, dan tidak ada babak yang macet.

const FOTO_DIR := "res://Chapter/Chapter2/tests/_foto/"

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

	print("\n=== Sambungan Bab 1 -> Bab 2 (main menu) ===")
	await tes_pemicu_bab2()

	print("\n=== Minigame tambal lambung ===")
	tes_tambal()

	print("\n=== Minigame rakit senjata ===")
	await tes_rakit()

	print("\n=== Alur Bab 2 ===")
	await tes_alur()

	print("\n=== Lanjutkan simpanan Bab 2 ===")
	await tes_lanjutkan()

	_akhiri()


# ------------------------------------------------------------------ pemicu Bab 2

## Simpanan "bab 1 tamat" harus menawarkan LANJUT ke Bab 2 di main menu.
func tes_pemicu_bab2() -> void:
	GameSave.hapus()
	ShipStory.reset()
	Bab2Story.reset()
	periksa(BabFlow.ringkasan_simpanan() == "", "tanpa simpanan: tidak ada tawaran LANJUT")

	# Bab 1 di tengah jalan: masih Bab 1.
	Bab1.simpan(Bab1.LORONG)
	periksa(BabFlow.ringkasan_simpanan().contains("BAB 1"), "simpanan bab 1: LANJUT ke Bab 1")
	periksa(BabFlow.scene_simpanan() == Bab1.SCENE[Bab1.LORONG], "scene simpanan = lorong Bab 1")

	# Bab 1 TAMAT: inilah pemicu Bab 2.
	Bab1.simpan(Bab1.TAMAT)
	var ring := BabFlow.ringkasan_simpanan()
	periksa(ring.contains("BAB 2"), "bab 1 tamat: LANJUT menawarkan BAB 2 (%s)" % ring)
	periksa(BabFlow.scene_simpanan() == Bab2.SCENE[Bab2.JUDUL],
		"bab 1 tamat: scene simpanan = layar judul Bab 2")

	# Tas Bara dari Bab 1 harus terbawa ke Bab 2.
	var besi := Inventory.item("serpihan_kala")
	if besi != null:
		Inventory.clear()
		Inventory.add(besi, 5)
		Bab1.simpan(Bab1.TAMAT)
		Inventory.clear()
		BabFlow._pulihkan_tas(GameSave.muat())
		periksa(Inventory.count(besi) == 5, "tas Bab 1 terbawa ke Bab 2 (%d)" % Inventory.count(besi))

	# Kotak LANJUT / MULAI BARU di main menu.
	var menu: Control = load("res://MainMenuAwal.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _tunggu(0.5)
	menu._intro_playing = false
	menu._on_start_pressed()
	await _tunggu(0.6)
	menu._choose_mode(true)
	await _tunggu(0.4)
	var panel: PanelCerita = menu._panel_cerita
	periksa(panel != null and panel.visible, "menu: panel MULAI STORY muncul saat STORY")
	if panel != null:
		periksa(panel._label_bab.text.contains("BAB 2"), "menu: panel menyebut BAB 2 (%s)" % panel._label_bab.text)
	menu.queue_free()
	await _tunggu(0.3)
	GameSave.hapus()
	Inventory.clear()


# ------------------------------------------------------------------ minigame

## Tambal: pelat salah ditolak, pelat benar menempel, lalu las sampai penuh.
func tes_tambal() -> void:
	var mg := TambalLambung.new()
	mg.bentuk_benar = TambalLambung.Bentuk.SEGITIGA
	mg.size = Vector2(320, 180)
	add_child(mg)
	mg.start()
	mg._layout()
	periksa(mg.tahap == TambalLambung.Tahap.TAMBAL, "tambal: mulai di tahap TAMBAL")

	# Pelat yang salah: dibawa ke lubang lalu dilepas -> ditolak.
	var salah_idx := (mg.bentuk_benar + 1) % 3
	mg._mouse = mg._pelat[salah_idx]["pos"]
	mg._ambil_pelat()
	mg._pelat[salah_idx]["pos"] = mg._lubang
	mg._mouse = mg._lubang
	mg._lepas_pelat()
	periksa(mg.salah == 1 and mg.tahap == TambalLambung.Tahap.TAMBAL,
		"tambal: pelat salah bentuk ditolak (salah=%d)" % mg.salah)

	# Pelat yang benar: menempel, lanjut ke tahap LAS.
	mg._mouse = mg._pelat[mg.bentuk_benar]["pos"]
	mg._ambil_pelat()
	mg._pelat[mg.bentuk_benar]["pos"] = mg._lubang
	mg._mouse = mg._lubang
	mg._lepas_pelat()
	periksa(mg.tahap == TambalLambung.Tahap.LAS, "tambal: pelat benar menempel -> tahap LAS")

	# Las: kursor jauh = tidak maju; kursor di titiknya = maju.
	mg._menekan = true
	mg._mouse = Vector2(2, 2)
	mg._tick_las(0.5)
	periksa(mg.las == 0.0, "las: kursor jauh tidak menambah jahitan")
	var aman := 0
	while mg.las < 1.0 and aman < 400:
		aman += 1
		mg._mouse = mg._titik_las()
		mg._tick_las(0.05)
	periksa(mg.las >= 1.0, "las: mengikuti titik -> jahitan penuh (%.2f)" % mg.las)
	periksa(mg.tahap == TambalLambung.Tahap.BERES, "las: penuh -> beres")
	mg.queue_free()


## Rakit: urutan salah ditolak (Felix menegur), urut + kunci -> senjata jadi.
func tes_rakit() -> void:
	var mg := RakitSenjata.new()
	mg.size = Vector2(320, 180)
	add_child(mg)
	mg.start()
	periksa(mg.jumlah_bagian() >= 3, "rakit: cetak biru punya %d bagian" % mg.jumlah_bagian())
	periksa(mg.bagian_berikutnya() == 0, "rakit: bagian pertama yang diminta = nomor 1")

	var tegur := {"n": 0}
	mg.ditegur.connect(func(_t: String) -> void: tegur["n"] += 1)

	# Bagian terakhir dipasang dulu: ditolak + Felix menegur.
	mg.coba_pasang(mg.jumlah_bagian() - 1)
	await _tunggu(0.1)
	periksa(mg.salah_urut == 1 and tegur["n"] == 1,
		"rakit: urutan salah ditolak & Felix menegur (salah=%d)" % mg.salah_urut)
	periksa(mg.terpasang == 0, "rakit: tidak ada bagian terpasang karena salah urut")

	# Sekarang urut, tiap bagian dikunci dengan ketukan pas.
	var total := mg.jumlah_bagian()
	for i in total:
		mg.coba_pasang(i)
		await _tunggu(0.15)
		mg.kunci_sekarang(TimingBar.Result.PERFECT)
		await _tunggu(0.25)
	periksa(mg.terpasang == total, "rakit: semua %d bagian terkunci (%d)" % [total, mg.terpasang])
	var hasil: Dictionary = await mg.selesai
	periksa(bool(hasil.get("success", false)), "rakit: senjata selesai dirakit")
	mg.queue_free()


# ------------------------------------------------------------------ alur penuh

func tes_alur() -> void:
	GameState.story_mode = true
	ShipStory.reset()
	Bab2Story.reset()
	Bab2.mulai_baru()

	# 1. Judul
	var judul := await _tunggu_scene("JudulBab2")
	periksa(judul != null, "babak JUDUL muncul")
	periksa(GameSave.muat().get("beat") == Bab2.JUDUL, "titik simpan: judul")
	if judul:
		await _jepret("01_judul", 1.6)
		periksa(judul.get_node("Tengah/Bab").text == "CHAPTER 2", "teks CHAPTER 2")
		periksa(judul.get_node("Tengah/Sub").text == "APA MEMANG HARUS SEPERTI INI",
			"teks APA MEMANG HARUS SEPERTI INI")

	# 2. Kewalahan: gelombang tanpa akhir, ada dukun & mbah
	var perang := await _tunggu_scene("KewalahanBab2", 16.0) as BattleArena
	periksa(perang != null, "babak KEWALAHAN muncul")
	if perang == null:
		return
	periksa(GameSave.muat().get("beat") == Bab2.KEWALAHAN, "titik simpan: kewalahan")
	perang.pace = 0.1
	var nama_musuh := ""
	for w in perang.waves:
		for e in w.enemies:
			nama_musuh += String(e.short_name) + " "
	periksa(nama_musuh.to_lower().contains("dukun"), "gelombang awal ada DUKUN penyembuh (%s)" % nama_musuh)
	await _tunggu(2.0)
	await _baca_dialog("kewalahan_1", 14.0)
	periksa(_pernah("Dukun"), "dialog: Reyhan menjelaskan Dukun")
	await _jepret("02_kewalahan")

	# Mbah Bagas muncul di gelombang 2.
	var ada_mbah := false
	for w in perang.waves:
		for e in w.enemies:
			if String(e.short_name).to_lower().contains("mbah"):
				ada_mbah = true
	periksa(ada_mbah, "gelombang berikutnya ada MBAH BAGAS")

	# Uji "tidak game over".
	var bara: ArenaPlayer = perang._player
	bara.hurt(9999, Vector2.RIGHT, 0.0)
	await _baca_dialog("tolong", 12.0)
	periksa(_pernah("Mundur") or _pernah("mundur"), "dialog: kru menyuruh Bara mundur saat HP habis")
	await _tunggu(0.4)
	periksa(bara.is_alive() and not perang._over, "tidak game over (HP %d)" % bara.hp)

	# Bersihkan gelombang sampai cerita mengambil alih.
	var t := 0.0
	while t < 120.0 and not perang._diambil_alih:
		if _dialog() != null:
			await _baca_dialog("gelombang", 10.0)
		for e in perang.living_enemies():
			e.hurt(9999, Vector2.RIGHT, 0.0)
		await _tunggu(0.1)
		t += 0.1
	periksa(perang._diambil_alih, "cerita mengambil alih (pertarungan tidak pernah 'menang')")
	await _baca_sampai_scene("ambil_alih", "LorongBab2", 40.0)
	periksa(_pernah("CUKUP, BARA"), "dialog: Haikal menghentikan Bara")
	periksa(_pernah("KAPAL KENA") or _pernah("Lambung sektor 3"), "dialog: kapal kena serangan")
	await _jepret("03_kapal_kena")

	# 3. Lorong: dimarahi, lalu 2 lubang
	var lorong := await _tunggu_scene("LorongBab2", 20.0) as ShipRoom
	periksa(lorong != null, "babak LORONG muncul")
	if lorong == null:
		return
	periksa(Bab2Story.kewalahan_selesai, "cerita: pertarungan pembuka selesai")
	await _baca_dialog("dimarahi", 20.0)
	periksa(_pernah("maksa banget, berujung malah bikin kita repot"), "dialog: Felix memarahi Bara")
	periksa(_pernah("kapal ini jadi rusak"), "dialog: Reyhan soal kapal rusak")
	periksa(_pernah("jangan bertengkar"), "dialog: Haikal melerai")
	periksa(_pernah("benerin bagian kapal yang rusak"), "dialog: Haikal menyuruh benahi kapal")
	periksa(_pernah("cara merakit senjata"), "dialog: Haikal menyebut Felix mengajari merakit")
	await _tunggu(0.5)
	periksa(lorong.player.can_move, "pemain bisa jalan setelah dimarahi")
	periksa(not lorong.get_node("Exits/KeBengkel").monitoring, "pintu bengkel masih tertutup")
	await _jepret("04_lorong_bocor")

	# Dua lubang ditambal lewat kodenya.
	for i in 2:
		lorong._on_bocor(lorong.player, i)
		var mg := await _tunggu_node(lorong, "TambalLambung", 6.0) as TambalLambung
		periksa(mg != null, "minigame tambal lubang %d terbuka" % (i + 1))
		if mg == null:
			return
		if i == 0:
			await _jepret("05_tambal")
		_selesaikan_tambal(mg)
		await mg.selesai
		await _tunggu(1.2)
	periksa(Bab2Story.lambung_beres(), "cerita: dua lubang lambung beres")
	await _baca_dialog("lambung_beres", 10.0)
	periksa(_pernah("Tekanan kabin normal"), "dialog: Haikal setelah lambung beres")
	await _tunggu(0.5)
	periksa(lorong.get_node("Exits/KeBengkel").monitoring, "pintu bengkel terbuka")
	await _lewati_pintu(lorong, "Exits/KeBengkel")

	# 4. Bengkel: Felix mengajari, rakit senjata, pengumuman pusat
	var bengkel := await _tunggu_scene("BengkelBab2", 14.0) as ShipRoom
	periksa(bengkel != null, "babak BENGKEL muncul")
	if bengkel == null:
		return
	periksa(GameSave.muat().get("beat") == Bab2.BENGKEL, "titik simpan: bengkel")
	bengkel._on_felix(bengkel.player)
	await _baca_dialog("felix_ajari", 20.0)
	periksa(_pernah("WAHANA bisa pakai SENJATA"), "dialog: Felix menjelaskan senjata")
	periksa(_pernah("SESUAI NOMOR"), "dialog: Felix menjelaskan urutan merakit")
	await _tunggu(0.4)
	periksa(Bab2Story.felix_ajari_rakit, "cerita: Felix sudah mengajari")
	await _jepret("06_bengkel")

	bengkel._on_meja(bengkel.player)
	var rakit := await _tunggu_node(bengkel, "RakitSenjata", 6.0) as RakitSenjata
	periksa(rakit != null, "minigame rakit senjata terbuka")
	if rakit == null:
		return
	await _jepret("07_rakit")
	for i in rakit.jumlah_bagian():
		rakit.coba_pasang(i)
		await _tunggu(0.15)
		rakit.kunci_sekarang(TimingBar.Result.PERFECT)
		await _tunggu(0.25)
	await rakit.selesai
	await _tunggu(1.5)
	periksa(Bab2Story.senjata_dirakit, "cerita: senjata sudah dirakit")
	await _baca_dialog("felix_rakit_beres", 12.0)

	# Pengumuman pusat + briefing.
	await _baca_sampai_scene("briefing", "BosBab2", 60.0)
	periksa(_pernah("menyelidiki area di mana tim 1 dan 5"), "dialog: perintah menyelidiki")
	periksa(_pernah("kita harus kembali"), "dialog: Haikal 'kita harus kembali'")
	periksa(_pernah("Siap captain"), "dialog: semua 'Siap captain!'")

	# 5. Bos: POV Bara, bos bangkit, 2 fase
	var bos := await _tunggu_scene("BosBab2", 20.0) as BossArena
	periksa(bos != null, "babak BOS muncul")
	if bos == null:
		return
	periksa(GameSave.muat().get("beat") == Bab2.BOS, "titik simpan: bos")
	bos.pace = 0.08
	bos.invincible = true
	await _baca_dialog("pov_bara", 25.0)
	periksa(_pernah("objek telah ditemukan, menunggu perintah"), "dialog: Bara melapor objek ditemukan")
	periksa(_pernah("jangan mengambil tindakan sendirian"), "dialog: Haikal melarang bertindak sendiri")
	await _jepret("09_bos_bangkit", 1.0)
	await _baca_dialog("bos_menyerang", 30.0)
	periksa(_pernah("objek menyerang saya"), "dialog: Bara 'objek menyerang saya'")
	periksa(_pernah("ini lawan yang mudah bagiku"), "dialog: Bara menolak mundur")
	periksa(_pernah("segera kembali, ini perintah"), "dialog: Haikal 'ini perintah'")

	# Kalahkan fase 1 -> transisi (kapal Reyhan) -> fase 2.
	var guard := 0
	while bos.boss != null and bos.boss.phase != BossHead.Phase.FIGHT and guard < 600:
		guard += 1
		await get_tree().physics_frame
	if bos.boss != null:
		bos.boss.guard_angle = NAN
		bos.boss._invuln = 0.0
		bos.boss.hurt(99999, Vector2.RIGHT, 0.0)
	await _baca_dialog("kapal_reyhan", 40.0)
	periksa(_pernah("Untung aku keburu"), "dialog: kapal Reyhan melindungi Bara")
	periksa(bos._sudah_transisi, "transisi fase 2 lewat adegan kapal Reyhan")
	await _jepret("10_fase2", 1.0)
	guard = 0
	while bos.boss2 == null and guard < 900:
		guard += 1
		await get_tree().physics_frame
	periksa(bos.boss2 != null, "fase 2 (Anti-Spiral) bangkit")
	if bos.boss2 != null:
		guard = 0
		while bos.boss2.f2_phase == Fase2Head.F2.RISE and guard < 600:
			guard += 1
			await get_tree().physics_frame
		bos.boss2._invuln = 0.0
		bos.boss2.hurt(999999, Vector2.RIGHT, 0.0)
	var tk := 0.0
	while tk < 15.0 and not (bos._over or Bab2Story.bos_kalah):
		await _tunggu(0.1)
		tk += 0.1
	periksa(bos._over or Bab2Story.bos_kalah, "bos dikalahkan")

	# 6. Penutup
	var penutup := await _tunggu_scene("PenutupBab2", 25.0)
	periksa(penutup != null, "babak PENUTUP muncul")
	if penutup == null:
		return
	periksa(GameSave.muat().get("beat") == Bab2.PENUTUP, "titik simpan: penutup")
	await _tunggu(2.5)
	await _jepret("11_luar_angkasa")
	await _baca_sampai_scene("penutup", "MainMenuAwal", 60.0)
	periksa(_pernah("untung aja kamu ga kenapa-napa"), "dialog: Haikal menegur Bara")
	periksa(_pernah("kapalnya makin parah"), "dialog: Reyhan 'kapale makin parah'")
	periksa(_pernah("nggak bermaksud begitu"), "dialog: Bara minta maaf")
	periksa(_pernah("habis ada urusan dipusat") or _pernah("habis ada urusan di pusat"),
		"dialog: Felix datang terlambat")
	periksa(_pernah("udah aman kok ini"), "dialog: Bara 'udah aman kok ini'")
	var menu := await _tunggu_scene("MainMenuAwal", 25.0)
	periksa(menu != null, "kembali ke main menu setelah Bab 2 tamat")
	periksa(GameSave.muat().get("beat") == Bab2.TAMAT, "titik simpan: bab 2 tamat")


## Simpan di BENGKEL setelah Felix mengajari, lalu lanjutkan: cerita harus
## pulih, dan pengumuman tidak boleh terlewat.
func tes_lanjutkan() -> void:
	Bab2Story.reset()
	Bab2Story.kewalahan_selesai = true
	Bab2Story.dimarahi = true
	Bab2Story.lambung_1_beres = true
	Bab2Story.lambung_2_beres = true
	Bab2Story.felix_ajari_rakit = true
	Bab2Story.perintah_selidiki = true   # sengaja: tidak boleh ikut terpulihkan
	Bab2.simpan(Bab2.BENGKEL)
	Bab2Story.reset()

	BabFlow.lanjutkan()
	var bengkel := await _tunggu_scene("BengkelBab2", 14.0) as ShipRoom
	periksa(bengkel != null, "lanjutkan: masuk ke bengkel Bab 2")
	if bengkel == null:
		return
	periksa(Bab2Story.felix_ajari_rakit, "lanjutkan: kemajuan cerita pulih")
	periksa(not Bab2Story.senjata_dirakit, "lanjutkan: senjata masih perlu dirakit")
	periksa(bengkel.get_node("Interaksi/MejaKerja").enabled, "lanjutkan: meja kerja aktif")
	periksa(not bengkel.get_node("Interaksi/Felix").enabled, "lanjutkan: Felix tidak perlu diulang")
	GameSave.hapus()


# ------------------------------------------------------------------ bantuan

func _selesaikan_tambal(mg: TambalLambung) -> void:
	mg._layout()
	mg._mouse = mg._pelat[mg.bentuk_benar]["pos"]
	mg._ambil_pelat()
	mg._pelat[mg.bentuk_benar]["pos"] = mg._lubang
	mg._mouse = mg._lubang
	mg._lepas_pelat()
	mg._menekan = true
	var aman := 0
	while mg.las < 1.0 and aman < 500:
		aman += 1
		mg._mouse = mg._titik_las()
		mg._tick_las(0.05)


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


func _tunggu_node(di: Node, kelas: String, batas := 6.0) -> Node:
	var t := 0.0
	while t < batas and is_instance_valid(di):
		var ada := di.find_children("*", kelas, true, false)
		if not ada.is_empty():
			return ada[0]
		await get_tree().process_frame
		t += get_process_delta_time()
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
	# Dialog berikutnya bisa menyusul di adegan yang sama (mis. dua kotak).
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


func _lewati_pintu(ruang: ShipRoom, jalur: String) -> void:
	var pintu := ruang.get_node(jalur) as ExitDoor
	await _tunggu(0.2)
	ruang.player.global_position = pintu.global_position
	await get_tree().physics_frame
	await get_tree().physics_frame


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
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
