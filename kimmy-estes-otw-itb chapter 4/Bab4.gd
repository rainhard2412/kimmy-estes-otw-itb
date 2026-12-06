class_name Bab4
extends RefCounted
## ALUR BAB 4 (FINALE) — "End of Wijayakusuma".
##
## Pola sama persis dengan Chapter/Chapter3/Bab3.gd: satu tempat untuk urutan
## cerita, titik simpan otomatis, dan scene tiap babak. Scene babak tidak
## memanggil scene berikutnya langsung — ia cukup `Bab4.lanjut(...)`.
##
## Urutan (naskah "Chapter 4 - Finale"):
##   JUDUL       layar hitam judul bab
##   ANJUNGAN    Adegan 1: bayang-bayang pengkhianatan (Felix membocorkan sinyal)
##   DUEL        Adegan 2: duel Gundam Haikal vs Gundam Felix (animasi, keduanya gugur)
##   KEHANCURAN  Adegan 3: hologram Planet Kalpataru hancur, Amora datang
##   CRADLE      Adegan 4a: Bara vs A Cradle (Amora belum muncul; Cradle kalah -> Amora)
##   AMORA       Adegan 4b: Bara vs Amora (fase 1-2), fase 3 mustahil menang
##   PORTAL      Adegan 5: siasat Roiyan & dua portal
##   EPILOG      Adegan 6: Bara menjaga benih di koordinat abstrak
##   PENUTUP     layar penutup: bingkai ilustrasi kosong + kutipan
##
## Bab 4 dimasuki dari simpanan "bab 3 tamat" (lihat Chapter/BabFlow.gd), jadi
## tas & senjata Bara dari bab sebelumnya ikut terbawa.

const BAB := 4

## Semua file Chapter 4 ada di folder ini.
const DIR := "res://kimmy-estes-otw-itb chapter 4/"

# ------------------------------------------------------------------ babak

const JUDUL := "judul"
const ANJUNGAN := "anjungan"
const DUEL := "duel"
const KEHANCURAN := "kehancuran"
const CRADLE := "cradle"
const AMORA := "amora"
const PORTAL := "portal"
const EPILOG := "epilog"
const PENUTUP := "penutup"
## Bab 4 tamat. Dipakai simpanan saja (tidak ada scene-nya).
const TAMAT := "tamat"

const SCENE := {
	JUDUL: DIR + "JudulBab4.tscn",
	ANJUNGAN: DIR + "AnjunganBab4.tscn",
	DUEL: DIR + "DuelBab4.tscn",
	KEHANCURAN: DIR + "KehancuranBab4.tscn",
	CRADLE: DIR + "CradleBab4.tscn",
	AMORA: DIR + "AmoraBab4.tscn",
	PORTAL: DIR + "PortalBab4.tscn",
	EPILOG: DIR + "EpilogBab4.tscn",
	PENUTUP: DIR + "PenutupBab4.tscn",
}

## Nama babak untuk tombol LANJUT main menu.
const JUDUL_BABAK := {
	JUDUL: "Awal bab",
	ANJUNGAN: "Bayang-bayang pengkhianatan",
	DUEL: "Duel Gundam",
	KEHANCURAN: "Kalpataru hancur",
	CRADLE: "A Cradle",
	AMORA: "Amora",
	PORTAL: "Siasat Roiyan",
	EPILOG: "Penjaga benih",
	PENUTUP: "Akhir Wijayakusuma",
	TAMAT: "Bab 4 selesai",
}

const MAIN_MENU := "res://MainMenuAwal.tscn"


# ------------------------------------------------------------------ jalan

## Mulai Bab 4 dari awal. Tas & senjata Bara TIDAK dikosongkan, hanya kemajuan
## cerita Bab 4 yang direset.
static func mulai_baru() -> void:
	GameState.story_mode = true
	Bab4Story.reset()
	simpan(JUDUL)
	await SceneManager.change_scene(SCENE[JUDUL])


## Lanjutkan Bab 4 dari simpanan (`data` = GameSave.muat(), sudah dipastikan bab 4).
static func lanjutkan(data: Dictionary) -> void:
	var babak := String(data.get("beat", ""))
	if not SCENE.has(babak):
		await mulai_baru()
		return
	GameState.story_mode = true
	Bab4Story.reset()
	_pulihkan_cerita(data.get("cerita", {}) as Dictionary)
	await SceneManager.change_scene(SCENE[babak])


## Scene tempat simpanan Bab 4 akan melanjutkan (untuk layar loading main menu).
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
		push_error("Bab4.lanjut: babak '%s' tidak dikenal" % babak)
		return
	await SceneManager.change_scene(SCENE[babak])


static func simpan(babak: String) -> void:
	GameSave.simpan(BAB, babak, _rekam_cerita())


# ------------------------------------------------------------------ kemajuan cerita

static func _rekam_cerita() -> Dictionary:
	return {
		"pengkhianatan": Bab4Story.pengkhianatan_terungkap,
		"duel_selesai": Bab4Story.duel_selesai,
		"planet_hancur": Bab4Story.planet_hancur,
	}


static func _pulihkan_cerita(cerita: Dictionary) -> void:
	Bab4Story.pengkhianatan_terungkap = bool(cerita.get("pengkhianatan", false))
	Bab4Story.duel_selesai = bool(cerita.get("duel_selesai", false))
	Bab4Story.planet_hancur = bool(cerita.get("planet_hancur", false))
	# Bos, portal & epilog selalu dimainkan ulang dari awal babaknya.
	Bab4Story.segel_terlepas = false
	Bab4Story.portal_selesai = false
