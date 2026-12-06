extends ShipRoom
## BABAK 5 — LORONG KAPAL.
##
## Peta & pintunya diwarisi dari DalamKapal/LorongKapal (tidak diubah).
## Lorong ini dilewati dua kali:
##   1. Sebelum ventilasi bersih: Bara menuju pintu ventilasi.
##   2. Setelah ventilasi bersih: Haikal datang memanggil Bara ke bengkel,
##      lalu pintu bengkel terbuka.
##
## Pintu-pintu dialihkan ke babak Bab 1, jadi lewat pintu = titik simpan.
## Ruangan bab-bab nanti (Lab Benih, Ruang Kendali, Cafeteria) tetap terkunci.

@onready var _trigger_haikal: StoryTrigger = $Triggers/HaikalPanggil
@onready var _pintu_bengkel: ProximityDoor = $Doors/PintuBengkel
@onready var _ke_bengkel: ExitDoor = $Exits/KeBengkel
@onready var _ke_ventilasi: ExitDoor = $Exits/KeVentilasi
@onready var _ke_kamar: ExitDoor = $Exits/KeKamar
@onready var _info_bengkel: Interactable = $Interaksi/InfoBengkel

var _nav: Bab1Navigator


func _ready() -> void:
	super()
	# Pintu yang dipakai cerita Bab 1.
	Bab1Nav.alihkan(_ke_ventilasi, Bab1.VENTILASI)
	Bab1Nav.alihkan(_ke_bengkel, Bab1.BENGKEL, ShipStory.haikal_sudah_panggil)
	# Kamar sudah selesai ceritanya: pintunya ditutup supaya pemain tidak
	# memutar balik ke cutscene bangun tidur.
	Bab1Nav.kunci(_ke_kamar)
	Bab1Nav.kunci($Exits/KeLabBenih)
	Bab1Nav.kunci($Exits/KeRuangKendali)
	Bab1Nav.kunci($Exits/KeCafeteria)

	_nav = Bab1Navigator.new()
	add_child(_nav)
	_nav.ikuti(player)

	_trigger_haikal.enabled = ShipStory.ventilasi_bersih and not ShipStory.haikal_sudah_panggil
	_trigger_haikal.triggered.connect(_on_haikal)
	_set_bengkel_terbuka(ShipStory.haikal_sudah_panggil)
	_perbarui_navigasi()
	Bab1Tujuan.perbarui(self)


## Jejak cahaya di lantai menuju pintu yang harus dituju Bara sekarang:
## ventilasi (belum bersih) atau bengkel (sudah dipanggil Haikal).
func _perbarui_navigasi() -> void:
	if not is_instance_valid(_nav):
		return
	_nav.bersihkan()
	if not ShipStory.ventilasi_bersih:
		_nav.jejak_ke(_ke_ventilasi.global_position)
		_nav.tandai(_ke_ventilasi.global_position)
	elif ShipStory.haikal_sudah_panggil:
		_nav.jejak_ke(_ke_bengkel.global_position)
		_nav.tandai(_ke_bengkel.global_position)


func _on_haikal(_pemain: Node2D) -> void:
	ShipStory.haikal_sudah_panggil = true
	_mainkan_haikal.call_deferred()


func _mainkan_haikal() -> void:
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO

	# Haikal belum punya frame jalan, jadi dia muncul di tempatnya.
	var tempat: Vector2 = $Markers/PosisiHaikal.global_position
	var haikal := ShipCutscene.make_char(self, ShipChars.HAIKAL, tempat)
	await ShipCutscene.appear(self, haikal, 0.3)
	ShipCutscene.mark(self, haikal, "!", 0.6)
	await Bab1Fx.wait(self, 0.25)

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.HAIKAL, "Bara, kamu dipanggil Felix untuk ke bengkel sekarang."),
		ShipChars.line(ShipChars.HAIKAL,
			"Oh ya, tim Garuda Yaksa masih mengintai di luar sana. Sampai mereka kembali, kita yang menjaga rumah."),
		ShipChars.line(ShipChars.HAIKAL,
			"Ingat, Bara. Kita tim yang menjaga masa depan Kalpataru. Kita tidak boleh tumbang."),
		ShipChars.line(ShipChars.BARA, "Okeee, siap capt!"),
	])
	dialog.queue_free()

	# Haikal TETAP berdiri di lorong (tidak menghilang) setelah memanggil Bara.
	_set_bengkel_terbuka(true)
	_perbarui_navigasi()
	Bab1.simpan(Bab1.LORONG)   # titik simpan: Haikal sudah memanggil
	bara.can_move = true
	Bab1Tujuan.perbarui(self)


func _set_bengkel_terbuka(nilai: bool) -> void:
	_pintu_bengkel.locked = not nilai
	Bab1Nav.set_aktif(_ke_bengkel, nilai)
	_info_bengkel.enabled = not nilai
