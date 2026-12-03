extends Node2D
## DEMO laser attack_6 (BUTUH jendela, F6). Tiga varian laser berulang:
## garis bidik tipis -> melebar (tell) -> menyala (tembak) -> surut. Angka tiap
## varian tertulis di layar; yang dipilih nanti jadi CRADLE_LASER_* di ArenaConfig.
## Opsional: --shots menyimpan PNG tiap fase ke %TEMP%/laser_demo_*.png lalu keluar.

const INTERVAL := 0.9     ## jeda antar tembakan (detik) = CRADLE_LASER_INTERVAL
const TELL_TIME := 0.25   ## lama melebar sebelum tembak = CRADLE_LASER_TELL_TIME

## name, half_width, rest_half_width, glow, core, linger, pop
const VARIANTS := [
	["A  emas (warna bintang)", 8.0, 1.0, Color(1.0, 0.78, 0.35), Color(1.0, 0.98, 0.9), 0.30, 1.4],
	["B  tipis & tajam", 5.0, 0.6, Color(1.0, 0.45, 0.75), Color(1.0, 0.95, 1.0), 0.20, 1.2],
	["C  tebal & berat", 12.0, 1.5, Color(0.55, 0.75, 1.0), Color(0.95, 1.0, 1.0), 0.45, 1.6],
	["D  DIPILIH: bentuk C, warna A (= attack_6)", 12.0, 1.5, Color(1.0, 0.78, 0.35), Color(1.0, 0.98, 0.9), 0.45, 1.6],
]

var _lasers: Array[CradleLaser] = []
var _labels: Array[Label] = []
var _t := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.03, 0.02, 0.07))
	var vp := get_viewport_rect().size
	for i in VARIANTS.size():
		var v: Array = VARIANTS[i]
		var y := vp.y * (float(i) + 0.5) / float(VARIANTS.size())
		var l := CradleLaser.new()
		l.half_width = v[1]
		l.rest_half_width = v[2]
		l.glow_color = v[3]
		l.core_color = v[4]
		l.linger = v[5]
		l.pop = v[6]
		add_child(l)
		# Ditembak dari kanan ke kiri, seperti Cradle di kanan Bara.
		l.aim_at(Vector2(vp.x - 30.0, y), Vector2.LEFT.rotated(0.04 * (float(i) - 1.0)))
		_lasers.append(l)
		var lab := Label.new()
		lab.position = Vector2(6.0, y - 26.0)
		lab.add_theme_font_size_override("font_size", 8)
		add_child(lab)
		_labels.append(lab)
	if "--shots" in OS.get_cmdline_user_args():
		_shots()


func _process(delta: float) -> void:
	_t += delta
	var phase := fmod(_t, INTERVAL)
	var to_fire := INTERVAL - phase
	for i in _lasers.size():
		var l := _lasers[i]
		if not l.is_firing():
			l.tell(1.0 - to_fire / TELL_TIME if to_fire <= TELL_TIME else 0.0)
		if phase < delta:   # siklus baru = tembak
			l.fire()
		l.advance(delta)
	_update_labels()


func _update_labels() -> void:
	for i in _lasers.size():
		var v: Array = VARIANTS[i]
		_labels[i].text = "%s  half_width %.0f  rest %.1f  linger %.2f  pop %.1f" % [
			v[0], v[1], v[2], v[5], v[6]]


## Simpan PNG pada beberapa titik siklus, lalu keluar.
func _shots() -> void:
	var out := OS.get_environment("TEMP").replace("\\", "/")
	set_process(false)
	var marks := {"rest": INTERVAL * 0.5, "tell": INTERVAL - TELL_TIME * 0.35, "fire": INTERVAL + 0.02, "fade": INTERVAL + 0.18}
	for tag: String in marks:
		_t = 0.0
		for l in _lasers:
			l._fire_left = 0.0
			l.tell(0.0)
		var target: float = marks[tag]
		var step := 1.0 / 60.0
		while _t < target:
			_t += step
			var phase := fmod(_t, INTERVAL)
			var to_fire := INTERVAL - phase
			for l in _lasers:
				if not l.is_firing():
					l.tell(1.0 - to_fire / TELL_TIME if to_fire <= TELL_TIME else 0.0)
				if phase < step:
					l.fire()
				l.advance(step)
		_update_labels()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/laser_demo_%s.png" % [out, tag])
	get_tree().quit()
