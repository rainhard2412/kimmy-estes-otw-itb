class_name LastBossArt
extends RefCounted
## Satu-satunya tempat di folder last-bos/ yang menyebut path gambar bos.
##
## Empat gambar di asset/LastBoss/ (digambar pemilik repo), kanvas 2048x2048,
## latar transparan. Badan bos ada di posisi yang SAMA di keempat gambar, jadi
## semuanya memakai satu pivot dan pergantian pose tidak "melompat".
##
##   idle.png                 alpha (350,20)-(1742,1882)
##   JurusMata.png            + efek merah di kanan atas (1334,50)-(1798,706)
##   SeranganPortalHitam.png  + badan berpiksel hitam (efek portal)
##   seranganPetir.png        + kristal petir sampai pojok kanvas (8,20)-(2046,2046)
##
## Titik di bawah diukur dari gambar (pixel kanvas asli).

const IDLE_SRC := preload("res://asset/LastBoss/idle.png")
const EYE_SRC := preload("res://asset/LastBoss/JurusMata.png")
const PORTAL_SRC := preload("res://asset/LastBoss/SeranganPortalHitam.png")
const LIGHTNING_SRC := preload("res://asset/LastBoss/seranganPetir.png")

## Tinggi badan ~1860px x 0.05 ~ 93px di layar (layar 180 tinggi).
const SCALE := 0.05
## Pusat badan (tengah kotak alpha idle). Origin node bos = titik ini.
const PIVOT := Vector2(1046.0, 951.0)
## Bunga bermata di bahu kanan (sumber bola merah).
const EYE_POINT := Vector2(1390.0, 445.0)
## Kedua telapak tangan (sumber lemparan batu).
const HAND_LEFT := Vector2(560.0, 935.0)
const HAND_RIGHT := Vector2(1505.0, 935.0)
## Lingkaran halo emas di atas kepala.
const HALO_POINT := Vector2(1033.0, 215.0)

## Radius badan yang bisa ditembak (tubuh, bukan ujung rambut / jubah).
const BODY_RADIUS := 18.0
## Setengah ukuran badan di layar, untuk batas arena.
const HALF_EXTENT := Vector2(34.0, 47.0)

## Gambar besar diperkecil 20x: linear + mipmap supaya tidak berkedip.
const FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## GAMBAR FASE 3 (Amora sejati) — akan diberikan pemilik. Taruh file di path
## ini dan otomatis dipakai oleh sinematik fase 3 (AmoraDefeat.gd). Selama file
## belum ada, fase 3 memakai wujud galaksi dari gambar idle + shader.
## Latar harus transparan; pusat gambar = pusat badan.
const PHASE3_PATH := "res://asset/LastBoss/fase3.png"
## Tinggi gambar fase 3 di layar SEBELUM membesar (px). Badan biasa ~93 px.
const PHASE3_HEIGHT := 100.0


## Gambar fase 3 kalau sudah ada, null kalau belum.
static func phase3_texture() -> Texture2D:
	if ResourceLoader.exists(PHASE3_PATH):
		return load(PHASE3_PATH) as Texture2D
	return null


## Frame PoseAnimator untuk pose `which`: &"idle", &"eye", &"portal", &"lightning".
static func frame(which: StringName) -> Dictionary:
	var tex: Texture2D = IDLE_SRC
	match which:
		&"eye":
			tex = EYE_SRC
		&"portal":
			tex = PORTAL_SRC
		&"lightning":
			tex = LIGHTNING_SRC
	return PoseAnimator.frame(tex, SCALE, PIVOT)


## Titik gambar -> posisi lokal relatif pusat bos (pixel layar).
static func local(point: Vector2) -> Vector2:
	return (point - PIVOT) * SCALE
