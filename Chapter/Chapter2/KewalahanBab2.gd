extends Bab2Arena
## BABAK 2 — "AKU MASIH BISA!": pertarungan yang TIDAK habis-habis.
##
## Inti adegannya (naskah): Bara memaksa melawan sendirian padahal masih pemula.
## Jadi pertarungan ini dibuat supaya pemain sendiri yang MERASA kewalahan,
## bukan cuma diberi tahu lewat dialog:
##
## - Gelombangnya disambung terus (pola Endless): tiap kali daftar hampir habis,
##   gelombang baru yang lebih padat ditambahkan. Pemain tidak akan pernah
##   "menang" di sini — dan itu memang disengaja.
## - Musuh barunya yang bikin repot: DUKUN PENYEMBUH (menyembuhkan kawannya,
##   jadi musuh terasa tidak mati-mati) dan MBAH BAGAS (bola api). Dua-duanya
##   selalu ada di tiap gelombang mulai gelombang 3.
## - Reyhan & Haikal berkali-kali menyuruh Bara mundur lewat radio; Bara
##   menolak. Semakin lama, nada dialognya makin khawatir.
## - Setelah BATAS_GELOMBANG gelombang (atau kalau HP Bara tinggal sedikit),
##   cerita menghentikan pertarungan: Reyhan & Felix turun tangan membereskan
##   sisanya, lalu kapal kena serangan — lambungnya rusak.
##
## Bara TIDAK bisa game over (story mode): kalau HP habis, Haikal menolong
## seperti di Bab 1, dan itu justru menegaskan "kamu merepotkan kami".

const MUSIK := preload("res://asset/Backsound/06_battle_in_space_loop.ogg")

## Setelah sebanyak ini gelombang bersih, cerita mengambil alih.
const BATAS_GELOMBANG := 4
## Kalau HP Bara turun di bawah pecahan ini, cerita juga mengambil alih
## (supaya pemain yang kewalahan tidak terjebak terus-terusan).
const BATAS_HP := 0.3
## Gelombang disiapkan sebanyak ini di awal; sisanya disambung saat bermain.
const GELOMBANG_AWAL := 2

## HP setelah ditolong Haikal + lama perisainya (sama seperti Bab 1).
const BANGKIT_HP := 0.8
const BANGKIT_PERISAI := 3.0

var _musik: AudioStreamPlayer
## Nomor gelombang berikutnya yang akan dibuat (1 = pertama).
var _nomor := 1
## true begitu cerita mengambil alih, supaya tidak terjadi dua kali.
var _diambil_alih := false
## Berapa kali Bara ditolong Haikal di pertarungan ini (dipakai dialog penutup).
var _ditolong := 0


func _siapkan() -> void:
	persiapan_judul = "BERSIAP BERTEMPUR"
	persiapan_sub = "Musuh kali ini ada penyembuh dan penyihir."
	waves = []
	for _i in GELOMBANG_AWAL:
		waves.append(_gelombang_baru())
	# Pertarungan ini "latihan paksa" Bara: bahannya tidak dibawa pulang
	# (yang dipakai merakit nanti sudah ada di tas dari Bab 1).
	collect_drops = false


func _panel_gelombang_endless() -> bool:
	return true


func _ready() -> void:
	_musik = Bab1Fx.putar(self, MUSIK, -10.0, true)
	super()


func _selesai(_hasil: Dictionary) -> void:
	# Pertarungan ini tidak pernah selesai lewat jalur normal — kalau sampai di
	# sini (mis. dipaksa dari tes), tetap lanjutkan ceritanya.
	_ambil_alih()


# ------------------------------------------------------------------ gelombang

func _gelombang_baru() -> WaveData:
	var w := Bab2Waves.kewalahan(_nomor)
	_nomor += 1
	return w


func _on_wave_started(index: int, wave: WaveData) -> void:
	super(index, wave)
	# Sambung gelombang baru sebelum daftarnya habis: tidak pernah "menang".
	while waves.size() - (index + 1) <= 1:
		waves.append(_gelombang_baru())
	await _dialog_gelombang(index)


