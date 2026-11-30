class_name ArenaFx
extends Node2D
## Efek tabrakan untuk arena real-time, digambar lewat kode (tanpa aset baru).
## Gaya dan warnanya mengikuti battle/BattleFx.gd yang lama supaya satu rasa,
## tapi di sini semua efek berarah (punya sudut), karena pertarungan sudah
## bebas 8 arah, bukan kiri-lawan-kanan lagi.
##
## Pakai:
##     ArenaFx.spawn(parent, ArenaFx.Kind.HIT, posisi, arah)
##     ArenaFx.number(parent, posisi, "12", warna)
##     ArenaFx.afterimage(parent, sprite)
##     ArenaFx.ring(parent, posisi, 160.0)      # gelombang ultimate

enum Kind {
	HIT,        ## pukulan dasar mendarat
	SLASH,      ## tebasan skill 1
	BOOM,       ## ledakan ultimate
	GUARD,      ## serangan tertahan guard
	HURT,       ## Bara kena serangan
	SHOT,       ## muzzle flash saat menembak
	DEATH,      ## musuh pecah
	SPAWN,      ## musuh muncul
}

const DURATION := {
	Kind.HIT: 0.22, Kind.SLASH: 0.3, Kind.BOOM: 0.55, Kind.GUARD: 0.26,
	Kind.HURT: 0.26, Kind.SHOT: 0.16, Kind.DEATH: 0.4, Kind.SPAWN: 0.5,
}

const WHITE_HOT := Color(1.0, 0.97, 0.8)
const EMBER := Color(1.0, 0.55, 0.1)
const EMBER_DEEP := Color(0.85, 0.12, 0.05)
const SHIELD_BLUE := Color(0.45, 0.85, 1.0)
const VOID_PURPLE := Color(0.75, 0.45, 1.0)

var kind := Kind.HIT
## Arah efek dalam radian (mis. arah pukulan datang).
var angle := 0.0
## Pengali ukuran, dipakai ultimate supaya ledakannya sebesar radiusnya.
var size_scale := 1.0

var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()

var _particle_life := 0.0


static func spawn(parent: Node, k: Kind, at: Vector2, dir := Vector2.RIGHT, scale_value := 1.0,
		life := 0.0, color := Color.WHITE) -> ArenaFx:
	if parent == null or not parent.is_inside_tree():
		return null
	var fx := ArenaFx.new()
	fx.kind = k
	fx.position = at
	fx.angle = dir.angle() if dir.length_squared() > 0.0001 else 0.0
	fx.size_scale = maxf(scale_value, 0.05)
	fx.modulate = color
	fx._lifetime_override = life
	fx.z_index = 12
	parent.add_child(fx)   # _ready jalan di sini, jadi semua setting harus sebelum ini
	return fx


## Angka / kata melayang (damage, "PERFECT!", "MISS").
static func number(parent: Node, at: Vector2, text: String, color: Color, big := false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l := Label.new()
	l.text = text
	l.z_index = 24
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12 if big else 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.03))
	l.add_theme_constant_override("outline_size", 3)
	l.size = Vector2(60, 14)
	l.position = at - Vector2(30, 12)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(1.5, 1.5)
	parent.add_child(l)
	var drift := randf_range(-6.0, 6.0)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "position", l.position + Vector2(drift, -15.0), 0.65) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.22)
	t.tween_callback(l.queue_free)


## Salinan sprite yang memudar (jejak dash / skill).
static func afterimage(parent: Node, sprite: Sprite2D, tint := Color(1.0, 0.5, 0.2, 0.5), life := 0.22) -> void:
	if parent == null or not parent.is_inside_tree() or sprite == null or sprite.texture == null:
		return
	var g := Sprite2D.new()
	g.texture = sprite.texture
	g.centered = sprite.centered
	g.offset = sprite.offset
	g.flip_h = sprite.flip_h
	g.modulate = tint
	g.z_index = -1
	# Ikut filter sprite aslinya (mis. Gundam memakai linear + mipmap), supaya
	# jejaknya tidak tampil lebih kasar daripada badannya.
	var n: Node = sprite
	var f := sprite.texture_filter
	while f == CanvasItem.TEXTURE_FILTER_PARENT_NODE and n.get_parent() is CanvasItem:
		n = n.get_parent()
		f = (n as CanvasItem).texture_filter
	g.texture_filter = f
	parent.add_child(g)
	g.global_transform = sprite.global_transform
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, maxf(life, 0.02))
	t.tween_callback(g.queue_free)


