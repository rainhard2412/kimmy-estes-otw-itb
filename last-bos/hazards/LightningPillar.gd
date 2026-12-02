class_name LastBossLightning
extends LastBossHazard
## SKILL PETIR: satu pilar petir selebar arena (horizontal) atau setinggi arena
## (vertikal).
##
##   tanda    garis tipis + pita biru transparan, makin terang, berkedip di akhir
##   sambar   pilar petir putih-biru, damage BESAR (sekali per pilar)
##   pudar    sisa cahaya, tidak berbahaya
##
## Node ini diletakkan di (0, 0) dunia; garis digambar dalam koordinat dunia.

const COLOR_WARN := Color(0.55, 1.0, 0.95)
const COLOR_CORE := Color(0.95, 1.0, 1.0)
const COLOR_GLOW := Color(0.45, 0.95, 1.0)

## true = garis mendatar (y tetap), false = garis tegak (x tetap).
var horizontal := true
## Koordinat garis: y untuk horizontal, x untuk vertikal.
var coord := 0.0
var telegraph := LastBossConfig.LIGHTNING_TELEGRAPH
var half_width := LastBossConfig.LIGHTNING_HALF_WIDTH

var _hit_done := false
var _struck := false
var _bolt := PackedVector2Array()


static func make(is_horizontal: bool, at: float, warn_time := LastBossConfig.LIGHTNING_TELEGRAPH) -> LastBossLightning:
	var l := LastBossLightning.new()
	l.horizontal = is_horizontal
	l.coord = at
	l.telegraph = warn_time
	return l


func _ready() -> void:
	z_index = 14
	position = Vector2.ZERO


## Sedang menyambar (berbahaya)?
func is_striking() -> bool:
	return age >= telegraph and age < telegraph + LastBossConfig.LIGHTNING_STRIKE


## Apakah lingkaran (pusat `p`, jari-jari `r`) berada di pilar ini?
func covers(p: Vector2, r := 0.0) -> bool:
	var d := absf(p.y - coord) if horizontal else absf(p.x - coord)
	return d <= half_width + r


func _tick(_dt: float) -> void:
	var strike_end := telegraph + LastBossConfig.LIGHTNING_STRIKE
	if age >= telegraph and not _struck:
		_struck = true
		_on_strike()
	if is_striking() and not _hit_done:
		var pl := hittable_player()
		if pl != null and covers(pl.center(), pl.radius):
			_hit_done = true
			var dir := Vector2(0.0, signf(pl.center().y - coord)) if horizontal \
				else Vector2(signf(pl.center().x - coord), 0.0)
			if dir == Vector2.ZERO:
				dir = Vector2.UP if horizontal else Vector2.RIGHT
			hit_player(LastBossConfig.LIGHTNING_DAMAGE, dir, LastBossConfig.LIGHTNING_KNOCKBACK)
	if age >= telegraph and age < strike_end:
		_make_bolt()
	if age >= strike_end + LastBossConfig.LIGHTNING_FADE:
		fizzle(0.01)


func _on_strike() -> void:
	if sfx() != null:
		sfx().slash()
	var la := last_arena()
	if la != null:
		la.shake_screen(1.6, 0.12)


## Garis zig-zag petir di sepanjang pilar (diacak ulang tiap frame).
func _make_bolt() -> void:
	_bolt = PackedVector2Array()
	var length := ArenaConfig.ARENA_SIZE.x if horizontal else ArenaConfig.ARENA_SIZE.y
	var stepv := 14.0
	var n := int(length / stepv) + 1
	for i in n + 1:
		var along := minf(float(i) * stepv, length)
		var off := randf_range(-half_width * 0.55, half_width * 0.55)
		_bolt.append(Vector2(along, coord + off) if horizontal else Vector2(coord + off, along))


func _band(w: float) -> Rect2:
	var size := ArenaConfig.ARENA_SIZE
	if horizontal:
		return Rect2(Vector2(0.0, coord - w), Vector2(size.x, w * 2.0))
	return Rect2(Vector2(coord - w, 0.0), Vector2(w * 2.0, size.y))


func _line_points() -> Array[Vector2]:
	var size := ArenaConfig.ARENA_SIZE
	if horizontal:
		return [Vector2(0.0, coord), Vector2(size.x, coord)]
	return [Vector2(coord, 0.0), Vector2(coord, size.y)]


func _draw() -> void:
	var pts := _line_points()
	if age < telegraph:
		var t := clampf(age / maxf(telegraph, 0.01), 0.0, 1.0)
		var a := 0.15 + 0.45 * t
		if t > 0.7 and int(age * 30.0) % 2 == 0:
			a = 0.85   # kedip = sebentar lagi menyambar
		draw_rect(_band(half_width), Color(COLOR_WARN, a * 0.22))
		draw_line(pts[0], pts[1], Color(COLOR_WARN, a), 1.0)
		# Tepi pita: batas aman yang jelas.
		var e := half_width
		if horizontal:
			draw_line(pts[0] + Vector2(0, -e), pts[1] + Vector2(0, -e), Color(COLOR_WARN, a * 0.5), 1.0)
			draw_line(pts[0] + Vector2(0, e), pts[1] + Vector2(0, e), Color(COLOR_WARN, a * 0.5), 1.0)
		else:
			draw_line(pts[0] + Vector2(-e, 0), pts[1] + Vector2(-e, 0), Color(COLOR_WARN, a * 0.5), 1.0)
			draw_line(pts[0] + Vector2(e, 0), pts[1] + Vector2(e, 0), Color(COLOR_WARN, a * 0.5), 1.0)
		return
	var strike_end := telegraph + LastBossConfig.LIGHTNING_STRIKE
	if age < strike_end:
		draw_rect(_band(half_width + 3.0), Color(COLOR_GLOW, 0.35))
		draw_rect(_band(half_width * 0.6), Color(COLOR_CORE, 0.75))
		if _bolt.size() > 1:
			draw_polyline(_bolt, Color(COLOR_GLOW, 0.9), 3.0)
			draw_polyline(_bolt, COLOR_CORE, 1.0)
		return
	var f := 1.0 - clampf((age - strike_end) / LastBossConfig.LIGHTNING_FADE, 0.0, 1.0)
	draw_rect(_band(half_width * f), Color(COLOR_GLOW, 0.35 * f))
