extends Node2D
## BABAK 5 BAB 3 — ADEGAN 5: PENGORBANAN REYHAN.
##
## Klimaks sinematik penuh. Tidak ada kontrol pemain (boleh dilewati dengan
## tombol apa pun setelah adegan puncak, seperti layar judul).
##
## Jalannya (naskah):
##   1. POV Bara di kokpit yang kelelahan. Radar mendeteksi objek sekunder
##      melaju melebihi batas struktural aman (overdrive burn).
##   2. Kapal kargo penyerbu Reyhan — dimuati hulu ledak reaktor instabilitas —
##      melesat memotong jalur Bara.
##        Reyhan: "Bara, minggir!"
##        Bara  : "Reyhan, jangan!"
##        Haikal: "Reyhan, kembali! Ini perintah, jangan mengorbankan diri!"
##   3. Moncong kapal Reyhan menghantam rongga dada Batara Kala, mendorongnya
##      menembus dinding tebing asteroid.
##   4. SLOW-MOTION 2 detik di dalam kokpit Reyhan: ia melepas helm, tersenyum
##      tipis ke rekaman kru di dashboard, lalu menarik tuas detonator.
##   5. AUDIO SUNYI 1.5 detik saat cahaya reaktor menelan monster & kapal.
##   6. DUARRR: gelombang kejut menyapu sabuk asteroid, pecahan es & logam
##      terlempar ke segala penjuru.
##   Selesai -> EPILOG.
##
## ASET: semuanya yang sudah ada — kapal dari asset/pesawat (dikecilkan untuk
## kapal kargo Reyhan), bos dari asset/FelixArea, Reyhan dari asset/Char,
## bintang & nebula dari asset/. Yang dibuat lewat kode hanya ANIMASI & EFEK
## (gerak, kilatan, partikel, slow-motion), bukan gambar.

const TEX_KAPAL_BARA := preload("res://asset/pesawat/PesawatSampingAlpha.png")
const TEX_KAPAL_REYHAN := preload("res://asset/pesawat/PesawatBelakangAlpha.png")
const TEX_BOS := preload("res://asset/FelixArea/bos1 awal masuk_20261130134833.png")
const TEX_REYHAN := preload("res://asset/Char/Reyhan/Reyhan idle jelek_20261130120700.png")
const TEX_BINTANG := preload("res://asset/SBS - Seamless Space Backgrounds - Large 1024x1024/Large 1024x1024/Starfields/Starfield_03-1024x1024.png")
const TEX_NEBULA := preload("res://asset/FelixArea/Nebula Red.png")
const TEX_ASTEROID := preload("res://asset/asteroids/large/a10000.png")

## Ukuran di layar (viewport 320x180).
const LEBAR_WAHANA := 26.0
const LEBAR_KAPAL_REYHAN := 54.0
const LEBAR_BOS := 86.0
## Potongan kepala & badan atas Reyhan untuk adegan di dalam kokpit
## (gambar aslinya seluruh badan; yang muncul cuma bagian atas sampai pinggang,
## seperti orang duduk di kursi pilot yang sempit). Diukur dari batas gambar
## asli (bbox 675,201 - 1369,1935): atas kepala sampai ~52% tinggi badan.
const POTONG_REYHAN := Rect2(655.0, 190.0, 734.0, 900.0)
const TINGGI_REYHAN_KOKPIT := 120.0

@onready var _cam: Camera2D = $Camera2D
@onready var _dunia: Node2D = $Dunia
@onready var _fade: ColorRect = $FX/Fade
@onready var _kilat: ColorRect = $FX/Kilat

var _rng := RandomNumberGenerator.new()
var _wahana: Node2D
var _bos: Node2D
var _kapal_reyhan: Node2D
var _tebing: Sprite2D
var _musik: AudioStreamPlayer
var _radio: AudioStreamPlayer
var _dialog: DialogueBox
var _hud: Pengorbanan3Hud
var _selesai := false
var _bisa_lewat := false


func _ready() -> void:
	GameState.story_mode = true
	_rng.randomize()
	_fade.color.a = 1.0
	_kilat.color.a = 0.0
	_bangun_angkasa()
	_bangun_aktor()
	_cam.position = Vector2(160, 90)
	_cam.make_current()
	_hud = Pengorbanan3Hud.new()
	$UI.add_child(_hud)
	_dialog = Bab1Fx.dialog(self)
	# Di depan layar gelap & potret Reyhan di kokpit (CanvasLayer 30), tapi di bawah
	# FX layar (40): tanpa ini kotak dialognya (layer 10) tertutup potret Reyhan.
	_dialog.layer = 35
	# Catatan: asset/Backsound/shadowdrone.flac TIDAK dipakai — Godot 4.7 tidak
	# mengimpor .flac, jadi pakai yang sudah ada dalam .ogg.
	_musik = Bab3Bgm.putar(self, Bab3Bgm.PENGORBANAN, -12.0)
	_main.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	if _bisa_lewat and tekan:
		get_viewport().set_input_as_handled()
		_ke_epilog()


