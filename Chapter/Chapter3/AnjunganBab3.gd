extends ShipRoom
## BABAK 2 BAB 3 — ANJUNGAN: kapal pasca-Bab 2, lalu kru ke-5 (Roiyan) keluar.
##
## Scene TURUNAN dari DalamKapal/RuangKendali (peta & perabot sama persis,
## file aslinya tidak diubah). Yang ditambahkan di sini hanya adegannya.
##
## Jalannya (naskah Adegan 1 & 2):
##   ADEGAN 1 (sinematik + ambient)
##     Dek utama temaram, lampu darurat oranye-amber berkedip pelan. Desing
##     mesin melemah, lambung gemeretak, percikan listrik sesekali. Tanpa
##     musik (diegetic silence). Kamera geser pelan melewati monitor yang
##     retak menuju kru yang sedang memulihkan tenaga.
##   ADEGAN 2 (cutscene interaktif + paparan)
##     Hidrolik macet + derit engsel: pintu palka lab bawah terbuka paksa
##     selebar 60 cm. Kru mengambil postur tempur (Bara maju setengah
##     langkah, Felix mundur ke balik konsol). Haikal membentak. Roiyan
##     keluar dari kabut CO2 membawa pot benih Kalpataru yang menyala,
##     memperkenalkan diri, lalu MENITIPKAN benih itu ke Bara.
##   Selesai -> PELARIAN (Adegan 3).
##
## Aset: semua yang dipakai sudah ada. Roiyan sementara memakai logo Godot
## (lihat Bab3Chars). Pot benih = tanaman asset/Topdown + cahaya lewat
## PointLight2D; tidak ada gambar baru yang dibuat.

## Posisi kru saat adegan (koordinat ruangan 448x320).
const POS_BARA := Vector2(208, 236)
const POS_KRU := {
	ShipChars.HAIKAL: Vector2(160, 196),
	ShipChars.REYHAN: Vector2(248, 182),
	ShipChars.FELIX: Vector2(300, 208),
}
## Tempat Felix mundur saat terkejut (ke balik konsol navigasi kanan).
const FELIX_MUNDUR := Vector2(330, 186)
## Pintu palka lab bawah & tempat Roiyan berhenti.
const POS_PALKA := Vector2(388, 286)
const POS_ROIYAN := Vector2(348, 256)

@onready var _pintu_lorong: ProximityDoor = $Doors/PintuLorong
@onready var _ke_lorong: ExitDoor = $Exits/KeLorong

var _alarm: CanvasLayer
var _mesin: AudioStreamPlayer
var _bgm: AudioStreamPlayer
var _ambient: CanvasModulate
var _sibuk := false
var _percik_t := 2.0
var _roiyan: StaticBody2D
var _pot: Node2D
var _kru := {}


func _ready() -> void:
	super()
	GameState.story_mode = true
	# Anjungan ini satu-satunya ruangan di babak ini: pintu ke lorong dikunci
	# (keluar dari anjungan = lanjut cerita, bukan jalan-jalan di kapal).
	Bab1Nav.kunci(_ke_lorong)
	_pintu_lorong.locked = true

	_suasana_rusak()
	if player != null and ShipStory.pending_spawn == "":
		player.global_position = POS_BARA

	if not Bab3Story.benih_dititipkan:
		_adegan.call_deferred()
	else:
		# Masuk lagi dari simpanan setelah benih dititipkan: langsung lanjut.
		_lanjut.call_deferred()


func _process(delta: float) -> void:
	# Percikan listrik sesekali dari konsol yang rusak (Adegan 1).
	_percik_t -= delta
	if _percik_t <= 0.0:
		_percik_t = randf_range(2.2, 5.0)
		_percik()


# ------------------------------------------------------------------ Adegan 1: suasana

