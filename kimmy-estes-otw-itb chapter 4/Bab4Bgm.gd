class_name Bab4Bgm
extends RefCounted
## Musik latar Bab 4 di satu tempat (pola sama dengan Bab3Bgm).
##
## File di `asset/Backsound/bab4/` DIUNDUH dari OpenGameArt (CC0), bukan dibuat
## lewat kode atau AI. Sumber, pembuat & lisensi: catatan aset tim: assetFelix.md
## dan ASET_AUDIO_CHAPTER4.md di folder ini.
##
## Kalau file di `bab4/` belum ada (atau namanya lain), otomatis dipakai
## CADANGAN dari lagu yang sudah ada di proyek — game tidak pernah sunyi/error.
## Format .ogg dicoba dulu, lalu .mp3 (kalau lagunya hanya tersedia mp3).

const DIR := "res://asset/Backsound/bab4/"
const LAMA := "res://asset/Backsound/"
const BAB3 := "res://asset/Backsound/bab3/"

## adegan -> [nama dasar di bab4/ (tanpa ekstensi), cadangan dari lagu lama]
const LAGU := {
	"judul": ["bab4_judul", LAMA + "02_stillness_of_space.ogg"],
	"duel": ["bab4_duel", LAMA + "06_battle_in_space_loop.ogg"],
	"duel_klimaks": ["bab4_duel_klimaks", DIR + "bab4_hancur.mp3"],
	"hancur": ["bab4_hancur", LAMA + "04_emergency_no_alarm.ogg"],
	"amora": ["bab4_amora", LAMA + "06_battle_in_space_loop.ogg"],
	"portal": ["bab4_portal", BAB3 + "bab3_pengorbanan.ogg"],
	"epilog": ["bab4_epilog", BAB3 + "bab3_epilog.ogg"],
}

const JUDUL := "judul"
const DUEL := "duel"
const DUEL_KLIMAKS := "duel_klimaks"
const HANCUR := "hancur"
const AMORA := "amora"
const PORTAL := "portal"
const EPILOG := "epilog"


## Lagu untuk satu adegan: file utama kalau ada, kalau tidak cadangannya.
static func stream(adegan: String) -> AudioStream:
	var pilihan: Array = LAGU.get(adegan, [])
	if pilihan.is_empty():
		return null
	for ext: String in [".ogg", ".mp3"]:
		var p: String = DIR + String(pilihan[0]) + ext
		if ResourceLoader.exists(p):
			return load(p) as AudioStream
	var cadangan := String(pilihan[1])
	if ResourceLoader.exists(cadangan):
		return load(cadangan) as AudioStream
	push_warning("Bab4Bgm: tidak ada lagu untuk adegan '%s'" % adegan)
	return null


## Putar lagu adegan berulang (loop). Kembalikan pemutarnya (untuk Bab1Fx.redam).
static func putar(host: Node, adegan: String, db := -12.0) -> AudioStreamPlayer:
	var s := stream(adegan)
	if s == null or host == null or not host.is_inside_tree():
		return null
	return Bab1Fx.putar(host, s, db, true)


## Ganti lagu: redam yang lama, lalu mulai yang baru.
static func ganti(host: Node, lama: AudioStreamPlayer, adegan: String,
		db := -12.0, lama_redam := 0.8) -> AudioStreamPlayer:
	if lama != null and is_instance_valid(lama):
		await Bab1Fx.redam(host, lama, lama_redam)
	if host == null or not host.is_inside_tree():
		return null
	return putar(host, adegan, db)
