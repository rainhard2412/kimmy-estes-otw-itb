class_name DialogGaya
extends StyleBox
## Bingkai kotak dialog bergaya sci-fi: sudut DIPOTONG (bukan membulat), garis
## aksen di sisi, dan siku kecil di keempat sudut. Digambar lewat kode, jadi
## tidak ada aset gambar baru dan ukurannya bebas.
##
## Tiga rupa (lihat `buat`):
##   NORMAL  panel biru-tua, garis cyan             — percakapan biasa
##   HATI    panel ungu lembut, garis putus-putus   — suara hati (thought)
##   BOS     panel gelap merah-emas, garis ganda    — dialog bos / ancaman
##
## Dipakai DialogueBox lewat `style_normal` / `style_thought` / `style_bos`.

enum Rupa { NORMAL, HATI, BOS }

var rupa: int = Rupa.NORMAL
## Besar potongan sudut (px layar).
var potong := 4.0

const PALET := {
	Rupa.NORMAL: {
		"isi": Color(0.03, 0.05, 0.12, 0.94), "garis": Color(0.45, 0.85, 1.0, 0.95),
		"aksen": Color(0.20, 0.95, 0.95, 1.0), "siku": Color(0.75, 0.95, 1.0, 1.0),
	},
	Rupa.HATI: {
		"isi": Color(0.08, 0.06, 0.16, 0.86), "garis": Color(0.72, 0.62, 1.0, 0.7),
		"aksen": Color(0.70, 0.60, 1.0, 0.8), "siku": Color(0.85, 0.80, 1.0, 0.8),
	},
	Rupa.BOS: {
		"isi": Color(0.09, 0.02, 0.04, 0.95), "garis": Color(1.0, 0.45, 0.35, 0.95),
		"aksen": Color(1.0, 0.78, 0.35, 1.0), "siku": Color(1.0, 0.85, 0.5, 1.0),
	},
}


static func buat(r: int) -> DialogGaya:
	var g := DialogGaya.new()
	g.rupa = r
	return g


func _get_minimum_size() -> Vector2:
	return Vector2(potong * 2.0, potong * 2.0)


func _draw(ci: RID, rect: Rect2) -> void:
	var p: Dictionary = PALET[rupa]
	var c := potong
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	# Bentuk: persegi panjang dengan 4 sudut dipotong.
	var poly := PackedVector2Array([
		Vector2(x0 + c, y0), Vector2(x1 - c, y0), Vector2(x1, y0 + c),
		Vector2(x1, y1 - c), Vector2(x1 - c, y1), Vector2(x0 + c, y1),
		Vector2(x0, y1 - c), Vector2(x0, y0 + c)])
	RenderingServer.canvas_item_add_polygon(ci, poly, PackedColorArray([p["isi"]]))
	var garis: Color = p["garis"]
	var tepi := PackedVector2Array(poly)
	tepi.append(poly[0])
	RenderingServer.canvas_item_add_polyline(ci, tepi, PackedColorArray([garis]), 1.0)
	if rupa == Rupa.BOS:
		# Garis ganda: bingkai dalam tipis.
		var d := 2.0
		var dalam := PackedVector2Array([
			Vector2(x0 + c + d, y0 + d), Vector2(x1 - c - d, y0 + d), Vector2(x1 - d, y0 + c + d),
			Vector2(x1 - d, y1 - c - d), Vector2(x1 - c - d, y1 - d), Vector2(x0 + c + d, y1 - d),
			Vector2(x0 + d, y1 - c - d), Vector2(x0 + d, y0 + c + d), Vector2(x0 + c + d, y0 + d)])
		RenderingServer.canvas_item_add_polyline(ci, dalam, PackedColorArray([Color(garis, 0.35)]), 1.0)
	# Garis aksen tebal di sisi kiri (penanda pembicara).
	var aksen: Color = p["aksen"]
	RenderingServer.canvas_item_add_rect(ci, Rect2(x0, y0 + c, 2.0, rect.size.y - c * 2.0), aksen)
	# Siku kecil di keempat sudut.
	var siku: Color = p["siku"]
	var s := 3.0
	for k in [
		[Vector2(x0 + c, y0), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(x1 - c, y0), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(x0 + c, y1), Vector2(1, 0), Vector2(0, -1)],
		[Vector2(x1 - c, y1), Vector2(-1, 0), Vector2(0, -1)]]:
		var o: Vector2 = k[0]
		RenderingServer.canvas_item_add_line(ci, o, o + (k[1] as Vector2) * s, siku, 1.5)
		RenderingServer.canvas_item_add_line(ci, o, o + (k[2] as Vector2) * s, siku, 1.5)
