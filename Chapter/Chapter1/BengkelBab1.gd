extends ShipRoom
## BABAK 6 — BENGKEL W.A.H.A.N.A.
##
## Peta & perabotnya diwarisi dari DalamKapal/BengkelWahana (tidak diubah).
##
## Jalannya (naskah):
##   1. Bara bicara ke Felix -> Felix minta perbaiki sistem listrik tangan
##      WAHANA dan kabel kakinya yang konslet.
##   2. Dua puzzle terbuka:
##      - PUZZLE 1 "tangan nyetrum": 3 kabel (merah, biru, hijau) dicocokkan ke
##        soket berwarna sama.
##      - PUZZLE 2 "kaki ketuker": kabel ketuker antar soket; cabut dulu lalu
##        sambungkan ke soket kaki yang benar (juga cocok warna).
##   3. Dua-duanya beres -> ALARM DARURAT merah, pengumuman Reyhan, Haikal
##      menugaskan Bara -> kamera ke wajah Bara ("Siap, dimengerti kapten!")
##      -> kamera ke WAHANA (kaki naik ke kepala, mata menyala) -> PERANG.

## Zoom kamera cutscene alarm (ruangan penuh kira-kira 0.5).
const ZOOM_WAJAH := 4.0
const TEX_WAHANA := preload("res://asset/Char/Gundam.png")
const ZOOM_WAHANA_KAKI := 2.6
const ZOOM_WAHANA_KEPALA := 2.0

@onready var _felix: Interactable = $Interaksi/Felix
@onready var _tangan: Interactable = $Interaksi/PerbaikiTangan
@onready var _kaki: Interactable = $Interaksi/PerbaikiKaki
@onready var _pintu_lorong: ExitDoor = $Exits/KeLorong

var _sibuk := false
var _nav: Bab1Navigator
var _polish: RoomPolish


func _ready() -> void:
	super()
	_nav = Bab1Navigator.new()
	add_child(_nav)
	_nav.ikuti(player)
	_polish = RoomPolish.attach(self, RoomPolish.Mode.BENGKEL)
	# Selama cerita bengkel belum tuntas, pintu keluar hanya mengembalikan ke
	# lorong (lewat titik simpan). Setelah alarm, pintu dimatikan: jalan cerita
	# satu-satunya adalah pertarungan.
	Bab1Nav.alihkan(_pintu_lorong, Bab1.LORONG)
	_felix.interacted.connect(_on_felix)
	_tangan.interacted.connect(_on_tangan)
	_kaki.interacted.connect(_on_kaki)
	_perbarui()
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)


## Penanda cahaya di titik yang harus dikerjakan pemain sekarang: Felix dulu,
## lalu titik perbaikan tangan & kaki WAHANA (dua-duanya ditandai sekaligus,
## biar pemain bebas pilih mana dulu).
func _perbarui_navigasi() -> void:
	if not is_instance_valid(_nav):
		return
	_nav.bersihkan()
	if not ShipStory.felix_sudah_bicara:
		_nav.tandai(_felix.global_position)
		_nav.jejak_ke(_felix.global_position)
		return
	var titik: Array[Vector2] = []
	if not ShipStory.tangan_wahana_beres:
		titik.append(_tangan.global_position)
	if not ShipStory.kaki_wahana_beres:
		titik.append(_kaki.global_position)
	for t in titik:
		_nav.tandai(t)
	# Jejak ke titik terdekat dari Bara, supaya tidak ada dua jejak bersilang.
	if not titik.is_empty() and is_instance_valid(player):
		var dekat := titik[0]
		for t in titik:
			if t.distance_to(player.global_position) < dekat.distance_to(player.global_position):
				dekat = t
		_nav.jejak_ke(dekat)


func _on_felix(_pemain: Node2D) -> void:
	if _sibuk or ShipStory.felix_sudah_bicara:
		return
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.FELIX,
			"Bar, tolong ya. Sistem listrik di tangan WAHANA lagi bermasalah."),
		ShipChars.line(ShipChars.FELIX,
			"Sekalian cek sirkuit kabel kakinya juga. Ada yang konslet."),
		ShipChars.line(ShipChars.FELIX,
			"WAHANA itu War-Armor & Heavy Autonomous Neural Apparatus. Robot raksasa andalan kita."),
		ShipChars.line(ShipChars.FELIX,
			"Kamu teknisinya, Bar. Kalau darurat, ya kamu sendiri yang harus mengendalikannya."),
		ShipChars.line(ShipChars.BARA, "Iya, iya. Aku periksa dan perbaiki sekarang."),
		ShipChars.line(ShipChars.FELIX, "Oke, tenkyu Bar! Aku ada urusan sebentar, kabari kalau sudah beres."),
	])
	dialog.queue_free()

	ShipStory.felix_sudah_bicara = true
	Bab1.simpan(Bab1.BENGKEL)   # titik simpan: sudah dapat tugas
	bara.can_move = true
	_sibuk = false
	_perbarui()
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)