## Adegan ini mengubah dua hal GLOBAL: `Engine.time_scale` (slow-motion) dan
## bisu bus Master (1.5 detik sunyi). Kalau scene ditinggalkan di tengah
## adegan (pemain keluar, tes dipercepat), keduanya WAJIB dipulihkan — kalau
## tidak, seluruh game ikut lambat atau bisu.
func _exit_tree() -> void:
	Engine.time_scale = 1.0
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)


# ------------------------------------------------------------------ alur

func _main() -> void:
	await Bab1Fx.tween(self, _fade, "color:a", 0.0, 1.2).finished
	if not is_inside_tree():
		return

	# 1. POV Bara: kokpit kelelahan, radar mendeteksi objek sekunder.
	_hud.pesan("— POV BARA —")
	await _wait(1.2)
	if not is_inside_tree():
		return
	_hud.pesan("")
	Bab3Sfx.potong(self, Bab3Sfx.RADIO, 0.7, -16.0)
	await _dialog.play([
		Bab3Chars.line(ShipChars.BARA, "Napasku... berat. Tenagaku habis.", {"thought": true}),
	])
	if not is_inside_tree():
		return

	# Radar: objek sekunder, akselerasi melebihi batas struktural aman.
	Bab3Sfx.main(self, Bab3Sfx.BIP, -10.0)
	_hud.radar("OBJEK SEKUNDER  -  AKSELERASI MELEBIHI BATAS AMAN", 3.4)
	await _wait(1.0)
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab3Chars.line(ShipChars.BARA, "Objek sekunder? Itu... itu kapal kargo Reyhan!", {"thought": true}),
	])
	if not is_inside_tree():
		return

	# 2. Kapal Reyhan melesat memotong jalur Bara (overdrive burn).
	await _reyhan_melesat()
	if not is_inside_tree():
		return

	Bab3Sfx.potong(self, Bab3Sfx.RADIO, 0.5, -14.0)
	await _dialog.play([
		Bab3Chars.radio(ShipChars.REYHAN, "Bara, minggir!"),
		Bab3Chars.line(ShipChars.BARA, "Reyhan, jangan!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Reyhan, kembali! Ini perintah, jangan mengorbankan diri!"),
	])
	if not is_inside_tree():
		return

	# 3. Moncong kapal Reyhan menghantam rongga dada Batara Kala.
	await _hantaman()
	if not is_inside_tree():
		return

	# 4. Slow-motion 2 detik di dalam kokpit Reyhan.
	await _kokpit_reyhan()
	if not is_inside_tree():
		return

	# 5 & 6. Sunyi 1.5 detik, lalu DUARRR.
	await _ledakan()
	if not is_inside_tree():
		return

	Bab3Story.reyhan_gugur = true
	_bisa_lewat = true
	_hud.petunjuk("Tekan tombol apa pun")
	await _wait(3.4)
	if not is_inside_tree():
		return
	await _ke_epilog()


func _ke_epilog() -> void:
	if _selesai:
		return
	_selesai = true
	_hud.petunjuk("")
	await Bab1Fx.redam(self, _musik, 0.8)
	if not is_inside_tree():
		return
	await Bab1Fx.tween(self, _fade, "color:a", 1.0, 1.2).finished
	if not is_inside_tree():
		return
	await Bab3.lanjut(Bab3.EPILOG)


# ------------------------------------------------------------------ bagian adegan

## Kapal kargo Reyhan melesat dari kiri memotong jalur Bara, dengan jejak
## dorongan overdrive (mesinnya dipaksa melebihi batas aman).
func _reyhan_melesat() -> void:
	Bab3Sfx.main(self, Bab3Sfx.MESIN, -6.0, 1.5)
	_kapal_reyhan.visible = true
	_kapal_reyhan.position = Vector2(-70.0, 130.0)
	var lewat := Vector2(150.0, 104.0)
	var t := create_tween()
	t.tween_property(_kapal_reyhan, "position", lewat, 0.9) \
		.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	# Kamera ikut menoleh.
	Bab1Fx.sorot(self, _cam, Vector2(150.0, 96.0), 1.15, 0.9)
	_goyang(2.5, 0.5)
	await t.finished
	if not is_inside_tree():
		return
	await _wait(0.4)


