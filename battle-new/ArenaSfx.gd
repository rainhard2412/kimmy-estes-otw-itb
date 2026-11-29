class_name ArenaSfx
extends Node
## Semua bunyi arena dibangkitkan lewat kode (AudioStreamWAV), mengikuti cara
## yang sudah dipakai ui/IntroSfx.gd. Tidak ada file audio baru — sesuai aturan
## lomba. Kalau nanti ada bunyi asli, tinggal ganti isi fungsi-fungsi di sini.
##
## Pakai:
##     var sfx := ArenaSfx.new()
##     add_child(sfx)
##     sfx.hit()         sfx.drum_perfect()      sfx.ult()
##
## Bunyi dibuat sekali di _ready lalu dipakai ulang (membangkitkan WAV tiap
## tembakan akan bikin patah-patah).

const RATE := 22050
## Berapa pemutar audio disiapkan. Bunyi ke-9 yang bersamaan akan menimpa yang tertua.
const VOICES := 10

var volume_db := -6.0

var _bank := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)
	_bank = {
		"shot": _shot(),
		"hit": _hit(),
		"slash": _slash(),
		"guard": _guard(),
		"hurt": _hurt(),
		"dash": _dash(),
		"death": _death(),
		"spawn": _spawn(),
		"ult": _ult(),
		"tick": _tick(),
		"drum_perfect": _drum(880.0, 0.16, 0.9),
		"drum_good": _drum(560.0, 0.14, 0.6),
		"drum_miss": _drum_miss(),
		"wave": _wave_horn(),
		"win": _win(),
		"lose": _lose(),
	}


# ------------------------------------------------------------------ pemakaian

func play(name: String, pitch := 1.0, volume_offset := 0.0) -> void:
	var stream: Variant = _bank.get(name)
	if not (stream is AudioStream) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = volume_db + volume_offset
	p.play()


func shot() -> void: play("shot", randf_range(0.94, 1.08))
func hit() -> void: play("hit", randf_range(0.92, 1.1))
func slash() -> void: play("slash", randf_range(0.95, 1.06))
func guard() -> void: play("guard", randf_range(0.95, 1.05))
func hurt() -> void: play("hurt", randf_range(0.95, 1.05))
func dash() -> void: play("dash", randf_range(0.97, 1.05), -3.0)
func death() -> void: play("death", randf_range(0.9, 1.1))
func spawn() -> void: play("spawn", randf_range(0.95, 1.08), -4.0)
func ult() -> void: play("ult")
func tick() -> void: play("tick", 1.0, -12.0)
func drum_perfect() -> void: play("drum_perfect")
func drum_good() -> void: play("drum_good", 1.0, -2.0)
func drum_miss() -> void: play("drum_miss", 1.0, -4.0)
func wave_start() -> void: play("wave")
func win() -> void: play("win")
func lose() -> void: play("lose")


# ------------------------------------------------------------------ pembangkit

