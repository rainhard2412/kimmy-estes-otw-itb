extends Node2D
## BABAK 3 BAB 3 — ADEGAN 3: PENGEJARAN DI SABUK ASTEROID.
##
## Gameplay inti: kemudi darurat Wijayakusuma, 90 detik menghindari pecahan
## asteroid sambil DIKEJAR Batara Kala.
##
## SUDUT PANDANG: dari SAMPING. Kapal Wijayakusuma ada di bagian kanan layar,
## moncong menghadap kanan (arah kabur), dan BATARA KALA ada di belakangnya —
## menyembul besar di tepi KIRI layar, terus mengejar. Jadi pemain selalu
## melihat yang mengejar ada di belakang, bukan di depan.
##
## Kemudi:
##     atas/bawah (W/S, panah) = pitch, menghindari asteroid
##     kiri/kanan (A/D, panah) = tarik-ulur jarak dengan Batara Kala.
##         Maju ke kanan = menjauh dari bos tapi mendekati asteroid yang datang;
##         mundur ke kiri = lebih mudah menghindar tapi bos makin dekat.
##
## Mekanik:
##   - Pecahan asteroid datang dari KANAN (arah kabur) dan melesat ke kiri.
##   - Meriam haluan (SPASI / Z / klik kiri) menghancurkan pecahan di depan.
##   - Batara Kala mengejar dari kiri. Berkala ia menerjang: JALUR MERAH
##     mendatar menyala 1.5 detik (naskah) di ketinggian kapal saat itu, lalu
##     ia melesat menyusuri jalur itu dari kiri ke kanan.
##   - Jarak bos ditampilkan di HUD. Kalau kapal terlalu lama di kiri, bos
##     menggigit lambung (kerusakan terus-menerus).
##   - Integritas lambung mulai 100%. Menang = lambung > 0% saat 90 detik habis.
##   - Kalah = lambung 0%: Story Mode TIDAK game over — Reyhan menambal
##     darurat, lambung pulih sebagian, pengejaran lanjut.
##
## Aset: semua yang dipakai sudah ada (kapal dari samping, asteroid
## asset/asteroids/, bos dari asset/FelixArea, nebula & bintang). Tidak ada
## gambar baru; yang lewat kode hanya gerak & efek.

# ------------------------------------------------------------------ setelan

## Lama pengejaran (detik) sampai mencapai titik gravitasi sektor berikutnya.
const LAMA := 90.0
## Peringatan jalur merah sebelum terjangan bos (naskah: 1.5 detik).
const PERINGATAN := 1.5
## Jeda antar terjangan bos (acak dalam rentang ini).
const SERUDUK_JEDA := Vector2(7.0, 11.0)

## Kecepatan kemudi (px/detik di layar).
const KEMUDI_CEPAT := 125.0
const KEMUDI_HALUS := 7.0
## Daerah kapal boleh bergerak (dalam layar 320x180).
## Sengaja di PARUH KANAN layar: paruh kiri milik Batara Kala.
const BATAS := Rect2(132.0, 42.0, 148.0, 112.0)

## Kerusakan lambung.
const RUSAK_ASTEROID := 9.0
const RUSAK_SERUDUK := 16.0
## Kerusakan per detik saat bos benar-benar menempel di lambung.
const RUSAK_GIGIT := 7.0
## Lambung setelah ditolong Reyhan (Story Mode: tidak game over).
const TOLONG_LAMBUNG := 38.0

## Asteroid: datang dari kanan, melesat ke kiri.
const SPAWN_JEDA := Vector2(0.5, 1.0)
const ASTEROID_CEPAT := Vector2(115.0, 190.0)

