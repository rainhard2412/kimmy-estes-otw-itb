extends Node
## Efek glitch berulang di latar main menu.
##
## Siklus (terus berulang):
##   1. latar normal selama IDLE_MIN..IDLE_MAX detik
##   2. glitch + suara glitch -> berubah jadi gambar pixel
##   3. gambar pixel tampil selama PIXEL_HOLD detik
##   4. glitch + suara glitch -> kembali ke latar normal
##
## Gambar pixel dipasang sebagai anak dari node latar, jadi ikut zoom / miring /
## parallax latar. Suara glitch dibuat lewat kode (tidak butuh file audio).

const PIXEL_TEXTURE := "res://asset/bacground pixel.jpeg"

const IDLE_MIN := 5.0
const IDLE_MAX := 8.0
const PIXEL_HOLD := 3.5
const BURST_TIME := 0.6
const BURST_STEP := 0.05
const SFX_DB := -7.0
const SFX_VARIANTS := 3
const SFX_RATE := 22050

const SHADER_CODE := """
shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// Blok lebar yang bergeser ke samping.
	float band = floor(uv.y * 22.0);
	float on = step(1.0 - intensity * 0.55, hash(vec2(band, seed)));
	float shift = (hash(vec2(band, seed + 7.0)) - 0.5) * 0.3 * intensity * on;
	// Sobekan tipis.
	float tear = floor(uv.y * 110.0);
	float on2 = step(1.0 - intensity * 0.22, hash(vec2(tear, seed + 3.0)));
	shift += (hash(vec2(tear, seed + 9.0)) - 0.5) * 0.5 * intensity * on2;
	uv.x = fract(uv.x + shift);

	// Pemisahan kanal warna.
	float split = intensity * 0.025;
	vec4 c;
	c.r = texture(TEXTURE, vec2(fract(uv.x + split), uv.y)).r;
	c.g = texture(TEXTURE, uv).g;
	c.b = texture(TEXTURE, vec2(fract(uv.x - split), uv.y)).b;
	c.a = 1.0;
	// Garis scan + bintik terang acak.
	c.rgb *= 1.0 - 0.18 * intensity * step(0.5, fract(UV.y * 180.0));
	c.rgb += vec3(step(0.995, hash(floor(UV * vec2(160.0, 90.0)) + seed))) * intensity * 0.6;
	COLOR = c;
}
"""

var _bg: TextureRect
var _pixel: TextureRect
var _mat: ShaderMaterial
var _sfx: AudioStreamPlayer
var _sounds: Array[AudioStreamWAV] = []
var _running := false
var _showing_pixel := false


## `bg` = TextureRect latar menu. Mengembalikan false kalau gambar pixel tidak ada.
func setup(bg: TextureRect) -> bool:
	if not ResourceLoader.exists(PIXEL_TEXTURE):
		return false
	var tex := load(PIXEL_TEXTURE) as Texture2D
	if tex == null:
		return false
	_bg = bg

	_pixel = TextureRect.new()
	_pixel.name = "PixelBackground"
	_pixel.texture = tex
	_pixel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pixel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pixel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pixel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pixel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Pakai shader latar induk, jadi glitch menimpa gambar normal & pixel sekaligus.
	_pixel.use_parent_material = true
	_pixel.hide()
	_bg.add_child(_pixel)

	var sh := Shader.new()
	sh.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh

	for i in SFX_VARIANTS:
		_sounds.append(_make_glitch_sound(1000 + i * 77))
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "GlitchSfx"
	_sfx.volume_db = SFX_DB
	_sfx.max_polyphony = 2
	add_child(_sfx)
	return true


func start() -> void:
	if _running or _bg == null:
		return
	_running = true
	_loop()


## Hentikan siklus dan kembalikan latar ke normal (dipakai saat pesawat meluncur).
func stop() -> void:
	_running = false
	_set_glitch(0.0)
	if _pixel != null:
		_pixel.hide()
	_showing_pixel = false


func _loop() -> void:
	while _running:
		await get_tree().create_timer(randf_range(IDLE_MIN, IDLE_MAX)).timeout
		if not _running:
			return
		await _burst(true)
		if not _running:
			return
		await get_tree().create_timer(PIXEL_HOLD).timeout
		if not _running:
			return
		await _burst(false)


## Satu ledakan glitch. Di tengahnya gambar berganti ke pixel (`to_pixel`) atau
## kembali ke normal; menjelang akhir gambar sempat berkedip antara keduanya.
func _burst(to_pixel: bool) -> void:
	_sfx.stream = _sounds.pick_random()
	_sfx.play()
	var steps := int(BURST_TIME / BURST_STEP)
	for i in steps:
		if not _running:
			return
		var f := float(i) / float(steps)
		# Kuat di tengah, mereda di akhir.
		var power := clampf(sin(f * PI) * 1.15, 0.25, 1.0)
		_set_glitch(power * randf_range(0.65, 1.0))
		if f < 0.4:
			_showing_pixel = not to_pixel
		elif f < 0.75:
			# Kedip antara dua gambar sebelum menetap.
			_showing_pixel = randf() < 0.5
		else:
			_showing_pixel = to_pixel
		_pixel.visible = _showing_pixel
		await get_tree().create_timer(BURST_STEP).timeout
	_showing_pixel = to_pixel
	_pixel.visible = to_pixel
	_set_glitch(0.0)


func _set_glitch(intensity: float) -> void:
	if _bg == null:
		return
	if intensity <= 0.0:
		_bg.material = null
		return
	_bg.material = _mat
	_mat.set_shader_parameter("intensity", intensity)
	_mat.set_shader_parameter("seed", float(randi() % 1000))


# ------------------------------------------------------------------ suara

## Suara glitch sintetis: potongan derau ber-bitcrush, nada kotak acak, jeda, dan
## pengulangan cepat (stutter), dengan envelope menurun.
func _make_glitch_sound(seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var total := int(SFX_RATE * BURST_TIME)
	var data := PackedFloat32Array()
	data.resize(total)

	var pos := 0
	while pos < total:
		var seg := mini(rng.randi_range(int(SFX_RATE * 0.012), int(SFX_RATE * 0.07)), total - pos)
		var kind := rng.randi_range(0, 4)
		var amp := rng.randf_range(0.45, 1.0)
		match kind:
			0, 1:
				# Derau tertahan (sample & hold) = bitcrush kasar.
				var hold := rng.randi_range(2, 14)
				var v := 0.0
				for i in seg:
					if i % hold == 0:
						v = rng.randf_range(-1.0, 1.0)
					data[pos + i] = v * amp
			2:
				# Nada kotak dengan nada acak.
				var freq := rng.randf_range(90.0, 2200.0)
				var period := maxf(2.0, SFX_RATE / freq)
				for i in seg:
					data[pos + i] = (1.0 if fmod(float(i), period) < period * 0.5 else -1.0) * amp * 0.6
			3:
				# Jeda sunyi.
				pass
			4:
				# Stutter: ulangi potongan pendek dari yang sudah ada.
				var loop_len := rng.randi_range(40, 220)
				if pos > loop_len:
					for i in seg:
						data[pos + i] = data[pos - loop_len + (i % loop_len)] * 0.9
		pos += seg

	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in total:
		var f := float(i) / float(total)
		var env := pow(1.0 - f, 0.8) * minf(1.0, f * 60.0)
		bytes.encode_s16(i * 2, int(clampf(data[i] * env, -1.0, 1.0) * 30000.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SFX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
