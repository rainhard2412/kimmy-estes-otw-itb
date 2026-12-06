class_name Bab3Chars
extends RefCounted
## Karakter Bab 3: nama, warna, gambar.
##
## Melengkapi DalamKapal/Shared/ShipChars.gd (yang TIDAK diubah). Di sini:
##   - ROIYAN, kru ke-5. Gambarnya sudah ada (asset/roiyan muah_...png, latar
##     putihnya dibuang lewat _tools/siapkan_roiyan.py -> asset/Char/roiyan/).
##   - Gambar Bara & Felix yang baru ditambahkan (asset/Char/baraOrang,
##     asset/Char/felix) dipakai di dalam ruangan & kotak dialog. ShipChars
##     masih mengembalikan null untuk keduanya, jadi Bab 3 memakai fungsi di
##     sini supaya bab lain tidak ikut berubah.
## Tidak ada gambar baru yang dibuat: semuanya file yang sudah ada.

const ROIYAN := &"roiyan"

const TEX_ROIYAN := preload("res://asset/Char/roiyan/Roiyan_potret.png")
const TEX_ROIYAN_BADAN := preload("res://asset/Char/roiyan/Roiyan.png")
const TEX_BARA_DEPAN := preload("res://asset/Char/baraOrang/BaraHadapdepan1.png")
const TEX_BARA_BELAKANG := preload("res://asset/Char/baraOrang/BaraHadapBelakang1.png")
const TEX_BARA_SAMPING := preload("res://asset/Char/baraOrang/BaraIdlesamping.png")
const TEX_FELIX := preload("res://asset/Char/felix/FelixNobg.png")

const NAMA_ROIYAN := "ROIYAN"
const WARNA_ROIYAN := Color(0.55, 0.95, 0.65)


static func texture(who: StringName) -> Texture2D:
	match who:
		ROIYAN: return TEX_ROIYAN
		ShipChars.BARA: return TEX_BARA_DEPAN
		ShipChars.FELIX: return TEX_FELIX
		_: return ShipChars.texture(who)


static func nama(who: StringName) -> String:
	return NAMA_ROIYAN if who == ROIYAN else ShipChars.nama(who)


static func warna(who: StringName) -> Color:
	return WARNA_ROIYAN if who == ROIYAN else ShipChars.warna(who)


## Satu baris dialog (sama seperti ShipChars.line, tapi kenal Roiyan dan
## memakai gambar Bara/Felix yang sudah ada).
static func line(who: StringName, text: String, extra: Dictionary = {}) -> Dictionary:
	var d := {
		"name": nama(who),
		"color": warna(who),
		"portrait": texture(who),
		"text": text,
	}
	for k in extra:
		d[k] = extra[k]
	return d


## Suara lewat radio/interkom: tanpa foto, nama diberi "(radio)".
static func radio(who: StringName, text: String, extra: Dictionary = {}) -> Dictionary:
	var d := line(who, text, extra)
	d["portrait"] = null
	d["name"] = "%s (radio)" % nama(who)
	return d


## Karakter berdiri diam di ruangan. Pakai ShipCutscene.make_char untuk
## karakter yang ShipChars sudah kenal gambarnya; Roiyan & Felix memakai
## gambar dari sini. Tinggi tampil (px) disamakan dengan ShipChars.
static func make_char(host: Node, who: StringName, at: Vector2) -> StaticBody2D:
	if who == ShipChars.REYHAN or who == ShipChars.HAIKAL:
		return ShipCutscene.make_char(host, who, at)
	if who == ROIYAN:
		# Roiyan: badan penuh (bukan foto kepala), telapak kaki di titik berdiri.
		var badan := ShipCutscene.make_actor(host, "Roiyan", WARNA_ROIYAN, at,
			TEX_ROIYAN_BADAN, Vector2(18.0, 30.0))
		var sp: Sprite2D = badan.get_node("Sprite")
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sp.offset.y = -TEX_ROIYAN_BADAN.get_size().y * 0.5 + 2.0
		return badan
	var tex := texture(who)
	var h := 32.0
	var body := ShipCutscene.make_actor(host, nama(who).capitalize(), warna(who), at,
		tex, Vector2(h * 1.2, h))
	var sprite: Sprite2D = body.get_node("Sprite")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Gambar besar ada ruang kosong di bawah sepatu (lihat ShipCutscene).
	sprite.offset.y = -tex.get_size().y * 0.42
	return body
