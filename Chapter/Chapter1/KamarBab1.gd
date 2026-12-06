extends ShipRoom
## BABAK 3 — KAMAR KRU: "ternyata mimpi".
##
## Peta & perabotnya diwarisi dari DalamKapal/KamarKru (tidak diubah); yang
## diganti hanya skrip cerita ini, supaya versi Bab 1 bisa punya cutscene
## sendiri tanpa mengutak-utik ruangan aslinya.
##
## Jalannya:
##   layar masih gelap dari mimpi -> napas Bara terdengar di gelap ->
##   kelopak mata terbuka separuh, buram -> BRAKK! Reyhan mendobrak pintu ->
##   mata membelalak, kamera kaget -> zoom out ke seluruh kamar -> dialog ->
##   Reyhan pergi -> pemain pegang kendali, jalan ke pintu.
##
## Penekanan emosi yang disengaja:
## - Bangun TIDAK langsung jernih. Ada buram, ada kedip berat, supaya pemain
##   ikut merasa linglung seperti Bara.
## - Dobrakan pintu datang saat matanya hampir menutup lagi, jadi kagetnya
##   kena ke pemain, bukan cuma ke karakter.
## - Satu baris terakhir ("Mimpi apa aku barusan...") diucapkan dalam hati,
##   menyambungkan kembali ke mimpi yang baru saja dimainkan pemain.

const EYE_SHADER := preload("res://Scene/Chapter1/EyeOverlay.gdshader")

@export_group("Cutscene")
## Matikan untuk langsung bisa jalan (berguna saat menguji peta).
@export var mainkan_cutscene := true
## Zoom kamera saat menyorot wajah Bara.
@export var zoom_dekat := 5.0

@onready var _pintu_lorong: ExitDoor = $Exits/KeLorong
@onready var _trigger_intro: StoryTrigger = $Triggers/IntroReyhan

var _eye_mat: ShaderMaterial
var _nav: Bab1Navigator
var _polish: RoomPolish


func _ready() -> void:
	super()
	# Pintu kamar membawa cerita ke lorong (lewat titik simpan).
	Bab1Nav.alihkan(_pintu_lorong, Bab1.LORONG)
	# Cutscene dijalankan dari sini, bukan dari trigger jalan.
	_trigger_intro.enabled = false
	_nav = Bab1Navigator.new()
	add_child(_nav)
	_nav.ikuti(player)
	_polish = RoomPolish.attach(self, RoomPolish.Mode.KAMAR)

	var bangun := mainkan_cutscene and not ShipStory.intro_kamar_selesai
	if bangun:
		# Ruangan masih gelap saat Bara membuka mata; menyala pelan di cutscene.
		_polish.set_bangun_gelap()
		_mainkan_bangun.call_deferred()
	else:
		ShipStory.intro_kamar_selesai = true
		_tunjuk_pintu()
		Bab1Tujuan.perbarui(self)


## Setelah bangun: jejak cahaya di lantai menuju pintu lorong.
func _tunjuk_pintu() -> void:
	if is_instance_valid(_nav):
		_nav.jejak_ke(_pintu_lorong.global_position)
		_nav.tandai(_pintu_lorong.global_position + Vector2(0, -14))


