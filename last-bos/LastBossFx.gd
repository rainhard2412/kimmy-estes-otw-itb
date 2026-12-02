class_name LastBossFx
extends RefCounted
## Efek khusus Bos Terakhir yang DIGAMBAR LEWAT KODE (tanpa aset baru). Efek
## umum (percikan, ledakan) tetap memakai ArenaFx dari battle-new/.


## Kilat merah di mata saat bola keluar.
static func eye_flash(parent: Node, at: Vector2) -> void:
	ArenaFx.spawn(parent, ArenaFx.Kind.SHOT, at, Vector2.RIGHT, 1.1, 0.0, Color(1.0, 0.2, 0.2))


## Debu + cincin saat bos runtuh (mati).
static func collapse(parent: Node, at: Vector2) -> void:
	ArenaFx.spawn(parent, ArenaFx.Kind.BOOM, at, Vector2.UP, 2.0, 0.7, Color(1.0, 0.85, 0.4))
	ArenaFx.ring(parent, at, 90.0, Color(0.9, 0.5, 1.0), 0.6)


## Tanda "!" bercincin di atas kepala bos selama ancang-ancang skill.
static func windup_mark(c: CanvasItem, at: Vector2, strength: float, color: Color) -> void:
	var a := 0.4 + 0.5 * clampf(strength, 0.0, 1.0)
	if strength > 0.7 and int(Time.get_ticks_msec() / 60) % 2 == 0:
		a = 1.0
	var bob := sin(Time.get_ticks_msec() * 0.03) * 0.8
	var p := at + Vector2(0.0, bob)
	c.draw_rect(Rect2(p + Vector2(-1.2, -6.0), Vector2(2.4, 5.0)), Color(color, a))
	c.draw_rect(Rect2(p + Vector2(-1.2, 0.8), Vector2(2.4, 2.4)), Color(color, a))
	c.draw_arc(at, 8.0 + strength * 3.0, 0.0, TAU, 20, Color(color, a * 0.5), 1.0)