## PUZZLE 1 — tangan nyetrum: cocokkan 3 kabel ke soket sewarna.
func _on_tangan(_pemain: Node2D) -> void:
	if _sibuk or ShipStory.tangan_wahana_beres:
		return
	await _jalankan_puzzle(
		PuzzleKabel.Mode.COCOK,
		"Perbaiki tangan WAHANA: cocokkan warna kabel")
	if not is_inside_tree():
		return
	ShipStory.tangan_wahana_beres = true
	if is_instance_valid(_polish):
		_polish.set_tangan_beres()
	Bab1Fx.teks_tengah(self, "Tangan WAHANA beres!", Color(0.6, 1.0, 0.7), 12)
	_perbarui()
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)
	_cek_selesai()


## PUZZLE 2 — kaki ketuker: cabut kabel yang salah soket, pasang ke soket benar.
func _on_kaki(_pemain: Node2D) -> void:
	if _sibuk or ShipStory.kaki_wahana_beres:
		return
	await _jalankan_puzzle(
		PuzzleKabel.Mode.TUKER,
		"Perbaiki kaki WAHANA: kabelnya tertukar")
	if not is_inside_tree():
		return
	ShipStory.kaki_wahana_beres = true
	if is_instance_valid(_polish):
		_polish.set_kaki_beres()
	Bab1Fx.teks_tengah(self, "Kaki WAHANA beres!", Color(0.6, 1.0, 0.7), 12)
	_perbarui()
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)
	_cek_selesai()


## Buka minigame kabel di atas layar, tunggu sampai selesai.
func _jalankan_puzzle(mode: int, judul: String) -> void:
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	if is_instance_valid(_nav):
		_nav.bersihkan()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var mg := PuzzleKabel.new()
	mg.mode = mode
	mg.judul = judul
	mg.font = Bab1Font.font("regular")
	Bab1Font.pasang(mg)
	layer.add_child(mg)
	mg.start()
	await mg.selesai
	await get_tree().create_timer(0.3).timeout
	layer.queue_free()

	if is_inside_tree() and is_instance_valid(bara):
		bara.can_move = true
	_sibuk = false


func _cek_selesai() -> void:
	if _sibuk or not (ShipStory.tangan_wahana_beres and ShipStory.kaki_wahana_beres):
		return
	if ShipStory.perang_bab1_mulai:
		return
	ShipStory.perang_bab1_mulai = true
	_alarm_darurat()


## Alarm merah, pengumuman Reyhan, Haikal menugaskan Bara, lalu pertarungan.
func _alarm_darurat() -> void:
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	if is_instance_valid(_nav):
		_nav.bersihkan()
	_tangan.enabled = false
	_kaki.enabled = false
	Bab1Nav.kunci(_pintu_lorong)

	var alarm := ShipCutscene.alarm_merah(self)
	if is_instance_valid(_polish):
		_polish.set_alarm(true)
	var sirine := Bab1Fx.putar(self, Bab1Fx.BUNYI_ALARM, -8.0, true)
	ShipCutscene.shake(self, camera, 2.5, 0.6)
	await Bab1Fx.wait(self, 0.8)

	var dialog := Bab1Fx.dialog(self)
	dialog.layer = 25
	await dialog.play([
		{"name": "PENGUMUMAN", "color": Color(1.0, 0.35, 0.35), "bos": true, "portrait": TEX_WAHANA,
			"text": "Perhatian seluruh anggota WIJAYAKUSUMA! Waspada! Kawanan Batara Kala telah masuk ke area kita!"},
		{"name": "PENGUMUMAN", "color": Color(1.0, 0.35, 0.35), "bos": true, "portrait": TEX_WAHANA,
			"text": "Tim Garuda Yaksa terakhir terdeteksi di sektor luar, lalu hilang kontak. Ulangi, hilang kontak!"},
	])

	# Haikal menghubungi Bara (muncul di sampingnya).
	var tempat := bara.global_position + Vector2(36, 0)
	var haikal := ShipCutscene.make_char(self, ShipChars.HAIKAL, tempat)
	await ShipCutscene.appear(self, haikal, 0.3)
	ShipCutscene.mark(self, haikal, "!", 0.6)
	await Bab1Fx.wait(self, 0.25)

	# Kamera diambil alih cutscene (ShipCamera biasanya memotret seluruh ruangan).
	var cam := camera
	cam.set_process(false)
	var wajah_bara := bara.global_position + Vector2(0, -8)
	dialog.line_started.connect(func(_i: int, baris: Dictionary) -> void:
		if baris.get("action") == "sorot_bara":
			# "Siap, dimengerti kapten!" — kamera mendekat ke wajah Bara.
			Bab1Fx.sorot(self, cam, wajah_bara, ZOOM_WAJAH, 0.9))

	await dialog.play([
		ShipChars.line(ShipChars.HAIKAL,
			"Bara, Felix sedang membersihkan Batara Kala di tempat lain yang lebih ramai. Kamu bersihkan yang di sekitar kapal. Ini darurat!"),
		ShipChars.line(ShipChars.BARA,
			"Tapi, Capt... aku hanya menguasai dasarnya. Aku belum mahir."),
		ShipChars.line(ShipChars.HAIKAL,
			"Aku percaya padamu, Bara. Aku dan Reyhan akan membantu dari kapal perang. Cukup lawan yang sulit dijangkau saja."),
		ShipChars.line(ShipChars.BARA, "Siap, dimengerti, Kapten!", {"action": "sorot_bara"}),
	])
	dialog.queue_free()
	# Haikal tetap berdiri di samping Bara (tidak menghilang).

	await _sorot_wahana(cam)
	await Bab1Fx.redam(self, sirine, 0.5)
	if is_instance_valid(_polish):
		_polish.set_alarm(false)
	alarm.queue_free()

	await Bab1.lanjut(Bab1.PERANG)


