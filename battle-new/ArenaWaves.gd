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
const TIANG := preload("res://data/enemies/tiang_dunia.tres")
const HEALER := preload("res://data/enemies/healer.tres")
const TOMBAK := preload("res://data/enemies/tombak.tres")
const MBAH := preload("res://data/enemies/mbah_bagas.tres")
const CRADLE := preload("res://data/enemies/a_cradle.tres")
const MANDATE: ArenaEnemyData = preload("res://data/enemies/mandate_of_heaven.tres")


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


## Gelombang uji untuk Tiang Dunia: satu Tiang saja, supaya bisa dilatih
## menghindari garis sodoknya. Mainkan dengan:
##     battle.waves = ArenaWaves.tiang_test()
## atau pasang di wave mana pun lewat `ArenaWaves.tiang()`.
static func tiang_test() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([tiang()], "TIANG DUNIA",
			"garis merah = daerah sodokan. Menyamping atau dash sebelum garis berkedip"),
	]
	return out


## Gelombang uji untuk tiap musuh baru. Mainkan dengan, mis.:
##     battle.waves = ArenaWaves.healer_test()
## atau buka battle-new/HealerTest.tscn / TombakTest.tscn / MbahTest.tscn (F6).
static func healer_test() -> Array[WaveData]:
	# Healer tidak menyerang, jadi dia dikawal: lukai kawannya, lihat dia datang.
	var out: Array[WaveData] = [
		_wave([healer(), KAPAK, KAPAK, PANAH], "DUKUN PENYEMBUH",
			"dukun menyembuhkan kawan di lingkaran hijau. Bunuh dia duluan!"),
	]
	return out


static func tombak_test() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([tombak()], "TOMBAK",
			"tombak menebak arah larimu. Ganti arah setelah garisnya berkedip!"),
	]
	return out


## Gelombang uji A Cradle: bos sendirian. Buka battle-new/CradleTest.tscn (F6).
static func cradle_test() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([cradle()], "A CRADLE",
			"Siapkan dashmu..."),
	]
	return out


## A Cradle versi arena. Bos: HP besar, berat, hitbox hanya di tangan.
static func cradle() -> ArenaEnemyData:
	var d := _copy_into_arena(CRADLE)
	d.behavior = ArenaEnemyData.Behavior.CRADLE
	d.is_boss = true
	d.knockback_taken = 0.35   # badannya besar, nyaris tidak terdorong
	return d


## Gelombang uji Mandate of Heaven: bos sendirian. Buka battle-new/MandateTest.tscn (F6).
static func mandate_test() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([mandate()], "MANDATE OF HEAVEN",
			"keluar dari retakan sebelum pecah, lalu pukul matanya"),
	]
	return out


## Mandate of Heaven versi arena. Bos: tidak terdorong (tidak punya badan).
static func mandate() -> ArenaEnemyData:
	# Berbeda dari bos lain: datanya sudah ArenaEnemyData (.tres), jadi kecepatan
	# tentakelnya bisa disetel di Inspector (data/enemies/mandate_of_heaven.tres).
	var d := MANDATE.duplicate() as ArenaEnemyData
	d.behavior = ArenaEnemyData.Behavior.MANDATE
	d.is_boss = true
	d.knockback_taken = 0.0
	return d


static func mbah_test() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([mbah()], "MBAH BAGAS",
			"dekati Mbah supaya dia sibuk mundur dan tidak sempat mengisi bola api"),
	]
	return out


## Ketiganya sekaligus + pengawal, untuk melihat mereka bekerja sama.
static func trio_test() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([tombak(), mbah(), healer(), KAPAK], "TRIO", ""),
	]
	return out

static func trio_triple() -> Array[WaveData]:
	var out: Array[WaveData] = [
		_wave([tombak(), mbah(), healer(), KAPAK, tombak(), mbah(), healer(), KAPAK, tombak(), mbah(), healer(), KAPAK], "TRIO", ""),
	]
	return out

## Dukun Penyembuh versi arena. Data asli (data/enemies/healer.tres) dipakai
## untuk nama/HP/skor; angka penyembuhannya ada di ArenaConfig (HEALER_*) dan bisa
## ditimpa di sini, mis. d.heal_radius = 90.0.
static func healer() -> ArenaEnemyData:
	var d := _copy_into_arena(HEALER)
	d.behavior = ArenaEnemyData.Behavior.HEALER
	return d


## Tombak versi arena. Ketepatan prediksi: d.prediction (default ArenaConfig.TOMBAK_PREDICTION).
static func tombak() -> ArenaEnemyData:
	var d := _copy_into_arena(TOMBAK)
	d.behavior = ArenaEnemyData.Behavior.TOMBAK
	d.knockback_taken = 0.7
	return d


## Mbah Bagas versi arena. Lama mengisi: d.charge_time (default ArenaConfig.MBAH_CHARGE_TIME).
static func mbah() -> ArenaEnemyData:
	var d := _copy_into_arena(MBAH)
	d.behavior = ArenaEnemyData.Behavior.MBAH
	return d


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


## Tiang Dunia versi arena. Data aslinya (data/enemies/tiang_dunia.tres, milik
## pembuatnya, juga dipakai battle lama) TIDAK diubah: seperti Kapak Raksasa,
## angkanya disalin lalu ditambah field khusus arena. HP 100 dan nama dari
## data aslinya; arena mengalikannya dengan ENEMY_HP_SCALE.
static func tiang() -> ArenaEnemyData:
	var d := _copy_into_arena(TIANG)
	d.behavior = ArenaEnemyData.Behavior.TIANG
	# Data asli tidak mengisi damage (default 5), terlalu kecil untuk serangan
	# garis yang susah dihindari. 14 x ENEMY_DAMAGE_SCALE = ~10 per sodokan.
	d.attack_damage = 14
	d.score = 700
	d.is_boss = true          # HP 100 = musuh terbesar; dapat bar HP besar di HUD
	d.knockback_taken = 0.3   # tiang berat, nyaris tidak terdorong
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
	d.drops = src.drops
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