## Batara Kala: posisi x-nya di layar. Makin kecil = makin jauh di belakang.
## Bahkan saat "jauh", sebagian badannya tetap kelihatan di tepi kiri supaya
## pemain selalu sadar ada yang mengejar.
const BOS_X_JAUH := -48.0
const BOS_X_DEKAT := 54.0
## Kecepatan bos mendekat/menjauh (px/detik).
const BOS_KEJAR := 13.0
const BOS_MUNDUR := 26.0
## Jarak x kapal yang membuat bos berhenti mendekat (pemain menjaga jarak).
const JARAK_AMAN := 190.0

const TEX_KAPAL := preload("res://asset/pesawat/PesawatSampingAlpha.png")
## Panjang kapal di layar (viewport 320x180).
const PANJANG_KAPAL := 86.0

# ------------------------------------------------------------------ keadaan

@onready var _dunia: Node2D = $Dunia
@onready var _kapal: Node2D = $Dunia/Kapal
@onready var _fade: ColorRect = $FX/Fade

var _hud: Pelarian3Hud
var _rng := RandomNumberGenerator.new()

var _lambung := 100.0
var _sisa := LAMA
var _jalan := false
var _selesai := false
var _ditolong := false

## Kapal: posisi layar yang dituju kemudi.
var _tujuan := Vector2(214.0, 98.0)

var _asteroid: Array[Dictionary] = []
var _spawn_t := 0.8
var _seruduk_t := 6.0
## Terjangan yang sedang disiapkan: {"garis_y": float, "sisa": float}
var _seruduk := {}
var _bos: Node2D
var _bos_x := BOS_X_JAUH
var _tembak_cd := 0.0
var _musik: AudioStreamPlayer
var _mesin: AudioStreamPlayer
var _getar := 0.0
var _t := 0.0
var _bintang: Array[Dictionary] = []


func _ready() -> void:
	GameState.story_mode = true
	_rng.randomize()
	_fade.color.a = 1.0
	_kapal.position = _tujuan
	_siapkan_kapal()
	_siapkan_bos()
	_siapkan_bintang()
	_hud = Pelarian3Hud.new()
	_hud.pelarian = self
	$UI.add_child(_hud)
	_mesin = Bab3Sfx.ulang(self, Bab3Sfx.MESIN, -18.0)
	_musik = Bab3Bgm.putar(self, Bab3Bgm.PELARIAN, -12.0)
	_mulai.call_deferred()


func _exit_tree() -> void:
	_asteroid.clear()


func _mulai() -> void:
	await Bab1Fx.tween(self, _fade, "color:a", 0.0, 1.0).finished
	if not is_inside_tree():
		return

	# --- PERINGATAN: Batara Kala menyembul dari belakang (kiri).
	await _peringatan_batara_kala()
	if not is_inside_tree():
		return

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab3Chars.radio(ShipChars.HAIKAL, "Bara, gas terus! Jangan biarin dia nyusul kita!"),
		Bab3Chars.radio(ShipChars.REYHAN, "Kalo dia nyiapin terjangan, bakal ada GARIS MERAH mendatar. Itu jalurnya — naik atau turun dari situ!"),
		Bab3Chars.radio(ShipChars.FELIX, "Pecahan asteroid dari depan. Tembak pake meriam haluan, atau hindarin!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Bertahan 90 detik sampai kita masuk tarikan gravitasi sektor berikutnya!"),
	])
	if not is_inside_tree():
		return
	dialog.queue_free()
	_hud.banner("KABUR! 90 DETIK", 2.0)
	_hud.petunjuk("W/S: naik-turun   -   A/D: tarik-ulur jarak   -   SPASI: meriam", 7.0)
	_jalan = true


