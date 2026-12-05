class_name GBossSfx
extends ArenaSfx
## SFX bos 1 dari FILE (CC0, lihat audio/ASSETMUSIC.md), bukan sintetis.
## Turunan ArenaSfx, jadi bunyi Bara (tembak, kena, dash, dst) tetap sama.
##
## Pakai dari mana saja (aman walau arena bukan arena bos / file tidak ada):
##     GBossSfx.cue(arena, "f1_pedang_tebas")
##     GBossSfx.cue(arena, "f2_peluru_spiral", 1.0, -4.0)   # pitch, volume (dB)
## Nama = nama file di audio/sfx/fase1|fase2 tanpa ".ogg".
##
## RESEP: beberapa bunyi (pukulan berat, transformasi) adalah TUMPUKAN beberapa
## file CC0 yang diputar bersamaan dengan jeda/pitch beda saat game jalan.
## Tidak ada file audio baru yang dibuat; file aslinya tidak diubah.
## Satu lapis = [kunci, jeda_dtk, pitch, volume_dB, batas_panjang_dtk(0 = penuh)]
## Kunci "base" = file bunyi itu sendiri; selain itu = file di audio/sfx/shared/.

const DIR := "res://bos1-gabungan/audio/sfx/"
const VOICES_FILE := 16
## Jeda minimum per nama bunyi (dtk): mencegah 22 balok pecah = 22 bunyi menumpuk.
const MIN_GAP := 0.045
## Batas lapisan resep yang hidup bersamaan (supaya tidak jadi bising).
const MAX_LAYERS := 30

## File bersama untuk resep (semua CC0, lihat ASSETMUSIC.md bagian "Bunyi berat").
const SHARED := {
	"dum_1": "dum_1.wav",
	"dum_2": "dum_2.wav",
	"gemuruh": "gemuruh.ogg",
	"raung": "raung_monster.wav",
	"geram_1": "iblis_geram_1.wav",
	"geram_4": "iblis_geram_4.wav",
	"tawa": "iblis_tawa.wav",
	"batu": "batu_pecah.ogg",
	"kaca": "kaca_pecah.ogg",
}

## "dum, dum, dengung, dum": pukulan berat bos.
const HEAVY := [
	["base", 0.00, 1.00, -2.0, 0.0],
	["dum_1", 0.00, 1.00, -1.0, 0.0],
	["dum_2", 0.15, 0.88, -3.0, 0.0],
	["gemuruh", 0.05, 1.00, -9.0, 1.1],
	["dum_1", 0.40, 0.70, -2.0, 0.0],
]
## Versi ringan untuk pukulan yang sering (hujan kotak, seruduk).
const LIGHT := [
	["base", 0.00, 1.00, -2.0, 0.0],
	["dum_2", 0.00, 1.05, -5.0, 0.0],
	["gemuruh", 0.00, 1.00, -14.0, 0.5],
]

