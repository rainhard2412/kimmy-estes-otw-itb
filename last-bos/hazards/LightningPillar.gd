class_name LastBossLightning
extends LastBossHazard
## SKILL PETIR: satu SINAR petir lurus melintasi arena ke segala arah (miring,
## mendatar, atau tegak). Gaya video referensi:
##
##   tanda    garis TIPIS + pita transparan tipis, makin terang, berkedip di akhir
##   sambar   pita LEBAR: inti putih menyilaukan + glow biru di tepi + zig-zag,
##            dengan PERCIKAN BINTANG di sepanjang garis. Damage BESAR (sekali).
##   pudar    sisa cahaya biru, tidak berbahaya
##
## Garis dijelaskan oleh satu titik `anchor` + sudut `beam_angle` (arah garis).
## Node diletakkan di (0,0) dunia; semua digambar dalam koordinat dunia.

const COLOR_WARN := Color(0.7, 0.92, 1.0)
const COLOR_CORE := Color(1.0, 1.0, 1.0)
const COLOR_GLOW := Color(0.4, 0.75, 1.0)
const COLOR_SPARK := Color(0.75, 0.95, 1.0)

## Satu titik yang dilalui garis, dan arah garisnya (radian).
var anchor := Vector2.ZERO
var beam_angle := 0.0
var telegraph := LastBossConfig.LIGHTNING_TELEGRAPH
var half_width := LastBossConfig.LIGHTNING_HALF_WIDTH

var _hit_done := false
var _struck := false
var _bolt := PackedVector2Array()
var _sparks: Array[Dictionary] = []


## Sinar lurus yang melalui `point` dengan arah `angle_rad`.
static func make_beam(point: Vector2, angle_rad: float, warn_time := LastBossConfig.LIGHTNING_TELEGRAPH) -> LastBossLightning:
	var l := LastBossLightning.new()
	l.anchor = point
	l.beam_angle = angle_rad
	l.telegraph = warn_time
	return l


## Kompatibilitas lama: garis mendatar (y tetap) atau tegak (x tetap).
static func make(is_horizontal: bool, at: float, warn_time := LastBossConfig.LIGHTNING_TELEGRAPH) -> LastBossLightning:
	if is_horizontal:
		return make_beam(Vector2(0.0, at), 0.0, warn_time)
	return make_beam(Vector2(at, 0.0), PI * 0.5, warn_time)


# Properti lama yang masih dibaca tes (horizontal/coord).
var horizontal: bool:
	get:
		return is_equal_approx(sin(beam_angle), 0.0)
var coord: float:
	get:
		return anchor.y if horizontal else anchor.x


func _ready() -> void:
	z_index = 14
	position = Vector2.ZERO


## Sedang menyambar (berbahaya)?
func is_striking() -> bool:
	return age >= telegraph and age < telegraph + LastBossConfig.LIGHTNING_STRIKE


## Vektor arah satuan garis.
func _dir() -> Vector2:
	return Vector2.from_angle(beam_angle)


## Jarak tegak lurus titik `p` ke garis.
func _perp_dist(p: Vector2) -> float:
	var d := _dir()
	var rel := p - anchor
	return absf(rel.x * d.y - rel.y * d.x)


## Apakah lingkaran (pusat `p`, jari-jari `r`) berada di sinar ini?
func covers(p: Vector2, r := 0.0) -> bool:
	return _perp_dist(p) <= half_width + r


func _tick(_dt: float) -> void:
	var strike_end := telegraph + LastBossConfig.LIGHTNING_STRIKE
	if age >= telegraph and not _struck:
		_struck = true
		_on_strike()
	if is_striking() and not _hit_done:
		var pl := hittable_player()
		if pl != null and covers(pl.center(), pl.radius):
			_hit_done = true
			# Dorong Bara menjauh tegak lurus dari garis.
			var d := _dir()
			var rel := pl.center() - anchor
			var side := signf(rel.x * d.y - rel.y * d.x)
			if side == 0.0:
				side = 1.0
			var push := Vector2(d.y, -d.x) * side
			hit_player(LastBossConfig.LIGHTNING_DAMAGE, push, LastBossConfig.LIGHTNING_KNOCKBACK)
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
	_spawn_sparks()


## Dua ujung garis di tepi arena (dipotong supaya tidak tak hingga).
func _endpoints() -> Array:
	var size := ArenaConfig.ARENA_SIZE
	var d := _dir()
	# Panjang cukup untuk melewati arena (diagonal < 1100), potong ke kotak nanti.
	var big := 1400.0
	return [anchor - d * big, anchor + d * big]


