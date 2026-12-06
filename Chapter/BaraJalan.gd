class_name BaraJalan
extends Node
## Animasi berjalan Bara 4 arah dari gambar buatan tim (asset/Char/baraOrang/,
## sudah dipotong & diperkecil ke asset/Char/bara_jalan/ lewat
## _tools/siapkan_bara_jalan.py).
##
##   bawah  : depan1 / depan2 / depan1 / depan3
##   atas   : belakang1 / belakang2 / belakang1 / belakang3
##   kiri/kanan : samping_idle (diam), samping_jalan1, samping_jalan2
##               (gambar menghadap kanan; kiri = dibalik)
##
## Arah & berjalan/diam dibaca dari PERPINDAHAN posisi Bara tiap frame, bukan dari
## `velocity`, jadi ikut jalan walau digerakkan cutscene (tween). Dipasang ke
## ShipPlayer yang sudah ada tanpa mengubah PlayerBara.tscn / ShipPlayer.gd.
##
## Pakai:  BaraJalan.pasang(player)

const DIR := "res://asset/Char/bara_jalan/"
const FRAME_DETIK := 0.15
## Gerak di bawah ini (px/detik) dianggap diam.
const AMBANG_DIAM := 4.0
## Tinggi Bara di dunia ruangan (px). Gambar depan ~65 px -> dikali SKALA.
const TINGGI := 31.0
## Setengah tinggi kotak kaki ShipPlayer: telapak sprite menempel ke sini.
const KAKI_Y := 5.0

static var _cache := {}

var player: ShipPlayer
var sprite: Sprite2D
var arah := &"bawah"
var _terakhir := Vector2.ZERO
var _t := 0.0
var _langkah := 0
var _skala := 0.5


## Pasang animasi jalan ke `p` (sekali; pemanggilan kedua mengembalikan yang lama).
static func pasang(p: ShipPlayer, tinggi := TINGGI) -> BaraJalan:
	var lama := p.get_node_or_null("BaraJalan") as BaraJalan
	if lama != null:
		return lama
	var b := BaraJalan.new()
	b.name = "BaraJalan"
	b.player = p
	b.sprite = p.get_node("Sprite") as Sprite2D
	b._skala = tinggi / float(_tex("depan1").get_height())
	p.add_child(b)
	b._terakhir = p.global_position
	b._tampil(&"bawah", 0)
	return b


static func _tex(nama: String) -> Texture2D:
	if not _cache.has(nama):
		_cache[nama] = load(DIR + nama + ".png")
	return _cache[nama]


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or delta <= 0.0:
		return
	var gerak := player.global_position - _terakhir
	_terakhir = player.global_position
	var laju := gerak.length() / delta
	if laju > AMBANG_DIAM:
		if absf(gerak.x) > absf(gerak.y):
			arah = &"kanan" if gerak.x > 0.0 else &"kiri"
		else:
			arah = &"bawah" if gerak.y > 0.0 else &"atas"
		_t += delta
		if _t >= FRAME_DETIK:
			_t = 0.0
			_langkah = (_langkah + 1) % 4
	else:
		_t = 0.0
		_langkah = 0
	_tampil(arah, _langkah)


## Hadap `a` (&"bawah" &"atas" &"kiri" &"kanan") saat diam.
func hadap(a: StringName) -> void:
	arah = a
	_langkah = 0
	_tampil(a, 0)


func _tampil(a: StringName, langkah: int) -> void:
	var nama := "depan1"
	match a:
		&"bawah":
			nama = ["depan1", "depan2", "depan1", "depan3"][langkah]
		&"atas":
			nama = ["belakang1", "belakang2", "belakang1", "belakang3"][langkah]
		_:
			nama = ["samping_idle", "samping_jalan1", "samping_idle", "samping_jalan2"][langkah]
	var tex := _tex(nama)
	sprite.texture = tex
	sprite.flip_h = a == &"kiri"
	sprite.scale = Vector2.ONE * _skala
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Telapak kaki menempel di titik berdiri (kaki = tepi bawah gambar).
	sprite.position = Vector2(0.0, KAKI_Y - tex.get_height() * _skala * 0.5)