## Peringatan pembuka: Batara Kala menyembul dari tepi KIRI (belakang kapal),
## meraung, layar berguncang. Pemain langsung melihat siapa yang mengejar dan
## dari arah mana.
func _peringatan_batara_kala() -> void:
	if not is_instance_valid(_bos):
		return
	# Bos mula-mula di luar layar, lalu menyembul masuk dari kiri.
	_bos_x = BOS_X_JAUH - 90.0
	_bos.position.x = _bos_x
	var masuk := create_tween()
	masuk.tween_method(func(v: float) -> void:
		_bos_x = v
		if is_instance_valid(_bos):
			_bos.position.x = v,
		_bos_x, BOS_X_JAUH, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	Bab3Sfx.main(self, Bab3Sfx.RAUNGAN, -6.0, 0.95)
	_goyangkan(5.0)
	_hud.waspada("BATARA KALA MENGEJAR!", 3.2)
	await Bab1Fx.wait(self, 1.4)
	if not is_inside_tree():
		return
	Bab3Sfx.main(self, Bab3Sfx.BIP, -12.0)
	_hud.petunjuk("Dia di BELAKANG kapal. Jangan sampai dia nyusul!", 3.4)
	await Bab1Fx.wait(self, 1.8)


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	if _selesai:
		return
	_t += delta
	_goyang(delta)
	_nafas_kapal()
	_gerak_bintang(delta)
	if not _jalan:
		return

	_sisa -= delta
	if _sisa <= 0.0:
		_akhiri(true)
		return

	_kemudi(delta)
	_tembak(delta)
	_spawn(delta)
	_gerak_asteroid(delta)
	_otak_bos(delta)
	queue_redraw()


## Kemudi: naik-turun untuk menghindar, kiri-kanan untuk tarik-ulur jarak.
func _kemudi(delta: float) -> void:
	var arah := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_tujuan += arah * KEMUDI_CEPAT * delta
	_tujuan.x = clampf(_tujuan.x, BATAS.position.x, BATAS.end.x)
	_tujuan.y = clampf(_tujuan.y, BATAS.position.y, BATAS.end.y)
	_kapal.position = _kapal.position.lerp(_tujuan, 1.0 - exp(-KEMUDI_HALUS * delta))
	# Badan kapal mengangguk saat naik-turun (satu gambar saja; rasa manuver
	# datang dari kemiringan ini).
	var miring := clampf(arah.y, -1.0, 1.0) * 0.13
	_kapal.rotation = lerpf(_kapal.rotation, miring, 1.0 - exp(-6.0 * delta))


## Meriam haluan: menghancurkan asteroid di depan kapal (arah kabur = kanan).
func _tembak(delta: float) -> void:
	_tembak_cd = maxf(_tembak_cd - delta, 0.0)
	var tekan := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_Z) \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not tekan or _tembak_cd > 0.0:
		return
	_tembak_cd = 0.26
	Bab3Sfx.main(self, Bab3Sfx.MERIAM, -14.0, _rng.randf_range(0.95, 1.1))
	# Asteroid di depan (x lebih besar) & sejajar ketinggian kapal.
	var kena := -1
	var dekat := 1e9
	for i in _asteroid.size():
		var s: Sprite2D = _asteroid[i]["node"]
		if not is_instance_valid(s):
			continue
		if s.position.x < _kapal.position.x - 6.0:
			continue
		if absf(s.position.y - _kapal.position.y) > 26.0:
			continue
		var d := s.position.x - _kapal.position.x
		if d < dekat:
			dekat = d
			kena = i
	var moncong := _moncong()
	var ujung_x := 340.0   # tanpa sasaran: sinar menembus sampai tepi kanan layar
	if kena >= 0:
		ujung_x = (_asteroid[kena]["node"] as Sprite2D).position.x
	_sinar_meriam(moncong, Vector2(ujung_x, moncong.y), kena >= 0)
	_kilat_meriam()
	if kena >= 0:
		_pecahkan(kena)


## Ujung moncong kapal (kanan), ikut miring kapal saat naik-turun.
func _moncong() -> Vector2:
	return _kapal.position + Vector2(PANJANG_KAPAL * 0.46, 1.0).rotated(_kapal.rotation)