const RECIPES := {
	# ---- pukulan berat
	"f1_kapak_hantam": HEAVY,
	"f1_bos_ultimate": HEAVY,
	"f2_hantam": HEAVY,
	"f1_tameng_seruduk": LIGHT,
	"f2_hujan_jatuh": LIGHT,
	"f1_kurungan_tutup": [
		["base", 0.00, 1.00, -2.0, 0.0],
		["dum_1", 0.00, 0.80, -3.0, 0.0],
		["gemuruh", 0.00, 1.00, -10.0, 1.3],
	],
	"f1_kapak_gelombang": [
		["base", 0.00, 1.00, -3.0, 0.0],
		["gemuruh", 0.05, 1.00, -8.0, 1.5],
	],
	"f1_anak_meledak": [
		["base", 0.00, 1.00, -2.0, 0.0],
		["dum_1", 0.00, 0.90, -3.0, 0.0],
		["gemuruh", 0.00, 1.00, -11.0, 0.8],
	],
	"f2_rudal_meledak": [
		["base", 0.00, 1.00, -2.0, 0.0],
		["dum_2", 0.00, 0.95, -7.0, 0.0],
	],
	"f1_bos_lumpuh": [
		["base", 0.00, 1.00, 0.0, 0.0],
		["dum_2", 0.00, 0.80, -3.0, 0.0],
		["gemuruh", 0.00, 1.00, -10.0, 1.0],
	],
	"f1_bos_marah_raung": [
		["base", 0.00, 1.00, -2.0, 0.0],
		["raung", 0.00, 0.90, -5.0, 2.4],
		["dum_1", 0.10, 0.70, -3.0, 0.0],
		["gemuruh", 0.00, 1.00, -10.0, 2.0],
	],
	# ---- TRANSFORMASI
	# Fase 1: X goyang -> PECAH jadi kepala + balok.
	"f1_bos_pecah": [
		["base", 0.00, 0.90, -3.0, 0.0],
		["dum_1", 0.00, 0.80, -1.0, 0.0],
		["batu", 0.04, 0.90, -4.0, 0.0],
		["kaca", 0.10, 0.85, -6.0, 0.0],
		["gemuruh", 0.00, 1.00, -8.0, 1.6],
		["dum_2", 0.45, 0.70, -2.0, 0.0],
	],
	# Fase 1 tumbang (sebelum Timira bangkit).
	"f1_bos_mati": [
		["base", 0.00, 0.95, -2.0, 0.0],
		["dum_1", 0.00, 0.70, -2.0, 0.0],
		["geram_1", 0.25, 0.80, -5.0, 1.4],
		["gemuruh", 0.00, 1.00, -8.0, 2.2],
	],
	# Fase 2: Timira bangkit dari reruntuhan (RISE 2 dtk).
	"f2_bos_bangkit": [
		["gemuruh", 0.00, 1.00, -6.0, 2.4],
		["dum_1", 0.00, 0.60, -2.0, 0.0],
		["raung", 0.35, 0.75, -3.0, 3.0],
		["dum_2", 0.90, 0.65, -2.0, 0.0],
		["base", 0.50, 0.80, -4.0, 0.0],
	],
	# Timira -> Sunya, tahap 1: PECAH (BREAK 1.1 dtk).
	"f2_transisi_pecah": [
		["base", 0.00, 0.85, -2.0, 0.0],
		["dum_1", 0.00, 0.75, 0.0, 0.0],
		["batu", 0.03, 0.80, -3.0, 0.0],
		["kaca", 0.08, 0.80, -4.0, 0.0],
		["raung", 0.12, 0.70, -3.0, 2.8],
		["gemuruh", 0.00, 1.00, -6.0, 2.6],
		["dum_2", 0.60, 0.65, -2.0, 0.0],
	],
	# Timira -> Sunya, tahap 2: BANGKIT jadi PUTIH (REBIRTH 1.4 dtk).
	"f2_transisi_bangkit_putih": [
		["dum_2", 0.00, 0.65, -1.0, 0.0],
		["base", 0.05, 0.90, -3.0, 0.0],
		["geram_4", 0.25, 0.90, -3.0, 1.8],
		["tawa", 0.55, 0.85, -5.0, 3.2],
		["gemuruh", 0.00, 1.00, -7.0, 3.0],
		["dum_1", 0.95, 0.60, -1.0, 0.0],
	],
	"f2_bos_mati": [
		["base", 0.00, 0.90, -3.0, 0.0],
		["dum_1", 0.00, 0.65, -2.0, 0.0],
		["kaca", 0.10, 0.80, -5.0, 0.0],
		["gemuruh", 0.00, 1.00, -8.0, 2.8],
	],
}

## Koreksi keras-pelan per bunyi (dB). Default 0. Ubah di sini setelah didengar.
const TRIM := {
	"f1_bos_pecah": -2.0,
	"f1_anak_meledak": -2.0,
	"f1_gasing_muter": -6.0,
	"f1_gasing_seruduk": -4.0,
	"f1_anak_muter_tik": -6.0,
	"f1_balok_pecah": -4.0,
	"f2_kotak_pecah": -8.0,
	"f2_peluru_spiral": -9.0,
	"f2_barisan_tik": -6.0,
	"f2_rudal_meluncur": -4.0,
}
const PREWARM := [
	"f1_pedang_tebas", "f1_pedang_ancang", "f1_kapak_hantam", "f1_kapak_gelombang",
	"f1_tameng_blok", "f1_tameng_seruduk", "f1_kurungan_naik", "f1_kurungan_tutup",
	"f1_bumerang_lempar", "f1_bumerang_pulang", "f1_gasing_muter", "f1_gasing_seruduk",
	"f1_anak_lahir", "f1_anak_muter_tik", "f1_anak_meluncur", "f1_anak_meledak",
	"f1_balok_pecah", "f1_bos_masuk_X", "f1_bos_pecah", "f1_bos_lumpuh",
	"f1_bos_rakit_ulang", "f1_bos_marah_raung", "f1_bos_ultimate", "f1_bos_mati",
	"f2_bos_bangkit", "f2_hantam", "f2_hujan_kumpul", "f2_hujan_jatuh",
	"f2_kotak_pecah", "f2_tongkat_ayun", "f2_barisan_tik", "f2_barisan_sapu",
	"f2_summon_panggil", "f2_kroco_lahir", "f2_kroco_banteng_seruduk", "f2_kroco_gurita",
	"f2_kroco_chimera", "f2_kurungan_putar", "f2_kurungan_tutup", "f2_peluru_spiral",
	"f2_rudal_isi", "f2_rudal_meluncur", "f2_rudal_meledak", "f2_flip_blink",
	"f2_bos_tersentak", "f2_transisi_pecah", "f2_transisi_bangkit_putih", "f2_bos_mati",
]

