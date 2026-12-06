class_name ShipChars
extends RefCounted
## Satu tempat untuk nama, warna, dan gambar setiap karakter cerita.
##
## Dipakai semua ruangan dan cutscene supaya satu karakter selalu tampil dengan
## nama, warna, dan foto yang sama. Mau ganti gambar seseorang? Cukup ubah satu
## baris di sini, tidak perlu menyentuh tiap ruangan.
##
## Karakter yang gambarnya belum ada (Bara, Felix) sengaja dibiarkan null:
## DialogueBox otomatis memakai kotak berwarna berisi huruf depan namanya.
## Begitu gambarnya jadi, isi saja konstanta TEX_*-nya.
##
## Pakai:
##     await dialogue.play([
##         ShipChars.line(ShipChars.REYHAN, "BAR! BANGUN BAR!"),
##         ShipChars.line(ShipChars.BARA, "Iya han...", {"thought": true}),
##     ])

const BARA := &"bara"
const REYHAN := &"reyhan"
const HAIKAL := &"haikal"
const FELIX := &"felix"

const TEX_REYHAN := preload("res://asset/Char/Reyhan/Reyhan idle jelek_20261130120700.png")
const TEX_HAIKAL := preload("res://asset/Char/Haikal/Haikal_20261129131829.png")
## Felix: gambar buatan tim. (Roiyan: Bab3Chars.TEX_ROIYAN / Bab4Chars.)
const TEX_FELIX := preload("res://asset/Char/felix/FelixNobg.png")
## Bara: gambar buatan tim (tampak depan). Dipotong jadi setengah badan oleh
## DialogueBox.setengah_badan, jadi wajahnya besar di kotak dialog.
const TEX_BARA := preload("res://asset/Char/baraOrang/BaraHadapdepan1.png")

## nama = teks di kotak dialog, warna = warna nama & kotak placeholder,
## tex = gambar badan/foto (null = belum ada), tinggi = tinggi tampil di ruangan.
const DATA := {
	BARA:   {"nama": "BARA",   "warna": Color(0.35, 0.55, 0.95), "tinggi": 30.0},
	REYHAN: {"nama": "REYHAN", "warna": Color(0.95, 0.55, 0.25), "tinggi": 34.0},
	HAIKAL: {"nama": "HAIKAL", "warna": Color(0.95, 0.85, 0.4),  "tinggi": 34.0},
	FELIX:  {"nama": "FELIX",  "warna": Color(0.45, 0.85, 0.6),  "tinggi": 32.0},
}


static func nama(who: StringName) -> String:
	return DATA.get(who, {}).get("nama", String(who).to_upper())


static func warna(who: StringName) -> Color:
	return DATA.get(who, {}).get("warna", Color(0.7, 0.75, 0.9))


## Gambar karakter, atau null kalau belum digambar.
static func texture(who: StringName) -> Texture2D:
	match who:
		REYHAN: return TEX_REYHAN
		HAIKAL: return TEX_HAIKAL
		FELIX: return TEX_FELIX
		BARA: return TEX_BARA
		_: return null


## Tinggi tampil karakter di dalam ruangan (pixel).
static func tinggi(who: StringName) -> float:
	return DATA.get(who, {}).get("tinggi", 30.0)


## Foto untuk kotak dialog: `override` kalau diisi (mis. dari Inspector),
## kalau tidak gambar bawaan karakter. Dipakai supaya slot Inspector yang masih
## kosong tidak menghapus gambar yang sudah ada.
static func pic(who: StringName, override: Texture2D = null) -> Texture2D:
	return override if override else texture(who)


## Satu baris dialog. `extra` menambah key lain untuk DialogueBox, mis.
## {"thought": true} (suara hati) atau {"action": "get_up"} (dibaca scene).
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