## Sinar meriam: berkas biru-putih dari moncong sampai sasaran (asteroid) atau
## tepi layar, lalu menyusut & memudar cepat. Digambar lewat kode.
func _sinar_meriam(dari: Vector2, ke: Vector2, kena: bool) -> void:
	var sinar := Node2D.new()
	sinar.z_index = 5
	_dunia.add_child(sinar)
	var lapis := [
		[3.4, Color(0.3, 0.75, 1.0, 0.45)],   # pendar luar
		[1.7, Color(0.65, 0.93, 1.0, 0.9)],   # badan sinar
		[0.7, Color(1.0, 1.0, 1.0, 1.0)],     # inti
	]
	for l: Array in lapis:
		var g := Line2D.new()
		g.width = l[0]
		g.default_color = l[1]
		g.begin_cap_mode = Line2D.LINE_CAP_ROUND
		g.end_cap_mode = Line2D.LINE_CAP_ROUND
		g.add_point(dari)
		g.add_point(ke)
		sinar.add_child(g)
	if kena:
		var titik := Sprite2D.new()
		titik.texture = _tex_cahaya()
		titik.position = ke
		titik.scale = Vector2(0.14, 0.14)
		titik.modulate = Color(0.8, 0.95, 1.0, 0.95)
		sinar.add_child(titik)
	var t := create_tween().set_parallel(true)
	t.tween_property(sinar, "modulate:a", 0.0, 0.16)
	t.chain().tween_callback(sinar.queue_free)


func _kilat_meriam() -> void:
	var kilat := Sprite2D.new()
	kilat.texture = _tex_cahaya()
	kilat.position = _moncong()
	kilat.scale = Vector2(0.16, 0.1)
	kilat.modulate = Color(0.7, 0.9, 1.0, 0.9)
	_dunia.add_child(kilat)
	var t := create_tween()
	t.tween_property(kilat, "modulate:a", 0.0, 0.16)
	t.tween_callback(kilat.queue_free)


# ------------------------------------------------------------------ asteroid

