class_name DubbingMix
extends Node
## MIKSER DUBBING — suara pemain/tim selalu menang atas SFX & musik.
##
## Semua SFX dan musik game memutar langsung ke bus "Master", jadi dubbing
## tidak punya "bus sendiri" yang bisa dibesarkan tanpa ikut menaikkan yang lain.
## Triknya: selagi ADA dubbing yang bersuara,
##   - Master diturunkan TURUN_DB  -> SFX & musik mengecil (ducking),
##   - bus "Dubbing" (dibuat otomatis) dinaikkan TURUN_DB lagi + NAIK_DB,
##     jadi dubbing tetap di level aslinya (ditambah sedikit) sementara yang
##     lain mengecil. Begitu suaranya selesai, semuanya kembali mulus.
## Bus Dubbing punya limiter supaya tambahan volume tidak membuat suara pecah.
##
## Pasang SATU baris saat membuat pemutar dubbing:
##     DubbingMix.pasang(pemutar)        # AudioStreamPlayer
## Selebihnya otomatis: node ini memantau `pemutar.playing`, jadi tidak perlu
## dipanggil tiap baris. Aman dipakai banyak kotak dialog sekaligus.
##
## Tidak mengubah file lain; kalau bus Master sedang dibisukan (mis. adegan
## sunyi 1,5 detik), mute itu tidak disentuh.

const NAMA_BUS := &"Dubbing"
## Seberapa jauh SFX & musik diturunkan selama dubbing bersuara (dB).
const TURUN_DB := 9.0
## Tambahan volume dubbing di atas level aslinya (dB).
const NAIK_DB := 3.0
## Lama transisi turun (cepat, supaya kata pertama langsung terdengar) dan naik lagi.
const LAMA_TURUN := 0.12
const LAMA_NAIK := 0.45
## Batas puncak limiter bus Dubbing (dB).
const LANGIT_LANGIT_DB := -1.5

## Jumlah pemutar yang sedang bersuara.
static var _pemakai := 0
## 0 = normal, 1 = SFX & musik diturunkan penuh.
static var _tingkat := 0.0
## Volume Master sebelum diturunkan (dipulihkan persis saat selesai).
static var _master_dasar := 0.0
static var _frame_lalu := -1
static var _ms_lalu := 0

var pemutar: AudioStreamPlayer
var _sedang := false


## Arahkan `p` ke bus Dubbing dan pasang pemantaunya.
static func pasang(p: AudioStreamPlayer) -> void:
	_siapkan_bus()
	p.bus = NAMA_BUS
	var m := DubbingMix.new()
	m.name = "DubbingMix"
	m.pemutar = p
	m.process_mode = Node.PROCESS_MODE_ALWAYS   # tetap jalan saat arena dijeda
	p.add_child(m)


## Buat bus "Dubbing" (sekali): penguat -> limiter -> penguat penyeimbang ducking.
static func _siapkan_bus() -> void:
	if AudioServer.get_bus_index(NAMA_BUS) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, NAMA_BUS)
	AudioServer.set_bus_send(i, &"Master")
	var depan := AudioEffectAmplify.new()
	depan.volume_db = NAIK_DB
	AudioServer.add_bus_effect(i, depan)
	var batas := AudioEffectHardLimiter.new()
	batas.ceiling_db = LANGIT_LANGIT_DB
	AudioServer.add_bus_effect(i, batas)
	var seimbang := AudioEffectAmplify.new()
	seimbang.volume_db = 0.0
	AudioServer.add_bus_effect(i, seimbang)


func _process(_delta: float) -> void:
	var bersuara := is_instance_valid(pemutar) and pemutar.playing
	if bersuara != _sedang:
		_sedang = bersuara
		_pemakai += 1 if bersuara else -1
		_pemakai = maxi(_pemakai, 0)
	_geser()


func _exit_tree() -> void:
	# Kotak dialog dibuang di tengah suara: lepaskan bagiannya. Node ini sebentar
	# lagi hilang dan tidak bisa menggeser volume lagi, jadi kalau tidak ada yang
	# bersuara, pemulihan dikerjakan tween milik SceneTree (bukan milik node ini).
	if _sedang:
		_sedang = false
		_pemakai = maxi(_pemakai - 1, 0)
	if _pemakai > 0 or _tingkat <= 0.0:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var master := AudioServer.get_bus_index(&"Master")
	var t := tree.create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.set_ignore_time_scale(true)
	t.tween_method(func(v: float) -> void:
		if _pemakai > 0:
			return   # dubbing lain mulai bicara: biarkan pemantaunya yang mengatur
		_tingkat = v
		_terapkan(master), _tingkat, 0.0, LAMA_NAIK * _tingkat)


## Majukan tingkat ducking ke targetnya, SEKALI per frame (banyak pemantau
## boleh memanggil ini). Memakai waktu nyata, jadi slow-motion tidak melambatkannya.
static func _geser() -> void:
	var frame := Engine.get_process_frames()
	if frame == _frame_lalu:
		return
	_frame_lalu = frame
	var sekarang := Time.get_ticks_msec()
	var dt := clampf(float(sekarang - _ms_lalu) / 1000.0, 0.0, 0.1)
	_ms_lalu = sekarang

	var target := 1.0 if _pemakai > 0 else 0.0
	if is_equal_approx(_tingkat, target):
		return
	var master := AudioServer.get_bus_index(&"Master")
	if _tingkat <= 0.0 and target > 0.0:
		_master_dasar = AudioServer.get_bus_volume_db(master)
	var lama := LAMA_TURUN if target > _tingkat else LAMA_NAIK
	_tingkat = move_toward(_tingkat, target, dt / lama)
	_terapkan(master)


static func _terapkan(master: int) -> void:
	var turun := TURUN_DB * _tingkat
	AudioServer.set_bus_volume_db(master, _master_dasar - turun)
	var bus := AudioServer.get_bus_index(NAMA_BUS)
	if bus >= 0:
		# Efek ke-3 (indeks 2) = penguat penyeimbang: menutup turunnya Master.
		var seimbang := AudioServer.get_bus_effect(bus, 2) as AudioEffectAmplify
		if seimbang != null:
			seimbang.volume_db = turun
	if _tingkat <= 0.0:
		AudioServer.set_bus_volume_db(master, _master_dasar)
