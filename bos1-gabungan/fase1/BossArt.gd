class_name GBossArt
extends RefCounted
## Satu-satunya tempat di folder boss1/ yang menyebut path gambar.
##
## ATURAN LOMBA: tidak ada aset baru. Semua gambar di sini sudah ada di
## asset/FelixArea/ (digambar pemilik repo). Bunyi memakai ArenaSfx yang sudah
## ada; tanda serangan, bar, dan teks digambar lewat kode seperti HUD lama.
##
## Tiap gambar kanvasnya 2048x2048 dengan objek di tengah. Yang dipakai hanya
## potongannya (AtlasTexture, sama seperti sprite Gundam di ArenaArt.gd), jadi
## file aslinya tidak diubah. Semua angka di bawah DIUKUR dari pixel alpha:
##
##   bos1 awal masuk     alpha (395,235)-(1754,1774). Mata kiri x 855-904,
##                       mata kanan x 995-1044, y 956-1008 -> pusat muka (989,1006)
##   Head boss           alpha (780,788)-(1195,1219), bulatan pusat (987.5,1003.5)
##                       mata x 852-899 & 996-1043 -> muka di X = 0.97x kepala ini
##   Bos ... damaged     alpha (708,652)-(1307,1291), bulatan di tempat yang SAMA
##   block bos 1         kolom 428-771 (tumpukan pelangi berdiri), 1044-1803 (balok iso)
##   block bos terpisah  kolom 396-771 (kubus hijau), 1092-1731 (bata merah)

# ------------------------------------------------------------------ gambar sumber

const X_FORM_SRC := preload("res://asset/FelixArea/bos1 awal masuk_20261130134833.png")
const HEAD_OK_SRC := preload("res://asset/FelixArea/Head boss ( yang bisa kena damage)_20261130132753.png")
const HEAD_HURT_SRC := preload("res://asset/FelixArea/Bos 1 fase 1 when get damaged_20261130142449.png")
const BLOCK_LONG_SRC := preload("res://asset/FelixArea/block bos 1_20261130144734.png")
const BLOCK_SMALL_SRC := preload("res://asset/FelixArea/block bos terpisah bisa jadi kreasi_20261130145726.png")
## Anak bos (peledak berjalan): 3 frame dalam 3 gambar berbeda.
const CHILD_IDLE_SRC := preload("res://asset/FelixArea/bos child before meluncur_20261130215511.png")
const CHILD_DASH_SRC := preload("res://asset/FelixArea/Child bos otw meluncur_20261130215522.png")
const CHILD_BOOM_SRC := preload("res://asset/FelixArea/anak bos lagi boom meledak_20261130215529.png")

# ------------------------------------------------------------------ bos: X & kepala

## Form awal (X berbalok, muka senyum di tengah). Lebar 1360px -> ~95px di layar.
const X_SCALE := 0.07
const X_CROP := Rect2(391, 231, 1368, 1548)
## Pivot = pusat MUKA di dalam X (bukan pusat gambar), supaya saat X pecah
## kepala terpisah muncul persis di tempat mukanya tadi.
const X_PIVOT := Vector2(989.0, 1006.0)

## Kepala seukuran muka di dalam X (0.97 x 0.07), lalu membesar HEAD_GROW
## kali saat bos "bangun", supaya peralihan X -> kepala mulus.
const HEAD_SCALE := 0.068
const HEAD_GROW := 1.18
const HEAD_OK_CROP := Rect2(776, 784, 424, 440)
const HEAD_HURT_CROP := Rect2(704, 648, 608, 648)
## Pusat bulatan, sama di kedua gambar kepala.
const HEAD_PIVOT := Vector2(987.5, 1003.5)
## Radius badan kepala di layar: 208 x HEAD_SCALE x HEAD_GROW ~ 16.7px.
const HEAD_RADIUS := 16.5

## Ujung keempat lengan X (pixel gambar, titik alpha terjauh di tiap kuadran).
## Dipakai untuk menaruh balok persis di lengan saat X pecah.
const X_ARM_TIPS := [
	Vector2(525, 235), Vector2(1604, 245), Vector2(485, 1654), Vector2(1594, 1714),
]

# ------------------------------------------------------------------ anak bos (peledak berjalan)

## Tiga gambar anak bos, kanvas 2752x1536. Potongan = kotak isi + margin,
## pivot = pusat MUKA di tiap frame (diukur dari warna mukanya), supaya saat
## frame berganti idle -> meluncur -> meledak badannya tidak melompat.
##
##   idle (UwU hijau)  isi (108,412)-(850,1178)   muka kuning  c=(480,788)
##   meluncur (biru)   isi (960,428)-(1730,1204)  muka biru    c=(1445,773)
##   meledak (BOOM)    isi (1900,384)-(2628,1196) muka merah   c=(2269,804)
##
## Frame meluncur digambar menghadap kanan-atas dengan ekor garis kecepatan
## ke kiri-bawah: arah majunya ~ -42 derajat. CHILD_DASH_ART_ANGLE memberitahu
## kode berapa yang harus dikurangi supaya hidungnya benar-benar menunjuk arah
## luncurnya.
## Lebar gambar ~750px x 0.036 ~ 27px di layar (layar 320 lebar): kecil
## dibanding kepala bos, tapi muka UwU-nya tetap terbaca.
const CHILD_SCALE := 0.036
const CHILD_IDLE_CROP := Rect2(104, 408, 750, 774)
const CHILD_IDLE_PIVOT := Vector2(480.0, 788.0)
const CHILD_DASH_CROP := Rect2(956, 424, 778, 784)
const CHILD_DASH_PIVOT := Vector2(1445.0, 773.0)
const CHILD_BOOM_CROP := Rect2(1896, 380, 736, 820)
const CHILD_BOOM_PIVOT := Vector2(2269.0, 804.0)
## Arah "maju" yang tergambar di frame meluncur (radian).
const CHILD_DASH_ART_ANGLE := -0.7330383
## Radius tubuh (cincin balok) di layar: ~740px x 0.036 / 2 ~ 13px. Sedikit
## lebih kecil dari gambar supaya kena-tembak terasa adil, tidak "gemuk".
const CHILD_RADIUS := 11.0