func _spawn(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	var maju := 1.0 - _sisa / LAMA
	var jeda := lerpf(SPAWN_JEDA.y, SPAWN_JEDA.x, maju)
	_spawn_t = _rng.randf_range(jeda * 0.7, jeda * 1.3)
	_buat_asteroid()


## Satu pecahan asteroid: muncul di luar layar KANAN, melesat ke kiri.
func _buat_asteroid() -> void:
	var s := Sprite2D.new()
	s.texture = Pelarian3Art.asteroid(_rng)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.rotation = _rng.randf_range(-PI, PI)
	s.z_index = 3
	var besar := _rng.randf_range(0.5, 1.0)
	var lebar := lerpf(16.0, 34.0, besar)
	s.scale = Vector2.ONE * (lebar / float(s.texture.get_width()))
	s.position = Vector2(345.0, _rng.randf_range(BATAS.position.y - 6.0, BATAS.end.y + 6.0))
	_dunia.add_child(s)
	_asteroid.append({
		"node": s,
		"radius": lebar * 0.42,
		"cepat": _rng.randf_range(ASTEROID_CEPAT.x, ASTEROID_CEPAT.y),
		"naik": _rng.randf_range(-14.0, 14.0),
		"putar": _rng.randf_range(-1.6, 1.6),
		"kena": false,
		"desing": false,
	})


func _gerak_asteroid(delta: float) -> void:
	var sisa: Array[Dictionary] = []
	for a in _asteroid:
		var s: Sprite2D = a["node"]
		if not is_instance_valid(s):
			continue
		s.position.x -= float(a["cepat"]) * delta
		s.position.y += float(a["naik"]) * delta
		s.rotation += float(a["putar"]) * delta

		# Desing saat lewat dekat kapal.
		if not bool(a["desing"]) and s.position.x < _kapal.position.x + 30.0:
			a["desing"] = true
			if absf(s.position.y - _kapal.position.y) < 34.0:
				Bab3Sfx.main(self, Bab3Sfx.ASTEROID_LEWAT, -20.0, _rng.randf_range(0.9, 1.2))

		# Benturan dengan kapal.
		if not bool(a["kena"]):
			var jarak := s.position.distance_to(_kapal.position)
			if jarak < float(a["radius"]) + 13.0:
				a["kena"] = true
				_kena_asteroid(s.position)

		# Keluar layar kiri (atau ditelan bos).
		if s.position.x < -40.0:
			s.queue_free()
			continue
		sisa.append(a)
	_asteroid = sisa


## Asteroid dihancurkan meriam: pecah berkeping.
func _pecahkan(i: int) -> void:
	var a := _asteroid[i]
	var s: Sprite2D = a["node"]
	if not is_instance_valid(s):
		return
	Bab3Sfx.main(self, Bab3Sfx.ASTEROID_PECAH, -12.0, _rng.randf_range(0.9, 1.15))
	_kepingan(s.position, s.scale.x * 3.0)
	s.queue_free()
	_asteroid.remove_at(i)


func _kepingan(di: Vector2, skala: float) -> void:
	var p := CPUParticles2D.new()
	p.position = di
	p.z_index = 4
	p.amount = 14
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 130.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.4 * maxf(skala, 0.4)
	p.color = Color(0.62, 0.58, 0.55)
	_dunia.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


func _kena_asteroid(di: Vector2) -> void:
	_lukai(RUSAK_ASTEROID, di)
	Bab3Sfx.main(self, Bab3Sfx.HANTAM, -8.0, _rng.randf_range(0.9, 1.1))


# ------------------------------------------------------------------ bos

## Batara Kala MENGEJAR dari belakang: besar, gelap, di tepi kiri layar.
func _siapkan_bos() -> void:
	_bos = Node2D.new()
	_bos.z_index = 2
	_bos.position = Vector2(BOS_X_JAUH, 96.0)
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = Pelarian3Art.BOS
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Raksasa: lebih tinggi dari layar, jadi badannya terpotong di tepi kiri —
	# kesan sosok besar yang tidak cukup masuk pandangan.
	s.scale = Vector2.ONE * (250.0 / float(Pelarian3Art.BOS.get_width()))
	# Sangat gelap + agak tembus: siluet raksasa yang menggantung di belakang,
	# bukan balok warna-warni cerah. (Gambar aslinya kuning/merah terang.)
	s.modulate = Color(0.075, 0.05, 0.08, 0.9)
	# Cahaya merah tipis di belakang siluetnya: supaya sosok gelap itu tetap
	# terbaca di latar angkasa yang juga gelap (efek cahaya, bukan gambar).
	var aura := Sprite2D.new()
	aura.texture = _tex_cahaya()
	aura.scale = Vector2(1.6, 2.1)
	aura.modulate = Color(0.95, 0.15, 0.12, 0.3)
	aura.z_index = -1
	_bos.add_child(aura)
	var mata := create_tween().set_loops()
	mata.tween_property(aura, "modulate:a", 0.42, 0.9).set_trans(Tween.TRANS_SINE)
	mata.tween_property(aura, "modulate:a", 0.2, 0.9).set_trans(Tween.TRANS_SINE)
	# Siluet di ATAS auranya.
	_bos.add_child(s)
	_dunia.add_child(_bos)
	# Napas berat: naik-turun pelan.
	var t := create_tween().set_loops()
	t.tween_property(_bos, "position:y", 90.0, 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bos, "position:y", 100.0, 1.8).set_trans(Tween.TRANS_SINE)


func _otak_bos(delta: float) -> void:
	if not is_instance_valid(_bos):
		return
	# Tarik-ulur: kalau kapal menjauh (ke kanan), bos ketinggalan; kalau kapal
	# melambat (ke kiri), bos menyusul.
	var jarak := _kapal.position.x - _bos_x
	if jarak > JARAK_AMAN:
		_bos_x = minf(_bos_x + BOS_MUNDUR * delta, BOS_X_DEKAT)
	else:
		_bos_x = minf(_bos_x + BOS_KEJAR * delta, BOS_X_DEKAT)
	# Selama menyiapkan terjangan, bos tidak ikut bergeser (ia mengunci jalur).
	if _seruduk.is_empty():
		_bos.position.x = _bos_x

	# Bos menempel di lambung: kerusakan terus-menerus.
	if _bos_x >= BOS_X_DEKAT - 1.0 and _kapal.position.x - _bos_x < 118.0:
		_lukai(RUSAK_GIGIT * delta, _kapal.position + Vector2(-16.0, 0.0), false)
		if _rng.randf() < delta * 2.2:
			Bab3Sfx.main(self, Bab3Sfx.GEMERETAK, -14.0, 1.1)

	if not _seruduk.is_empty():
		_seruduk["sisa"] = float(_seruduk["sisa"]) - delta
		if float(_seruduk["sisa"]) <= 0.0:
			_hantam_seruduk()
		return

	_seruduk_t -= delta
	if _seruduk_t <= 0.0:
		_mulai_seruduk()


## Bos menyiapkan terjangan: JALUR MERAH mendatar menyala 1.5 detik di
## ketinggian kapal saat ini. Pemain harus naik/turun dari jalur itu.
func _mulai_seruduk() -> void:
	var maju := 1.0 - _sisa / LAMA
	var dasar := lerpf(SERUDUK_JEDA.y, SERUDUK_JEDA.x, maju)
	_seruduk_t = _rng.randf_range(dasar, dasar + 2.5)
	_seruduk = {"garis_y": _kapal.position.y, "sisa": PERINGATAN}
	Bab3Sfx.main(self, Bab3Sfx.BIP, -12.0)
	_hud.banner("AWAS — TERJANGAN!", 1.2)
	# Bos bersiap: mundur sedikit lalu mengunci ketinggian jalur.
	var t := create_tween()
	t.tween_property(_bos, "position", Vector2(_bos_x - 14.0, _kapal.position.y), PERINGATAN * 0.6) \
		.set_trans(Tween.TRANS_SINE)


## Terjangan: bos melesat dari kiri ke kanan menyusuri jalur merah.
func _hantam_seruduk() -> void:
	var garis := float(_seruduk["garis_y"])
	_seruduk.clear()
	Bab3Sfx.main(self, Bab3Sfx.RAUNGAN, -12.0, 1.25)
	_goyangkan(7.0)

	# Kena kalau kapal masih di ketinggian jalur.
	var kena := absf(_kapal.position.y - garis) < 24.0
	# Bos melesat menyusuri jalur, lalu tertarik kembali ke belakang.
	var terjang := create_tween()
	terjang.tween_property(_bos, "position", Vector2(_kapal.position.x + 40.0, garis), 0.22) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	terjang.tween_property(_bos, "position", Vector2(_bos_x, garis), 0.9) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# Kilatan jalur terjangan.
	var kilat := Sprite2D.new()
	kilat.texture = _tex_cahaya()
	kilat.position = Vector2(160.0, garis)
	kilat.scale = Vector2(5.5, 0.5)
	kilat.modulate = Color(1.0, 0.35, 0.3, 0.9)
	_dunia.add_child(kilat)
	var t := create_tween()
	t.tween_property(kilat, "modulate:a", 0.0, 0.35)
	t.tween_callback(kilat.queue_free)

	if kena:
		_lukai(RUSAK_SERUDUK, _kapal.position)
		Bab3Sfx.main(self, Bab3Sfx.HANTAM, -6.0, 0.85)
	# Setelah menerjang, bos terdorong agak ke belakang.
	_bos_x = maxf(_bos_x - 18.0, BOS_X_JAUH)


# ------------------------------------------------------------------ lambung

func _lukai(jumlah: float, di: Vector2, efek := true) -> void:
	if _selesai:
		return
	_lambung = maxf(_lambung - jumlah, 0.0)
	if efek:
		_goyangkan(4.5)
		_hud.kilat_rusak()
		_bunga_api(di)
	if _lambung <= 0.0:
		if _ditolong:
			_lambung = 8.0
			_hud.banner("LAMBUNG KRITIS!", 1.5)
			return
		_tolong_reyhan()


func _bunga_api(di: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = di
	p.z_index = 6
	p.amount = 18
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 120.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.0
	p.color = Color(1.0, 0.7, 0.3)
	_dunia.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


## Lambung habis: Story Mode tidak game over — Reyhan menambal darurat.
func _tolong_reyhan() -> void:
	_ditolong = true
	_jalan = false
	_lambung = TOLONG_LAMBUNG
	_hud.banner("REYHAN MENAMBAL DARURAT!", 2.0)
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab3Chars.radio(ShipChars.REYHAN, "BAR! Lambungnya bolong! Tahan dulu, aku tambal dari dalam!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Bara, bertahan! Sektor berikutnya udah deket!"),
	])
	if not is_inside_tree():
		return
	dialog.queue_free()
	if not _selesai:
		_jalan = true


