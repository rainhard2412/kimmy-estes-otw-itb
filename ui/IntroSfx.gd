class_name IntroSfx
extends RefCounted
## Efek suara intro yang dibuat lewat kode (tidak butuh file audio).
## Semua fungsi mengembalikan AudioStreamWAV mono 16-bit.

const RATE := 22050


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
	out.resize(int(dur * RATE))
	return out


## Bunyi "splat" cat basah: hentakan rendah + desis basah + tetesan kecil.
static func splat(seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := _buf(0.45)
	var f0 := rng.randf_range(85.0, 140.0)
	var drops: Array = []
	for i in rng.randi_range(2, 4):
		drops.append([rng.randf_range(0.07, 0.32), rng.randf_range(700.0, 1500.0)])
	var lp := 0.0
	var lp2 := 0.0
	var ph := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var cut := lerpf(0.6, 0.07, minf(t / 0.12, 1.0))
		lp += (rng.randf_range(-1.0, 1.0) - lp) * cut
		lp2 += (lp - lp2) * cut
		var body := lp2 * minf(t / 0.003, 1.0) * exp(-t * 16.0) * 2.2
		ph += TAU * f0 * (1.0 + 2.5 * exp(-t * 45.0)) / RATE
		var thump := sin(ph) * exp(-t * 20.0)
		var v := body + thump
		for d in drops:
			var dt: float = t - d[0]
			if dt > 0.0 and dt < 0.05:
				v += sin(TAU * d[1] * dt * (1.0 + dt * 25.0)) * exp(-dt * 90.0) * 0.25
		out[i] = v
	return _to_wav(out, 0.8)


## Hantaman cat hitam: dentuman berat yang dalam.
static func black_hit() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var out := _buf(1.6)
	var lp := 0.0
	var lp2 := 0.0
	var ph := 0.0
	var ph2 := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var cut := lerpf(0.5, 0.03, minf(t / 0.25, 1.0))
		lp += (rng.randf_range(-1.0, 1.0) - lp) * cut
		lp2 += (lp - lp2) * cut
		var body := lp2 * minf(t / 0.002, 1.0) * exp(-t * 5.0) * 3.0
		ph += TAU * 48.0 * (1.0 + 3.0 * exp(-t * 18.0)) / RATE
		ph2 += TAU * 31.0 / RATE
		var boom := sin(ph) * exp(-t * 3.2) + sin(ph2) * exp(-t * 2.0) * 0.5
		out[i] = body + boom
	return _to_wav(out, 0.95)


## Desir naik saat layar menjadi putih.
static func whoosh() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var dur := 0.55
	var out := _buf(dur)
	var lp := 0.0
	var lp2 := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var cut := lerpf(0.02, 0.35, t / dur)
		lp += (rng.randf_range(-1.0, 1.0) - lp) * cut
		lp2 += (lp - lp2) * cut
		out[i] = lp2 * sin(PI * t / dur)
	return _to_wav(out, 0.45)


## Denting lembut untuk logo studio.
static func chime() -> AudioStreamWAV:
	var dur := 2.4
	var out := _buf(dur)
	var freqs := [261.63, 392.0, 523.25, 659.25]
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in freqs.size():
			var f: float = freqs[k]
			v += sin(TAU * f * t) * exp(-t * (1.2 + k * 0.6)) / (1.0 + k * 0.7)
		out[i] = v * minf(t / 0.01, 1.0)
	return _to_wav(out, 0.4)