func _on_wave_cleared(index: int) -> void:
	# Cukup. Cerita mengambil alih SEBELUM gelombang berikutnya: jangan panggil
	# super di sini, karena super memulai gelombang baru 1.6 detik kemudian.
	if index + 1 >= BATAS_GELOMBANG or _diambil_alih:
		waves_cleared += 1
		score += 100 * (index + 1)
		_hud.show_hint("")
		_ambil_alih()
		return
	super(index)


func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	super(damage, dir, knockback, pierce)
	if _diambil_alih or not is_instance_valid(_player) or not _player.is_alive():
		return
	# Sudah terlalu babak belur: jangan siksa pemain, lanjutkan cerita.
	if float(_player.hp) / float(_player.max_hp) <= BATAS_HP and _spawner.current >= 1:
		_ambil_alih()


## HP habis: Haikal menolong (tidak game over), sambil menegaskan Bara merepotkan.
func _revive() -> void:
	state = State.REVIVE
	_ditolong += 1
	_flash_screen(0.5)
	_shake(4.0, 0.3)
	var baris := [_radio(ShipChars.HAIKAL, "BARA! Mundur sekarang, kami tembak dari kapal!")]
	if _ditolong >= 2:
		baris = [_radio(ShipChars.REYHAN, "Bar, kamu hampir mati tadi! Jangan keras kepala!")]
	await _bicara(baris)
	if _over or not is_inside_tree() or not is_instance_valid(_player):
		return
	for e: ArenaEnemy in living_enemies():
		if e.center().distance_to(_player.center()) < 90.0:
			e.knock += (e.center() - _player.center()).normalized() * 220.0
	_player.dead = false
	_player.state = ArenaPlayer.State.FREE
	_player.hp = maxi(int(round(_player.max_hp * BANGKIT_HP)), 1)
	_player.collision_layer = ArenaActor.LAYER_PLAYER
	_player.collision_mask = ArenaActor.LAYER_SOLID
	_player.grant_invuln(BANGKIT_PERISAI)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	_hud.show_banner("HP pulih + perisai!", 1.2 * pace)
	state = State.FIGHT
	# Ditolong dua kali masih memaksa: langsung ke penutup adegannya.
	if _ditolong >= 2 and not _diambil_alih:
		_ambil_alih()


# ------------------------------------------------------------------ dialog

## Dialog khas tiap gelombang: kru menyuruh mundur, Bara menolak. Makin lama
## makin khawatir — ini yang menanam rasa "Bara memaksa".
func _dialog_gelombang(index: int) -> void:
	await _wait(0.6)
	if _over or not is_inside_tree() or _diambil_alih:
		return
	match index:
		0:
			await _bicara([
				ShipChars.line(ShipChars.BARA, "Dua musuh baru... yang hijau itu menyembuhkan kawannya?",
					{"thought": true}),
				_radio(ShipChars.REYHAN, "Bar, itu Dukun! Kalahkan dukunnya dulu, baru yang lain!"),
			])
		1:
			await _bicara([
				_radio(ShipChars.HAIKAL, "Bara, jumlah mereka terus bertambah. Mundur, biar kami bantu."),
				ShipChars.line(ShipChars.BARA, "Nggak perlu, Capt! Aku masih bisa!"),
			])
		2:
			await _bicara([
				_radio(ShipChars.REYHAN, "BAR! Mundur! Ini belum levelmu!"),
				ShipChars.line(ShipChars.BARA, "Sedikit lagi! Aku bisa, Han!"),
				ShipChars.line(ShipChars.BARA, "Tanganku... mulai terasa berat.", {"thought": true}),
			])
		_:
			await _bicara([
				ShipChars.line(ShipChars.BARA, "Kok... nggak habis-habis?", {"thought": true}),
			])


# ------------------------------------------------------------------ cerita mengambil alih

## Reyhan & Felix turun tangan, lalu kapal kena serangan. Dipanggil sekali.
func _ambil_alih() -> void:
	if _diambil_alih:
		return
	_diambil_alih = true
	_lanjut_cerita.call_deferred()


