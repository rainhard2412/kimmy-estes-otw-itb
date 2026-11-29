class_name ShipStory
extends RefCounted
## Story progress shared by every room inside the ship.
##
## Each room is its own scene, so anything that has to survive walking from one room
## to another lives here. Values are kept on the Engine singleton, so they survive
## any scene change, even into a minigame scene that never mentions this script.
## (Kalau nanti ada sistem save di GameState, cukup pindahkan isinya ke sana.)

## Intro in KamarKru (Bara wakes, Reyhan kicks the door) has played.
static var intro_kamar_selesai: bool:
	get:
		return Engine.get_meta(&"ship_intro_kamar_selesai", false)
	set(value):
		Engine.set_meta(&"ship_intro_kamar_selesai", value)

## Bara finished cleaning the ventilation room.
static var ventilasi_bersih: bool:
	get:
		return Engine.get_meta(&"ship_ventilasi_bersih", false)
	set(value):
		Engine.set_meta(&"ship_ventilasi_bersih", value)

## Haikal has called Bara to the workshop, so BengkelWahana is unlocked.
static var haikal_sudah_panggil: bool:
	get:
		return Engine.get_meta(&"ship_haikal_sudah_panggil", false)
	set(value):
		Engine.set_meta(&"ship_haikal_sudah_panggil", value)

## Spawn marker the next room should put the player on. Set by ExitDoor.
static var pending_spawn: String:
	get:
		return Engine.get_meta(&"ship_pending_spawn", "")
	set(value):
		Engine.set_meta(&"ship_pending_spawn", value)


## Clears all progress, e.g. when starting a new game.
static func reset() -> void:
	intro_kamar_selesai = false
	ventilasi_bersih = false
	haikal_sudah_panggil = false
	pending_spawn = ""