func _mainkan_bangun() -> void:
	var cam := camera
	var bara: ShipPlayer = player
	var sprite_bara: Node2D = bara.get_node("Sprite")
	var posisi_berdiri := bara.global_position
	var posisi_tidur: Vector2 = $Ship/Furniture/KasurBara.global_position + Vector2(0, -6)
	var tempat_reyhan: Vector2 = $Markers/PosisiReyhan.global_position

	# Pandangan kamera kamar yang akan dikembalikan setelah close-up.
	var zoom_kamar := cam.zoom
	var posisi_kamar := cam.position
	cam.set_process(false)

	# Bara terlentang di kasur, kamera di wajahnya, mata masih terpejam.
	bara.can_move = false
	bara.get_node("Collision").disabled = true
	bara.global_position = posisi_tidur
	# Terlentang SEARAH panjang kasur, kepala di bantal (ujung atas). Gambar Bara
	# menghadap kamera = tampak atas orang berbaring; diputar 90 derajat malah
	# membuatnya melintang di lebar kasur.
	BaraJalan.pasang(bara).hadap(&"bawah")
	sprite_bara.rotation = 0.0
	cam.zoom = Vector2.ONE * zoom_dekat
	cam.global_position = posisi_tidur + Vector2(0, -14)   # tepat di wajah, bukan di perut
	var mata := _buat_mata()
	var selimut := _pasang_selimut()

	# Layar masih GELAP dari penutup mimpi; dibuka pelan-pelan di sini supaya
	# perpindahan mimpi -> kamar terasa menyambung, bukan terpotong.
	var gelap := _tirai_gelap()
	await Bab1Fx.tween(self, gelap, "color:a", 0.0, 1.0).finished

	var dialog := Bab1Fx.dialog(self)
	# Di atas selubung kelopak mata (layer 20) supaya terbaca saat masih gelap.
	dialog.layer = 25

	# Napas berat: badan Bara naik-turun pelan sebelum sadar.
	Bab1Fx.napas(self, sprite_bara)
	await _wait(0.6)

	# Kedip berat, masih buram: bangun tidak pernah langsung jernih.
	await _mata_ke(0.22, 0.9)
	# Ruangan menyala pelan mengikuti mata yang mulai terbuka.
	_polish.terangkan(2.6)
	await _wait(0.25)
	await _mata_ke(0.0, 0.55)
	await _wait(0.45)
	await _mata_ke(0.45, 0.8)
	Bab1Fx.tween(self, _eye_mat, "shader_parameter/blur", 2.0, 0.6)
	await _wait(0.2)
	# Hampir terpejam lagi... justru di sini pintunya didobrak.
	await _mata_ke(0.08, 0.5)
	await _wait(0.25)

	# BRAKK! Reyhan sudah berdiri di pintu (dia belum punya frame jalan).
	var reyhan := ShipCutscene.make_char(self, ShipChars.REYHAN, tempat_reyhan)
	Bab1Fx.bunyi_pintu(self)
	_polish.door_flash()
	ShipCutscene.shake(self, cam, 4.5, 0.55)
	ShipCutscene.appear(self, reyhan, 0.1)

	# Mata membelalak.
	Bab1Fx.tween(self, _eye_mat, "shader_parameter/blur", 0.0, 0.35)
	await _mata_ke(1.0, 0.2, Tween.TRANS_EXPO)
	ShipCutscene.mark(self, bara, "!")
	ShipCutscene.hop(self, sprite_bara, 3.0)
	await _wait(0.55)
	mata.queue_free()

	# Zoom out: seluruh kamar kelihatan, Reyhan berdiri di pintu.
	Bab1Fx.tween(self, cam, "zoom", zoom_kamar, 1.3, Tween.TRANS_CUBIC)
	await Bab1Fx.tween(self, cam, "position", posisi_kamar, 1.3, Tween.TRANS_CUBIC).finished
	ShipCutscene.mark(self, reyhan, "!!")

	dialog.line_started.connect(func(_i: int, baris: Dictionary) -> void:
		if baris.get("action") == "bangun":
			sprite_bara.rotation = 0.0
			_angkat_selimut(selimut)
			ShipCutscene.walk(self, bara, posisi_berdiri, 120.0)
			ShipCutscene.hop(self, sprite_bara, 4.0))

	await dialog.play([
		ShipChars.line(ShipChars.REYHAN, "BAR! BANGUN BAR!"),
		ShipChars.line(ShipChars.REYHAN,
			"Masih tidur aja! Ventilasi kapal udah kotor dan berdebu, tuh. Bersihin sana!"),
		ShipChars.line(ShipChars.BARA, "Iya, iya... aku bersihin sekarang.",
			{"action": "bangun"}),
		ShipChars.line(ShipChars.BARA, "Hhh... mimpi tadi terasa nyata sekali.", {"thought": true}),
		# Perkenalan dunia, lewat batin Bara.
		ShipChars.line(ShipChars.BARA,
			"Aku Bara, teknisi tim Wijayakusuma. Tim ke-4 dari Korps Bathara Wisnu.", {"thought": true}),
		ShipChars.line(ShipChars.BARA,
			"Korps kami dibentuk untuk menyelamatkan Kalpataru, pohon kehidupan abadi yang terus memberi kehidupan baru.",
			{"thought": true}),
		ShipChars.line(ShipChars.BARA,
			"Tapi sekarang planet itu mendekati kehancuran...", {"thought": true}),
		ShipChars.line(ShipChars.BARA,
			"Karena itu tugas kami menjaga benihnya. Supaya kalau Kalpataru runtuh, kehidupan bisa tumbuh lagi.",
			{"thought": true}),
	])

	# Reyhan TETAP berdiri di pintu (tidak menghilang): kapal ini ada orangnya,
	# bukan panggung yang kosong begitu dialognya habis. Kendali kembali ke pemain.
	bara.global_position = posisi_berdiri
	sprite_bara.rotation = 0.0
	sprite_bara.position = Vector2.ZERO
	bara.get_node("Collision").disabled = false
	cam.set_process(true)
	_polish.set_normal()
	ShipStory.intro_kamar_selesai = true
	_tunjuk_pintu()
	Bab1.simpan(Bab1.KAMAR)   # titik simpan: cutscene bangun sudah lewat
	bara.can_move = true
	dialog.queue_free()
	Bab1Tujuan.perbarui(self)