static func _to_wav(s: PackedFloat32Array, peak := 0.8) -> AudioStreamWAV:
	var m := 0.0001
	for v in s:
		m = maxf(m, absf(v))
	var g := peak / m
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size():
		b.encode_s16(i * 2, int(clampf(s[i] * g, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = b
	return w


static func _buf(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(int(dur * RATE), 1))
	return out


## Tembakan: desis pendek naik nada.
static func _shot() -> AudioStreamWAV:
	var out := _buf(0.1)
	var ph := 0.0
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * lerpf(420.0, 900.0, t / 0.1) / RATE
		var noise := randf_range(-1.0, 1.0) * 0.4
		out[i] = (sin(ph) * 0.6 + noise) * exp(-t * 42.0)
	return _to_wav(out, 0.55)


## Tumbukan: dentum rendah + klik tajam.
static func _hit() -> AudioStreamWAV:
	var out := _buf(0.14)
	var ph := 0.0
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * 150.0 * (1.0 + 3.0 * exp(-t * 60.0)) / RATE
		var click := randf_range(-1.0, 1.0) * exp(-t * 180.0)
		out[i] = sin(ph) * exp(-t * 28.0) + click * 0.5
	return _to_wav(out, 0.7)


## Tebasan: desis melengkung (sapuan).
static func _slash() -> AudioStreamWAV:
	var out := _buf(0.22)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var cut := lerpf(0.05, 0.5, minf(t / 0.08, 1.0))
		lp += (randf_range(-1.0, 1.0) - lp) * cut
		var env := minf(t / 0.02, 1.0) * exp(-t * 16.0)
		out[i] = lp * env * 1.4
	return _to_wav(out, 0.6)


## Tertahan: logam berdenting.
static func _guard() -> AudioStreamWAV:
	var out := _buf(0.2)
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for f in [1180.0, 1760.0, 2630.0]:
			v += sin(TAU * f * t) / 3.0
		out[i] = v * exp(-t * 20.0)
	return _to_wav(out, 0.5)


## Bara kena: dentum rendah pecah.
static func _hurt() -> AudioStreamWAV:
	var out := _buf(0.26)
	var ph := 0.0
	var lp := 0.0
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * 110.0 * (1.0 + 1.6 * exp(-t * 30.0)) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * 0.25
		out[i] = (sin(ph) * 0.8 + lp * 0.5) * exp(-t * 14.0)
	return _to_wav(out, 0.75)


## Dash: desis cepat turun nada.
static func _dash() -> AudioStreamWAV:
	var out := _buf(0.16)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * lerpf(0.5, 0.08, t / 0.16)
		out[i] = lp * exp(-t * 20.0) * 1.3
	return _to_wav(out, 0.45)


## Musuh pecah: dentum + desis turun.
static func _death() -> AudioStreamWAV:
	var out := _buf(0.4)
	var ph := 0.0
	var lp := 0.0
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * lerpf(220.0, 60.0, minf(t / 0.3, 1.0)) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * 0.3
		out[i] = (sin(ph) * 0.7 + lp * 0.6) * exp(-t * 9.0)
	return _to_wav(out, 0.7)


## Musuh muncul: nada naik berdengung.
static func _spawn() -> AudioStreamWAV:
	var out := _buf(0.35)
	for i in out.size():
		var t := float(i) / RATE
		var f := lerpf(120.0, 520.0, ease(minf(t / 0.3, 1.0), 0.6))
		out[i] = (sin(TAU * f * t) * 0.6 + sin(TAU * f * 1.5 * t) * 0.3) \
			* minf(t / 0.05, 1.0) * exp(-t * 7.0)
	return _to_wav(out, 0.5)


## Ultimate: dentuman besar + ekor panjang.
static func _ult() -> AudioStreamWAV:
	var out := _buf(0.9)
	var ph := 0.0
	var lp := 0.0
	var lp2 := 0.0
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * 70.0 * (1.0 + 4.0 * exp(-t * 18.0)) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * 0.35
		lp2 += (lp - lp2) * 0.35
		var body := sin(ph) * exp(-t * 4.5)
		var boom := lp2 * exp(-t * 7.0) * 1.2
		out[i] = body + boom + sin(TAU * 35.0 * t) * exp(-t * 3.0) * 0.5
	return _to_wav(out, 0.95)


## Metronom: klik sangat pendek.
static func _tick() -> AudioStreamWAV:
	var out := _buf(0.03)
	for i in out.size():
		var t := float(i) / RATE
		out[i] = sin(TAU * 1500.0 * t) * exp(-t * 300.0)
	return _to_wav(out, 0.3)


## Drum: nada bulat (frekuensi beda untuk PERFECT / GOOD).
static func _drum(freq: float, dur: float, peak: float) -> AudioStreamWAV:
	var out := _buf(dur)
	var ph := 0.0
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * freq * (1.0 + 0.5 * exp(-t * 70.0)) / RATE
		out[i] = (sin(ph) + sin(ph * 2.01) * 0.3) * exp(-t * 24.0)
	return _to_wav(out, peak)


## Drum salah: bunyi tumpul rendah.
static func _drum_miss() -> AudioStreamWAV:
	var out := _buf(0.14)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * 0.12
		out[i] = (sin(TAU * 150.0 * t) * 0.5 + lp * 0.7) * exp(-t * 26.0)
	return _to_wav(out, 0.45)


## Gelombang baru: dua nada naik seperti terompet peringatan.
static func _wave_horn() -> AudioStreamWAV:
	var out := _buf(0.7)
	for i in out.size():
		var t := float(i) / RATE
		var f := 196.0 if t < 0.3 else 262.0
		var local := t if t < 0.3 else t - 0.3
		var env := minf(local / 0.02, 1.0) * exp(-local * 5.0)
		out[i] = (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.25
			+ sin(TAU * f * 3.0 * t) * 0.12) * env
	return _to_wav(out, 0.65)


## Menang: arpeggio naik.
static func _win() -> AudioStreamWAV:
	var out := _buf(1.0)
	var notes := [392.0, 494.0, 587.0, 784.0]
	for i in out.size():
		var t := float(i) / RATE
		var idx := clampi(int(t / 0.17), 0, notes.size() - 1)
		var local := t - idx * 0.17
		var f: float = notes[idx]
		out[i] = (sin(TAU * f * t) * 0.7 + sin(TAU * f * 2.0 * t) * 0.2) \
			* minf(local / 0.01, 1.0) * exp(-local * 4.0)
	return _to_wav(out, 0.7)


## Kalah: nada turun berat.
static func _lose() -> AudioStreamWAV:
	var out := _buf(1.1)
	var ph := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := lerpf(220.0, 70.0, minf(t / 0.9, 1.0))
		ph += TAU * f / RATE
		out[i] = (sin(ph) * 0.8 + sin(ph * 0.5) * 0.3) * exp(-t * 2.2)
	return _to_wav(out, 0.7)