func _lanjut_cerita() -> void:
	# Jangan ada gelombang baru lagi masuk selama adegan ini.
	if _spawner != null and is_instance_valid(_spawner):
		_spawner.running = false
		_spawner.pending.clear()

	await _bicara([
		ShipChars.line(ShipChars.BARA, "Haa... haa... masih... ada lagi?", {"thought": true}),
		_radio(ShipChars.HAIKAL, "CUKUP, BARA! Felix, Reyhan — turun sekarang."),
	])
	if not is_inside_tree():
		return

	# Reyhan & Felix membereskan sisanya: dua gelombang tembakan dari kapal.
	await _bantuan_kru()
	if not is_inside_tree():
		return

	await _bicara([
		_radio(ShipChars.FELIX, "Sisanya aku yang urus. Bar, jangan gerak dulu."),
		ShipChars.line(ShipChars.BARA, "Aku... bisa sendiri, kok.", {"thought": true}),
	])
	if not is_inside_tree():
		return

	# ...dan justru karena Bara memaksa, kapal kena serangan.
	await _kapal_kena()
	if not is_inside_tree():
		return

	Bab2Story.kewalahan_selesai = true
	await Bab1Fx.redam(self, _musik, 1.0)
	if not is_inside_tree():
		return
	await _gelap(1.0)
	if not is_inside_tree():
		return
	await Bab2.lanjut(Bab2.LORONG)


## Tembakan kapal: musuh yang tersisa dihabisi beberapa kali ledakan.
func _bantuan_kru() -> void:
	_hud.show_banner("REYHAN & FELIX TURUN TANGAN!", 2.0 * pace)
	for putaran in 3:
		var musuh := living_enemies()
		if musuh.is_empty():
			break
		_sfx.ult()
		_flash_screen(0.6)
		_shake(8.0, 0.5)
		_hitstop = ArenaConfig.HITSTOP_BIG
		# Tiga musuh terjauh dari Bara tiap putaran (biar tidak kena Bara).
		var me := _player.center() if is_instance_valid(_player) else Vector2.ZERO
		musuh.sort_custom(func(a, b) -> bool:
			return a.center().distance_to(me) > b.center().distance_to(me))
		for i in mini(3, musuh.size()):
			var e: ArenaEnemy = musuh[i]
			var at: Vector2 = e.center()
			ArenaFx.ring(_fx_layer, at, 50.0, Color(1.0, 0.6, 0.25), 0.55)
			ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM, at, Vector2.RIGHT, 1.6)
			var arah: Vector2 = (at - me).normalized() if at.distance_to(me) > 1.0 else Vector2.RIGHT
			_damage_enemy(e, e.hp + 999, arah, ArenaConfig.ULT_KNOCKBACK, ArenaFx.Kind.BOOM)
		await _wait(0.7)
		if not is_inside_tree():
			return
	# Sisa yang masih hidup (mis. yang dekat Bara) ikut dibersihkan.
	for e: ArenaEnemy in living_enemies():
		_damage_enemy(e, e.hp + 999, Vector2.RIGHT, 0.0, ArenaFx.Kind.BOOM)
	await _wait(0.8)


## Kapal kena serangan: ledakan di tepi layar, getar keras, layar memerah.
## Inilah akibat Bara memaksa — kru sibuk menolongnya, kapal jadi terbuka.
func _kapal_kena() -> void:
	paused = true
	_hud.show_banner("KAPAL PERANG KENA SERANGAN!", 2.2 * pace)
	var kapal := _player.center() + Vector2(0.0, -150.0)
	for i in 3:
		ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM,
			kapal + Vector2(randf_range(-60.0, 60.0), randf_range(-20.0, 20.0)),
			Vector2.RIGHT, 2.6)
		_sfx.ult()
		_flash_screen(0.8)
		_shake(12.0, 0.7)
		await get_tree().create_timer(0.45).timeout
		if not is_inside_tree():
			return
	Bab2Fx.kapal_terserang(self, _camera)
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	paused = false
	await _bicara([
		_radio(ShipChars.REYHAN, "KAPAL KENA! Lambung sektor 3 bocor!"),
		_radio(ShipChars.HAIKAL, "Semua kembali ke kapal. SEKARANG."),
		ShipChars.line(ShipChars.BARA, "...aku cuma ingin membantu.", {"thought": true}),
	])
