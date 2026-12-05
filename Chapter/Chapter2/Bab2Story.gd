class_name Bab2Story
extends RefCounted
## Kemajuan cerita Bab 2 yang harus bertahan antar ruangan.
##
## Pola & alasannya sama dengan DalamKapal/Shared/ShipStory.gd: nilainya
## disimpan di meta Engine, jadi tetap hidup walau scene berganti (termasuk
## masuk minigame yang tidak pernah menyebut file ini).
##
## Dibuat terpisah dari ShipStory supaya folder `DalamKapal/` TIDAK diubah sama
## sekali (aturan yang sama dipakai Bab 1: ruangan asli cuma dipakai lewat
## scene turunan). Yang ikut tersimpan ke file simpanan ada di `Bab2._rekam_cerita`.

## Pertarungan pembuka (Bara memaksa melawan sendirian) sudah dimainkan.
static var kewalahan_selesai: bool:
	get:
		return Engine.get_meta(&"bab2_kewalahan_selesai", false)
	set(value):
		Engine.set_meta(&"bab2_kewalahan_selesai", value)

## Felix & Reyhan sudah memarahi Bara di lorong, Haikal sudah melerai.
static var dimarahi: bool:
	get:
		return Engine.get_meta(&"bab2_dimarahi", false)
	set(value):
		Engine.set_meta(&"bab2_dimarahi", value)

## Lubang pertama di lambung kapal sudah ditambal & dilas.
static var lambung_1_beres: bool:
	get:
		return Engine.get_meta(&"bab2_lambung_1_beres", false)
	set(value):
		Engine.set_meta(&"bab2_lambung_1_beres", value)

## Lubang kedua di lambung kapal sudah ditambal & dilas.
static var lambung_2_beres: bool:
	get:
		return Engine.get_meta(&"bab2_lambung_2_beres", false)
	set(value):
		Engine.set_meta(&"bab2_lambung_2_beres", value)

## Felix sudah menjelaskan cara merakit senjata & kemampuan WAHANA.
static var felix_ajari_rakit: bool:
	get:
		return Engine.get_meta(&"bab2_felix_ajari_rakit", false)
	set(value):
		Engine.set_meta(&"bab2_felix_ajari_rakit", value)

## Senjata baru sudah selesai dirakit di bengkel.
static var senjata_dirakit: bool:
	get:
		return Engine.get_meta(&"bab2_senjata_dirakit", false)
	set(value):
		Engine.set_meta(&"bab2_senjata_dirakit", value)

## Pengumuman dari pusat sudah diterima & Haikal sudah memberi perintah.
static var perintah_selidiki: bool:
	get:
		return Engine.get_meta(&"bab2_perintah_selidiki", false)
	set(value):
		Engine.set_meta(&"bab2_perintah_selidiki", value)

## Bos pertama sudah dikalahkan (dua fasenya).
static var bos_kalah: bool:
	get:
		return Engine.get_meta(&"bab2_bos_kalah", false)
	set(value):
		Engine.set_meta(&"bab2_bos_kalah", value)


## Dua lubang lambung sudah beres?
static func lambung_beres() -> bool:
	return lambung_1_beres and lambung_2_beres


static func reset() -> void:
	kewalahan_selesai = false
	dimarahi = false
	lambung_1_beres = false
	lambung_2_beres = false
	felix_ajari_rakit = false
	senjata_dirakit = false
	perintah_selidiki = false
	bos_kalah = false
