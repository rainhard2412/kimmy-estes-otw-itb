class_name Bab1
extends RefCounted
## ALUR BAB 1 — "MULAI DARI DASAR".
##
## Satu tempat untuk urutan cerita Bab 1, titik simpan otomatisnya, dan nama
## scene tiap babak. Scene-scene bab ini tidak saling memanggil langsung: tiap
## scene cukup bilang "babak ini selesai" lewat `lanjut(...)`, dan file ini yang
## memutuskan ke mana berikutnya. Jadi urutan cerita bisa dibaca & diubah di
## satu layar, tanpa mengubah satu pun ruangan.
##
## Urutan:
##   JUDUL  layar hitam "CHAPTER 1 / MULAI DARI DASAR"
##   MIMPI  langsung bertarung (1 Kapak) — pengenalan: "pencet Z buat nyerang"
##   KAMAR  ternyata mimpi: Bara kaget bangun, Reyhan mendobrak pintu
##   VENTILASI  bersihkan ventilasi (minigame tekan-pas-hijau, 3x)
##   LORONG  Haikal memanggil Bara ke bengkel
##   BENGKEL  Felix memberi tugas, lalu 2 puzzle kabel; selesai -> alarm darurat
##   PERANG  3 gelombang Batara Kala, meriam Reyhan menolong di gelombang 3
##   PENUTUP  foto bersama, lalu bocoran Bab 2
##
## Titik simpan: setiap babak di atas disimpan otomatis begitu babak sebelumnya
## tuntas (lihat `lanjut`). Main menu memakai itu untuk tombol LANJUT.
##
## Kemajuan cerita di dalam kapal tetap disimpan di ShipStory (dipakai semua
## ruangan); file ini yang menuliskannya ke simpanan dan memulihkannya lagi.

const BAB := 1

# ------------------------------------------------------------------ babak

const JUDUL := "judul"
const MIMPI := "mimpi"
const KAMAR := "kamar"
const VENTILASI := "ventilasi"
const LORONG := "lorong"
const BENGKEL := "bengkel"
const PERANG := "perang"
const PENUTUP := "penutup"
## Bab 1 tamat. Dipakai simpanan saja (tidak ada scene-nya).
const TAMAT := "tamat"

## Scene tiap babak.
const SCENE := {
	JUDUL: "res://Chapter/Chapter1/JudulBab1.tscn",
	MIMPI: "res://Chapter/Chapter1/MimpiBab1.tscn",
	KAMAR: "res://Chapter/Chapter1/KamarBab1.tscn",
	VENTILASI: "res://Chapter/Chapter1/VentilasiBab1.tscn",
	LORONG: "res://Chapter/Chapter1/LorongBab1.tscn",
	BENGKEL: "res://Chapter/Chapter1/BengkelBab1.tscn",
	PERANG: "res://Chapter/Chapter1/PerangBab1.tscn",
	PENUTUP: "res://Chapter/Chapter1/PenutupBab1.tscn",
}

## Nama babak untuk ditampilkan di tombol LANJUT main menu.
const JUDUL_BABAK := {
	JUDUL: "Awal bab",
	MIMPI: "Mimpi pertarungan",
	KAMAR: "Kamar kru",
	VENTILASI: "Ruang ventilasi",
	LORONG: "Lorong kapal",
	BENGKEL: "Bengkel W.A.H.A.N.A",
	PERANG: "Pertarungan di luar kapal",
	PENUTUP: "Pulang",
	TAMAT: "Bab 1 selesai",
}

const MAIN_MENU := "res://MainMenuAwal.tscn"


# ------------------------------------------------------------------ jalan

## Mulai Bab 1 dari awal (dipanggil main menu lewat tombol START).
static func mulai_baru() -> void:
	GameState.story_mode = true
	Kemajuan.tutup_sementara()
	ShipStory.reset()
	Inventory.clear()
	simpan(JUDUL)
	await SceneManager.change_scene(SCENE[JUDUL])


