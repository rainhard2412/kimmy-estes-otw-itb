extends Control
## Intro sebelum main menu.
##
##   1. PERINGATAN — disclaimer cerita fiktif (+ peringatan cahaya berkedip)
##   2. STUDIO     — "TEAM" + nama studio "KIMMY ESTES"
##   3. CAT        — latar putih, cat warna-warni tumpah ke mana-mana
##   4. CAT HITAM  — tiba-tiba cipratan cat hitam menelan seluruh layar
##   5. -> MainMenuAwal.tscn (judul muncul dulu di layar hitam, lalu sisanya)
##
## Klik / tekan tombol apa saja untuk mempercepat bagian yang sedang tampil.

const MAIN_MENU := "res://MainMenuAwal.tscn"

const PAINT_COLORS := [
	Color("ff3b5c"), Color("ffb800"), Color("2ec4ff"), Color("7bdc3a"),
	Color("a64dff"), Color("ff6a1f"), Color("ff4fd8"), Color("00d6a3"),
	Color("ffe14d"), Color("3a5bff"),
]

## Fase yang sedang berjalan (dipakai juga oleh scene uji).
var phase := ""

var _skip := false
var _can_skip := false
var _done := false

var _white: ColorRect
var _paint: IntroPaint
var _fade: ColorRect

var _sfx_splats: Array[AudioStream] = []
var _sfx_black: AudioStream
var _sfx_whoosh: AudioStream
var _sfx_chime: AudioStream
var _players: Array[AudioStreamPlayer] = []

var _warn_box: VBoxContainer
var _studio_box: VBoxContainer
var _skip_hint: Label

var _shake := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	await get_tree().process_frame
	_run()


# ------------------------------------------------------------------ build

