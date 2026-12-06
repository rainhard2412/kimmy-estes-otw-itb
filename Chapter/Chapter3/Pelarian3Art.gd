class_name Pelarian3Art
extends RefCounted
## Gambar yang dipakai Adegan 3 (pengejaran di sabuk asteroid).
##
## Semuanya file yang SUDAH ADA di proyek — tidak ada aset baru:
##   asteroid  : asset/asteroids/{large,medium}/  (pecahan kelas medium-berat)
##   bos       : gambar bos 1 (Batara Kala) dari asset/FelixArea
## Dikumpulkan di satu file supaya mudah ditukar kalau gambarnya diganti.

const BOS := preload("res://asset/FelixArea/bos1 awal masuk_20261130134833.png")

## Gurita yang mengejar kapal (Mandate of Heaven). Gambar aslinya menghadap KIRI.
const GURITA := preload("res://asset/mandate-of-heaven/bos2GuritaMengejar.png")

## Pecahan asteroid: dipilih acak dari berkas yang ada. Daftarnya ditulis
## tangan (bukan hasil pindai folder) supaya muatnya cepat & pasti ada.
const ASTEROID := [
	"res://asset/asteroids/large/a10000.png",
	"res://asset/asteroids/large/a10004.png",
	"res://asset/asteroids/large/a30002.png",
	"res://asset/asteroids/large/b10003.png",
	"res://asset/asteroids/large/b30006.png",
	"res://asset/asteroids/large/c10001.png",
	"res://asset/asteroids/large/c30005.png",
	"res://asset/asteroids/medium/a10002.png",
	"res://asset/asteroids/medium/a30007.png",
	"res://asset/asteroids/medium/b40004.png",
	"res://asset/asteroids/medium/c10006.png",
	"res://asset/asteroids/medium/d10003.png",
]

static var _cache: Array[Texture2D] = []


## Satu gambar pecahan asteroid, dipilih acak (hasilnya di-cache).
static func asteroid(rng: RandomNumberGenerator) -> Texture2D:
	if _cache.is_empty():
		for p: String in ASTEROID:
			if ResourceLoader.exists(p):
				_cache.append(load(p) as Texture2D)
		if _cache.is_empty():
			push_warning("Pelarian3Art: tidak ada gambar asteroid yang bisa dimuat")
			return BOS
	return _cache[rng.randi_range(0, _cache.size() - 1)]