## Lanjutkan dari simpanan. Kalau simpanannya tidak ada / rusak, mulai dari awal.
static func lanjutkan() -> void:
	var data := GameSave.muat()
	var babak := String(data.get("beat", ""))
	if data.is_empty() or not SCENE.has(babak):
		await mulai_baru()
		return
	GameState.story_mode = true
	Kemajuan.tutup_sementara()
	ShipStory.reset()
	_pulihkan_cerita(data.get("cerita", {}) as Dictionary)
	Inventory.load_save(data.get("inventory", {}) as Dictionary, data.get("equipment", {}) as Dictionary)
	await SceneManager.change_scene(SCENE[babak])


## Scene tempat simpanan akan melanjutkan (untuk layar loading main menu).
## Tanpa simpanan yang sah: layar judul Bab 1.
static func scene_simpanan() -> String:
	var babak := String(GameSave.muat().get("beat", ""))
	return SCENE.get(babak, SCENE[JUDUL])


## Babak ini tuntas: catat babak berikutnya ke simpanan, lalu pindah ke sana.
## Dipakai semua scene Bab 1, mis. dari ruang ventilasi: `Bab1.lanjut(Bab1.LORONG)`.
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
		push_error("Bab1.lanjut: babak '%s' tidak dikenal" % babak)
		return
	await SceneManager.change_scene(SCENE[babak])


## Titik simpan: babak yang akan dimainkan + kemajuan cerita saat ini.
static func simpan(babak: String) -> void:
	GameSave.simpan(BAB, babak, _rekam_cerita())


## Ringkasan simpanan untuk tombol LANJUT, atau "" kalau tidak ada yang bisa
## dilanjutkan. Bab 1 yang sudah tamat belum punya lanjutan (Bab 2 belum ada),
## jadi tidak ditawarkan: START langsung memulai Bab 1 dari awal.
static func ringkasan_simpanan() -> String:
	if not SCENE.has(String(GameSave.muat().get("beat", ""))):
		return ""
	return GameSave.ringkasan(JUDUL_BABAK)


# ------------------------------------------------------------------ kemajuan cerita

## Kemajuan cerita yang perlu ikut tersimpan. Satu tempat: kalau nanti ada
## penanda cerita baru, tambahkan di sini saja (dan di `_pulihkan_cerita`).
static func _rekam_cerita() -> Dictionary:
	return {
		"intro_kamar_selesai": ShipStory.intro_kamar_selesai,
		"ventilasi_bersih": ShipStory.ventilasi_bersih,
		"haikal_sudah_panggil": ShipStory.haikal_sudah_panggil,
		"felix_sudah_bicara": ShipStory.felix_sudah_bicara,
		"tangan_wahana_beres": ShipStory.tangan_wahana_beres,
		"kaki_wahana_beres": ShipStory.kaki_wahana_beres,
		"bab1_selesai": ShipStory.bab1_selesai,
	}


static func _pulihkan_cerita(cerita: Dictionary) -> void:
	ShipStory.intro_kamar_selesai = bool(cerita.get("intro_kamar_selesai", false))
	ShipStory.ventilasi_bersih = bool(cerita.get("ventilasi_bersih", false))
	ShipStory.haikal_sudah_panggil = bool(cerita.get("haikal_sudah_panggil", false))
	ShipStory.felix_sudah_bicara = bool(cerita.get("felix_sudah_bicara", false))
	ShipStory.tangan_wahana_beres = bool(cerita.get("tangan_wahana_beres", false))
	ShipStory.kaki_wahana_beres = bool(cerita.get("kaki_wahana_beres", false))
	ShipStory.bab1_selesai = bool(cerita.get("bab1_selesai", false))
	# Alarm & pertarungan selalu dimainkan ulang dari awal babaknya, jadi
	# penandanya tidak ikut dipulihkan: kalau tidak, memuat simpanan di babak
	# BENGKEL akan membuat alarmnya dilewati dan Bara terjebak di bengkel.
	ShipStory.perang_bab1_mulai = false
