class_name Bab4Story
extends RefCounted
## Kemajuan cerita Bab 4 yang harus bertahan antar scene.
## Yang ikut tersimpan ke file simpanan ada di `Bab4._rekam_cerita`.

## Felix sudah membuka kedoknya di anjungan (Adegan 1).
static var pengkhianatan_terungkap := false
## Haikal & Felix gugur (Adegan 2 selesai).
static var duel_selesai := false
## Planet Kalpataru sudah hancur (Adegan 3).
static var planet_hancur := false
## Amora melepas segel kekuatan penuh -> Bara tak bisa menang (Adegan 4).
static var segel_terlepas := false
## Roiyan & Wijayakusuma sudah masuk portal (Adegan 5).
static var portal_selesai := false


static func reset() -> void:
	pengkhianatan_terungkap = false
	duel_selesai = false
	planet_hancur = false
	segel_terlepas = false
	portal_selesai = false