var _streams := {}
var _shared := {}
var _last_ms := {}
var _voices: Array[AudioStreamPlayer] = []
var _vnext := 0
var _layers := 0


func _ready() -> void:
	super._ready()
	for i in VOICES_FILE:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)
	for n in PREWARM:
		_stream(n)
	for k in SHARED:
		shared_stream(k)


## Cara pakai dari luar. `arena` boleh null / bukan arena bos: diam saja.
static func cue(arena: Object, cue_name: String, pitch := 1.0, vol := 0.0) -> void:
	if arena == null or not is_instance_valid(arena) or not arena.has_method("sfx"):
		return
	var s: Variant = arena.call("sfx")
	if s is GBossSfx:
		(s as GBossSfx).play_cue(cue_name, pitch, vol)


func play_cue(cue_name: String, pitch := 1.0, vol := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(cue_name, -100000)) < int(MIN_GAP * 1000.0):
		return
	if RECIPES.has(cue_name) and is_inside_tree():
		_last_ms[cue_name] = now
		var trim := float(TRIM.get(cue_name, 0.0)) + vol
		for layer: Array in RECIPES[cue_name]:
			_play_layer(cue_name, layer, pitch, trim)
		return
	var st := _stream(cue_name)
	if st == null or _voices.is_empty():
		return
	_last_ms[cue_name] = now
	var p := _voices[_vnext]
	_vnext = (_vnext + 1) % _voices.size()
	p.stream = st
	p.pitch_scale = clampf(pitch * randf_range(0.96, 1.04), 0.4, 2.5)
	p.volume_db = volume_db + float(TRIM.get(cue_name, 0.0)) + vol
	p.play()


func _play_layer(cue_name: String, layer: Array, pitch: float, trim: float) -> void:
	var key: String = layer[0]
	var st: AudioStream = _stream(cue_name) if key == "base" else shared_stream(key)
	if st == null or _layers >= MAX_LAYERS:
		return
	var delay: float = layer[1]
	var jitter := 1.0 if key == "gemuruh" else randf_range(0.97, 1.03)
	var pt: float = clampf(float(layer[2]) * pitch * jitter, 0.4, 2.5)
	var db: float = volume_db + float(layer[3]) + trim
	var max_len: float = layer[4]
	_layers += 1
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(_start_layer.bind(key, st, pt, db, max_len))
	else:
		_start_layer(key, st, pt, db, max_len)


func _start_layer(key: String, st: AudioStream, pt: float, db: float, max_len: float) -> void:
	if not is_inside_tree():
		_layers = maxi(_layers - 1, 0)
		return
	var p := AudioStreamPlayer.new()
	p.bus = &"Master"
	p.stream = st
	p.pitch_scale = pt
	p.volume_db = db
	add_child(p)
	# Dengung: ambil potongan acak dari rekaman panjang, bukan selalu awalnya.
	var from := 0.0
	if key == "gemuruh":
		from = randf_range(2.0, 60.0)
	if max_len > 0.0:
		# Masuk & keluar halus supaya tidak ada "klik" di potongan.
		p.volume_db = db - 30.0
		p.play(from)
		var t := p.create_tween()
		t.tween_property(p, "volume_db", db, minf(0.12, max_len * 0.3))
		t.tween_interval(maxf(max_len - 0.12 - 0.35, 0.0))
		t.tween_property(p, "volume_db", db - 40.0, 0.35)
		t.tween_callback(_end_layer.bind(p))
	else:
		p.play(from)
		p.finished.connect(_end_layer.bind(p))


func _end_layer(p: AudioStreamPlayer) -> void:
	_layers = maxi(_layers - 1, 0)
	if is_instance_valid(p):
		p.stop()
		p.queue_free()


func shared_stream(key: String) -> AudioStream:
	if _shared.has(key):
		return _shared[key]
	var path: String = DIR + "shared/" + String(SHARED.get(key, ""))
	var st: AudioStream = load(path) if SHARED.has(key) and ResourceLoader.exists(path) else null
	if st == null:
		push_warning("GBossSfx: file bersama tidak ada: " + path)
	_shared[key] = st
	return st


func _stream(cue_name: String) -> AudioStream:
	if _streams.has(cue_name):
		return _streams[cue_name]
	var folder := "fase1/" if cue_name.begins_with("f1_") else "fase2/"
	var path := DIR + folder + cue_name + ".ogg"
	var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if st == null:
		push_warning("GBossSfx: file tidak ada: " + path)
	_streams[cue_name] = st
	return st
