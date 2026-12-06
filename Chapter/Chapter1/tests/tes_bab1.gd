extends Node
## Tes alur Bab 1 dari awal sampai tamat, plus sistem titik simpan.
##
##   godot --headless --path . res://Chapter/Chapter1/tests/TesBab1.tscn
##   godot --path . res://Chapter/Chapter1/tests/TesBab1.tscn -- --foto
##        (dengan jendela: simpan foto layar tiap babak ke Chapter/Chapter1/tests/_foto/)
##
## Dialog dimajukan otomatis, minigame diselesaikan lewat kodenya, pertarungan
## dipercepat. Yang diperiksa: tiap babak muncul berurutan, dialog naskah
## tampil, titik simpan tertulis di babak yang benar, memuat simpanan
## memulihkan cerita, dan tidak ada babak yang macet.

const FOTO_DIR := "res://Chapter/Chapter1/tests/_foto/"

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
	_foto = "--foto" in OS.get_cmdline_user_args()
	if _foto:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOTO_DIR))
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		printerr("[tes] BATAS WAKTU")
		gagal += 1
		_akhiri())
	_jalan.call_deferred()


func _jalan() -> void:
	# Pelari tes harus bertahan melewati pergantian scene: serahkan slot
	# "scene sekarang" ke node lain, jadi yang dibebaskan node itu, bukan ini.
	var pengganti := Node.new()
	get_tree().root.add_child(pengganti)
	get_tree().current_scene = pengganti

	GameSave.hapus()
	print("\n=== GameSave ===")
	tes_simpanan()

	print("\n=== Alur Bab 1 ===")
	await tes_alur()

	print("\n=== Lanjutkan dari simpanan ===")
	await tes_lanjutkan()

	print("\n=== Main menu: kotak LANJUT / MULAI BARU ===")
	await tes_menu_simpanan()

	_akhiri()


# ------------------------------------------------------------------ simpanan

func tes_simpanan() -> void:
	GameSave.hapus()
	periksa(not GameSave.ada(), "tanpa file: tidak ada simpanan")
	periksa(Bab1.ringkasan_simpanan() == "", "tanpa file: ringkasan kosong")
	ShipStory.reset()
	ShipStory.ventilasi_bersih = true
	Bab1.simpan(Bab1.LORONG)
	periksa(GameSave.ada(), "setelah simpan: ada simpanan")
	var data := GameSave.muat()
	periksa(data.get("beat") == Bab1.LORONG, "babak tersimpan = lorong")
	periksa(bool(data["cerita"].get("ventilasi_bersih")), "kemajuan cerita ikut tersimpan")
	periksa(Bab1.ringkasan_simpanan().contains("Lorong"), "ringkasan menyebut babaknya: " + Bab1.ringkasan_simpanan())
	periksa(Bab1.scene_simpanan() == Bab1.SCENE[Bab1.LORONG], "scene simpanan = scene lorong")
	GameSave.hapus()
	ShipStory.reset()


# ------------------------------------------------------------------ alur penuh

