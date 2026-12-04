class_name GameSave
extends RefCounted
## Simpanan permainan (satu slot) di `user://`.
##
## Dipakai oleh titik simpan otomatis: tiap kali cerita melewati satu babak
## penting (bangun tidur, ventilasi bersih, dapat tugas, tangan beres, kaki
## beres, sebelum perang, bab selesai), babak itu dicatat di sini. Main menu
## membaca file ini untuk menampilkan pilihan LANJUT.
##
## Isinya sengaja cuma data mentah (angka/teks/bool), bukan node atau scene,
## supaya file simpanan tetap bisa dibaca walau ruangan atau scene-nya nanti
## dipindah. Yang menerjemahkan "babak" jadi scene adalah Chapter/Chapter1/Bab1.gd.
##
## Pakai:
##     GameSave.simpan(1, Bab1.BEAT_VENTILASI, {"ventilasi_bersih": true})
##     if GameSave.ada():
##         var data := GameSave.muat()      # {"bab": 1, "beat": "...", "cerita": {...}, "inventory": {...}, "equipment": {...}}

const PATH := "user://simpanan_wijayakusuma.cfg"

## Versi format file. Dinaikkan kalau isi simpanan berubah bentuk, supaya
## simpanan lama ditolak dengan rapi (pemain mulai baru) daripada membuat
## cerita tersangkut di tengah.
const VERSI := 1


## Tulis satu titik simpan. `cerita` = kemajuan cerita (bebas, lihat Bab1).
static func simpan(bab: int, beat: String, cerita: Dictionary = {}) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("info", "versi", VERSI)
	cfg.set_value("info", "bab", bab)
	cfg.set_value("info", "beat", beat)
	cfg.set_value("info", "waktu", Time.get_datetime_string_from_system())
	cfg.set_value("info", "skor", GameState.high_score)
	for kunci: String in cerita:
		cfg.set_value("cerita", kunci, cerita[kunci])
	# Tas Bara ikut tiap titik simpan (bagian baru; simpanan lama tanpa bagian
	# ini tetap terbaca, isinya dianggap tas kosong).
	var tas := Inventory.to_save()
	for id: String in tas:
		cfg.set_value("inventory", id, tas[id])
	# Senjata terpasang (bagian baru juga; simpanan lama = tidak pakai senjata).
	var pasang := Inventory.equipment_to_save()
	for tombol: String in pasang:
		cfg.set_value("equipment", tombol, pasang[tombol])
	var err := cfg.save(PATH)
	if err != OK:
		push_warning("GameSave: gagal menyimpan (%d)" % err)
		return
	print("[GameSave] titik simpan: bab %d, '%s'" % [bab, beat])


## Ada simpanan yang bisa dilanjutkan?
static func ada() -> bool:
	var data := muat()
	return not data.is_empty() and String(data.get("beat", "")) != ""


## Isi simpanan, atau {} kalau tidak ada / formatnya sudah tidak cocok.
static func muat() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return {}
	if int(cfg.get_value("info", "versi", 0)) != VERSI:
		print("[GameSave] simpanan versi lama diabaikan.")
		return {}
	var cerita := {}
	for kunci in cfg.get_section_keys("cerita") if cfg.has_section("cerita") else []:
		cerita[kunci] = cfg.get_value("cerita", kunci)
	var tas := {}
	for id in cfg.get_section_keys("inventory") if cfg.has_section("inventory") else []:
		tas[id] = int(cfg.get_value("inventory", id, 0))
	var pasang := {}
	for tombol in cfg.get_section_keys("equipment") if cfg.has_section("equipment") else []:
		pasang[tombol] = String(cfg.get_value("equipment", tombol, ""))
	return {
		"bab": int(cfg.get_value("info", "bab", 1)),
		"beat": String(cfg.get_value("info", "beat", "")),
		"waktu": String(cfg.get_value("info", "waktu", "")),
		"skor": int(cfg.get_value("info", "skor", 0)),
		"cerita": cerita,
		"inventory": tas,
		"equipment": pasang,
	}


static func hapus() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## Satu baris untuk ditampilkan di menu, mis. "BAB 1 — Ventilasi kapal".
## `judul_beat` memetakan kode beat ke nama yang enak dibaca (dari Bab1).
static func ringkasan(judul_beat: Dictionary = {}) -> String:
	var data := muat()
	if data.is_empty():
		return ""
	var beat := String(data.get("beat", ""))
	var nama: String = judul_beat.get(beat, beat)
	return "BAB %d  -  %s" % [int(data.get("bab", 1)), nama]