## Lampu darurat, dek temaram, mesin melemah, lambung gemeretak.
func _suasana_rusak() -> void:
	_ambient = CanvasModulate.new()
	_ambient.color = Color(0.46, 0.44, 0.56)   # dek temaram
	add_child(_ambient)

	# Lampu darurat oranye-amber, berkedip PELAN (naskah: "berkedip perlahan").
	_alarm = CanvasLayer.new()
	_alarm.name = "LampuDarurat"
	_alarm.layer = 6
	var rect := ColorRect.new()
	rect.color = Color(0.95, 0.55, 0.15, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_alarm.add_child(rect)
	add_child(_alarm)
	var t := create_tween().set_loops()
	t.tween_property(rect, "color:a", 0.22, 1.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(rect, "color:a", 0.04, 1.5).set_trans(Tween.TRANS_SINE)
	_alarm.tree_exited.connect(func() -> void:
		if t.is_valid():
			t.kill())

	# Desing mesin utama yang melemah, plus BGM anjungan yang muram & pelan
	# (dipakai dari sebelum Roiyan muncul sampai benih diserahkan).
	_mesin = Bab3Sfx.ulang(self, Bab3Sfx.MESIN, -16.0)
	_bgm = Bab3Bgm.putar(self, Bab3Bgm.ANJUNGAN, -16.0)
	# Lambung logam mendingin: gemeretak sesekali.
	_gemeretak_berkala()


func _gemeretak_berkala() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(6.0, 11.0)).timeout
		if not is_inside_tree():
			return
		Bab3Sfx.main(self, Bab3Sfx.GEMERETAK, -14.0, randf_range(0.85, 1.1))
		if is_instance_valid(camera):
			ShipCutscene.shake(self, camera, 1.0, 0.35)


## Satu percikan listrik di konsol: kilatan cahaya + bunga api + bunyi.
func _percik() -> void:
	var titik := Vector2(104, 112) if randf() < 0.5 else Vector2(344, 112)
	var cahaya := PointLight2D.new()
	cahaya.texture = _tekstur_kilat()
	cahaya.position = titik
	cahaya.energy = 0.0
	cahaya.color = Color(0.8, 0.9, 1.0)
	cahaya.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(cahaya)
	var bunga := CPUParticles2D.new()
	bunga.position = titik
	bunga.z_index = 20
	bunga.amount = 10
	bunga.lifetime = 0.5
	bunga.one_shot = true
	bunga.explosiveness = 0.95
	bunga.direction = Vector2(0, 1)
	bunga.spread = 70.0
	bunga.gravity = Vector2(0, 120)
	bunga.initial_velocity_min = 25.0
	bunga.initial_velocity_max = 70.0
	bunga.scale_amount_min = 0.5
	bunga.scale_amount_max = 1.2
	bunga.color = Color(1.0, 0.85, 0.5)
	add_child(bunga)
	bunga.emitting = true
	Bab3Sfx.main(self, Bab3Sfx.PERCIK, -16.0, randf_range(0.9, 1.15))
	var t := create_tween()
	t.tween_property(cahaya, "energy", 1.3, 0.05)
	t.tween_property(cahaya, "energy", 0.0, 0.28)
	t.tween_callback(cahaya.queue_free)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(bunga):
			bunga.queue_free())


## Tekstur cahaya bulat lembut untuk PointLight2D. Bukan aset gambar: ini
## gradien yang dibangkitkan untuk lampu (pola sama dengan RoomPolish).
func _tekstur_kilat() -> Texture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 96
	tex.height = 96
	return tex


# ------------------------------------------------------------------ adegan