## Gelombang lingkaran yang melebar (jangkauan ultimate / dentum).
static func ring(parent: Node, at: Vector2, radius: float, color := Color.WHITE, life := 0.45) -> void:
	spawn(parent, Kind.BOOM, at, Vector2.RIGHT, radius / 30.0, life, color)


## > 0 mengganti DURATION[kind] (dipakai ring()).
var _lifetime_override := 0.0


func _ready() -> void:
	_add_particles()
	var t := create_tween()
	var dur: float = _lifetime_override if _lifetime_override > 0.0 else float(DURATION[kind])
	t.tween_property(self, "progress", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(maxf(_particle_life - dur, 0.0) + 0.02)
	t.tween_callback(queue_free)


# ------------------------------------------------------------------ partikel

func _add_particles() -> void:
	var dir := Vector2.from_angle(angle)
	match kind:
		Kind.HIT:
			_sparks(9, [WHITE_HOT, Color(1, 0.8, 0.3), Color(1, 0.5, 0.1, 0)], Vector2(55, 115), 0.26, dir, 65.0)
		Kind.SLASH:
			_sparks(14, [Color(1, 0.9, 0.4), EMBER, Color(0.6, 0.1, 0, 0)], Vector2(60, 130), 0.38, dir, 45.0)
			_sparks(6, [WHITE_HOT, Color(1, 1, 1, 0)], Vector2(70, 140), 0.18, dir, 30.0)
		Kind.BOOM:
			var n := clampi(int(22 * size_scale), 18, 44)
			_sparks(n, [WHITE_HOT, Color(1, 0.8, 0.2), EMBER_DEEP, Color(0.3, 0, 0, 0)],
				Vector2(80, 210) * minf(size_scale, 2.2), 0.6, dir, 180.0, Vector2.ZERO, 1.4)
			_sparks(12, [Color(1, 0.7, 0.2), Color(0.8, 0.1, 0, 0)], Vector2(20, 60), 0.85, Vector2.UP, 180.0)
		Kind.GUARD:
			_sparks(10, [Color(0.9, 1, 1), SHIELD_BLUE, Color(0.3, 0.6, 1, 0)], Vector2(45, 95), 0.28, dir, 75.0)
		Kind.HURT:
			_sparks(9, [Color(1, 0.9, 0.9), Color(1, 0.25, 0.2), Color(0.5, 0, 0, 0)], Vector2(35, 85), 0.3, dir, 70.0)
		Kind.SHOT:
			_sparks(5, [WHITE_HOT, Color(1, 0.75, 0.3, 0)], Vector2(45, 90), 0.14, dir, 22.0)
		Kind.DEATH:
			_sparks(16, [Color(1, 0.85, 0.7), VOID_PURPLE, Color(0.25, 0.05, 0.3, 0)], Vector2(35, 110), 0.5, Vector2.UP, 180.0)
		Kind.SPAWN:
			_sparks(12, [VOID_PURPLE, Color(0.4, 0.1, 0.6), Color(0.1, 0, 0.2, 0)], Vector2(20, 55), 0.45, Vector2.UP, 180.0)


func _sparks(amount: int, colors: Array, speed: Vector2, life: float, dir: Vector2,
		spread: float, gravity := Vector2.ZERO, size_value := 1.0) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(amount, 1)
	p.lifetime = maxf(life, 0.02)
	p.direction = dir
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.damping_min = 50.0
	p.damping_max = 110.0
	p.scale_amount_min = size_value
	p.scale_amount_max = size_value * 2.0
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	for i in colors.size():
		offs.append(float(i) / maxf(colors.size() - 1, 1))
	g.offsets = offs
	g.colors = PackedColorArray(colors)
	p.color_ramp = g
	add_child(p)
	p.emitting = true
	_particle_life = maxf(_particle_life, p.lifetime)


# ------------------------------------------------------------------ gambar

func _draw() -> void:
	if progress >= 1.0:
		return
	match kind:
		Kind.HIT: _draw_hit()
		Kind.SLASH: _draw_slash()
		Kind.BOOM: _draw_boom()
		Kind.GUARD: _draw_guard()
		Kind.HURT: _draw_hurt()
		Kind.SHOT: _draw_shot()
		Kind.DEATH: _draw_death()
		Kind.SPAWN: _draw_spawn()


func _fade(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * clampf(a, 0.0, 1.0))


## Bintang tumbukan putih.
func _draw_hit() -> void:
	var a := 1.0 - progress
	draw_circle(Vector2.ZERO, lerpf(4.5, 1.0, progress), _fade(WHITE_HOT, a))
	var r := lerpf(3.0, 10.0, progress)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0 + angle)
		var outer := r * (1.35 if i % 2 == 0 else 0.8)
		draw_line(d * r * 0.4, d * outer, _fade(Color(1, 0.9, 0.55), a), 1.0)