## Sesudah Bara menjawab: kamera berpindah ke WAHANA — dari kaki naik ke
## kepalanya, matanya menyala — lalu layar memutih dan pertarungan dimulai.
func _sorot_wahana(cam: Camera2D) -> void:
	var wahana: Node2D = $Actors/Wahana
	var kaki := wahana.global_position + Vector2(0, -30)
	var kepala := wahana.global_position + Vector2(0, -124)
	# Mata WAHANA: sedikit kanan-atas dari titik bidik kepala.
	var mata := wahana.global_position + Vector2(8, -131)
	await Bab1Fx.wait(self, 0.35)
	# Potong cepat ke kaki WAHANA, lalu kamera naik pelan sambil menjauh sedikit.
	await Bab1Fx.sorot(self, cam, kaki, ZOOM_WAHANA_KAKI, 0.8)
	ShipCutscene.shake(self, cam, 1.5, 0.4)
	await Bab1Fx.sorot(self, cam, kepala, ZOOM_WAHANA_KEPALA, 1.6, Tween.TRANS_SINE)
	# Mata WAHANA menyala.
	_kilau_mata(mata)
	ShipCutscene.shake(self, cam, 3.0, 0.5)
	await Bab1Fx.wait(self, 0.9)
	var putih := Bab1Fx.tirai(self, Color(1, 1, 1, 0.0), 45)
	await Bab1Fx.tween(self, putih, "color:a", 1.0, 0.45).finished


## Kilatan kecil di mata WAHANA (digambar lewat kode, bukan aset baru).
func _kilau_mata(di: Vector2) -> void:
	var kilau := Node2D.new()
	kilau.z_index = 80
	kilau.global_position = di
	add_child(kilau)
	kilau.draw.connect(func() -> void:
		kilau.draw_circle(Vector2.ZERO, 6.0, Color(0.4, 1.0, 0.9, 0.25))
		kilau.draw_circle(Vector2.ZERO, 2.5, Color(0.8, 1.0, 1.0, 0.9))
		kilau.draw_line(Vector2(-10, 0), Vector2(10, 0), Color(0.8, 1.0, 1.0, 0.8), 1.0)
		kilau.draw_line(Vector2(0, -6), Vector2(0, 6), Color(0.8, 1.0, 1.0, 0.6), 1.0))
	kilau.scale = Vector2.ONE * 0.2
	var t := create_tween()
	t.tween_property(kilau, "scale", Vector2.ONE * 1.3, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(kilau, "scale", Vector2.ONE, 0.2)


## Titik perbaikan hanya menampilkan "E"-nya selama masih ada kerjaan.
func _perbarui() -> void:
	var dapat_tugas := ShipStory.felix_sudah_bicara
	_felix.enabled = not ShipStory.felix_sudah_bicara
	_tangan.enabled = dapat_tugas and not ShipStory.tangan_wahana_beres
	_kaki.enabled = dapat_tugas and not ShipStory.kaki_wahana_beres