func _adegan() -> void:
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	bara.global_position = POS_BARA

	# Kru sudah berkumpul di anjungan, memulihkan tenaga.
	for who: StringName in POS_KRU:
		_kru[who] = Bab3Chars.make_char(self, who, POS_KRU[who])

	# --- ADEGAN 1: kamera geser pelan melewati monitor retak ke arah kru.
	var cam := camera
	cam.set_process(false)
	var fit_zoom: Vector2 = cam.zoom
	var fit_pos: Vector2 = cam.position
	cam.zoom = Vector2.ONE * 2.6
	cam.global_position = Vector2(104, 112)   # monitor kendali yang retak
	cam.reset_smoothing()
	await Bab1Fx.wait(self, 1.6)
	if not is_inside_tree():
		return
	# Geser horizontal pelan ke kru, lalu tarik ke seluruh ruangan.
	await Bab1Fx.sorot(self, cam, Vector2(240, 150), 2.2, 3.4)
	if not is_inside_tree():
		return
	var t := create_tween().set_parallel(true)
	t.tween_property(cam, "zoom", fit_zoom, 1.6).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(cam, "position", fit_pos, 1.6).set_trans(Tween.TRANS_CUBIC)
	await t.finished
	if not is_inside_tree():
		return
	await Bab1Fx.wait(self, 0.5)

	# --- ADEGAN 2: pintu palka lab bawah macet, lalu terbuka paksa.
	await _palka_terbuka()
	if not is_inside_tree():
		return

	# Tarik kamera ke seluruh anjungan supaya kru & palka sama-sama terlihat
	# selama percakapan. Digeser sedikit ke bawah: kotak dialog menutupi
	# sepertiga bawah layar, jadi para pemain adegan naik ke tengah pandangan.
	var pandang := fit_pos + Vector2(0, 26)
	var kembali := create_tween().set_parallel(true)
	kembali.tween_property(cam, "zoom", fit_zoom, 1.0).set_trans(Tween.TRANS_CUBIC)
	kembali.tween_property(cam, "position", pandang, 1.0).set_trans(Tween.TRANS_CUBIC)
	await kembali.finished
	if not is_inside_tree():
		return

	# Kru mengambil postur tempur.
	await _postur_tempur()
	if not is_inside_tree():
		return

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([Bab3Chars.line(ShipChars.HAIKAL, "SIAPA ITU?!")])
	if not is_inside_tree():
		return

	# Roiyan melangkah keluar dari kabut CO2 tipis.
	await _roiyan_keluar()
	if not is_inside_tree():
		return

	await dialog.play([
		Bab3Chars.line(Bab3Chars.ROIYAN, "E-eh... maaf... aku... aku baru keluar..."),
		Bab3Chars.line(ShipChars.BARA, "KAMU SIAPA?!"),
		Bab3Chars.line(ShipChars.HAIKAL, "Oh... Bara, Felix, kenalin. Ini Roiyan."),
		Bab3Chars.line(ShipChars.FELIX, "Roiyan?"),
		Bab3Chars.line(ShipChars.HAIKAL,
			"Roiyan tuh kru ke-5 kita. Dari awal dia emang jarang kelihatan. Dia diam di lab bawah kapal buat ngurusin benih Loraspirant. Makanya kalian nggak pernah liat dia."),
		Bab3Chars.line(Bab3Chars.ROIYAN,
			"I-iya... aku Roiyan... aku peneliti benih... aku adalah peneliti ternama terkait benih dan juga monster luar angkasa, Batara Kala... aku dari awal ada di lab aja. Maaf ya aku baru keluar sekarang... lab aku hancur kena serangan tadi..."),
		Bab3Chars.line(ShipChars.BARA, "Jadi selama ini ada orang di lab bawah... dan aku nggak tau..."),
		Bab3Chars.line(Bab3Chars.ROIYAN,
			"Iya... Kapten Haikal yang nyuruh aku diam di bawah biar benihnya aman. Kapten bilang, 'Kalo kita semua mati di atas, minimal benihnya masih ada di bawah'."),
	])
	if not is_inside_tree():
		return

	# Roiyan melangkah tertatih mendekati Bara & menyerahkan pot benih.
	# Musik berganti ke piano lembut: momen hangat tapi sedih.
	_bgm = await Bab3Bgm.ganti(self, _bgm, Bab3Bgm.ROIYAN, -14.0, 1.2)
	if not is_inside_tree():
		return
	await _serahkan_benih()
	if not is_inside_tree():
		return

	await dialog.play([
		Bab3Chars.line(Bab3Chars.ROIYAN,
			"Bara... ini benih terakhir Kalpataru. Kalo benih ini hancur, Kalpataru nggak bisa tumbuh lagi. aku peneliti benih, tapi aku nggak bisa bertarung. Jadi aku titip benih ini ke kamu ya."),
		Bab3Chars.line(ShipChars.BARA, "Roiyan... kamu kenapa ngomong kayak mau pergi?"),
		Bab3Chars.line(Bab3Chars.ROIYAN,
			"Nggak... aku cuma pengen kamu tau aja kalo benih ini lebih penting dari kita semua."),
	])
	if not is_inside_tree():
		return

	Bab3Story.benih_dititipkan = true
	await Bab1Fx.wait(self, 0.8)
	if not is_inside_tree():
		return

	# --- ALARM: Batara Kala terdeteksi mengejar kapal.
	await _alarm_batara_kala(dialog)
	if not is_inside_tree():
		return
	dialog.queue_free()

	cam.set_process(true)
	_sibuk = false
	await _lanjut()


