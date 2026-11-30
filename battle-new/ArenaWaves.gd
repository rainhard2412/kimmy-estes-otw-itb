class_name ArenaWaves
extends RefCounted
## Daftar gelombang untuk arena real-time. Memakai WaveData & EnemyData yang
## LAMA (data/), jadi gelombang lama (battle/Waves.gd, management/Encounter.gd)
## juga bisa langsung dimainkan di arena ini.
##
## Musuh "bos" di gelombang 5 adalah ArenaEnemyData (turunan EnemyData) yang
## dibuat di sini, bukan file .tres baru, supaya angka-angkanya dekat dengan
## desain gelombangnya. Kalau mau diedit di Inspector, pindahkan ke .tres.

const KAPAK := preload("res://data/enemies/kapak.tres")
const PANAH := preload("res://data/enemies/panah.tres")


## 5 gelombang: belajar gerak -> mulai dodge panah -> dikerubungi -> tekanan
## jarak jauh -> klimaks dengan dua musuh besar.
static func standard() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([KAPAK, KAPAK], "GELOMBANG 1",
			"gerak bebas pakai WASD, serangan dasar otomatis membidik musuh terdekat"),
		_wave([KAPAK, KAPAK, PANAH], "GELOMBANG 2",
			"pemanah menembak lurus: lihat garis ungu, lalu menghindar atau dash"),
		_wave([KAPAK, KAPAK, KAPAK, KAPAK], "GELOMBANG 3",
			"dikerubungi? skill 1 menembus barisan musuh"),
		_wave([PANAH, PANAH, PANAH, KAPAK, KAPAK], "GELOMBANG 4",
			"mana penuh? coba ultimate: pukul drum pas di lingkaran"),
		_wave([brute(), KAPAK, PANAH, PANAH, marksman(), KAPAK], "GELOMBANG TERAKHIR",
			""),
	]
	return out


## Gelombang pendek untuk tes cepat.
static func quick() -> Array[WaveData]:
	var out: Array[WaveData] = [_wave([KAPAK], "TES", ""), _wave([PANAH], "", "")]
	return out


## Bab 1, pertarungan di sekitar kapal perang setelah alarm darurat.
## Lima gelombang yang sama dengan standard(); di gelombang 3 meriam Reyhan
## menembak sekali ("BAR, MINGGIR!").
static func ch1_final() -> Array[WaveData]:
	var out := standard()
	out[2].cannon_help = true
	return out


## Kapak Raksasa: lebih besar, lebih lambat, sulit didorong.
static func brute() -> ArenaEnemyData:
	var d := _copy_into_arena(KAPAK)
	d.display_name = "Batara Kala Kapak Raksasa"
	d.short_name = "Raksasa"
	d.max_hp = 70
	d.attack_damage = 12
	d.score = 600
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.size_scale = 1.45
	d.speed_mult = 0.8
	d.windup_mult = 1.25
	d.knockback_taken = 0.25
	d.is_boss = true
	return d


## Pemanah Jitu: tiga panah menyebar sekaligus.
static func marksman() -> ArenaEnemyData:
	var d := _copy_into_arena(PANAH)
	d.display_name = "Batara Kala Pemanah Jitu"
	d.short_name = "Jitu"
	d.max_hp = 32
	d.score = 400
	d.behavior = ArenaEnemyData.Behavior.ARCHER
	d.size_scale = 1.2
	d.arrows_per_shot = 3
	d.windup_mult = 1.1
	d.knockback_taken = 0.6
	return d


## Salin semua field EnemyData lama ke ArenaEnemyData baru (data lama tidak berubah).
static func _copy_into_arena(src: EnemyData) -> ArenaEnemyData:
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
	return d


static func _wave(list: Array, intro := "", hint := "") -> WaveData:
	var w := WaveData.new()
	var enemies: Array[EnemyData] = []
	for e in list:
		if e is EnemyData:
			enemies.append(e)
	w.enemies = enemies
	w.intro_text = intro
	w.hint_text = hint
	return w