func tes_alur() -> void:
	GameState.story_mode = true
	Bab1.mulai_baru()

	# 1. Judul
	var judul := await _tunggu_scene("JudulBab1")
	periksa(judul != null, "babak JUDUL muncul")
	periksa(GameSave.muat().get("beat") == Bab1.JUDUL, "titik simpan: judul")
	if judul:
		await _jepret("01_judul", 1.6)
		periksa(judul.get_node("Tengah/Bab").text == "CHAPTER 1", "teks CHAPTER 1")
		periksa(judul.get_node("Tengah/Sub").text == "MULAI DARI DASAR", "teks MULAI DARI DASAR")

	# Tutorial pertarungan pertama punya tes sendiri (TesTutorial); di sini dianggap
	# sudah selesai supaya tes alur tidak menunggu pemain menekan tombol tutorial.
	Kemajuan.tandai_tutorial()

	# 2. Mimpi: 1 kapak, petunjuk Z
	var mimpi := await _tunggu_scene("MimpiBab1") as BattleArena
	periksa(mimpi != null, "babak MIMPI muncul (judul lanjut sendiri)")
	if mimpi == null:
		return
	periksa(GameSave.muat().get("beat") == Bab1.MIMPI, "titik simpan: mimpi")
	var total_mimpi := 0
	for w in mimpi.waves:
		total_mimpi += w.enemies.size()
	periksa(total_mimpi >= 2 and total_mimpi <= 4, "mimpi: 2-4 musuh (%d)" % total_mimpi)
	periksa(mimpi.waves[0].hint_text.to_lower().contains("tekan z"), "mimpi: petunjuk tekan Z")
	var z := InputEventKey.new()
	z.physical_keycode = KEY_Z
	periksa(InputMap.action_has_event(ArenaInput.ATTACK, z), "tombol Z terpasang untuk menyerang")
	await _tunggu(2.4)
	await _jepret("02_mimpi")
	await _bunuh_semua(mimpi)
	await _baca_dialog("mimpi")
	periksa(_pernah("Aku tak akan kalah dari kalian"), "dialog: Bara 'Aku tak akan kalah dari kalian..'")

	# 3. Kamar: bangun, Reyhan dobrak
	var kamar := await _tunggu_scene("KamarBab1") as ShipRoom
	periksa(kamar != null, "babak KAMAR muncul (setelah layar berkedip)")
	if kamar == null:
		return
	periksa(not InputMap.action_has_event(ArenaInput.ATTACK, z) or not InputMap.has_action(ArenaInput.ATTACK),
		"tombol Z cerita dilepas lagi setelah arena ditutup")
	await _baca_dialog("kamar", 20.0)
	periksa(_pernah("BAR! BANGUN BAR!"), "dialog: Reyhan 'BAR! BANGUN BAR!'")
	periksa(_pernah("kotor dan berdebu"), "dialog: ventilasi 'kotor dan berdebu'")
	periksa(_pernah("mimpi tadi terasa nyata"), "dialog: Bara bergumam soal mimpi")
	await _tunggu(0.6)
	periksa(ShipStory.intro_kamar_selesai, "cerita: intro kamar selesai")
	periksa(kamar.player.can_move, "pemain bisa jalan setelah cutscene")
	await _jepret("03_kamar")
	# Jalan ke pintu = pindah ke lorong.
	await _lewati_pintu(kamar, "Exits/KeLorong")

	# 4. Lorong (pertama): ke ventilasi
	var lorong := await _tunggu_scene("LorongBab1") as ShipRoom
	periksa(lorong != null, "babak LORONG muncul lewat pintu kamar")
	if lorong == null:
		return
	periksa(GameSave.muat().get("beat") == Bab1.LORONG, "titik simpan: lorong")
	periksa(not lorong.get_node("Exits/KeBengkel").monitoring, "pintu bengkel masih tertutup")
	await _jepret("04_lorong")
	await _lewati_pintu(lorong, "Exits/KeVentilasi")

	# 5. Ventilasi: gumam + minigame 3 tahap (buka tutup, angkat, gosok)
	var vent := await _tunggu_scene("VentilasiBab1") as ShipRoom
	periksa(vent != null, "babak VENTILASI muncul")
	if vent == null:
		return
	periksa(vent._nav != null, "ventilasi: navigator dipasang")
	await _baca_dialog("ventilasi")
	periksa(_pernah("Masa Kalpataru bakal jadi separah itu"), "dialog: gumam soal Kalpataru")
	await _tunggu(0.4)
	vent._mulai_bersih(vent.player)
	var mg := await _tunggu_node(vent, "BersihVentilasi") as BersihVentilasi
	periksa(mg != null, "minigame bersih-bersih terbuka")
	if mg == null:
		return
	await _main_bersih(mg)
	await _tunggu(1.8)
	periksa(ShipStory.ventilasi_bersih, "cerita: ventilasi bersih")
	periksa(GameSave.muat()["cerita"].get("ventilasi_bersih") == true, "titik simpan: ventilasi beres")
	await _jepret("06_ventilasi_bersih")
	await _lewati_pintu(vent, "Exits/KeLorong")

	# 6. Lorong (kedua): Haikal memanggil
	lorong = await _tunggu_scene("LorongBab1") as ShipRoom
	periksa(lorong != null, "kembali ke LORONG")
	if lorong == null:
		return
	lorong._on_haikal(lorong.player)
	await _baca_dialog("haikal")
	periksa(_pernah("kamu dipanggil Felix"), "dialog: Haikal memanggil ke bengkel")
	periksa(_pernah("siap capt"), "dialog: Bara 'okeee siap capt'")
	await _tunggu(0.4)
	periksa(lorong.get_node("Exits/KeBengkel").monitoring, "pintu bengkel terbuka")
	await _lewati_pintu(lorong, "Exits/KeBengkel")

	# 7. Bengkel: Felix, 2 puzzle, alarm
	var bengkel := await _tunggu_scene("BengkelBab1") as ShipRoom
	periksa(bengkel != null, "babak BENGKEL muncul")
	if bengkel == null:
		return
	periksa(GameSave.muat().get("beat") == Bab1.BENGKEL, "titik simpan: bengkel")
	await _jepret("07_bengkel")
	periksa(bengkel._nav != null, "bengkel: navigator dipasang")
	bengkel._on_felix(bengkel.player)
	await _baca_dialog("felix")
	periksa(_pernah("sistem listrik di tangan WAHANA"), "dialog: Felix soal tangan WAHANA")
	periksa(_pernah("tenkyu Bar"), "dialog: Felix 'tenkyu bar'")
	await _tunggu(0.4)
	periksa(ShipStory.felix_sudah_bicara, "cerita: dapat tugas Felix")

	bengkel._on_tangan(bengkel.player)
	var p1 := await _tunggu_node(bengkel, "PuzzleKabel") as PuzzleKabel
	periksa(p1 != null and p1.mode == PuzzleKabel.Mode.COCOK, "puzzle 1 (tangan, cocokkan warna) terbuka")
	if p1:
		periksa(str(p1.sambungan) == "[-1, -1, -1]", "puzzle 1: semua kabel menggantung")
		await _jepret("08_puzzle_tangan")
		await _main_puzzle(p1)
	await _tunggu(1.2)
	periksa(ShipStory.tangan_wahana_beres, "cerita: tangan beres")

	bengkel._on_kaki(bengkel.player)
	var p2 := await _tunggu_node(bengkel, "PuzzleKabel") as PuzzleKabel
	periksa(p2 != null and p2.mode == PuzzleKabel.Mode.TUKER, "puzzle 2 (kaki, kabel ketuker) terbuka")
	if p2:
		var semua_salah := true
		for i in p2.sambungan.size():
			if p2.sambungan[i] == i or p2.sambungan[i] < 0:
				semua_salah = false
		periksa(semua_salah, "puzzle 2: semua kabel tersambung tapi ketuker %s" % [p2.sambungan])
		await _jepret("09_puzzle_kaki")
		await _main_puzzle(p2)
	await _tunggu(1.2)
	periksa(ShipStory.kaki_wahana_beres, "cerita: kaki beres")

	await _tunggu(1.0)
	await _jepret("10_alarm")
	await _baca_dialog("alarm")
	periksa(_pernah("Perhatian seluruh anggota WIJAYAKUSUMA"), "dialog: pengumuman alarm")
	await _baca_dialog("haikal_tugas")
	periksa(_pernah("aku hanya menguasai dasarnya"), "dialog: Bara ragu")
	periksa(_pernah("Aku percaya padamu"), "dialog: Haikal percaya")
	periksa(_pernah("dimengerti"), "dialog: Bara 'siap, dimengerti kapten!'")

	# 8. Perang: 3 gelombang, meriam Reyhan, Haikal menolong
	var perang := await _tunggu_scene("PerangBab1") as BattleArena
	periksa(perang != null, "babak PERANG muncul")
	if perang == null:
		return
	periksa(GameSave.muat().get("beat") == Bab1.PERANG, "titik simpan: perang")
	var jml: Array[int] = []
	for w in perang.waves:
		jml.append(w.enemies.size())
	periksa(str(jml) == "[1, 2, 3]", "gelombang 1/2/3 = 1, 2, 3 musuh (%s)" % [jml])
	periksa(perang.waves[2].cannon_help, "meriam Reyhan di gelombang 3")
	# Layar PERSIAPAN (ganti senjata) muncul dulu & menahan pertarungan sampai
	# pemain menekan GO TO THE BATTLE.
	await _tunggu(1.2)
	periksa(perang.sedang_persiapan, "perang: layar PERSIAPAN muncul sebelum bertarung")
	periksa(perang.paused, "perang: dunia dijeda selama persiapan")
	var persiapan: PersiapanPerang = null
	for n in perang.get_children():
		if n is PersiapanPerang:
			persiapan = n
	periksa(persiapan != null and persiapan._btn_go.text == "GO TO THE BATTLE", "perang: tombol GO TO THE BATTLE ada")
	if persiapan != null:
		persiapan._mulai()
	await _tunggu(0.4)
	periksa(not perang.sedang_persiapan and not perang.paused, "perang: GO TO THE BATTLE melepas pertarungan")
	await _tunggu(1.0)
	await _baca_dialog("perang_awal")
	periksa(_pernah("Mulai dari dasar"), "dialog: Bara menenangkan diri")
	await _jepret("11_perang")

	# Uji "tidak game over": habiskan HP Bara sekali.
	var bara: ArenaPlayer = perang._player
	bara.hurt(9999, Vector2.RIGHT, 0.0)
	await _baca_dialog("tolong")
	periksa(_pernah("Bara, mundur! Bantuan segera datang!"), "dialog: Haikal menolong")
	await _tunggu(0.3)
	periksa(bara.is_alive() and bara.hp >= int(bara.max_hp * 0.8), "HP pulih hampir penuh (%d/%d)" % [bara.hp, bara.max_hp])
	periksa(bara.is_invulnerable(), "dapat perisai sebentar setelah ditolong")
	periksa(not perang._over, "tidak game over")

	# Gelombang 1 & 2 dibersihkan cepat, gelombang 3 dibiarkan sampai meriam.
	var meriam := false
	var t := 0.0
	while t < 90.0 and not perang._over:
		var idx: int = perang._spawner.current
		if idx < 2:
			for e in perang.living_enemies():
				e.hurt(9999, Vector2.RIGHT, 0.0)
		elif perang.cannon_fired and not meriam:
			await _baca_dialog("meriam")
			if _pernah("BAR, MENYINGKIRLAH!"):
				meriam = true
				await _tunggu(1.0)
				await _jepret("12_meriam")
				periksa(perang.living_enemies().size() == 1,
					"meriam menyisakan 1 musuh untuk Bara (%d)" % perang.living_enemies().size())
		elif meriam:
			for e in perang.living_enemies():
				e.hurt(9999, Vector2.RIGHT, 0.0)
		await _tunggu(0.1)
		t += 0.1
	periksa(meriam, "dialog: Reyhan 'BAR, MENYINGKIRLAH!'")
	periksa(perang._over, "pertarungan selesai")

	# 9. Penutup
	var penutup := await _tunggu_scene("PenutupBab1", 15.0)
	periksa(penutup != null, "babak PENUTUP muncul")
	if penutup == null:
		return
	periksa(GameSave.muat().get("beat") == Bab1.PENUTUP, "titik simpan: penutup")
	await _tunggu(3.0)
	await _jepret("13_foto")
	await _baca_dialog("penutup")
	periksa(_pernah("Aku pulang..."), "dialog: 'Aku pulang...'")
	periksa(_pernah("Selamat pulang!"), "dialog: semua 'Selamat pulang!'")
	await _tunggu(7.5)
	await _jepret("14_sinyal")
	periksa(penutup.get_node("Sinyal/Baris1").text.contains("10x lebih besar"), "teks sinyal 10x lebih besar")
	periksa(penutup.get_node("Sinyal/Baris2").text == "[chapter 2: ???]", "teks [chapter 2: ???]")
	var menu := await _tunggu_scene("MainMenuAwal", 12.0)
	periksa(menu != null, "kembali ke main menu setelah tamat")
	periksa(GameSave.muat().get("beat") == Bab1.TAMAT, "titik simpan: bab 1 tamat")


