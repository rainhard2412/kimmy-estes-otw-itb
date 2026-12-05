class_name GFase2Art
extends RefCounted
## Satu-satunya tempat di folder bos1-fase2/ yang menyebut path gambar.
##
## ATURAN: tidak ada aset buatan AI. Semua 25 pose + gambar kotak putih
## DIGAMBAR SENDIRI oleh pemilik repo (dikonfirmasi 4 Des 2026). Latar hijaunya
## dihapus & dipotong oleh _tools/siapkan_gambar_fase2.py, hasilnya ada di
## asset/FelixArea/bos1-fase2/. Gambar mentahnya tidak diubah.
##
## PIVOT. Tiap pose dipotong dengan kotak yang SAMA (1024x1024), tapi kepala bos
## ada di tempat yang berbeda-beda (pose 17 kepalanya di kanan-atas, pose 15
## kepalanya tersentak ke kiri). Pivot tiap pose = TITIK MATA MERAHnya, diukur
## dari pixel gambar. Jadi kepala — yang juga jadi sasaran tembak — tetap di
## posisi node walau badannya berayun. Pose 18 (terurai) matanya sudah hilang,
## jadi memakai pusat isi gambar.

const DIR := "res://asset/FelixArea/bos1-fase2/"

## Gambar besar diperkecil ~13x: linear + mipmap supaya tidak berkedip.
const FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## Skala pose bos di layar: isi ~900px x 0.075 ~ 68px tinggi (layar 180).
const SCALE := 0.095
## Radius kepala di layar (sasaran tembak). Kepala ~185px x 0.075 ~ 14px.
const HEAD_RADIUS := 17.0

## nama pose -> [file, pivot_x, pivot_y] (pivot = titik mata, pixel gambar).
const POSES := {
	&"a_idle": ["01_A_idle", 488.3, 650.4],
	&"a_rise": ["02_A_bangkit", 492.0, 388.4],
	&"a_windup": ["03_A_ancang", 537.3, 597.2],
	&"a_strike": ["04_A_hantam", 529.9, 557.2],
	&"a_summon": ["05_A_memanggil", 519.3, 262.7],
	&"a_hurt": ["06_A_sakit", 500.6, 383.9],
	&"a_stagger": ["07_A_lemas", 443.5, 665.5],
	&"break": ["08_T_pecah", 536.6, 409.6],
	&"rebirth": ["09_T_bangkit", 596.0, 311.7],
	&"b_idle": ["10_B_idle", 506.9, 246.8],
	&"b_rise": ["11_B_bangkit", 503.7, 257.2],
	&"b_windup": ["12_B_ancang", 539.2, 375.8],
	&"b_strike": ["13_B_hantam", 468.3, 425.0],
	&"b_summon": ["14_B_memanggil", 512.5, 259.2],
	&"b_hurt": ["15_B_sakit", 305.8, 255.8],
	&"b_stagger": ["16_B_lemas", 437.5, 399.2],
	&"b_desperate": ["17_B_nekat", 665.0, 170.8],
	&"dissolve": ["18_D_terurai", 507.0, 540.0],
	&"ending": ["19_D_ending", 490.1, 544.5],
}

# ------------------------------------------------------------------ kotak putih

## Kotak putih: isi 600px x 0.015 ~ 9px di layar.
const CUBE_FILE := "kotak_putih"
const CUBE_SCALE := 0.015
## Setengah sisi kotak di layar.
const CUBE_HALF := 4.5

# ------------------------------------------------------------------ kroco

## jenis -> frame diam & menyerang: [file, pivot_x, pivot_y].
## Pivot = PUSAT BADAN (bukan mata): kroco berputar/menabrak dari tengahnya.
## Banteng & chimera digambar menghadap KIRI ("faces_left"), jadi PoseAnimator
## membaliknya dengan benar saat kroco menghadap kanan. Gurita tampak depan
## (simetris), tidak perlu dibalik.
const MINIONS := {
	&"banteng": {
		"idle": ["20_banteng_diam", 438.5, 317.0],
		"attack": ["21_banteng_seruduk", 502.5, 242.0],
		"scale": 0.048, "radius": 18.0, "faces_left": true,
	},
	&"gurita": {
		"idle": ["22_gurita_diam", 252.5, 300.0],
		"attack": ["23_gurita_sambar", 492.5, 400.0],
		"scale": 0.052, "radius": 15.0, "faces_left": false,
	},
	&"chimera": {
		"idle": ["24_chimera_diam", 407.5, 467.0],
		"attack": ["25_chimera_serang", 417.5, 442.0],
		"scale": 0.046, "radius": 17.0, "faces_left": true,
	},
}

static var _cache := {}


static func _tex(file: String) -> Texture2D:
	var t: Texture2D = _cache.get(file)
	if t == null:
		t = load(DIR + file + ".png") as Texture2D
		if t == null:
			push_error("GFase2Art: gambar tidak ada: %s%s.png (jalankan _tools/siapkan_gambar_fase2.py)" % [DIR, file])
			return PlaceholderTexture2D.new()
		_cache[file] = t
	return t


## Frame PoseAnimator satu pose bos. `name` = kunci di POSES.
static func pose(pose_name: StringName) -> Dictionary:
	var info: Array = POSES[pose_name]
	return PoseAnimator.frame(_tex(String(info[0])), SCALE,
		Vector2(float(info[1]), float(info[2])))


## Frame kotak putih (pivot = tengah gambar, kotak berputar di pusatnya).
static func cube() -> Dictionary:
	var t := _tex(CUBE_FILE)
	return PoseAnimator.frame(t, CUBE_SCALE, t.get_size() * 0.5)


## Frame kroco. `which` = &"idle" atau &"attack".
static func minion(kind: StringName, which: StringName) -> Dictionary:
	var info: Dictionary = MINIONS[kind]
	var f: Array = info[String(which)]
	return PoseAnimator.frame(_tex(String(f[0])), float(info["scale"]),
		Vector2(float(f[1]), float(f[2])), bool(info.get("faces_left", false)))


static func minion_radius(kind: StringName) -> float:
	return float((MINIONS[kind] as Dictionary)["radius"])