## Percikan bintang: muncul di beberapa titik acak di sepanjang garis.
func _spawn_sparks() -> void:
	_sparks.clear()
	var pts := _endpoints()
	for i in LastBossConfig.LIGHTNING_SPARKS:
		var f := randf()
		var at: Vector2 = pts[0].lerp(pts[1], f)
		# Hanya yang kira-kira di dalam arena yang berguna.
		var size := ArenaConfig.ARENA_SIZE
		if at.x < -40.0 or at.y < -40.0 or at.x > size.x + 40.0 or at.y > size.y + 40.0:
			continue
		_sparks.append({"at": at, "rot": randf() * TAU, "scale": randf_range(0.7, 1.4)})


## Garis zig-zag di sepanjang sinar (diacak ulang tiap frame).
func _make_bolt() -> void:
	_bolt = PackedVector2Array()
	var pts := _endpoints()
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	var perp := Vector2(_dir().y, -_dir().x)
	var n := 40
	for i in n + 1:
		var f := float(i) / float(n)
		var off := 0.0
		if i != 0 and i != n:
			off = randf_range(-half_width * 0.55, half_width * 0.55)
		_bolt.append(a.lerp(b, f) + perp * off)


func _draw() -> void:
	var pts := _endpoints()
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	var perp := Vector2(_dir().y, -_dir().x)
	if age < telegraph:
		var t := clampf(age / maxf(telegraph, 0.01), 0.0, 1.0)
		var alpha := 0.12 + 0.4 * t
		if t > 0.7 and int(age * 30.0) % 2 == 0:
			alpha = 0.8   # kedip = sebentar lagi menyambar
		# Pita tipis + garis inti tipis (tanda halus, mirip jaring di video).
		_fill_band(a, b, perp, half_width, Color(COLOR_WARN, alpha * 0.14))
		draw_line(a, b, Color(COLOR_WARN, alpha), 1.0)
		# Tepi pita = batas aman yang jelas.
		draw_line(a + perp * half_width, b + perp * half_width, Color(COLOR_WARN, alpha * 0.4), 1.0)
		draw_line(a - perp * half_width, b - perp * half_width, Color(COLOR_WARN, alpha * 0.4), 1.0)
		return
	var strike_end := telegraph + LastBossConfig.LIGHTNING_STRIKE
	if age < strike_end:
		# Pita lebar: glow biru -> inti putih -> zig-zag -> percikan bintang.
		_fill_band(a, b, perp, half_width + 3.0, Color(COLOR_GLOW, 0.35))
		_fill_band(a, b, perp, half_width * 0.6, Color(COLOR_CORE, 0.8))
		if _bolt.size() > 1:
			draw_polyline(_bolt, Color(COLOR_GLOW, 0.9), 3.0)
			draw_polyline(_bolt, COLOR_CORE, 1.0)
		_draw_sparks(1.0)
		return
	var f := 1.0 - clampf((age - strike_end) / LastBossConfig.LIGHTNING_FADE, 0.0, 1.0)
	_fill_band(a, b, perp, half_width * f, Color(COLOR_GLOW, 0.35 * f))
	_draw_sparks(f)


## Pita (persegi panjang) selebar 2*w sepanjang garis a-b.
func _fill_band(a: Vector2, b: Vector2, perp: Vector2, w: float, col: Color) -> void:
	var quad := PackedVector2Array([a + perp * w, b + perp * w, b - perp * w, a - perp * w])
	draw_colored_polygon(quad, col)


## Bintang 4-sudut (✦) di titik-titik percikan.
func _draw_sparks(fade: float) -> void:
	for s in _sparks:
		var at: Vector2 = s["at"]
		var sc: float = float(s["scale"]) * (0.6 + 0.4 * fade)
		var rot: float = float(s["rot"])
		var col := Color(COLOR_SPARK, 0.9 * fade)
		var r := 6.0 * sc
		var r2 := 1.6 * sc
		var pts := PackedVector2Array()
		for k in 4:
			var ang := rot + TAU * float(k) / 4.0
			pts.append(at + Vector2.from_angle(ang) * r)
			pts.append(at + Vector2.from_angle(ang + PI * 0.25) * r2)
		draw_colored_polygon(pts, col)
		draw_circle(at, r2 * 1.3, Color(1.0, 1.0, 1.0, fade))