## Simpan di BENGKEL setelah dapat tugas & tangan beres, lalu lanjutkan:
## cerita harus pulih, dan alarm harus tetap bisa terjadi.
func tes_lanjutkan() -> void:
	ShipStory.reset()
	ShipStory.intro_kamar_selesai = true
	ShipStory.ventilasi_bersih = true
	ShipStory.haikal_sudah_panggil = true
	ShipStory.felix_sudah_bicara = true
	ShipStory.tangan_wahana_beres = true
	ShipStory.perang_bab1_mulai = true   # sengaja: tidak boleh ikut terpulihkan
	Bab1.simpan(Bab1.BENGKEL)
	ShipStory.reset()

	Bab1.lanjutkan()
	var bengkel := await _tunggu_scene("BengkelBab1") as ShipRoom
	periksa(bengkel != null, "lanjutkan: masuk ke bengkel")
	if bengkel == null:
		return
	periksa(ShipStory.felix_sudah_bicara and ShipStory.tangan_wahana_beres, "lanjutkan: kemajuan cerita pulih")
	periksa(not ShipStory.kaki_wahana_beres, "lanjutkan: kaki masih perlu diperbaiki")
	periksa(not ShipStory.perang_bab1_mulai, "lanjutkan: alarm tidak terlewat")
	periksa(bengkel.get_node("Interaksi/PerbaikiKaki").enabled, "lanjutkan: titik perbaikan kaki aktif")
	periksa(not bengkel.get_node("Interaksi/PerbaikiTangan").enabled, "lanjutkan: tangan tidak perlu diulang")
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


