extends BattleArena
## ENDLESS MODE — arena real-time tanpa akhir, dengan UI pertarungan yang sama
## seperti arena bos (lihat Chapter/ArenaHudBaru.gd).
##
## Kenapa di sini, bukan di `battle/`: UI yang diminta pemilik (`BossHud`)
## dibuat untuk arena REAL-TIME (`battle-new/BattleArena`) — ia membaca
## `ArenaHud` + `ArenaPlayer` lalu menggambar ulang. Endless lama memakai
## `battle/Battle.tscn` yang turn-based dan tidak punya data itu, jadi Endless
## dipindah ke arena real-time supaya UI-nya bisa dipasang. `battle/`,
## `battle-new/`, dan `bos1-fase1/` tetap tidak diubah.
##
## Gelombangnya dibuat BERTAHAP tanpa batas: tiap kali gelombang terakhir
## hampir habis, gelombang baru yang lebih berat disambung ke daftar. Jadi
## pemain bertahan selama mungkin dan mencetak skor tertinggi.
##
## Skor tertinggi disimpan di `GameState.high_score` (dan ikut file simpanan
## lewat GameSave kalau pemain pernah menyimpan).

## Gelombang disiapkan sebanyak ini di awal; sisanya disambung saat bermain.
const GELOMBANG_AWAL := 3
## Gelombang baru disambung saat sisa gelombang di daftar tinggal segini.
const SAMBUNG_SAAT_SISA := 1

var _hud_baru: ArenaHudBaru
## Nomor gelombang berikutnya yang akan dibuat (1 = gelombang pertama).
var _nomor := 1


func _ready() -> void:
	# Endless: kalah = benar-benar selesai (tidak ada pertolongan Haikal).
	GameState.story_mode = false
	waves = []
	for _i in GELOMBANG_AWAL:
		waves.append(_buat_gelombang())
	super()
	_hud_baru = ArenaHudBaru.new()
	_hud_baru.arena = self
	_hud_baru.endless = true   # panel gelombang tanpa "total"
	_ui.add_child(_hud_baru)
	_hud.show_hint("Bertahan selama mungkin. Kalah = selesai!", 6.0)


## Sambung gelombang baru sebelum daftarnya habis, supaya tidak pernah "menang".
func _on_wave_started(index: int, wave: WaveData) -> void:
	super(index, wave)
	while waves.size() - (index + 1) <= SAMBUNG_SAAT_SISA:
		waves.append(_buat_gelombang())


func _on_wave_cleared(index: int) -> void:
	super(index)
	# Skor tertinggi diperbarui terus, jadi tetap tercatat walau pemain keluar.
	if score > GameState.high_score:
		GameState.high_score = score


func _end(won: bool) -> void:
	if score > GameState.high_score:
		GameState.high_score = score
	super(won)


# ------------------------------------------------------------------ gelombang

## Satu gelombang baru yang makin berat: jumlah musuh naik perlahan, jenisnya
## makin beragam, dan tiap 5 gelombang muncul musuh besar.
func _buat_gelombang() -> WaveData:
	var n := _nomor
	_nomor += 1

	var musuh: Array[EnemyData] = []
	# Jumlah: 2 di awal, naik 1 tiap 2 gelombang, dibatasi 8 supaya layar tidak penuh.
	var jumlah := mini(2 + (n - 1) / 2, 8)
	# Kolam jenis musuh yang terbuka mengikuti gelombang.
	var kolam: Array[Callable] = [Bab1Waves.kapak]
	if n >= 2:
		kolam.append(Bab1Waves.panah)
	if n >= 4:
		kolam.append(ArenaWaves.tombak)
	if n >= 6:
		kolam.append(ArenaWaves.mbah)
	if n >= 8:
		kolam.append(ArenaWaves.healer)

	for i in jumlah:
		var buat: Callable = kolam[randi() % kolam.size()]
		var d: ArenaEnemyData = buat.call()
		# Musuh ikut menguat: tiap gelombang +8% HP, +4% damage.
		var naik := 1.0 + 0.08 * float(n - 1)
		d.max_hp = int(round(float(d.max_hp) * naik))
		d.attack_damage = int(round(float(d.attack_damage) * (1.0 + 0.04 * float(n - 1))))
		d.score = int(round(float(d.score) * (1.0 + 0.1 * float(n - 1))))
		musuh.append(d)

	# Tiap 5 gelombang: satu musuh besar sebagai penanda babak.
	if n % 5 == 0:
		var bos: ArenaEnemyData = ArenaWaves.brute() if n % 10 != 0 else ArenaWaves.tiang()
		bos.max_hp = int(round(float(bos.max_hp) * (1.0 + 0.1 * float(n - 1))))
		musuh.append(bos)

	var w := WaveData.new()
	w.enemies = musuh
	w.intro_text = "Gelombang %d" % n
	w.hint_text = _petunjuk(n)
	return w


## Petunjuk singkat hanya di gelombang-gelombang awal (sesudah itu mengganggu).
func _petunjuk(n: int) -> String:
	match n:
		1: return "Tahan tombol serang. Musuh terdekat dibidik otomatis."
		2: return "Pemanah menembak lurus: hindari garisnya."
		3: return "Mana penuh? Coba ultimate: pukul drum pas di lingkaran."
		4: return "Tombak menebak arah larimu. Ganti arah setelah garisnya berkedip!"
		6: return "Mbah Bagas mengisi bola api. Dekati dia supaya batal!"
		8: return "Dukun menyembuhkan kawannya. Bunuh dia duluan!"
		_: return ""