# ------------------------------------------------------------------ selesai

func _akhiri(lolos: bool) -> void:
	if _selesai:
		return
	_selesai = true
	_jalan = false
	_seruduk.clear()
	if lolos:
		_hud.banner("LOLOS!", 2.2)
		# Bos tertinggal: melambat & tenggelam ke belakang.
		if is_instance_valid(_bos):
			var t := create_tween()
			t.tween_property(_bos, "position:x", BOS_X_JAUH - 140.0, 2.4) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await Bab1Fx.wait(self, 1.4)
	if not is_inside_tree():
		return
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		Bab3Chars.radio(ShipChars.FELIX, "Kita masuk tarikan gravitasi sektor berikutnya! Asteroidnya mulai jarang!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Bagus, Bar. Tapi Batara Kala masih di belakang kita..."),
	])
	if not is_inside_tree():
		return
	dialog.queue_free()
	Bab3Story.pelarian_selesai = true
	await Bab1Fx.redam(self, _musik, 0.8)
	if not is_inside_tree():
		return
	Bab1Fx.redam(self, _mesin, 0.4)
	await Bab1Fx.tween(self, _fade, "color:a", 1.0, 1.0).finished
	if not is_inside_tree():
		return
	await Bab3.lanjut(Bab3.BOS)


# ------------------------------------------------------------------ gambar