## Sabit api searah tendangan.
func _draw_slash() -> void:
	var a := 1.0 - progress
	var sweep := lerpf(0.3, 2.2, minf(progress * 1.7, 1.0))
	var start := angle - sweep * 0.5
	var w := lerpf(5.0, 1.0, progress)
	var r := 15.0
	draw_arc(Vector2.ZERO, r, start, start + sweep, 18, _fade(EMBER_DEEP, a), w + 1.0)
	draw_arc(Vector2.ZERO, r, start, start + sweep, 18, _fade(EMBER, a), w)
	draw_arc(Vector2.ZERO, r - 2.0, start + sweep * 0.3, start + sweep, 14,
		_fade(Color(1, 0.95, 0.6), a), maxf(w - 2.5, 1.0))


## Gelombang ultimate: dua cincin + inti panas + sinar.
func _draw_boom() -> void:
	var a := 1.0 - progress
	var r := lerpf(5.0, 30.0 * size_scale, progress)
	draw_circle(Vector2.ZERO, lerpf(10.0 * minf(size_scale, 1.6), 0.0, minf(progress * 1.6, 1.0)), _fade(WHITE_HOT, a))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, _fade(Color(1, 0.85, 0.3), a), lerpf(5.0, 1.0, progress))
	draw_arc(Vector2.ZERO, r * 0.66, 0.0, TAU, 30, _fade(EMBER_DEEP, a * 0.9), lerpf(3.0, 1.0, progress))
	for i in 14:
		var d := Vector2.from_angle(TAU * i / 14.0 + 0.2)
		var length := r * (1.2 if i % 3 == 0 else 0.85)
		var col := Color(1, 0.8, 0.25) if i % 2 == 0 else EMBER
		draw_line(d * r * 0.5, d * length, _fade(col, a), 2.0 if i % 3 == 0 else 1.0)


## Busur biru: serangan tertahan.
func _draw_guard() -> void:
	var a := 1.0 - progress
	var r := lerpf(7.0, 16.0, progress)
	draw_arc(Vector2.ZERO, r, angle - 1.1, angle + 1.1, 16, _fade(SHIELD_BLUE, a), lerpf(3.5, 1.0, progress))
	draw_arc(Vector2.ZERO, r - 3.0, angle - 0.8, angle + 0.8, 12, _fade(Color(0.9, 1, 1), a), 1.0)


## Silang merah: Bara kena.
func _draw_hurt() -> void:
	var a := 1.0 - progress
	var s := lerpf(3.0, 9.0, minf(progress * 2.4, 1.0))
	var col := _fade(Color(1, 0.25, 0.2), a)
	var d1 := Vector2.from_angle(angle + PI * 0.25) * s
	var d2 := Vector2.from_angle(angle - PI * 0.25) * s
	draw_line(-d1, d1, col, 2.0)
	draw_line(-d2, d2, col, 1.0)
	draw_circle(Vector2.ZERO, lerpf(4.0, 0.0, progress), _fade(WHITE_HOT, a))


## Kilat kecil di ujung senjata.
func _draw_shot() -> void:
	var a := 1.0 - progress
	var d := Vector2.from_angle(angle)
	draw_line(Vector2.ZERO, d * lerpf(4.0, 9.0, progress), _fade(WHITE_HOT, a), 2.0)
	draw_circle(d * 3.0, lerpf(3.0, 0.5, progress), _fade(Color(1, 0.85, 0.5), a))


## Musuh pecah: cincin gelap mengecil.
func _draw_death() -> void:
	var a := 1.0 - progress
	var r := lerpf(3.0, 18.0, progress)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, _fade(VOID_PURPLE, a), lerpf(4.0, 1.0, progress))
	draw_circle(Vector2.ZERO, lerpf(7.0, 0.0, progress), _fade(Color(1, 0.9, 0.95), a * 0.8))


## Portal ungu sebelum musuh muncul.
func _draw_spawn() -> void:
	var a := 1.0 - progress * 0.6
	var r := lerpf(14.0, 4.0, progress)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, _fade(VOID_PURPLE, a), 1.5)
	for i in 6:
		var ang := TAU * i / 6.0 + progress * 6.0
		draw_line(Vector2.from_angle(ang) * r, Vector2.from_angle(ang) * (r - 4.0), _fade(Color(0.9, 0.7, 1.0), a), 1.0)
