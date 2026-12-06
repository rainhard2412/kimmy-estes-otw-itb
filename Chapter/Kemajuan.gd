class_name Kemajuan
extends RefCounted
## KEMAJUAN GAME — bab mana yang sudah tamat & fitur apa yang sudah terbuka.
##
## Dipakai main menu untuk membuka Chapter 2/3/4 & COMBAT (Endless), dan dipakai
## ruangan kapal untuk membuka TAS / MERAKIT / senjata.
##
## Disimpan di file sendiri (`user://kemajuan_wijayakusuma.cfg`), BUKAN di
## GameSave: titik simpan cerita boleh dihapus / mulai baru, tapi bab yang sudah
## pernah ditamatkan tetap terbuka (seperti "chapter select" di game lain).
##
## Aturan buka (permintaan pemilik):
##   Chapter 1  selalu terbuka
##   Chapter 2  setelah Chapter 1 tamat
##   Chapter 3  setelah Chapter 2 tamat
##   Chapter 4  setelah Chapter 3 tamat
##   COMBAT (Endless), MERAKIT/senjata, COLLECTION: setelah Chapter 2 tamat
##   (naskah: "Craft sama senjata unlock di ch 2", "endless sebelum chapter 2")
##
## Pakai:
##     Kemajuan.bab_terbuka(3)          # boleh main Chapter 3?
##     Kemajuan.tandai_tamat(1)         # Chapter 1 tamat (dipanggil Bab1.lanjut)
##     if Kemajuan.senjata_terbuka(): ...

const PATH_ASLI := "user://kemajuan_wijayakusuma.cfg"
## File khusus TES: tes otomatis menandai bab tamat, mereset, dsb. Dengan `mode_uji()`
## semuanya terjadi di file ini, jadi kemajuan pemain sungguhan TIDAK PERNAH tersentuh.
const PATH_UJI := "user://kemajuan_UJI_jangan_dipakai.cfg"
static var PATH := PATH_ASLI
## Bab paling tinggi yang ada di game.
const BAB_TERAKHIR := 4

## Bab yang sudah tamat (diisi dari file saat pertama dibaca).
static var _tamat := {}
static var _sudah_muat := false


static func _muat() -> void:
	if _sudah_muat:
		return
	_sudah_muat = true
	_tamat.clear()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for bab in range(1, BAB_TERAKHIR + 1):
		if bool(cfg.get_value("tamat", str(bab), false)):
			_tamat[bab] = true
	_tutorial = bool(cfg.get_value("info", "tutorial", false))


static func _simpan() -> void:
	var cfg := ConfigFile.new()
	for bab: int in _tamat:
		cfg.set_value("tamat", str(bab), true)
	cfg.set_value("info", "tutorial", _tutorial)
	var err := cfg.save(PATH)
	if err != OK:
		push_warning("Kemajuan: gagal menyimpan (%d)" % err)


## KHUSUS TES: pakai file kemajuan terpisah & mulai dari kosong. Panggil di awal tes.
static func mode_uji() -> void:
	PATH = PATH_UJI
	_sudah_muat = false
	_tamat.clear()
	_sementara = false
	_tutorial = false
	if FileAccess.file_exists(PATH_UJI):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH_UJI))


## Bab `bab` sudah pernah ditamatkan?
static func bab_tamat(bab: int) -> bool:
	_muat()
	return bool(_tamat.get(bab, false))


## Catat bahwa bab `bab` tamat. Dipanggil `Bab*.lanjut(TAMAT)`.
static func tandai_tamat(bab: int) -> void:
	_muat()
	if _tamat.has(bab):
		return
	_tamat[bab] = true
	_simpan()
	print("[Kemajuan] Chapter %d tamat -> fitur baru terbuka" % bab)


## Bab `bab` boleh dimainkan? (Bab 1 selalu; sisanya butuh bab sebelumnya tamat.)
static func bab_terbuka(bab: int) -> bool:
	if bab <= 1:
		return true
	return bab_tamat(bab - 1)


## Bab tertinggi yang boleh dimainkan sekarang.
static func bab_tertinggi() -> int:
	var n := 1
	for bab in range(2, BAB_TERAKHIR + 1):
		if bab_terbuka(bab):
			n = bab
	return n


# ------------------------------------------------------------------ fitur

## Fitur rakit senjata & TAS penuh: terbuka setelah Chapter 2 tamat. Selama
## Chapter 2 sendiri, Felix mengajari merakit di bengkel — jadi di dalam Bab 2
## ruangan bengkel membukanya sendiri lewat `buka_sementara()`.
static func senjata_terbuka() -> bool:
	return bab_tamat(2) or _sementara


## COMBAT / Endless Mode: terbuka setelah Chapter 2 tamat.
static func combat_terbuka() -> bool:
	return bab_tamat(2)


## COLLECTION di main menu: ikut Chapter 2.
static func koleksi_terbuka() -> bool:
	return bab_tamat(2)


## Tutorial pertarungan pertama (Bab 1, mimpi) sudah diselesaikan? Dicatat ke file
## supaya tidak diulang tiap mulai bab dari awal (tapi `paksa_tutorial` bisa).
static func tutorial_selesai() -> bool:
	_muat()
	return _tutorial


static func tandai_tutorial() -> void:
	_muat()
	if _tutorial:
		return
	_tutorial = true
	_simpan()


static var _tutorial := false


## Dibuka sementara untuk satu sesi (dipakai Bab 2 saat Felix mengajari
## merakit, supaya pemain bisa langsung mencoba sebelum babnya tamat).
static var _sementara := false


static func buka_sementara() -> void:
	_sementara = true


## Tutup lagi fitur yang dibuka sementara (mulai bab dari awal).
static func tutup_sementara() -> void:
	_sementara = false


## Teks keterangan kunci untuk UI, mis. "Terbuka setelah Chapter 1".
static func syarat_bab(bab: int) -> String:
	if bab <= 1:
		return ""
	return "Terbuka setelah\nChapter %d" % (bab - 1)


## Hapus semua kemajuan (tombol debug / tes).
static func reset() -> void:
	_muat()
	_tamat.clear()
	_sementara = false
	_tutorial = false
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
