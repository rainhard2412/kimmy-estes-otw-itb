class_name Bab1Waves
extends RefCounted
## Gelombang khusus Bab 1. Dibuat di sini, BUKAN di battle-new/ArenaWaves.gd,
## supaya sistem arena tetap utuh dan angka-angka cerita Bab 1 bisa diubah
## tanpa menyentuh folder pertarungan.
##
## Memakai data musuh yang sudah ada (data/enemies/*.tres) seperti ArenaWaves.

const KAPAK := preload("res://data/enemies/kapak.tres")
const PANAH := preload("res://data/enemies/panah.tres")


# ------------------------------------------------------------------ mimpi

## MIMPI di pembuka bab: beberapa Batara Kala (3) yang lemah, mati dalam
## beberapa pukulan. Tujuannya cuma satu: juri langsung paham cara menyerang.
## Naskah: "battle singkat sek pengenalan" — jumlahnya dibuat sedikit (bukan 1,
## juga tidak banyak) supaya terasa "lagi gelut" tapi tetap singkat.
static func mimpi() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([_kapak_mimpi(), _kapak_mimpi()], "",
			"Tekan Z untuk menyerang. Musuh terdekat dibidik otomatis."),
		_wave([_kapak_mimpi()], "", ""),
	]
	return out


## Kapak lemah khusus mimpi: HP kecil, habis ~3-4 serangan dasar.
static func _kapak_mimpi() -> ArenaEnemyData:
	var d := _salin(KAPAK)
	d.display_name = "Batara Kala"
	d.short_name = "Kapak"
	d.max_hp = 11
	d.attack_damage = 4
	d.score = 150
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.speed_mult = 0.85
	return d


# ------------------------------------------------------------------ pertarungan akhir Bab 1

## Pertarungan setelah alarm darurat: 5 Batara Kala, 3 kapak + 2 panah, dibagi
## 3 gelombang supaya makin menegangkan (naskah: "jangan langsung 5 numpuk").
##
##   gelombang 1: 1 kapak          -> latihan menyerang
##   gelombang 2: 2 panah          -> belajar menghindar / menahan tembakan
##   gelombang 3: 2 kapak + 1 panah -> final; di sini meriam Reyhan menolong
static func ch1_final() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([kapak()], "Gelombang 1",
			"Tekan Z untuk menyerang. Musuh terdekat dibidik otomatis."),
		_wave([panah(), panah()], "Gelombang 2",
			"Pemanah menembak lurus. Tahan %s untuk menahan, atau %s untuk menghindar." % [_tombol(ArenaInput.GUARD), _tombol(ArenaInput.DASH, "X")]),
		_wave([kapak(), kapak(), panah()], "Gelombang terakhir", "", true),
	]
	return out


## Kapak versi Bab 1: sedikit lebih lemah dari bawaan arena, karena ini
## pertarungan pertama pemain dan Bara "baru menguasai dasarnya".
static func kapak() -> ArenaEnemyData:
	var d := _salin(KAPAK)
	d.max_hp = 16
	d.attack_damage = 5
	d.behavior = ArenaEnemyData.Behavior.CHASER
	return d


## Panah versi Bab 1: musuh jarak jauh, lebih sedikit HP tapi menyakitkan
## kalau tembakannya dibiarkan.
static func panah() -> ArenaEnemyData:
	var d := _salin(PANAH)
	d.max_hp = 14
	d.attack_damage = 7
	d.behavior = ArenaEnemyData.Behavior.ARCHER
	d.knockback_taken = 0.8
	return d


## Nama tombol sesuai pengaturan pemain (mengikuti perubahan tombol), plus tombol
## tambahan cerita (Z / X) kalau diberikan.
static func _tombol(aksi: StringName, tambahan := "") -> String:
	ArenaInput.ensure_loaded()
	var t := ArenaInput.binding_text(aksi)
	return t if tambahan == "" else "%s / %s" % [tambahan, t]


## Salin EnemyData lama ke ArenaEnemyData (data .tres aslinya tidak diubah).
## Pola yang sama dipakai ArenaWaves._copy_into_arena.
static func _salin(src: EnemyData) -> ArenaEnemyData:
	var d := ArenaEnemyData.new()
	d.display_name = src.display_name
	d.short_name = src.short_name
	d.max_hp = src.max_hp
	d.attack_name = src.attack_name
	d.attack_damage = src.attack_damage
	d.color = src.color
	d.score = src.score
	d.telegraphs = src.telegraphs
	d.windup_text = src.windup_text
	d.unit_scene = src.unit_scene
	d.drops = src.drops
	return d


static func _wave(musuh: Array, intro := "", petunjuk := "", meriam := false) -> WaveData:
	var w := WaveData.new()
	var list: Array[EnemyData] = []
	for e in musuh:
		if e is EnemyData:
			list.append(e)
	w.enemies = list
	w.intro_text = intro
	w.hint_text = petunjuk
	w.cannon_help = meriam
	return w
