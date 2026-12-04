class_name WeaponHitboxDebug
extends Node2D
## Penanda hitbox senjata untuk DEBUG: busur merah di tempat yang benar-benar
## dicek senjata. Dinyalakan dari .tres senjata (mis. `show_hitbox` di
## MasamuraAction), jadi tidak pernah muncul di permainan biasa.
##
## Dipakai senjata lain juga: cukup panggil show_arc() tiap frame.

const FILL := Color(1.0, 0.25, 0.25, 0.18)
const EDGE := Color(1.0, 0.35, 0.35, 0.85)

var _radius := 0.0
var _half := 0.0
var _facing := 0.0


func _init() -> void:
	z_index = 100   # di atas sprite & efek, biar penanda tidak ketutupan


## Pasang busur: `at` pusatnya, `dir` arah tengah, `reach` jari-jari (pixel),
## `arc_degrees` lebar total. Panggil tiap frame selama hitbox aktif.
func show_arc(at: Vector2, dir: Vector2, reach: float, arc_degrees: float) -> void:
	global_position = at
	_radius = maxf(reach, 0.0)
	_half = deg_to_rad(clampf(arc_degrees, 0.0, 360.0)) * 0.5
	_facing = dir.angle()
	visible = true
	queue_redraw()


func hide_arc() -> void:
	visible = false


func _draw() -> void:
	if _radius <= 0.0 or _half <= 0.0:
		return
	var from := _facing - _half
	var steps := maxi(int(_half * 2.0 / 0.12), 6)
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in steps + 1:
		pts.append(Vector2.from_angle(from + _half * 2.0 * float(i) / float(steps)) * _radius)
	draw_colored_polygon(pts, FILL)
	# Garis tepi + dua sisi, supaya batas sudutnya jelas saat dipakai menebas.
	draw_arc(Vector2.ZERO, _radius, from, from + _half * 2.0, steps, EDGE, 1.0)
	draw_line(Vector2.ZERO, Vector2.from_angle(from) * _radius, EDGE, 1.0)
	draw_line(Vector2.ZERO, Vector2.from_angle(from + _half * 2.0) * _radius, EDGE, 1.0)
	# Arah tengah: garis putus pendek.
	draw_line(Vector2.ZERO, Vector2.from_angle(_facing) * _radius * 0.35,
		Color(1.0, 0.9, 0.4, 0.9), 1.0)