func _tunggu_node(di: Node, kelas: String, batas := 6.0) -> Node:
	var t := 0.0
	while t < batas and is_instance_valid(di):
		var ada := di.find_children("*", kelas, true, false)
		if not ada.is_empty():
			return ada[0]
		await get_tree().process_frame
		t += get_process_delta_time()
	return null


## Kotak dialog yang sedang aktif (di scene mana pun), atau null.
func _dialog() -> DialogueBox:
	for n in get_tree().root.find_children("*", "DialogueBox", true, false):
		if (n as DialogueBox).is_active():
			return n
	return null


## Tunggu dialog muncul, catat tiap barisnya, dan majukan sampai habis.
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
	while is_instance_valid(box) and box.is_active():
		if box._index != terakhir and box._index < box._lines.size():
			terakhir = box._index
			var baris: Dictionary = box._lines[terakhir]
			var teks := "%s: %s" % [baris.get("name", ""), baris.get("text", "")]
			_dialog_terlihat.append(teks)
			print("    [%s] %s" % [tag, teks])
			await _tunggu(0.15)
			box._advance()
			await _tunggu(0.02)
			box._advance()
		await get_tree().process_frame


func _pernah(potongan: String) -> bool:
	for s in _dialog_terlihat:
		if s.to_lower().contains(potongan.to_lower()):
			return true
	return false


