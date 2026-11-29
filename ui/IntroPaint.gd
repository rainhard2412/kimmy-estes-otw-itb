class_name IntroPaint
extends Control
## Cipratan cat yang digambar lewat kode.
## Tiap cipratan: gumpalan utama bertepi organik, tetesan kecil yang terlempar
## keluar, dan lelehan cat yang mengalir ke bawah.

var _splats: Array[Dictionary] = []
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()


## pos/radius dalam koordinat lokal node ini.
## grow = lama gumpalan membesar (detik). rough = seberapa bergelombang tepinya.
func add_splat(pos: Vector2, radius: float, color: Color, grow := 0.45,
		drips := true, rough := 1.0, spread := false) -> void:
	var harm: Array = []
	for k in [3, 5, 7, 11]:
		harm.append([k, _rng.randf_range(0.03, 0.11) * (5.0 / k) * rough, _rng.randf() * TAU])
	var drops: Array = []
	for i in _rng.randi_range(5, 10):
		drops.append({
			"dir": Vector2.from_angle(_rng.randf() * TAU),
			"dist": _rng.randf_range(1.15, 1.9),
			"r": _rng.randf_range(0.05, 0.16),
		})
	var drip_list: Array = []
	if drips:
		for i in _rng.randi_range(1, 3):
			drip_list.append({
				"x": _rng.randf_range(-0.55, 0.55),
				"w": _rng.randf_range(0.08, 0.16),
				"len": _rng.randf_range(0.6, 1.8),
				"speed": _rng.randf_range(0.5, 1.1),
			})
	_splats.append({
		"pos": pos, "radius": radius, "color": color, "born": _t, "grow": grow,
		"harm": harm, "drops": drops, "drips": drip_list, "spread": spread,
	})


func clear() -> void:
	_splats.clear()
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


static func _out_back(x: float) -> float:
	const C1 := 1.4
	const C3 := C1 + 1.0
	return 1.0 + C3 * pow(x - 1.0, 3.0) + C1 * pow(x - 1.0, 2.0)


func _blob(center: Vector2, r: float, harm: Array, color: Color) -> void:
	if r < 0.3:
		return
	var pts := PackedVector2Array()
	var steps := 64
	for i in steps:
		var a := TAU * i / steps
		var m := 1.0
		for h in harm:
			m += h[1] * sin(h[0] * a + h[2])
		pts.append(center + Vector2.from_angle(a) * r * m)
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, color, 1.0, true) # tepi halus (anti-alias)


func _draw() -> void:
	for s in _splats:
		var age: float = _t - s.born
		var k: float = clampf(age / float(s.grow), 0.0, 1.0)
		var e := _out_back(k)
		if s.spread:
			# Cat yang menjalar: mulai kecil, lalu makin cepat melebar.
			e = k * k * (3.0 - 2.0 * k)
			e = 0.04 + 0.96 * e * e
		var full: float = s.radius
		var r := full * e
		var col: Color = s.color
		var c: Vector2 = s.pos

		# Lelehan cat mengalir ke bawah setelah gumpalan hampir penuh.
		var drip_age: float = age - float(s.grow) * 0.6
		if drip_age > 0.0:
			for d in s.drips:
				var length: float = minf(d.len, drip_age * float(d.speed) * (1.0 - drip_age * 0.15)) * full
				length = maxf(length, 0.0)
				var w: float = d.w * full
				var x: float = c.x + d.x * full
				var top := c.y
				draw_rect(Rect2(x - w * 0.5, top, w, full * 0.8 + length), col)
				draw_circle(Vector2(x, top + full * 0.8 + length), w * 0.62, col, true, -1.0, true)

		_blob(c, r, s.harm, col)

		# Tetesan kecil terlempar keluar.
		var dk: float = clampf(age / (float(s.grow) * 0.8), 0.0, 1.0)
		var de := 1.0 - pow(1.0 - dk, 3.0)
		for d in s.drops:
			var p: Vector2 = c + d.dir * d.dist * full * de
			draw_circle(p, d.r * full * minf(1.0, dk * 2.0), col, true, -1.0, true)
