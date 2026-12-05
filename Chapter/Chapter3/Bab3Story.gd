class_name Bab3Story
extends RefCounted
## Kemajuan cerita Bab 3 yang harus bertahan antar scene.
##
## Pola & alasannya sama dengan Chapter/Chapter2/Bab2Story.gd: nilainya
## disimpan di meta Engine, jadi tetap hidup walau scene berganti. Yang ikut
## tersimpan ke file simpanan ada di `Bab3._rekam_cerita`.

## Roiyan sudah keluar dari lab & menitipkan benih Kalpataru ke Bara.
static var benih_dititipkan: bool:
	get:
		return Engine.get_meta(&"bab3_benih_dititipkan", false)
	set(value):
		Engine.set_meta(&"bab3_benih_dititipkan", value)

## Kapal lolos dari 90 detik pengejaran di sabuk asteroid.
static var pelarian_selesai: bool:
	get:
		return Engine.get_meta(&"bab3_pelarian_selesai", false)
	set(value):
		Engine.set_meta(&"bab3_pelarian_selesai", value)

## Kapal Reyhan menabrak Batara Kala (cutscene pengorbanan selesai).
static var reyhan_gugur: bool:
	get:
		return Engine.get_meta(&"bab3_reyhan_gugur", false)
	set(value):
		Engine.set_meta(&"bab3_reyhan_gugur", value)

## Bara sudah memeriksa jaket Reyhan di kursi kemudi.
static var jaket_diperiksa: bool:
	get:
		return Engine.get_meta(&"bab3_jaket_diperiksa", false)
	set(value):
		Engine.set_meta(&"bab3_jaket_diperiksa", value)


static func reset() -> void:
	benih_dititipkan = false
	pelarian_selesai = false
	reyhan_gugur = false
	jaket_diperiksa = false