func _draw() -> void:
	# JALUR MERAH mendatar: 1.5 detik sebelum terjangan bos.
	if _seruduk.is_empty():
		return
	var y := float(_seruduk["garis_y"])
	var sisa := float(_seruduk["sisa"])
	var dekat := 1.0 - clampf(sisa / PERINGATAN, 0.0, 1.0)
	var kedip := 0.45 + 0.55 * absf(sin(_t * lerpf(8.0, 26.0, dekat)))
	var alpha := clampf(0.35 + 0.65 * dekat, 0.0, 1.0) * kedip
	var lebar := lerpf(3.0, 13.0, dekat)
	# Dari arah bos (kiri) ke seluruh layar: jelas ini datang dari belakang.
	draw_line(Vector2(-10.0, y), Vector2(330.0, y), Color(1.0, 0.25, 0.2, alpha * 0.85), lebar)
	draw_line(Vector2(-10.0, y), Vector2(330.0, y), Color(1.0, 0.8, 0.7, alpha), maxf(lebar * 0.3, 1.0))


# ------------------------------------------------------------------ latar & efek

## Bintang yang mengalir ke KIRI: memberi rasa kapal melaju ke kanan (kabur).
func _siapkan_bintang() -> void:
	for i in 46:
		var s := Sprite2D.new()
		s.texture = _tex_cahaya()
		var besar := _rng.randf_range(0.012, 0.05)
		s.scale = Vector2.ONE * besar
		s.position = Vector2(_rng.randf_range(0.0, 320.0), _rng.randf_range(0.0, 180.0))
		s.modulate = Color(1, 1, 1, _rng.randf_range(0.3, 0.9))
		s.z_index = -10
		_dunia.add_child(s)
		_bintang.append({"node": s, "cepat": lerpf(26.0, 150.0, besar / 0.05)})


