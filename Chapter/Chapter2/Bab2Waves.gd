class_name Bab2Waves
extends RefCounted
## Gelombang khusus Bab 2. Seperti Bab1Waves: dibuat di sini (bukan di
## battle-new/) supaya angka cerita bisa diubah tanpa menyentuh sistem arena.
##
## Pertarungan pembuka Bab 2 sengaja TIDAK punya akhir: gelombangnya disambung
## terus (pola EndlessArena), makin lama makin padat, dan sekarang ada Dukun
## Penyembuh + Mbah Bagas (pelempar bola api). Yang menghentikannya cerita:
## Reyhan & Felix turun tangan (lihat KewalahanBab2.gd).


## Gelombang ke-`n` (1 = pertama) pertarungan pembuka Bab 2.
##   1: kapak + panah + DUKUN   -> kenalan dengan penyembuh
##   2: + MBAH BAGAS            -> kenalan dengan bola api
##   3+: campuran, makin banyak (maks 7), makin kuat sedikit-sedikit
static func kewalahan(n: int) -> WaveData:
	var musuh: Array = []
	match n:
		1:
			musuh = [Bab1Waves.kapak(), Bab1Waves.kapak(), dukun(), Bab1Waves.panah()]
		2:
			musuh = [mbah(), Bab1Waves.kapak(), Bab1Waves.panah(), Bab1Waves.kapak(), dukun()]
		_:
			var jumlah := mini(4 + n, 7)
			var kolam: Array[Callable] = [Bab1Waves.kapak, Bab1Waves.kapak, Bab1Waves.panah,
				dukun, mbah]
			# Selalu ada satu dukun & satu mbah: dua-duanya yang bikin "tidak habis-habis".
			musuh = [dukun(), mbah()]
			while musuh.size() < jumlah:
				musuh.append((kolam[randi() % kolam.size()] as Callable).call())
			var naik := 1.0 + 0.06 * float(n - 2)
			for d: ArenaEnemyData in musuh:
				d.max_hp = int(round(float(d.max_hp) * naik))
	var w := WaveData.new()
	var list: Array[EnemyData] = []
	for e in musuh:
		list.append(e)
	w.enemies = list
	w.intro_text = "Gelombang %d" % n
	w.hint_text = _petunjuk(n)
	return w


static func _petunjuk(n: int) -> String:
	match n:
		1: return "Dukun (hijau) menyembuhkan kawannya. Kalahkan dia duluan!"
		2: return "Mbah Bagas mengisi bola api. Dekati dia supaya batal, atau menghindar (dash)!"
		_: return ""


## Dukun Penyembuh versi Bab 2: sedikit lebih tebal, supaya terasa "musuhnya
## sembuh terus" kalau dibiarkan.
static func dukun() -> ArenaEnemyData:
	var d := ArenaWaves.healer()
	d.max_hp = 22
	return d


## Mbah Bagas versi Bab 2: mengisi sedikit lebih lama dari bawaan, karena Bara
## masih pemula dan baru pertama kali bertemu bola api.
static func mbah() -> ArenaEnemyData:
	var d := ArenaWaves.mbah()
	d.max_hp = 26
	d.charge_time = ArenaConfig.MBAH_CHARGE_TIME * 1.15
	return d