## Moncong kapal Reyhan menghantam rongga dada bos, mendorongnya menembus
## dinding tebing asteroid.
func _hantaman() -> void:
	# Melesat ke dada bos.
	var sasaran: Vector2 = _bos.position + Vector2(-22.0, 4.0)
	var t := create_tween()
	t.tween_property(_kapal_reyhan, "position", sasaran, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	Bab3Sfx.main(self, Bab3Sfx.MESIN, -4.0, 1.8)
	await t.finished
	if not is_inside_tree():
		return

	# BENTURAN.
	Bab3Sfx.main(self, Bab3Sfx.HANTAM, -3.0, 0.8)
	_kedip(0.75, 0.1, 0.3)
	_goyang(9.0, 0.7)
	_pecahan(_bos.position, 16, Color(0.7, 0.66, 0.62))
	await _wait(0.25)
	if not is_inside_tree():
		return

	# Bos terdorong mundur menembus tebing asteroid.
	Bab3Sfx.main(self, Bab3Sfx.RAUNGAN, -6.0, 0.9)
	var dorong := create_tween().set_parallel(true)
	var ke_tebing := Vector2(_tebing.position.x + 6.0, _bos.position.y + 6.0)
	dorong.tween_property(_bos, "position", ke_tebing, 1.1).set_trans(Tween.TRANS_QUAD)
	dorong.tween_property(_kapal_reyhan, "position", ke_tebing + Vector2(-26.0, -2.0), 1.1) \
		.set_trans(Tween.TRANS_QUAD)
	dorong.tween_property(_bos, "rotation", 0.22, 1.1)
	await dorong.finished
	if not is_inside_tree():
		return
	# Tebing pecah di titik tumbukan.
	Bab3Sfx.main(self, Bab3Sfx.ASTEROID_PECAH, -6.0, 0.85)
	_pecahan(ke_tebing + Vector2(24.0, 0.0), 22, Color(0.75, 0.82, 0.9))
	_goyang(7.0, 0.6)
	await _wait(0.5)


## Slow-motion 2 detik di dalam kokpit Reyhan: ia melepas helm, tersenyum ke
## rekaman kru di dashboard, lalu menarik tuas detonator.
##
## Gambar Reyhan yang ada cuma 1 pose berdiri. Jadi "di dalam kokpit" dibuat
## dengan MEMOTONG bagian atas badannya (region_rect) & memperbesarnya, lalu
## kokpitnya digelapkan di sekeliling. Tidak ada gambar baru.
func _kokpit_reyhan() -> void:
	Engine.time_scale = 0.45   # slow-motion
	var lapis := CanvasLayer.new()
	lapis.layer = 30
	add_child(lapis)

	# Latar kokpit: gelap, hanya sosok Reyhan yang tersorot.
	var gelap := ColorRect.new()
	gelap.color = Color(0.03, 0.03, 0.06, 0.0)
	gelap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lapis.add_child(gelap)

	var reyhan := Sprite2D.new()
	reyhan.texture = TEX_REYHAN
	reyhan.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reyhan.region_enabled = true
	reyhan.region_rect = POTONG_REYHAN
	reyhan.scale = Vector2.ONE * (TINGGI_REYHAN_KOKPIT / POTONG_REYHAN.size.y)
	# Bagian bawah potongan (pinggang) menempel di tepi bawah layar: kesan
	# duduk di kursi pilot, bukan berdiri melayang.
	reyhan.position = Vector2(160.0, 180.0 - TINGGI_REYHAN_KOKPIT * 0.5 + 4.0)
	reyhan.modulate = Color(1, 1, 1, 0)
	lapis.add_child(reyhan)

	var t := create_tween().set_parallel(true)
	t.tween_property(gelap, "color:a", 0.93, 0.5)
	t.tween_property(reyhan, "modulate:a", 1.0, 0.5)
	await t.finished
	if not is_inside_tree():
		lapis.queue_free()
		Engine.time_scale = 1.0
		return

	# Melepas helm: kepala "terbuka" — digambarkan dengan sosoknya naik sedikit
	# & cahaya hangat menerpa wajahnya.
	_hud.pesan("")
	var naik := create_tween()
	naik.tween_property(reyhan, "position:y", reyhan.position.y - 5.0, 0.6).set_trans(Tween.TRANS_SINE)
	await _wait(0.4)
	if not is_inside_tree():
		lapis.queue_free()
		Engine.time_scale = 1.0
		return

	# Tersenyum tipis ke rekaman kru di dashboard: sorotan hangat dari bawah.
	var hangat := create_tween()
	hangat.tween_property(reyhan, "modulate", Color(1.0, 0.94, 0.82), 0.5)
	await _dialog.play([
		Bab3Chars.line(ShipChars.REYHAN, "Titip Wijayakusuma, ya.", {"thought": true}),
	])
	if not is_inside_tree():
		lapis.queue_free()
		Engine.time_scale = 1.0
		return

	# Menarik tuas detonator manual.
	Bab3Sfx.main(self, Bab3Sfx.REAKTOR, -4.0)
	var tarik := create_tween()
	tarik.tween_property(reyhan, "rotation", 0.06, 0.18)
	tarik.tween_property(reyhan, "rotation", 0.0, 0.2)
	await _wait(0.8)
	Engine.time_scale = 1.0
	if not is_inside_tree():
		lapis.queue_free()
		return
	var tutup := create_tween().set_parallel(true)
	tutup.tween_property(gelap, "color:a", 0.0, 0.3)
	tutup.tween_property(reyhan, "modulate:a", 0.0, 0.3)
	await tutup.finished
	if is_instance_valid(lapis):
		lapis.queue_free()


## Cahaya pijar reaktor menelan monster & kapal; AUDIO SUNYI 1.5 detik; lalu
## DUARRR + gelombang kejut menyapu sabuk asteroid.
func _ledakan() -> void:
	# --- SUNYI: semua bunyi dibungkam 1.5 detik (naskah).
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, true)

	# Cahaya pijar menelan semuanya (putih penuh).
	var terang := create_tween()
	terang.tween_property(_kilat, "color", Color(1, 1, 1, 1), 0.45)
	await terang.finished
	if not is_inside_tree():
		AudioServer.set_bus_mute(bus, false)
		return
	# Monster & kapal Reyhan lenyap di dalam cahaya.
	for n in [_bos, _kapal_reyhan]:
		if is_instance_valid(n):
			n.visible = false
	await _wait(1.05)
	if not is_inside_tree():
		AudioServer.set_bus_mute(bus, false)
		return

	# --- DENTUMAN: bunyi kembali, gelombang kejut masif.
	AudioServer.set_bus_mute(bus, false)
	Bab3Sfx.main(self, Bab3Sfx.LEDAKAN, -2.0)
	Bab3Sfx.potong(self, Bab3Sfx.GELOMBANG, 4.0, -8.0)
	_hud.pesan("DUARRR!")
	_goyang(14.0, 1.6)
	# Pecahan es & logam terlempar ke segala penjuru.
	_pecahan(Vector2(200.0, 92.0), 46, Color(0.82, 0.9, 1.0), 240.0)
	_pecahan(Vector2(200.0, 92.0), 26, Color(0.7, 0.66, 0.6), 200.0)
	var padam := create_tween()
	padam.tween_property(_kilat, "color:a", 0.0, 1.6)
	await _wait(1.4)
	if not is_inside_tree():
		return
	_hud.pesan("")
	# WAHANA Bara terlempar oleh gelombang kejut.
	if is_instance_valid(_wahana):
		var lempar := create_tween()
		lempar.tween_property(_wahana, "position",
			_wahana.position + Vector2(-54.0, 16.0), 1.4).set_trans(Tween.TRANS_QUAD)
		lempar.parallel().tween_property(_wahana, "rotation", -0.7, 1.4)
	await _dialog.play([
		Bab3Chars.line(ShipChars.BARA, "REYHAAAN!!"),
	])
	if not is_inside_tree():
		return
	await _wait(0.6)


