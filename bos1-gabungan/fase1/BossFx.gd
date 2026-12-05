class_name GBossFx
extends RefCounted
## Tanda serangan & efek khusus Good Boy, semuanya DIGAMBAR LEWAT KODE (tidak
## ada aset baru). Efek umum (percikan, ledakan, angka damage) tetap memakai
## ArenaFx dari battle-new/ supaya rasanya satu dengan sisa game.
##
## Warna tanda serangan mengikuti musuh lama: merah = jarak dekat,
## ungu = jarak jauh, kuning = kurungan / bahaya area.

const COLOR_MELEE := Color(1.0, 0.35, 0.25)
const COLOR_RANGED := Color(0.85, 0.5, 1.0)
const COLOR_AREA := Color(1.0, 0.8, 0.3)
const COLOR_SHIELD := Color(0.45, 0.85, 1.0)


## Kekuatan tanda (0..1) -> alpha. Terkunci = berkedip, seperti musuh lama.
static func _alpha(strength: float, locked: bool) -> float:
	if locked:
		return 0.95 if int(Time.get_ticks_msec() / 60) % 2 == 0 else 0.5
	return 0.2 + 0.65 * clampf(strength, 0.0, 1.0)


## Kipas/sektor: jangkauan tebasan pedang.
static func sector(c: CanvasItem, at: Vector2, r_in: float, r_out: float, from_angle: float,
		to_angle: float, color: Color, strength: float, locked := false) -> void:
	var a := _alpha(strength, locked)
	var steps := 16
	var poly := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in steps + 1:
		var ang := lerpf(from_angle, to_angle, float(i) / float(steps))
		var p := at + Vector2.from_angle(ang) * r_out
		poly.append(p)
		outer.append(p)
	for i in range(steps, -1, -1):
		var ang := lerpf(from_angle, to_angle, float(i) / float(steps))
		poly.append(at + Vector2.from_angle(ang) * r_in)
	c.draw_colored_polygon(poly, Color(color.r, color.g, color.b, a * 0.18))
	c.draw_polyline(outer, Color(color.r, color.g, color.b, a), 1.0)
	c.draw_line(at + Vector2.from_angle(from_angle) * r_in, at + Vector2.from_angle(from_angle) * r_out,
		Color(color.r, color.g, color.b, a * 0.6), 1.0)
	c.draw_line(at + Vector2.from_angle(to_angle) * r_in, at + Vector2.from_angle(to_angle) * r_out,
		Color(color.r, color.g, color.b, a * 0.6), 1.0)


## Garis lurus (lempar, seruduk, dorongan tameng).
static func line(c: CanvasItem, from: Vector2, to: Vector2, color: Color, strength: float,
		locked := false, width := 1.0) -> void:
	var a := _alpha(strength, locked)
	c.draw_line(from, to, Color(color.r, color.g, color.b, a * 0.35), width + 3.0)
	c.draw_line(from, to, Color(color.r, color.g, color.b, a), width)


## Lingkaran area (titik hantam kapak, kurungan). `fill` 0..1 = isi yang tumbuh.
static func circle(c: CanvasItem, at: Vector2, radius: float, color: Color, strength: float,
		locked := false, fill := 0.0) -> void:
	var a := _alpha(strength, locked)
	if fill > 0.0:
		c.draw_circle(at, radius * clampf(fill, 0.0, 1.0), Color(color.r, color.g, color.b, a * 0.16))
	c.draw_arc(at, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, a * 0.4), 3.0)
	c.draw_arc(at, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, a), 1.0)


## "!" di atas kepala (gaya sama dengan musuh lama).
static func bang(c: CanvasItem, at: Vector2, phase: float, color := Color(1.0, 0.95, 0.3)) -> void:
	var bob := sin(phase * 30.0) * 0.6
	c.draw_rect(Rect2(at + Vector2(-1.0, -6.0 + bob), Vector2(2.0, 5.0)), color)
	c.draw_rect(Rect2(at + Vector2(-1.0, 0.5 + bob), Vector2(2.0, 2.0)), color)


## Bintang pusing berputar di atas kepala (saat lumpuh). Digambar sebagai
## bintang 4 sudut dari garis, bukan gambar.
static func dizzy(c: CanvasItem, at: Vector2, phase: float, radius := 14.0, count := 3) -> void:
	for i in count:
		var ang := phase * 3.2 + TAU * float(i) / float(count)
		var p := at + Vector2(cos(ang) * radius, sin(ang) * radius * 0.35)
		var s := 2.5 + 0.6 * sin(phase * 9.0 + i)
		var col := Color(1.0, 0.92, 0.35, 0.9)
		c.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), col, 1.0)
		c.draw_line(p - Vector2(0, s), p + Vector2(0, s), col, 1.0)
		c.draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1, 1)), Color.WHITE)


## Cincin hitung mundur (sisa lumpuh).
static func countdown(c: CanvasItem, at: Vector2, radius: float, ratio: float, color := COLOR_AREA) -> void:
	c.draw_arc(at, radius, 0.0, TAU, 32, Color(0.05, 0.02, 0.08, 0.6), 3.0)
	if ratio > 0.0:
		c.draw_arc(at, radius, -PI * 0.5, -PI * 0.5 + TAU * clampf(ratio, 0.0, 1.0), 32, color, 2.0)


# ------------------------------------------------------------------ efek sekali jadi

## Gelombang kejut melebar (kapak mendarat, X pecah, bos marah).
static func shock(parent: Node, at: Vector2, radius: float, color := COLOR_AREA) -> void:
	ArenaFx.ring(parent, at, radius, color, 0.45)


## Debu saat bos ambruk (lumpuh).
static func collapse(parent: Node, at: Vector2) -> void:
	ArenaFx.spawn(parent, ArenaFx.Kind.BOOM, at, Vector2.UP, 1.4, 0.6, Color(0.85, 0.6, 1.0))
	ArenaFx.ring(parent, at, 50.0, Color(0.85, 0.6, 1.0), 0.5)