## Bunuh semua musuh di arena (termasuk yang belum muncul) secepatnya.
func _bunuh_semua(arena: BattleArena) -> void:
	var t := 0.0
	while t < 15.0 and not arena._over:
		for e in arena.living_enemies():
			e.hurt(9999, Vector2.RIGHT, 0.0)
		await _tunggu(0.1)
		t += 0.1


## Selesaikan puzzle kabel lewat kodenya: tarik tiap kabel ke soket sewarna.
## Satu kali sengaja salah soket dulu, untuk memastikan salah = ditolak.
func _main_puzzle(p: PuzzleKabel) -> void:
	await _tunggu(0.2)
	var n := p.sambungan.size()
	# Salah dulu: kabel 0 ke soket yang bukan miliknya DAN sedang kosong
	# (soket yang masih dipakai kabel lain ditolak karena "sudah terpakai",
	# bukan karena warnanya salah — itu aturan yang berbeda).
	var kosong := -1
	for s in range(1, n):
		if not p._terpakai(s, 0):
			kosong = s
			break
	if kosong > 0:
		p._mouse = p._ujung(0)
		p._mulai_tarik()
		p._mouse = p._soket(kosong)
		p._lepas_tarik()
		periksa(p.sambungan[0] == -1 and p.salah == 1,
			"puzzle: kabel merah ke soket %d ditolak (salah warna)" % kosong)
	for i in n:
		p._mouse = p._ujung(i)
		p._mulai_tarik()
		# Soket tujuan mungkin masih dipakai kabel yang ketuker: cabut dulu.
		for j in n:
			if j != i and p.sambungan[j] == i:
				var simpan := p._ditarik
				p._ditarik = -1
				p.sambungan[j] = -1
				p._ditarik = simpan
		p._mouse = p._soket(i)
		p._lepas_tarik()
	periksa(p._beres, "puzzle: semua kabel tersambung benar")
	await p.selesai


