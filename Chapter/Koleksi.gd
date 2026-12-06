class_name Koleksi
extends RefCounted
## KOLEKSI CUTSCENE — cutscene epik yang sudah dilewati pemain, bisa ditonton ulang
## dari menu COLLECTION (per chapter).
##
## Dicatat otomatis oleh `Bab*.lanjut()`: begitu babak yang ada di KATALOG dimulai,
## ia terbuka. Disimpan di file sendiri (seperti Kemajuan) supaya tetap ada
## walau simpanan cerita dihapus / mulai baru.
##
## TONTON ULANG: `putar()` memuat scene cutscene dengan penanda `tonton_ulang`.
## Saat cutscene memanggil `Bab*.lanjut(...)`, bab itu melihat penanda ini,
## TIDAK menyimpan apa pun, dan langsung kembali ke menu utama.
##
## Hanya cutscene sinematik (tanpa kontrol/pertarungan) yang masuk katalog.

const PATH_ASLI := "user://koleksi_wijayakusuma.cfg"
static var PATH := PATH_ASLI

const MENU := "res://MainMenuAwal.tscn"

## Daftar cutscene: bab, kode babak (sama dengan konstanta Bab*), judul tampilan, scene.
const KATALOG := [
	{"bab": 1, "babak": "penutup", "judul": "Aku Pulang...",
		"scene": "res://Chapter/Chapter1/PenutupBab1.tscn"},
	{"bab": 2, "babak": "penutup", "judul": "Udah Aman Kok",
		"scene": "res://Chapter/Chapter2/PenutupBab2.tscn"},
	{"bab": 3, "babak": "pengorbanan", "judul": "Pengorbanan Reyhan",
		"scene": "res://Chapter/Chapter3/PengorbananBab3.tscn"},
	{"bab": 4, "babak": "kehancuran", "judul": "Kalpataru Hancur",
		"scene": "res://kimmy-estes-otw-itb chapter 4/KehancuranBab4.tscn"},
	{"bab": 4, "babak": "portal", "judul": "Siasat Roiyan",
		"scene": "res://kimmy-estes-otw-itb chapter 4/PortalBab4.tscn"},
	{"bab": 4, "babak": "penutup", "judul": "Akhir Wijayakusuma",
		"scene": "res://kimmy-estes-otw-itb chapter 4/PenutupBab4.tscn"},
]

## True selama sebuah cutscene sedang ditonton ulang dari menu.
static var tonton_ulang := false

static var _terbuka := {}
static var _sudah_muat := false


static func _kunci(bab: int, babak: String) -> String:
	return "%d_%s" % [bab, babak]


static func _muat() -> void:
	if _sudah_muat:
		return
	_sudah_muat = true
	_terbuka.clear()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	if cfg.has_section("terbuka"):
		for k in cfg.get_section_keys("terbuka"):
			if bool(cfg.get_value("terbuka", k, false)):
				_terbuka[k] = true


static func _simpan() -> void:
	var cfg := ConfigFile.new()
	for k: String in _terbuka:
		cfg.set_value("terbuka", k, true)
	if cfg.save(PATH) != OK:
		push_warning("Koleksi: gagal menyimpan")


## Cutscene `babak` dari bab `bab` baru dimulai: kalau ada di katalog, bukakan.
static func catat(bab: int, babak: String) -> void:
	if tonton_ulang:
		return
	for c: Dictionary in KATALOG:
		if int(c["bab"]) == bab and String(c["babak"]) == babak:
			_muat()
			var k := _kunci(bab, babak)
			if not _terbuka.has(k):
				_terbuka[k] = true
				_simpan()
				print("[Koleksi] cutscene terbuka: %s" % k)
			return


static func terbuka(bab: int, babak: String) -> bool:
	_muat()
	return _terbuka.has(_kunci(bab, babak))


## Cutscene katalog milik satu bab (urut seperti di KATALOG).
static func daftar(bab: int) -> Array:
	var hasil: Array = []
	for c: Dictionary in KATALOG:
		if int(c["bab"]) == bab:
			hasil.append(c)
	return hasil


## Tonton ulang satu cutscene. Dipanggil dari menu COLLECTION.
static func putar(c: Dictionary) -> void:
	if not terbuka(int(c["bab"]), String(c["babak"])):
		return
	tonton_ulang = true
	GameState.story_mode = true
	await SceneManager.change_scene(String(c["scene"]))


## Dipanggil di awal `Bab*.lanjut()`. True = cutscene ini hanya tontonan ulang:
## penanda dihapus & pemain dibawa kembali ke menu (pemanggil harus `return`).
static func selesai_tonton() -> bool:
	if not tonton_ulang:
		return false
	tonton_ulang = false
	SceneManager.change_scene(MENU)
	return true


## KHUSUS TES: file terpisah & kosong.
static func mode_uji() -> void:
	PATH = "user://koleksi_UJI_jangan_dipakai.cfg"
	_sudah_muat = false
	_terbuka.clear()
	tonton_ulang = false
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
