class_name Bab3Bgm
extends RefCounted
## Musik latar Bab 3 di satu tempat.
##
## Tiap adegan menyebut namanya di sini, bukan path file langsung. Jadi kalau
## lagunya mau ditukar, cukup ubah satu baris di file ini.
##
## File di `asset/Backsound/bab3/` DIUNDUH dari OpenGameArt (CC0), bukan dibuat
## lewat kode atau AI. Sumber, pembuat & lisensi: D:\claude work space\assetFelix.md
##
## Kalau file di `bab3/` belum ada (atau namanya lain), otomatis dipakai
## CADANGAN dari lagu yang sudah lama ada di proyek — jadi game tidak pernah
## sunyi atau error.
##
## Pakai:
##     _musik = Bab3Bgm.putar(self, Bab3Bgm.ANJUNGAN, -14.0)
##     await Bab1Fx.redam(self, _musik, 1.0)     # hentikan dengan memudar

const DIR := "res://asset/Backsound/bab3/"
const LAMA := "res://asset/Backsound/"

## nama adegan -> [file utama di bab3/, cadangan dari lagu yang sudah ada]
const LAGU := {
	"judul": [DIR + "bab3_judul.ogg", LAMA + "02_stillness_of_space.ogg"],
	"anjungan": [DIR + "bab3_anjungan.ogg", LAMA + "02_stillness_of_space.ogg"],
	"roiyan": [DIR + "bab3_roiyan.ogg", LAMA + "a new beginning.ogg"],
	"alarm": [DIR + "bab3_alarm.ogg", LAMA + "04_emergency_alarm.ogg"],
	"pelarian": [DIR + "bab3_pelarian.ogg", LAMA + "03_racing_through_asteroids_loop.ogg"],
	"bos": [DIR + "bab3_bos.ogg", LAMA + "06_battle_in_space_loop.ogg"],
	"pengorbanan": [DIR + "bab3_pengorbanan.ogg", LAMA + "02_stillness_of_space.ogg"],
	"epilog": [DIR + "bab3_epilog.ogg", LAMA + "02_stillness_of_space.ogg"],
}

const JUDUL := "judul"
const ANJUNGAN := "anjungan"
const ROIYAN := "roiyan"
const ALARM := "alarm"
const PELARIAN := "pelarian"
const BOS := "bos"
const PENGORBANAN := "pengorbanan"
const EPILOG := "epilog"


## Lagu untuk satu adegan: file utama kalau ada, kalau tidak cadangannya.
## null kalau dua-duanya tidak ada (pemanggil harus tahan null).
static func stream(adegan: String) -> AudioStream:
	var pilihan: Array = LAGU.get(adegan, [])
	for p: String in pilihan:
		if ResourceLoader.exists(p):
			return load(p) as AudioStream
	push_warning("Bab3Bgm: tidak ada lagu untuk adegan '%s'" % adegan)
	return null


## Putar lagu adegan secara berulang (loop). Kembalikan pemutarnya supaya bisa
## diredam dengan Bab1Fx.redam().
static func putar(host: Node, adegan: String, db := -12.0) -> AudioStreamPlayer:
	var s := stream(adegan)
	if s == null or host == null or not host.is_inside_tree():
		return null
	return Bab1Fx.putar(host, s, db, true)


## Ganti lagu: redam yang lama, lalu mulai yang baru. Kembalikan pemutar baru.
static func ganti(host: Node, lama: AudioStreamPlayer, adegan: String,
		db := -12.0, lama_redam := 0.8) -> AudioStreamPlayer:
	if lama != null and is_instance_valid(lama):
		await Bab1Fx.redam(host, lama, lama_redam)
	if host == null or not host.is_inside_tree():
		return null
	return putar(host, adegan, db)