func _full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _label(text: String, font_size: int, color := Color.WHITE, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


## Poppins dengan jarak antarhuruf opsional (untuk judul yang lebih berwibawa).
## Dimuat langsung dari asset/Font/Poppins/, bukan lewat Bab1Font: Bab1Font
## sekarang meneruskan ke font dialog (Inter), sedangkan peringatan dan nama
## studio memang harus tetap Poppins.
## null kalau file fontnya belum ada — label jatuh ke font bawaan.
const POPPINS_FILE := {
	"regular": "res://asset/Font/Poppins/Poppins-Regular.ttf",
	"medium": "res://asset/Font/Poppins/Poppins-Medium.ttf",
	"bold": "res://asset/Font/Poppins/Poppins-Bold.ttf",
}


func _poppins(berat := "regular", spacing := 0) -> Font:
	var path: String = POPPINS_FILE.get(berat, POPPINS_FILE["regular"])
	if not ResourceLoader.exists(path):
		return null
	var f := load(path) as Font
	if f == null or spacing == 0:
		return f
	var fv := FontVariation.new()
	fv.base_font = f
	fv.spacing_glyph = spacing
	return fv


func _centered_box(sep: int, margin := 28.0) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", sep)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = margin
	box.offset_right = -margin
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.modulate.a = 0.0
	add_child(box)
	return box


func _build() -> void:
	var bg := _full_rect(ColorRect.new()) as ColorRect
	bg.color = Color.BLACK

	_white = _full_rect(ColorRect.new()) as ColorRect
	_white.color = Color(0.97, 0.96, 0.94)
	_white.modulate.a = 0.0

	_paint = _full_rect(IntroPaint.new()) as IntroPaint

	# Suara dari file (asset/SFX/intro). File belum ada = bunyinya dilewati.
	_sfx_splats.append(IntroSfx.splat())
	_sfx_black = IntroSfx.black_hit()
	_sfx_whoosh = IntroSfx.whoosh()
	_sfx_chime = IntroSfx.chime()
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	# --- 1. Peringatan
	# Poppins: judul tebal berjarak, isi medium, catatan epilepsi regular redup.
	# Sedikit di atas tengah: petunjuk "klik untuk lanjut" mengisi bagian bawah,
	# jadi blok yang pas di tengah justru terlihat turun.
	_warn_box = _centered_box(9, 40.0)
	_warn_box.offset_bottom = -14
	_warn_box.add_child(_label("PERINGATAN", 13, Color(1.0, 0.78, 0.3),
		_poppins("bold", 3)))
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(54, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.color = Color(1, 0.82, 0.4, 0.4)
	_warn_box.add_child(line)
	var fiksi := _label(
		"Game ini adalah karya fiksi. Seluruh tokoh, nama, tempat, organisasi, "
		+ "dan peristiwa di dalamnya hanyalah rekaan semata. Kesamaan dengan "
		+ "orang, tempat, atau kejadian nyata hanyalah kebetulan belaka.",
		7, Color(0.9, 0.9, 0.94), _poppins("medium"))
	# Rata kanan-kiri (justify): tepi kiri & kanan blok lurus, lebih rapi.
	fiksi.horizontal_alignment = HORIZONTAL_ALIGNMENT_FILL
	# Poppins sudah punya jarak baris lega; dirapatkan agar paragraf menyatu.
	fiksi.add_theme_constant_override("line_spacing", -1)
	_warn_box.add_child(fiksi)
	# Catatan epilepsi berdiri agak jauh dari paragraf utama: nadanya berbeda
	# (informasi kesehatan, bukan disclaimer cerita).
	var jeda := Control.new()
	jeda.custom_minimum_size = Vector2(0, 7)
	jeda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warn_box.add_child(jeda)
	var epilepsi := _label(
		"Game ini mengandung cahaya berkedip yang dapat memicu reaksi "
		+ "bagi pemain dengan epilepsi fotosensitif.",
		6, Color(0.62, 0.62, 0.68), _poppins("regular"))
	epilepsi.horizontal_alignment = HORIZONTAL_ALIGNMENT_FILL
	epilepsi.add_theme_constant_override("line_spacing", -1)
	_warn_box.add_child(epilepsi)

	# --- 2. Studio: "TEAM" kecil di atas, lalu nama KIMMY ESTES.
	_studio_box = _centered_box(2)
	_studio_box.add_child(_label("TEAM", 8, Color(0.62, 0.62, 0.7),
		_poppins("medium", 6)))
	_studio_box.add_child(_label("KIMMY ESTES", 18, Color.WHITE,
		_poppins("bold", 4)))

	_fade = _full_rect(ColorRect.new()) as ColorRect
	_fade.color = Color(0, 0, 0, 0)

	_skip_hint = _label("Klik / tekan tombol apa saja untuk lanjut", 5,
		Color(1, 1, 1, 0.38), _poppins("regular"))
	_skip_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_skip_hint.offset_top = -12
	_skip_hint.offset_bottom = -3
	_skip_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_hint.modulate.a = 0.0
	add_child(_skip_hint)


# ------------------------------------------------------------------ helpers

func _tw() -> Tween:
	return create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Tunggu `sec` detik, atau berhenti lebih awal kalau pemain menekan tombol.
func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()


## Mainkan suara di player yang sedang kosong.
func _play(stream: AudioStream, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	if stream == null:
		return null
	var p: AudioStreamPlayer = _players[0]
	for cand in _players:
		if not cand.playing:
			p = cand
			break
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()
	return p


func _segment_start() -> void:
	_skip = false
	_can_skip = false


func _fade_node(node: CanvasItem, to: float, dur: float) -> void:
	var t := _tw()
	t.tween_property(node, "modulate:a", to, dur)
	await t.finished


# ------------------------------------------------------------------ sequence

func _run() -> void:
	await _play_warning()
	await _play_studio()
	await _play_paint()
	await _play_black_paint()
	_done = true
	get_tree().change_scene_to_file(MAIN_MENU)


func _play_warning() -> void:
	_segment_start()
	await _fade_node(_warn_box, 1.0, 0.8)
	_can_skip = true
	_fade_node(_skip_hint, 1.0, 0.6)
	await _wait(4.5)
	_fade_node(_skip_hint, 0.0, 0.3)
	await _fade_node(_warn_box, 0.0, 0.25 if _skip else 0.7)
	_skip = false
	await _wait(0.3)


func _play_studio() -> void:
	_segment_start()
	# Hanya fade + geser pelan. Tidak ada efek ketik / skala pada teks,
	# karena dua hal itu yang membuat huruf terlihat patah-patah.
	_studio_box.position.y = 4.0
	_play(_sfx_chime, -6.0)
	var t := create_tween().set_parallel()
	t.tween_property(_studio_box, "modulate:a", 1.0, 1.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_studio_box, "position:y", 0.0, 1.6) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_can_skip = true
	await _wait(3.0)
	t.kill()
	await _fade_node(_studio_box, 0.0, 0.25 if _skip else 0.7)
	_skip = false
	await _wait(0.2)


func _rand_point(margin := 0.0) -> Vector2:
	return Vector2(randf_range(-margin, size.x + margin), randf_range(-margin, size.y + margin))


func _play_paint() -> void:
	_segment_start()
	# Latar putih muncul.
	_play(_sfx_whoosh, -4.0)
	await _fade_node(_white, 1.0, 0.4)
	_can_skip = true

	# Cat warna-warni tumpah cepat, makin lama makin rapat & makin besar.
	var colors := PAINT_COLORS.duplicate()
	colors.shuffle()
	phase = "paint"
	var count := 18
	for i in count:
		if _skip:
			break
		var k := float(i) / count
		var radius := lerpf(22.0, 52.0, k) * randf_range(0.8, 1.2)
		_paint.add_splat(_rand_point(10.0), radius, colors[i % colors.size()],
			randf_range(0.25, 0.35))
		_play(_sfx_splats[i % _sfx_splats.size()], lerpf(-8.0, -3.0, k),
			randf_range(0.85, 1.2))
		_shake = maxf(_shake, 0.6 + k)
		await _wait(lerpf(0.2, 0.05, k))
	phase = "paint_full"
	await _wait(0.3)


func _play_black_paint() -> void:
	_segment_start()
	# Hening sebentar ... lalu TIBA-TIBA cat hitam.
	await get_tree().create_timer(0.25).timeout
	var c := size * Vector2(randf_range(0.42, 0.58), randf_range(0.42, 0.58))
	var cover := size.length() * 0.8
	_play(_sfx_black, 0.0)
	_play(_sfx_splats[0], -2.0, 0.6)
	# Hantaman pertama: cipratan hitam yang langsung terlihat ...
	_paint.add_splat(c, 34.0, Color.BLACK, 0.15, true)
	# ... lalu catnya menjalar menelan seluruh layar.
	_paint.add_splat(c, cover, Color.BLACK, 0.9, false, 0.8, true)
	for i in 5:
		_paint.add_splat(_rand_point(), randf_range(10.0, 24.0), Color.BLACK, 0.18, true)
	_shake = 3.0
	phase = "black"

	# Tunggu cat hitam menutup layar, lalu pastikan hitam total.
	await get_tree().create_timer(1.1).timeout
	_fade.color.a = 1.0
	await get_tree().create_timer(0.5).timeout


# ------------------------------------------------------------------ frame / input

func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 6.0)
	if _shake > 0.01:
		_paint.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	elif _paint.position != Vector2.ZERO:
		_paint.position = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if _done or not _can_skip:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_skip = true
		_can_skip = false
		get_viewport().set_input_as_handled()
