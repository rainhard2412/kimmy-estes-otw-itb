class_name ArenaProjectile
extends Node2D
## Peluru yang terbang lurus. Dipakai dua pihak:
##   - Bara : bola api serangan dasar (sedikit "homing" supaya auto-aim tetap kena
##            musuh yang bergerak, tapi tidak bisa belok tajam)
##   - Panah: panah ungu pemanah. Sesuai desain, terbang LURUS terus ke arah
##            tembakan sampai kena Bara, kena asteroid, atau keluar batas.
##
## Tidak memakai node fisika: tiap frame cukup cek jarak ke target & asteroid.
## Itu lebih murah, deterministik, dan peluru cepat tidak bisa "tembus" karena
## pengecekan dilakukan sepanjang garis gerak (swept), bukan hanya di titik akhir.
##
## Gambar dibuat lewat kode (tidak ada sprite panah terpisah di aset; panah di
## sprite pemanah menempel ke badannya). Lihat HANDOFF.md untuk aset yang bisa
## menggantikan ini nanti.

enum Team { PLAYER, ENEMY }

const TRAIL_POINTS := 7
const ARROW_COLOR := Color(0.87, 0.5, 1.0)
const ARROW_CORE := Color(1.0, 0.85, 1.0)
const ORB_COLOR := Color(1.0, 0.6, 0.18)
const ORB_CORE := Color(1.0, 0.96, 0.75)

var team := Team.PLAYER
var velocity := Vector2.ZERO
var damage := 1
var radius := 3.0
var knockback := 50.0
## Target yang dikejar pelan-pelan (hanya untuk peluru Bara). Boleh null.
var homing_target: Node2D = null
## Opsional: proyektil digambar dengan texture ini (mis. bola api Mbah Bagas)
## alih-alih panah/bola yang digambar kode. Diskalakan supaya sisi pendek
## gambarnya = diameter tabrakan (2 x radius).
var sprite_texture: Texture2D = null
## Warna ekor peluru Bara (panah musuh selalu ungu).
var trail_color := ORB_COLOR
## Kecepatan belok maksimum, radian per detik.
var homing_turn := 3.2
var arena: BattleArena = null
## Batas umur supaya tidak ada peluru yatim yang hidup selamanya.
var max_life := 4.0

var _life := 0.0
var _trail: Array[Vector2] = []
var _dead := false


## `tex` opsional: kalau diisi, proyektil memakai gambar itu (bola api Mbah
## Bagas) alih-alih panah/bola yang digambar kode.
static func fire(parent: Node, arena_node: BattleArena, from: Vector2, dir: Vector2, speed: float,
		team_value: int, dmg: int, r: float, kb: float, tex: Texture2D = null) -> ArenaProjectile:
	var p := ArenaProjectile.new()
	p.arena = arena_node
	p.team = team_value
	p.position = from
	p.velocity = dir.normalized() * speed if dir.length_squared() > 0.0001 else Vector2.RIGHT * speed
	p.damage = dmg
	p.radius = r
	p.knockback = kb
	p.sprite_texture = tex   # harus sebelum add_child: dipakai di _ready
	p.z_index = 8
	parent.add_child(p)
	return p


func _ready() -> void:
	rotation = velocity.angle()
	_trail.append(global_position)
	if sprite_texture != null:
		var spr := Sprite2D.new()
		spr.texture = sprite_texture
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var side := minf(sprite_texture.get_width(), sprite_texture.get_height())
		var k := (radius * 2.0) / maxf(side, 1.0)
		spr.scale = Vector2(k, k)
		# Gambar bola api menghadap ke kanan-atas dengan ekor di kiri; node ini
		# sudah diputar searah velocity, jadi cukup dipasang lurus.
		add_child(spr)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var ts := 1.0
	if arena != null and is_instance_valid(arena):
		ts = arena.time_scale
	var dt := delta * ts
	_life += dt
	if _life > max_life:
		_vanish(false)
		return

	if team == Team.PLAYER and homing_target != null:
		if not is_instance_valid(homing_target) or not (homing_target as ArenaActor).is_alive():
			homing_target = null
		else:
			var want := ((homing_target as ArenaActor).center() - global_position).angle()
			var cur := velocity.angle()
			var turn := clampf(wrapf(want - cur, -PI, PI), -homing_turn * dt, homing_turn * dt)
			velocity = velocity.rotated(turn)

	var from := global_position
	var to := from + velocity * dt
	if _check_hits(from, to):
		return
	global_position = to
	rotation = velocity.angle()

	_trail.append(global_position)
	while _trail.size() > TRAIL_POINTS:
		_trail.pop_front()

	# Keluar arena (dengan sedikit kelonggaran supaya kelihatan keluar layar).
	var size := ArenaConfig.ARENA_SIZE
	var pad := 24.0
	if to.x < -pad or to.y < -pad or to.x > size.x + pad or to.y > size.y + pad:
		_vanish(false)
		return
	queue_redraw()


