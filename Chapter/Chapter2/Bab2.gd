class_name Bab2
extends RefCounted
## ALUR BAB 2 — "APA MEMANG HARUS SEPERTI INI".
##
## Pola sama persis dengan Chapter/Chapter1/Bab1.gd: satu tempat untuk urutan
## cerita, titik simpan otomatisnya, dan scene tiap babak. Tiap scene babak
## tidak memanggil scene berikutnya langsung — ia cukup `Bab2.lanjut(...)`, dan
## file ini yang memutuskan ke mana. Ruangan DalamKapal/ TIDAK diubah: scene
## bengkelnya adalah turunan, seperti di Bab 1.
##
## Urutan:
##   JUDUL       layar hitam "CHAPTER 2 / APA MEMANG HARUS SEPERTI INI"
##   KEWALAHAN   pertarungan: musuh (termasuk Dukun & Mbah) tidak habis-habis,
##               Bara memaksa sendirian sampai Reyhan & Felix turun tangan dan
##               kapal kena serangan -> rusak
##   LORONG      kru memarahi Bara, Haikal melerai; benahi 2 lubang di lambung
##               kapal (minigame tambal pelat + las), lalu ke bengkel
##   BENGKEL     Felix mengajari merakit senjata & kemampuan WAHANA (minigame
##               cetak biru); ditutup pengumuman dari pusat (POV Haikal) +
##               perintah menyelidiki area team 1 & 5
##   BOS         sampai di lokasi: objek bangkit jadi bos (2 fase), Bara memaksa
##               bertarung meski diperintah mundur
##   PENUTUP     dialog di luar angkasa + foto kapal yang rusak parah
##
## Bab 2 dimasuki dari simpanan "bab 1 tamat" (lihat Chapter/BabFlow.gd), jadi
## tas & senjata Bara dari Bab 1 ikut terbawa.

const BAB := 2

# ------------------------------------------------------------------ babak

const JUDUL := "judul"
const KEWALAHAN := "kewalahan"
const LORONG := "lorong"
const BENGKEL := "bengkel"
const BOS := "bos"
const PENUTUP := "penutup"
## Bab 2 tamat. Dipakai simpanan saja (tidak ada scene-nya).
const TAMAT := "tamat"

## Scene tiap babak.
const SCENE := {
	JUDUL: "res://Chapter/Chapter2/JudulBab2.tscn",
	KEWALAHAN: "res://Chapter/Chapter2/KewalahanBab2.tscn",
	LORONG: "res://Chapter/Chapter2/LorongBab2.tscn",
	BENGKEL: "res://Chapter/Chapter2/BengkelBab2.tscn",
	BOS: "res://Chapter/Chapter2/BosBab2.tscn",
	PENUTUP: "res://Chapter/Chapter2/PenutupBab2.tscn",
}

## Nama babak untuk tombol LANJUT main menu.
const JUDUL_BABAK := {
	JUDUL: "Awal bab",
	KEWALAHAN: "Bara kewalahan",
	LORONG: "Benahi lambung kapal",
	BENGKEL: "Bengkel: rakit senjata",
	BOS: "Objek di area team 1 & 5",
	PENUTUP: "Pulang",
	TAMAT: "Bab 2 selesai",
}

const MAIN_MENU := "res://MainMenuAwal.tscn"


# ------------------------------------------------------------------ jalan

## Mulai Bab 2 dari awal. Dipanggil saat pemain melanjutkan dari "Bab 1 tamat":
## tas & senjata Bara TIDAK dikosongkan (dibawa dari Bab 1), hanya kemajuan
## cerita Bab 2 yang direset.
static func mulai_baru() -> void:
	GameState.story_mode = true
	Bab2Story.reset()
	simpan(JUDUL)
	await SceneManager.change_scene(SCENE[JUDUL])


## Lanjutkan Bab 2 dari simpanan. `data` = isi GameSave.muat() (sudah dipastikan
## bab 2) — tas/senjata & kemajuan cerita dipulihkan pemanggil (BabFlow).
static func lanjutkan(data: Dictionary) -> void:
	var babak := String(data.get("beat", ""))
	if not SCENE.has(babak):
		await mulai_baru()
		return
	GameState.story_mode = true
	Bab2Story.reset()
	_pulihkan_cerita(data.get("cerita", {}) as Dictionary)
	await SceneManager.change_scene(SCENE[babak])


## Scene tempat simpanan Bab 2 akan melanjutkan (untuk layar loading main menu).
static func scene_simpanan(beat: String) -> String:
	return SCENE.get(beat, SCENE[JUDUL])


## Babak ini tuntas: catat babak berikutnya ke simpanan, lalu pindah ke sana.
static func lanjut(babak: String) -> void:
	# Cutscene yang ditonton ulang dari COLLECTION: tidak menyimpan, kembali ke menu.
	if Koleksi.selesai_tonton():
		return
	Koleksi.catat(BAB, babak)
	simpan(babak)
	if babak == TAMAT:
		# Bab tamat: catat supaya bab & fitur berikutnya terbuka di main menu.
		Kemajuan.tandai_tamat(BAB)
		await SceneManager.change_scene(MAIN_MENU)
		return
	if not SCENE.has(babak):
		push_error("Bab2.lanjut: babak '%s' tidak dikenal" % babak)
		return
	await SceneManager.change_scene(SCENE[babak])


## Titik simpan: babak yang akan dimainkan + kemajuan cerita saat ini.
static func simpan(babak: String) -> void:
	GameSave.simpan(BAB, babak, _rekam_cerita())


# ------------------------------------------------------------------ kemajuan cerita

static func _rekam_cerita() -> Dictionary:
	return {
		"kewalahan_selesai": Bab2Story.kewalahan_selesai,
		"dimarahi": Bab2Story.dimarahi,
		"lambung_1_beres": Bab2Story.lambung_1_beres,
		"lambung_2_beres": Bab2Story.lambung_2_beres,
		"felix_ajari_rakit": Bab2Story.felix_ajari_rakit,
		"senjata_dirakit": Bab2Story.senjata_dirakit,
		"perintah_selidiki": Bab2Story.perintah_selidiki,
		"bos_kalah": Bab2Story.bos_kalah,
	}


static func _pulihkan_cerita(cerita: Dictionary) -> void:
	Bab2Story.kewalahan_selesai = bool(cerita.get("kewalahan_selesai", false))
	Bab2Story.dimarahi = bool(cerita.get("dimarahi", false))
	Bab2Story.lambung_1_beres = bool(cerita.get("lambung_1_beres", false))
	Bab2Story.lambung_2_beres = bool(cerita.get("lambung_2_beres", false))
	Bab2Story.felix_ajari_rakit = bool(cerita.get("felix_ajari_rakit", false))
	Bab2Story.senjata_dirakit = bool(cerita.get("senjata_dirakit", false))
	# Pengumuman & bos selalu dimainkan ulang dari awal babaknya (seperti alarm
	# Bab 1), jadi penandanya tidak ikut dipulihkan.
	Bab2Story.perintah_selidiki = false
	Bab2Story.bos_kalah = false