# ------------------------------------------------------------------ selimut

## Selimut di atas badan Bara: potongan bawah gambar kasur yang sama, digambar
## DI ATAS sprite Bara, jadi yang kelihatan cuma kepala & dada di bantal.
func _pasang_selimut() -> Sprite2D:
	var kasur := $Ship/Furniture/KasurBara/Sprite as Sprite2D
	var tex := kasur.texture
	# Baris gambar kasur tempat selimut mulai (tepat di bawah bantal).
	var mulai := 24.0
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = kasur.texture_filter
	s.modulate = kasur.modulate
	s.region_enabled = true
	s.region_rect = Rect2(0.0, mulai, tex.get_width(), tex.get_height() - mulai)
	s.global_position = kasur.global_position + Vector2(0.0, mulai * 0.5)
	s.z_index = 5
	add_child(s)
	return s


## Bara bangun: selimutnya tersingkap (memudar). Sengaja TIDAK dibuang: lambda
## `line_started` di atas menyimpan referensinya dan dipanggil lagi di tiap baris
## dialog berikutnya; node yang sudah di-free membuat Godot melaporkan error
## "Lambda capture was freed". Dia ikut hilang bersama scene kamar.
func _angkat_selimut(selimut: Sprite2D) -> void:
	if not is_instance_valid(selimut):
		return
	create_tween().tween_property(selimut, "modulate:a", 0.0, 0.25)


# ------------------------------------------------------------------ kelopak mata

## Selubung kelopak mata sepenuh layar. Bebaskan CanvasLayer-nya untuk menghapus.
func _buat_mata() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eye_mat = ShaderMaterial.new()
	_eye_mat.shader = EYE_SHADER
	_eye_mat.set_shader_parameter("open", 0.0)
	_eye_mat.set_shader_parameter("blur", 3.5)
	_eye_mat.set_shader_parameter("softness", 0.12)
	rect.material = _eye_mat
	layer.add_child(rect)
	return layer


func _mata_ke(terbuka: float, lama: float, trans := Tween.TRANS_SINE) -> void:
	await Bab1Fx.tween(self, _eye_mat, "shader_parameter/open", terbuka, lama, trans).finished


## Tirai hitam penuh di atas segalanya (penyambung dari layar gelap mimpi).
func _tirai_gelap() -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 1)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	return rect


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