## Cek tabrakan sepanjang garis from->to. true kalau peluru habis.
func _check_hits(from: Vector2, to: Vector2) -> bool:
	if arena == null or not is_instance_valid(arena):
		return false
	# 1) asteroid menahan peluru kedua pihak
	for ob: Dictionary in arena.obstacles():
		var c: Vector2 = ob["pos"]
		if _segment_hits(from, to, c, float(ob["radius"]) + radius):
			global_position = _closest(from, to, c)
			ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.HIT, global_position, -velocity, 0.6)
			_vanish(true)
			return true
	# 2) target lawan
	if team == Team.PLAYER:
		for e: ArenaActor in arena.living_enemies():
			if _segment_hits(from, to, e.center(), e.radius + radius):
				var at := _closest(from, to, e.center())
				# Musuh yang baru muncul masih kebal: peluru TIDAK ikut hilang,
				# kalau tidak tembakannya seolah lenyap tanpa sebab.
				if arena.on_player_projectile_hit(e, damage, velocity.normalized(), knockback) <= 0:
					continue
				global_position = at
				_vanish(true)
				return true
	else:
		var pl: ArenaActor = arena.player_actor()
		if pl != null and pl.is_alive() and not pl.is_invulnerable() \
				and _segment_hits(from, to, pl.center(), pl.radius + radius):
			global_position = _closest(from, to, pl.center())
			arena.on_enemy_projectile_hit(damage, velocity.normalized(), knockback)
			_vanish(true)
			return true
	return false


## true kalau titik `c` berjarak <= r dari segmen a-b.
static func _segment_hits(a: Vector2, b: Vector2, c: Vector2, r: float) -> bool:
	return _closest(a, b, c).distance_squared_to(c) <= r * r


static func _closest(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.000001:
		return a
	var t := clampf((c - a).dot(ab) / len2, 0.0, 1.0)
	return a + ab * t


func _vanish(_hit: bool) -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	# Ekor memudar sebentar supaya hilangnya tidak tiba-tiba.
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.08)
	t.tween_callback(queue_free)


func _draw() -> void:
	# Ekor: digambar di ruang lokal (node diputar searah velocity).
	var n := _trail.size()
	for i in range(n - 1):
		var a := to_local(_trail[i])
		var b := to_local(_trail[i + 1])
		var k := float(i + 1) / float(n)
		var col := ARROW_COLOR if team == Team.ENEMY else trail_color
		draw_line(a, b, Color(col.r, col.g, col.b, 0.55 * k), maxf(radius * 1.4 * k, 1.0))
	if sprite_texture != null:
		return   # gambar sprite sudah dipasang di _ready
	if team == Team.ENEMY:
		_draw_arrow()
	else:
		_draw_orb()


## Panah ungu bercahaya, warna diambil dari efek panah di sprite pemanah.
func _draw_arrow() -> void:
	draw_line(Vector2(-9, 0), Vector2(3, 0), Color(0.12, 0.05, 0.16), 2.0)
	draw_line(Vector2(-9, 0), Vector2(3, 0), ARROW_COLOR, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(2, -3), Vector2(2, 3)]), ARROW_CORE)
	draw_line(Vector2(-9, -2), Vector2(-6, 0), ARROW_COLOR, 1.0)
	draw_line(Vector2(-9, 2), Vector2(-6, 0), ARROW_COLOR, 1.0)
	draw_circle(Vector2(5, 0), 2.0, Color(ARROW_COLOR.r, ARROW_COLOR.g, ARROW_COLOR.b, 0.35))


## Bola api Bara.
func _draw_orb() -> void:
	draw_circle(Vector2.ZERO, radius + 1.5, Color(ORB_COLOR.r, ORB_COLOR.g, ORB_COLOR.b, 0.35))
	draw_circle(Vector2.ZERO, radius, ORB_COLOR)
	draw_circle(Vector2(0.8, -0.4), radius * 0.5, ORB_CORE)
