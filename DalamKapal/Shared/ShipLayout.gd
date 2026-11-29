@tool
class_name ShipLayout
extends RefCounted
## Master floor plan of the inside of the warship. The single source of truth for
## where every room sits.
##
## Every room is its own scene with its own (0, 0) at the top-left of its hull. This
## table says where that (0, 0) sits in ship-wide tiles, so doors, room peeks and the
## KapalUtama overview all line up without anyone hard-coding offsets.
##
## Adding a room later: build its scene with the hull starting at (0, 0) and the doorway
## at the "door" tile below, save it at the "scene" path, and the hallway door that
## already points at it starts working (unlock it in LorongKapal). Nothing that exists
## has to move. The ASCII plan is in DalamKapal/DENAH.md.

const TILE := 32

## origin = top-left hull tile in ship tiles. size = hull size in tiles.
## door = doorway tile in the room's own tiles. via = room that doorway opens into.
## Neighbouring rooms overlap by one tile: that row/column is the wall they share.
const ROOMS := {
	"LorongKapal": {
		"scene": "res://DalamKapal/LorongKapal/LorongKapal.tscn",
		"origin": Vector2i(0, 0), "size": Vector2i(44, 5),
		"label": "Lorong Kapal",
	},
	"KamarKru": {
		"scene": "res://DalamKapal/KamarKru/KamarKru.tscn",
		"origin": Vector2i(1, -6), "size": Vector2i(12, 7),
		"door": Vector2i(5, 6), "via": "LorongKapal",
		"label": "Kamar Kru",
	},
	"RuangVentilasi": {
		"scene": "res://DalamKapal/RuangVentilasi/RuangVentilasi.tscn",
		"origin": Vector2i(6, 4), "size": Vector2i(14, 9),
		"door": Vector2i(4, 0), "via": "LorongKapal",
		"label": "Ruang Ventilasi",
	},
	# --- Planned rooms: scenes not built yet, coordinates and doors reserved ---
	"BengkelWahana": {
		"scene": "res://DalamKapal/BengkelWahana/BengkelWahana.tscn",
		"origin": Vector2i(20, 4), "size": Vector2i(14, 10),
		"door": Vector2i(6, 0), "via": "LorongKapal",
		"label": "Bengkel W.A.H.A.N.A",
	},
	"LabBenih": {
		"scene": "res://DalamKapal/LabBenih/LabBenih.tscn",
		"origin": Vector2i(14, -8), "size": Vector2i(12, 9),
		"door": Vector2i(5, 8), "via": "LorongKapal",
		"label": "Lab Benih",
	},
	"RuangKendali": {
		"scene": "res://DalamKapal/RuangKendali/RuangKendali.tscn",
		"origin": Vector2i(29, -9), "size": Vector2i(14, 10),
		"door": Vector2i(6, 9), "via": "LorongKapal",
		"label": "Ruang Kendali",
	},
	"Cafeteria": {
		"scene": "res://DalamKapal/Cafeteria/Cafeteria.tscn",
		"origin": Vector2i(34, 4), "size": Vector2i(10, 8),
		"door": Vector2i(3, 0), "via": "LorongKapal",
		"label": "Cafeteria",
	},
	"Kitchen": {
		"scene": "res://DalamKapal/Kitchen/Kitchen.tscn",
		"origin": Vector2i(43, 4), "size": Vector2i(6, 8),
		"door": Vector2i(0, 4), "via": "Cafeteria",
		"label": "Kitchen",
	},
}


static func has_room(room: String) -> bool:
	return ROOMS.has(room)


static func scene_path(room: String) -> String:
	return ROOMS[room]["scene"] if ROOMS.has(room) else ""


## True once the room's scene file exists (planned rooms return false).
static func is_built(room: String) -> bool:
	var path := scene_path(room)
	return path != "" and ResourceLoader.exists(path)


## Room origin in ship-wide pixels.
static func origin_px(room: String) -> Vector2:
	return Vector2(ROOMS[room]["origin"] * TILE)


## Hull rectangle in ship-wide pixels.
static func rect_px(room: String) -> Rect2:
	return Rect2(origin_px(room), Vector2(ROOMS[room]["size"] * TILE))


## Where `other`'s origin sits in `room`'s local pixels.
static func offset_between(room: String, other: String) -> Vector2:
	return origin_px(other) - origin_px(room)
