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


## Jejak blur saat bos lenyap teleport: beberapa salinan sprite yang MELAR ke
## samping dengan pinggiran merah & biru (gaya video). Dipanggil di titik asal.
static func teleport_vanish(parent: Node, boss: Node2D) -> void:
	if parent == null or not parent.is_inside_tree() or boss == null:
		return
	var rig: Node = boss.get("rig")
	if rig == null or not rig.has_method("sprite"):
		return
	var spr: Sprite2D = rig.call("sprite")
	if spr == null or spr.texture == null:
		return
	# Tiga salinan: biru (geser kiri), putih (tengah), merah (geser kanan).
	var tints := [Color(0.4, 0.6, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.6), Color(1.0, 0.35, 0.45, 0.55)]
	var shifts := [-6.0, 0.0, 6.0]
	for i in tints.size():
		var g := Sprite2D.new()
		g.texture = spr.texture
		g.centered = spr.centered
		g.offset = spr.offset
		g.flip_h = spr.flip_h
		g.texture_filter = spr.texture_filter
		g.modulate = tints[i]
		g.z_index = 4
		parent.add_child(g)
		g.global_transform = spr.global_transform
		g.position += Vector2(shifts[i], 0.0)
		# Melar horizontal lalu memudar (seperti ditarik ke samping).
		var t := g.create_tween()
		t.set_parallel(true)
		t.tween_property(g, "scale", g.scale * Vector2(2.4, 0.7), LastBossConfig.TELEPORT_VANISH)
		t.tween_property(g, "position:x", g.position.x + shifts[i] * 3.0, LastBossConfig.TELEPORT_VANISH)
		t.tween_property(g, "modulate:a", 0.0, LastBossConfig.TELEPORT_VANISH)
		t.chain().tween_callback(g.queue_free)


## Kilauan penanda di titik tujuan selama bos "hilang" (sebelum muncul).
static func teleport_mark(parent: Node, at: Vector2) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	ArenaFx.ring(parent, at, 22.0, Color(0.7, 0.8, 1.0), 0.4)


## Letupan muncul teleport: ledakan bintang pink-putih + bola cahaya melebar.
static func teleport_appear(parent: Node, at: Vector2) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	ArenaFx.spawn(parent, ArenaFx.Kind.BOOM, at, Vector2.UP, 1.3, 0.0, Color(1.0, 0.7, 0.9))
	ArenaFx.ring(parent, at, 40.0, Color(1.0, 0.85, 1.0), 0.45)
	ArenaFx.spawn(parent, ArenaFx.Kind.SPAWN, at, Vector2.UP, 1.4, 0.0, Color(0.9, 0.8, 1.0))