## Selesaikan minigame bersih-bersih 3 tahap lewat kodenya.
func _main_bersih(mg: BersihVentilasi) -> void:
	# Tahap 1: 1 kali meleset (uji sampah balik), lalu 3 tekanan pas.
	var urutan := [TimingBar.Result.MISS, TimingBar.Result.PERFECT,
		TimingBar.Result.GOOD, TimingBar.Result.PERFECT]
	var combo_terlihat: Array[int] = []
	var jepret_sekali := true
	for hasil in urutan:
		var bar := await _tunggu_node(mg, "TimingBar", 4.0) as TimingBar
		if bar == null:
			break
		if jepret_sekali:
			jepret_sekali = false
			await _jepret("05_ventilasi_tahap1")
		bar._finish(hasil)
		await _tunggu(0.4)
		combo_terlihat.append(mg.combo)
	periksa(str(combo_terlihat) == "[0, 1, 2, 3]", "tahap 1: meleset->0 lalu 1,2,3 (%s)" % [combo_terlihat])

	# Tunggu masuk tahap 2 (angkat kotoran).
	var t := 0.0
	while mg.tahap != BersihVentilasi.Tahap.ANGKAT and t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	periksa(mg.tahap == BersihVentilasi.Tahap.ANGKAT, "pindah ke tahap angkat kotoran")
	await _jepret("05b_ventilasi_angkat")
	# Uji "jatuh balik": seret satu kotoran, lepas di luar tong.
	var g := mg._kotoran[0]
	mg._mouse = g["pos"]; mg._ambil_kotoran()
	# Seret = gerak mouse: perbarui posisi gumpalan seperti _gui_input.
	mg._mouse = mg._papan.position + Vector2(20, 20)
	if mg._diseret >= 0:
		mg._kotoran[mg._diseret]["pos"] = mg._mouse + mg._seret_offset
	mg._lepas_kotoran()
	periksa(not g["aman"] and mg.meleset >= 1, "kotoran dilepas di luar tong jatuh balik")
	# Angkat semua ke tong.
	var aman := 0
	for k in mg._kotoran:
		mg._mouse = k["pos"]; mg._ambil_kotoran()
		mg._mouse = mg._tong.get_center()
		if mg._diseret >= 0:
			mg._kotoran[mg._diseret]["pos"] = mg._mouse + mg._seret_offset
		mg._lepas_kotoran()
		if k["aman"]:
			aman += 1
		await _tunggu(0.03)
	periksa(aman == mg._kotoran.size(), "semua kotoran masuk tong (%d)" % aman)

	# Tunggu tahap 3 (gosok kerak).
	t = 0.0
	while mg.tahap != BersihVentilasi.Tahap.GOSOK and t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	periksa(mg.tahap == BersihVentilasi.Tahap.GOSOK, "pindah ke tahap gosok kerak")
	await _jepret("05c_ventilasi_gosok")
	# Gosok tiap kerak dengan gerakan bolak-balik yang panjang.
	mg._menggosok = true
	for k in mg._kerak.duplicate():
		for _i in 40:
			if k["sisa"] <= 0.0:
				break
			mg._gosok(k["pos"] + Vector2(-14, 0), k["pos"])
			mg._gosok(k["pos"], k["pos"] + Vector2(14, 0))
	mg._menggosok = false
	periksa(mg._sisa_kerak() == 0, "semua kerak tergosok bersih")
	await mg.selesai


