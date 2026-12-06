class_name Bab3
extends RefCounted
## ALUR BAB 3 — "TUHAN, APAKAH INI TAKDIRNYA?".
##
## Pola sama persis dengan Chapter/Chapter2/Bab2.gd: satu tempat untuk urutan
## cerita, titik simpan otomatisnya, dan scene tiap babak. Tiap scene babak
## tidak memanggil scene berikutnya langsung — ia cukup `Bab3.lanjut(...)`, dan
## file ini yang memutuskan ke mana. Folder DalamKapal/ TIDAK diubah: ruangan
## yang dipakai di sini adalah scene turunan / scene baru di folder ini.
##
## Urutan (naskah "Chapter 3 - Wijayakusuma (Kalpataru)"):
##   JUDUL      layar hitam "CHAPTER 3 / TUHAN, APAKAH INI TAKDIRNYA?"
##   ANJUNGAN   Adegan 1 + 2: kapal rusak pasca-Bab 2 (lampu darurat, percikan,
##              sunyi), pintu palka lab macet terbuka, Roiyan (kru ke-5) keluar
##              membawa benih Kalpataru & menitipkannya ke Bara
##   PELARIAN   Adegan 3: kemudi darurat, 90 detik menghindari asteroid sambil
##              dikejar Batara Kala (peringatan merah 1.5 dtk sebelum serudukan)
##   BOS        Adegan 4: mesin samping meledak, Bara meluncur dengan WAHANA;
##              lawan bos 1 (fase 1 saja, sementara). HP bos 15% -> kontrol
##              dikunci, raungan ultrasonik, laser pemusnah ke kapal
##   PENGORBANAN  Adegan 5: kapal Reyhan menabrak Batara Kala, ledakan reaktor
##   EPILOG     Adegan 6: anjungan sunyi, Bara memeriksa jaket Reyhan,
##              foto polaroid & "Good bye, pilot from Wijayakusuma."
##
## Bab 3 dimasuki dari simpanan "bab 2 tamat" (lihat Chapter/BabFlow.gd), jadi
## tas & senjata Bara dari bab sebelumnya ikut terbawa.

const BAB := 3

# ------------------------------------------------------------------ babak

const JUDUL := "judul"
const ANJUNGAN := "anjungan"
const PELARIAN := "pelarian"
const BOS := "bos"
const PENGORBANAN := "pengorbanan"
const EPILOG := "epilog"
## Bab 3 tamat. Dipakai simpanan saja (tidak ada scene-nya).
const TAMAT := "tamat"

## Scene tiap babak.
const SCENE := {
	JUDUL: "res://Chapter/Chapter3/JudulBab3.tscn",
	ANJUNGAN: "res://Chapter/Chapter3/AnjunganBab3.tscn",
	PELARIAN: "res://Chapter/Chapter3/PelarianBab3.tscn",
	BOS: "res://Chapter/Chapter3/BosBab3.tscn",
	PENGORBANAN: "res://Chapter/Chapter3/PengorbananBab3.tscn",
	EPILOG: "res://Chapter/Chapter3/EpilogBab3.tscn",
}

## Nama babak untuk tombol LANJUT main menu.
const JUDUL_BABAK := {
	JUDUL: "Awal bab",
	ANJUNGAN: "Kru ke-5",
	PELARIAN: "Sabuk asteroid",
	BOS: "Tekad Bara",
	PENGORBANAN: "Reyhan",
	EPILOG: "Jaket Reyhan",
	TAMAT: "Bab 3 selesai",
}

const MAIN_MENU := "res://MainMenuAwal.tscn"


# ------------------------------------------------------------------ jalan

## Mulai Bab 3 dari awal. Dipanggil saat pemain melanjutkan dari "Bab 2 tamat":
## tas & senjata Bara TIDAK dikosongkan, hanya kemajuan cerita Bab 3 direset.
static func mulai_baru() -> void:
	GameState.story_mode = true
	Bab3Story.reset()
	simpan(JUDUL)
	await SceneManager.change_scene(SCENE[JUDUL])


## Lanjutkan Bab 3 dari simpanan. `data` = isi GameSave.muat() (sudah dipastikan
## bab 3) — tas/senjata dipulihkan pemanggil (BabFlow).
static func lanjutkan(data: Dictionary) -> void:
	var babak := String(data.get("beat", ""))
	if not SCENE.has(babak):
		await mulai_baru()
		return
	GameState.story_mode = true
	Bab3Story.reset()
	_pulihkan_cerita(data.get("cerita", {}) as Dictionary)
	await SceneManager.change_scene(SCENE[babak])


## Scene tempat simpanan Bab 3 akan melanjutkan (untuk layar loading main menu).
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
		push_error("Bab3.lanjut: babak '%s' tidak dikenal" % babak)
		return
	await SceneManager.change_scene(SCENE[babak])


## Titik simpan: babak yang akan dimainkan + kemajuan cerita saat ini.
static func simpan(babak: String) -> void:
	GameSave.simpan(BAB, babak, _rekam_cerita())


# ------------------------------------------------------------------ kemajuan cerita

static func _rekam_cerita() -> Dictionary:
	return {
		"benih_dititipkan": Bab3Story.benih_dititipkan,
		"pelarian_selesai": Bab3Story.pelarian_selesai,
	}


static func _pulihkan_cerita(cerita: Dictionary) -> void:
	Bab3Story.benih_dititipkan = bool(cerita.get("benih_dititipkan", false))
	Bab3Story.pelarian_selesai = bool(cerita.get("pelarian_selesai", false))
	# Bos, pengorbanan & jaket selalu dimainkan ulang dari awal babaknya.
	Bab3Story.reyhan_gugur = false
	Bab3Story.jaket_diperiksa = false