## Alarm darurat berbunyi: lampu berubah merah, kapal berguncang, Haikal
## membaca radar & mengabarkan Batara Kala mengejar, lalu memerintahkan Bara ke
## kemudi darurat. Jembatan ke Adegan 3 (pengejaran).
func _alarm_batara_kala(dialog: DialogueBox) -> void:
	# Lampu darurat oranye diganti alarm MERAH yang berkedip cepat.
	if is_instance_valid(_alarm):
		_alarm.queue_free()
	_alarm = ShipCutscene.alarm_merah(self)
	var sirene := Bab1Fx.putar(self, Bab1Fx.BUNYI_ALARM, -12.0, true)
	# Lagu piano diredam, diganti musik tegang mendesak.
	_bgm = await Bab3Bgm.ganti(self, _bgm, Bab3Bgm.ALARM, -14.0, 0.5)
	Bab3Sfx.main(self, Bab3Sfx.BIP, -6.0)
	ShipCutscene.shake(self, camera, 3.0, 0.6)
	for who: StringName in _kru:
		var n: Node2D = _kru[who]
		if is_instance_valid(n):
			ShipCutscene.mark(self, n, "!", 0.8)
	if is_instance_valid(player):
		ShipCutscene.mark(self, player, "!", 0.8)
	await Bab1Fx.wait(self, 1.2)
	if not is_inside_tree():
		return

	# Haikal ke konsol navigasi, membaca radar.
	var haikal: Node2D = _kru.get(ShipChars.HAIKAL)
	if is_instance_valid(haikal):
		await ShipCutscene.walk(self, haikal, Vector2(224, 138), 90.0).finished
	if not is_inside_tree():
		return

	await dialog.play([
		Bab3Chars.line(ShipChars.FELIX, "Alarm jarak dekat! Ada yang ngedeketin kapal kita, cepet banget!"),
		Bab3Chars.line(ShipChars.HAIKAL, "Radar belakang... sinyalnya gede banget..."),
	])
	if not is_inside_tree():
		return
	# Guncangan besar: sesuatu menghantam dekat lambung.
	Bab3Sfx.main(self, Bab3Sfx.RAUNGAN, -8.0, 0.9)
	Bab3Sfx.main(self, Bab3Sfx.HANTAM, -6.0)
	ShipCutscene.shake(self, camera, 6.0, 0.9)
	await Bab1Fx.wait(self, 0.9)
	if not is_inside_tree():
		return

	await dialog.play([
		Bab3Chars.line(ShipChars.HAIKAL, "Semua dengerin! BATARA KALA ngejar kita dari belakang!"),
		Bab3Chars.line(ShipChars.REYHAN, "Dia bangkit lagi?! Kapal kita masih rusak, capt!"),
		Bab3Chars.line(ShipChars.HAIKAL, "Kita nggak bisa ngelawan dia sekarang. Kita kabur lewat sabuk asteroid!"),
		Bab3Chars.line(ShipChars.HAIKAL, "Bara, kamu pegang kemudi darurat. Roiyan, balik ke bawah, amankan dirimu!"),
		Bab3Chars.line(ShipChars.BARA, "Siap, capt!"),
	])
	if not is_inside_tree():
		return
	await Bab1Fx.redam(self, sirene, 0.6)