## Gerakkan Bara ke zona pintu supaya pintunya memicu pindah babak.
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
	Kemajuan.reset()   # tes menandai tutorial selesai; jangan tinggalkan di data pemain
	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)


# ------------------------------------------------------------------ main menu

## Kotak LANJUT / MULAI BARU di main menu: muncul hanya kalau ada simpanan
## yang bisa dilanjutkan, dan pilihan Story tidak bocor ke Endless.
func tes_menu_simpanan() -> void:
	ShipStory.reset()
	ShipStory.ventilasi_bersih = true
	Bab1.simpan(Bab1.LORONG)

	var menu: Control = load("res://MainMenuAwal.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _tunggu(0.5)

	# Masuk ke kartu mode tanpa menunggu animasi pembuka.
	menu._intro_playing = false
	menu._on_start_pressed()
	await _tunggu(0.6)
	periksa(menu._phase == menu.Phase.MODE, "menu: kartu mode terbuka")

	# STORY: panel MULAI STORY muncul (kesulitan + bab), belum masuk game.
	menu._choose_mode(true)
	await _tunggu(0.4)
	var panel: PanelCerita = menu._panel_cerita
	periksa(panel != null and panel.visible, "menu: panel MULAI STORY muncul saat STORY")
	periksa(menu._phase == menu.Phase.MODE, "menu: belum berangkat sebelum dipilih")
	if panel != null:
		periksa(panel._btn_bab.has(0), "menu: ada tombol LANJUT karena ada simpanan")
		periksa(panel._label_bab.text.contains("Lorong"), "menu: panel menyebut babak simpanan (%s)" % panel._label_bab.text)
		periksa(panel.modulate.a > 0.0, "menu: panel terlihat (alpha %.2f)" % panel.modulate.a)

	# ESC menutup panel, lalu pemain memilih ENDLESS: tidak boleh ikut "lanjut".
	menu._tutup_panel_cerita()
	await _tunggu(0.2)
	periksa(not panel.visible, "menu: ESC menutup panel cerita")
	menu._choose_mode(false)
	await _tunggu(0.3)
	periksa(not menu._lanjutkan, "menu: ENDLESS tidak mewarisi pilihan LANJUT")
	periksa(not GameState.story_mode, "menu: ENDLESS mematikan story_mode")

	menu.queue_free()
	await _tunggu(0.3)
	GameState.story_mode = true
	GameSave.hapus()
	ShipStory.reset()