## Frame PoseAnimator anak bos. `which`: &"idle", &"dash", atau &"boom".
static func child_frame(which: StringName) -> Dictionary:
	var src := CHILD_IDLE_SRC
	var crop := CHILD_IDLE_CROP
	var pivot := CHILD_IDLE_PIVOT
	if which == &"dash":
		src = CHILD_DASH_SRC
		crop = CHILD_DASH_CROP
		pivot = CHILD_DASH_PIVOT
	elif which == &"boom":
		src = CHILD_BOOM_SRC
		crop = CHILD_BOOM_CROP
		pivot = CHILD_BOOM_PIVOT
	var tex := _atlas(StringName("child_" + String(which)), src, crop)
	return PoseAnimator.frame(tex, CHILD_SCALE, pivot - crop.position)


# ------------------------------------------------------------------ balok (bahan kreasi bos)

## Potongan tiap balok (alpha + margin 4px) dan skalanya di layar.
## "upright" = sumbu panjang balok di gambar berdiri (y), bukan mendatar (x).
const BLOCKS := {
	## Tumpukan pelangi berdiri ~7x29 px — bilah pedang, gagang kapak.
	&"tall": {"src": "long", "crop": Rect2(424, 288, 352, 1464), "scale": 0.02, "upright": true},
	## Balok pelangi isometrik ~26x22 px — mata kapak, dinding tameng.
	&"wide": {"src": "long", "crop": Rect2(1040, 768, 768, 648), "scale": 0.034, "upright": false},
	## Kubus hijau ~12x12 px — peluru lempar, ujung pedang.
	&"cube": {"src": "small", "crop": Rect2(392, 832, 384, 408), "scale": 0.03, "upright": false},
	## Bata merah ~22x18 px — serbaguna.
	&"bar": {"src": "small", "crop": Rect2(1088, 832, 648, 528), "scale": 0.034, "upright": false},
}

## Komposisi 22 balok bos (urutan = urutan dirakit). Campuran bentuk supaya
## tiap kreasi kelihatan "disusun", bukan cuma kotak yang sama.
## Jumlahnya HARUS sama dengan GBossConfig.BLOCK_COUNT (dicek tes).
const BLOCK_SET: Array[StringName] = [
	&"tall", &"wide", &"cube", &"bar", &"tall", &"cube", &"wide",
	&"bar", &"tall", &"cube", &"wide", &"bar", &"tall", &"cube",
	&"bar", &"wide", &"tall", &"cube", &"bar", &"wide", &"tall", &"cube",
]

## Gambar besar diperkecil 15-50x: linear + mipmap (diaktifkan di .import
## masing-masing gambar) supaya tidak berkedip saat balok berputar.
const FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static var _cache := {}


## Frame PoseAnimator form X.
static func x_frame() -> Dictionary:
	return PoseAnimator.frame(_atlas(&"x", X_FORM_SRC, X_CROP), X_SCALE, X_PIVOT - X_CROP.position)


## Frame PoseAnimator kepala (senyum, atau mata-X saat kena damage).
static func head_frame(hurt: bool) -> Dictionary:
	var crop := HEAD_HURT_CROP if hurt else HEAD_OK_CROP
	var tex := _atlas(&"head_hurt" if hurt else &"head_ok", HEAD_HURT_SRC if hurt else HEAD_OK_SRC, crop)
	return PoseAnimator.frame(tex, HEAD_SCALE, HEAD_PIVOT - crop.position)


## Posisi ujung lengan X relatif ke pusat muka, dalam pixel LAYAR.
static func x_arm_offsets() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p: Vector2 in X_ARM_TIPS:
		out.append((p - X_PIVOT) * X_SCALE)
	return out


## Frame PoseAnimator satu jenis balok. Pivot = tengah balok (balok berputar
## di pusatnya, tidak seperti karakter yang bertumpu di kaki).
static func block_frame(shape: StringName) -> Dictionary:
	var info: Dictionary = BLOCKS[shape]
	var crop: Rect2 = info["crop"]
	var src: Texture2D = BLOCK_LONG_SRC if String(info["src"]) == "long" else BLOCK_SMALL_SRC
	var tex := _atlas(StringName("block_" + String(shape)), src, crop)
	return PoseAnimator.frame(tex, float(info["scale"]), crop.size * 0.5)


## Ukuran balok di layar (pixel), sebelum diputar.
static func block_size(shape: StringName) -> Vector2:
	var info: Dictionary = BLOCKS[shape]
	return (info["crop"] as Rect2).size * float(info["scale"])


## true kalau sumbu panjang balok berdiri (y).
static func block_upright(shape: StringName) -> bool:
	return bool((BLOCKS[shape] as Dictionary)["upright"])


## Panjang balok di sepanjang sumbu panjangnya (pixel layar).
static func block_length(shape: StringName) -> float:
	var s := block_size(shape)
	return s.y if block_upright(shape) else s.x


static func _atlas(key: StringName, src: Texture2D, crop: Rect2) -> AtlasTexture:
	var tex: AtlasTexture = _cache.get(key)
	if tex == null:
		tex = AtlasTexture.new()
		tex.atlas = src
		tex.region = crop
		tex.filter_clip = true   # filter linear tidak boleh mengambil pixel di luar potongan
		_cache[key] = tex
	return tex