func _gerak_bintang(delta: float) -> void:
	for b in _bintang:
		var s: Sprite2D = b["node"]
		if not is_instance_valid(s):
			continue
		s.position.x -= float(b["cepat"]) * delta
		if s.position.x < -6.0:
			s.position.x = 326.0
			s.position.y = _rng.randf_range(0.0, 180.0)


func _goyangkan(kuat: float) -> void:
	_getar = maxf(_getar, kuat)


func _goyang(delta: float) -> void:
	if _getar <= 0.01:
		_dunia.position = Vector2.ZERO
		return
	_getar = maxf(_getar - delta * 18.0, 0.0)
	_dunia.position = Vector2(
		_rng.randf_range(-_getar, _getar), _rng.randf_range(-_getar, _getar))


## Kapal bergetar halus terus: mesin separo mati.
func _nafas_kapal() -> void:
	if not is_instance_valid(_kapal):
		return
	var s: Sprite2D = _kapal.get_node_or_null("Sprite")
	if s != null:
		s.position.y = sin(_t * 13.0) * 0.5


func _siapkan_kapal() -> void:
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = TEX_KAPAL
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * (PANJANG_KAPAL / float(TEX_KAPAL.get_width()))
	# Gambar aslinya menghadap KIRI-bawah (moncong di kiri-bawah, api mesin di
	# kanan-atas). Kapal ini kabur ke KANAN, jadi gambarnya dicerminkan dulu
	# (moncong ke kanan-bawah), lalu diputar berlawanan arah jarum jam supaya
	# mendatar. Api mesin di gambar ikut jatuh di buritan (kiri).
	s.flip_h = true
	s.rotation = -0.33
	_kapal.add_child(s)
	# Semburan mesin di BURITAN (kiri), menyemprot ke belakang.
	for naik in [-5.0, 5.0]:
		var p := CPUParticles2D.new()
		p.position = Vector2(-PANJANG_KAPAL * 0.42, naik)
		p.amount = 18
		p.lifetime = 0.5
		p.direction = Vector2(-1, 0)
		p.spread = 9.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 70.0
		p.initial_velocity_max = 120.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.8
		p.color = Color(0.6, 0.8, 1.0, 0.85)
		_kapal.add_child(p)


## Tekstur cahaya lembut (gradien untuk kilatan & bintang; bukan aset gambar).
func _tex_cahaya() -> Texture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


# ------------------------------------------------------------------ dibaca HUD & tes

func lambung() -> float:
	return _lambung


func sisa_waktu() -> float:
	return maxf(_sisa, 0.0)


func sedang_jalan() -> bool:
	return _jalan


func sudah_selesai() -> bool:
	return _selesai


func jumlah_asteroid() -> int:
	return _asteroid.size()


func sedang_peringatan() -> bool:
	return not _seruduk.is_empty()


## 0 = bos menempel di lambung, 1 = bos jauh di belakang. Dipakai HUD.
func jarak_bos() -> float:
	if not is_instance_valid(_bos):
		return 1.0
	var jarak := _kapal.position.x - _bos_x
	return clampf(jarak / JARAK_AMAN, 0.0, 1.0)


## Dipakai tes: percepat pengejaran tanpa menunggu 90 detik sungguhan.
func sisakan_waktu(detik: float) -> void:
	_sisa = detik
