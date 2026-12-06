class_name Bab4Chars
extends RefCounted
## Karakter Bab 4: nama, warna, gambar. Melengkapi Bab3Chars (Roiyan, Bara,
## Felix) dengan AMORA.
##
## ROIYAN sekarang punya gambar sendiri (asset/roiyan muah_20261206092638.png).
## Gambar mentahnya berlatar putih solid, jadi dipakai versi yang sudah dibersihkan
## & dikecilkan oleh _tools/siapkan_roiyan.py: asset/Char/roiyan/Roiyan.png
## (badan penuh) dan Roiyan_potret.png (kepala, untuk kotak dialog).
## AMORA memakai gambar buatan tim (asset/LastBoss/idle.png, bos terakhir). Kalau mau
## Amora jadi logo Godot dulu, ganti TEX_AMORA_SUMBER ke PLACEHOLDER.
##
## Tidak ada gambar baru yang dibuat: semuanya file yang sudah ada.

const AMORA := &"amora"
const ROIYAN := Bab3Chars.ROIYAN

const PLACEHOLDER := preload("res://icon.svg")
const TEX_ROIYAN := preload("res://asset/Char/roiyan/Roiyan.png")   # badan penuh
const TEX_ROIYAN_POTRET := preload("res://asset/Char/roiyan/Roiyan_potret.png")
const TEX_AMORA_SUMBER: Texture2D = preload("res://asset/LastBoss/idle.png")
## Potongan kepala & bahu Amora untuk foto dialog (kanvas gambar 2048x2048).
const POTONG_AMORA := Rect2(560.0, 20.0, 940.0, 940.0)

const NAMA_AMORA := "AMORA"
const WARNA_AMORA := Color(1.0, 0.82, 0.4)

static var _potret_amora: AtlasTexture


## Foto Amora untuk kotak dialog (kepala & bahu, bukan seluruh badan).
static func potret_amora() -> Texture2D:
	if TEX_AMORA_SUMBER == PLACEHOLDER:
		return PLACEHOLDER
	if _potret_amora == null:
		_potret_amora = AtlasTexture.new()
		_potret_amora.atlas = TEX_AMORA_SUMBER
		_potret_amora.region = POTONG_AMORA
	return _potret_amora


static func texture(who: StringName) -> Texture2D:
	if who == AMORA:
		return potret_amora()
	if who == ROIYAN:
		return TEX_ROIYAN_POTRET
	return Bab3Chars.texture(who)


static func nama(who: StringName) -> String:
	return NAMA_AMORA if who == AMORA else Bab3Chars.nama(who)


static func warna(who: StringName) -> Color:
	return WARNA_AMORA if who == AMORA else Bab3Chars.warna(who)


## Satu baris dialog (kenal Amora, Roiyan, Bara, Felix, Haikal).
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


## Komunikasi antar-Gundam: foto pilot TETAP ada (supaya jelas siapa yang bicara),
## nama diberi "(Gundam)".
static func gundam(who: StringName, text: String, extra: Dictionary = {}) -> Dictionary:
	var d := line(who, text, extra)
	d["name"] = "%s (Gundam)" % nama(who)
	return d


## Transmisi hologram: foto tetap ada, nama diberi "(transmisi)".
static func transmisi(who: StringName, text: String, extra: Dictionary = {}) -> Dictionary:
	var d := line(who, text, extra)
	d["name"] = "%s (transmisi)" % nama(who)
	return d


## Karakter berdiri diam di ruangan (Roiyan, Felix, Haikal ...).
static func make_char(host: Node, who: StringName, at: Vector2) -> StaticBody2D:
	return Bab3Chars.make_char(host, who, at)