# ------------------------------------------------------------------ bagian adegan

## Hidrolik berat macet, derit engsel tajam, pintu palka bergetar lalu terbuka
## paksa "selebar 60 cm" (sekitar 2 tile).
func _palka_terbuka() -> void:
	var cam := camera
	# Snap-zoom ke pintu palka buritan.
	Bab1Fx.sorot(self, cam, POS_PALKA, 2.4, 0.28)
	Bab3Sfx.main(self, Bab3Sfx.HIDROLIK, -6.0)
	await Bab1Fx.wait(self, 0.9)
	if not is_inside_tree():
		return

	# Palka: pelat logam yang bergetar lalu tergeser. Memakai gambar pintu
	# kapal yang sudah ada (asset/FelixArea), dipotong jadi panel sempit.
	var palka := Sprite2D.new()
	palka.texture = load("res://asset/FelixArea/Pintu-ketutup full_20261128183640.png")
	palka.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	palka.position = POS_PALKA
	palka.z_index = 8
	var lebar := 34.0
	palka.scale = Vector2.ONE * (lebar / float(palka.texture.get_width()))
	add_child(palka)

	# Bergetar (hidrolik macet).
	Bab3Sfx.main(self, Bab3Sfx.ENGSEL_KREK, -8.0)
	var getar := create_tween().set_loops(5)
	getar.tween_property(palka, "position:x", POS_PALKA.x + 1.0, 0.06)
	getar.tween_property(palka, "position:x", POS_PALKA.x - 1.0, 0.06)
	ShipCutscene.shake(self, cam, 1.6, 0.6)
	await Bab1Fx.wait(self, 0.8)
	if not is_inside_tree():
		return

	# KREK-KLANG: terbuka paksa selebar 60 cm (dua tile ~ 60 px? tidak, 60 cm
	# di dunia cerita; di layar: panel tergeser sampai ada celah sempit).
	Bab3Sfx.main(self, Bab3Sfx.ENGSEL_KLANG, -4.0)
	ShipCutscene.shake(self, cam, 4.0, 0.4)
	var buka := create_tween()
	buka.tween_property(palka, "position:x", POS_PALKA.x + 20.0, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await buka.finished
	if not is_inside_tree():
		return
	# Kabut CO2 tipis merembes dari celah.
	_kabut_co2(POS_PALKA + Vector2(-6, -4))
	await Bab1Fx.wait(self, 0.4)


## Kabut CO2 tipis dari celah palka.
func _kabut_co2(di: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = di
	p.z_index = 9
	p.amount = 22
	p.lifetime = 2.4
	p.direction = Vector2(-0.6, -1)
	p.spread = 35.0
	p.gravity = Vector2(-8, -16)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.6
	p.color = Color(0.85, 0.9, 0.95, 0.3)
	add_child(p)
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.emitting = false)


## Kru mengambil postur tempur: Bara maju setengah langkah (naskah aslinya
## "meraih gagang senjata" — tidak ada gambarnya, jadi diakali jadi maju),
## Felix mundur ke balik konsol.
func _postur_tempur() -> void:
	var bara: ShipPlayer = player
	if is_instance_valid(bara):
		ShipCutscene.mark(self, bara, "!", 0.7)
		var maju := create_tween()
		maju.tween_property(bara, "global_position",
			POS_BARA + Vector2(26, 10), 0.3).set_trans(Tween.TRANS_QUAD)
	var felix: Node2D = _kru.get(ShipChars.FELIX)
	if is_instance_valid(felix):
		ShipCutscene.walk(self, felix, FELIX_MUNDUR, 70.0)
	for who: StringName in [ShipChars.HAIKAL, ShipChars.REYHAN]:
		var n: Node2D = _kru.get(who)
		if is_instance_valid(n):
			ShipCutscene.hop(self, n.get_node("Sprite") as Node2D, 2.5)
	await Bab1Fx.wait(self, 0.7)


## Roiyan melangkah keluar dari celah palka, membawa pot benih yang menyala.
func _roiyan_keluar() -> void:
	_roiyan = Bab3Chars.make_char(self, Bab3Chars.ROIYAN, POS_PALKA + Vector2(-4, -2))
	_roiyan.modulate.a = 0.0
	# Pot benih Kalpataru di tangannya.
	_pot = _buat_pot()
	_roiyan.add_child(_pot)
	_pot.position = Vector2(0, -10)

	var t := create_tween()
	t.tween_property(_roiyan, "modulate:a", 1.0, 0.5)
	# Melangkah keluar tertatih (lambat).
	ShipCutscene.walk(self, _roiyan, POS_ROIYAN, 34.0)
	await Bab1Fx.wait(self, 1.3)
	if not is_inside_tree():
		return
	ShipCutscene.mark(self, _roiyan, "!", 0.6)
	await Bab1Fx.wait(self, 0.4)


## Pot keramik berisi bibit menyala kehijauan (bioluminescent).
## Memakai tanaman asset/Topdown yang sudah ada + cahaya berdenyut.
func _buat_pot() -> Node2D:
	var pot := Node2D.new()
	pot.name = "PotBenih"
	pot.z_index = 12
	var s := Sprite2D.new()
	s.texture = load("res://asset/Topdown/plantSmall1.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.modulate = Color(0.75, 1.0, 0.8)
	s.scale = Vector2.ONE * 1.3
	pot.add_child(s)
	# Cahaya hijau lembut yang berdenyut seirama detak jantung (naskah).
	var cahaya := PointLight2D.new()
	cahaya.texture = _tekstur_kilat()
	cahaya.color = Color(0.45, 1.0, 0.6)
	cahaya.energy = 0.7
	cahaya.blend_mode = Light2D.BLEND_MODE_ADD
	cahaya.texture_scale = 0.5
	pot.add_child(cahaya)
	var denyut := create_tween().set_loops()
	denyut.tween_property(cahaya, "energy", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	denyut.tween_property(cahaya, "energy", 0.55, 0.55).set_trans(Tween.TRANS_SINE)
	pot.tree_exited.connect(func() -> void:
		if denyut.is_valid():
			denyut.kill())
	# Bunyi denyut benih.
	Bab3Sfx.ulang(self, Bab3Sfx.BENIH, -22.0)
	return pot


## Roiyan mendekat & menyerahkan pot ke dada Bara: pot berpindah tangan.
func _serahkan_benih() -> void:
	var bara: ShipPlayer = player
	if not is_instance_valid(_roiyan) or not is_instance_valid(bara):
		return
	var dekat := bara.global_position + Vector2(30, 6)
	await ShipCutscene.walk(self, _roiyan, dekat, 30.0).finished
	if not is_inside_tree() or not is_instance_valid(_pot):
		return
	await Bab1Fx.wait(self, 0.4)
	# Tangan gemetar: pot bergetar halus sebelum berpindah.
	var getar := create_tween().set_loops(4)
	getar.tween_property(_pot, "position:x", 1.2, 0.07)
	getar.tween_property(_pot, "position:x", -1.2, 0.07)
	await Bab1Fx.wait(self, 0.6)
	if not is_inside_tree() or not is_instance_valid(_pot):
		return
	# Pot pindah ke Bara.
	var dunia: Vector2 = _pot.global_position
	_pot.get_parent().remove_child(_pot)
	bara.add_child(_pot)
	_pot.global_position = dunia
	var pindah := create_tween()
	pindah.tween_property(_pot, "position", Vector2(0, -12), 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await pindah.finished


# ------------------------------------------------------------------ keluar

func _lanjut() -> void:
	if _bgm != null and is_instance_valid(_bgm):
		Bab1Fx.redam(self, _bgm, 0.8)
	await Bab1Fx.redam(self, _mesin, 1.0)
	if not is_inside_tree():
		return
	await Bab3.lanjut(Bab3.PELARIAN)