# ------------------------------------------------------------------ pemandangan

func _bangun_angkasa() -> void:
	var nebula := Sprite2D.new()
	nebula.texture = TEX_NEBULA
	nebula.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nebula.position = Vector2(160, 80)
	nebula.scale = Vector2.ONE * 0.6
	nebula.modulate = Color(0.8, 0.55, 0.55, 0.7)
	nebula.z_index = -20
	_dunia.add_child(nebula)
	var bintang := Sprite2D.new()
	bintang.texture = TEX_BINTANG
	bintang.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bintang.position = Vector2(160, 90)
	bintang.scale = Vector2.ONE * 0.4
	bintang.modulate = Color(1, 1, 1, 0.5)
	bintang.z_index = -19
	_dunia.add_child(bintang)


func _bangun_aktor() -> void:
	# Tebing asteroid raksasa di kanan (tempat bos terdorong menembus).
	_tebing = Sprite2D.new()
	_tebing.texture = TEX_ASTEROID
	_tebing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tebing.position = Vector2(292.0, 96.0)
	_tebing.scale = Vector2.ONE * 0.95
	_tebing.modulate = Color(0.55, 0.56, 0.62)
	_tebing.z_index = -5
	_dunia.add_child(_tebing)

	# Batara Kala.
	_bos = Node2D.new()
	_bos.position = Vector2(228.0, 88.0)
	_bos.z_index = 2
	var b := Sprite2D.new()
	b.texture = TEX_BOS
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.scale = Vector2.ONE * (LEBAR_BOS / float(TEX_BOS.get_width()))
	b.modulate = Color(0.24, 0.14, 0.18)
	_bos.add_child(b)
	_dunia.add_child(_bos)
	var napas := create_tween().set_loops()
	napas.tween_property(_bos, "position:y", 84.0, 1.6).set_trans(Tween.TRANS_SINE)
	napas.tween_property(_bos, "position:y", 90.0, 1.6).set_trans(Tween.TRANS_SINE)

	# WAHANA Bara (kapal perang induk dipakai sebagai siluet kecil di kiri —
	# WAHANA-nya sendiri tidak punya gambar dari samping, jadi yang tampil
	# adalah kapal Wijayakusuma di latar belakang kiri).
	_wahana = Node2D.new()
	_wahana.position = Vector2(86.0, 106.0)
	_wahana.z_index = 3
	var w := Sprite2D.new()
	w.texture = TEX_KAPAL_BARA
	w.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	w.scale = Vector2.ONE * (LEBAR_WAHANA / float(TEX_KAPAL_BARA.get_width()))
	w.modulate = Color(0.8, 0.85, 0.95)
	_wahana.add_child(w)
	_dunia.add_child(_wahana)

	# Kapal kargo penyerbu Reyhan (dimuati hulu ledak reaktor): gambar kapal
	# dari belakang, dikecilkan — kapal kargo lebih kecil dari kapal induk.
	_kapal_reyhan = Node2D.new()
	_kapal_reyhan.position = Vector2(-70.0, 130.0)
	_kapal_reyhan.z_index = 4
	_kapal_reyhan.visible = false
	var r := Sprite2D.new()
	r.texture = TEX_KAPAL_REYHAN
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.scale = Vector2.ONE * (LEBAR_KAPAL_REYHAN / float(TEX_KAPAL_REYHAN.get_width()))
	r.rotation = PI * 0.5   # moncong menghadap kanan (arah lesatnya)
	_kapal_reyhan.add_child(r)
	# Jejak dorongan overdrive: mesin dipaksa melebihi batas aman.
	var dorong := CPUParticles2D.new()
	dorong.position = Vector2(-16.0, 0.0)
	dorong.amount = 26
	dorong.lifetime = 0.5
	dorong.direction = Vector2(-1, 0)
	dorong.spread = 14.0
	dorong.gravity = Vector2.ZERO
	dorong.initial_velocity_min = 80.0
	dorong.initial_velocity_max = 160.0
	dorong.scale_amount_min = 0.8
	dorong.scale_amount_max = 2.4
	dorong.color = Color(1.0, 0.75, 0.4, 0.85)
	_kapal_reyhan.add_child(dorong)
	_dunia.add_child(_kapal_reyhan)


# ------------------------------------------------------------------ efek

## Pecahan es & logam terlempar (partikel; bukan gambar baru).
func _pecahan(di: Vector2, jumlah: int, warna: Color, cepat := 150.0) -> void:
	var p := CPUParticles2D.new()
	p.position = di
	p.z_index = 12
	p.amount = jumlah
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.92
	p.spread = 180.0
	p.initial_velocity_min = cepat * 0.3
	p.initial_velocity_max = cepat
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.6
	p.color = warna
	_dunia.add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


func _kedip(kuat: float, naik: float, turun: float) -> void:
	var t := create_tween()
	t.tween_property(_kilat, "color", Color(1, 1, 1, kuat), naik)
	t.tween_property(_kilat, "color:a", 0.0, turun)


func _goyang(kuat: float, lama: float) -> void:
	var t := create_tween()
	var langkah := maxi(int(lama / 0.04), 1)
	for i in langkah:
		var pudar := 1.0 - float(i) / float(langkah)
		t.tween_property(_cam, "offset",
			Vector2(_rng.randf_range(-kuat, kuat), _rng.randf_range(-kuat, kuat)) * pudar, 0.04)
	t.tween_property(_cam, "offset", Vector2.ZERO, 0.05)


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
