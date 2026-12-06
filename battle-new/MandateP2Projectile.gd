class_name MandateP2Projectile
extends Node2D
## Proyektil serangan EDGEBALL Mandate fase 2. Memakai gambar bintang A Cradle
## (cradle-star.png + ekornya), diwarnai biru — tanpa aset baru. Empat fase:
##   MUNCUL : skala kecil + gelap (jauh di "latar"), tumbuh ke depan. TIDAK melukai.
##   MENETAP: sudah di depan, melambat dari laju hanyut ke diam.
##   DIAM   : berhenti sebentar (masih di fase MENETAP sampai lajunya ~0).
##   MERAYAP: merangkak pelan ke bola tujuan; lenyap saat sampai.
## Melukai Bara (sekali) sejak selesai MUNCUL dan selama MERAYAP; dash
## MENYELAMATKAN (uji kebal biasa). Semua angka: ArenaConfig.MANDATE_P2_PROJ_*.

enum Phase { EMERGE, SETTLE, CRAWL }

var arena: BattleArena = null
## Titik tujuan (pusat bola yang menyedotnya). Diisi saat dibuat.
var target := Vector2.ZERO

var _phase := Phase.EMERGE
var _t := 0.0
var _vel := Vector2.ZERO
var _dead := false
var _sprite := Sprite2D.new()
var _trail := Sprite2D.new()
var _radius := ArenaConfig.MANDATE_P2_PROJ_RADIUS


## Buat satu proyektil di `at` (dunia) yang akan merayap ke `orb`. Arah hanyut acak.
static func spawn(parent: Node, arena_node: BattleArena, at: Vector2, orb: Vector2,
		rng: RandomNumberGenerator) -> MandateP2Projectile:
	var p := MandateP2Projectile.new()
	p.arena = arena_node
	p.target = orb
	p.position = at
	p._vel = Vector2.from_angle(rng.randf() * TAU) * ArenaConfig.MANDATE_P2_PROJ_DRIFT
	p.z_index = 6
	parent.add_child(p)
	return p


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var trail_tex := ArenaArt.cradle_star_trail_texture()
	_trail.texture = trail_tex
	_trail.modulate = ArenaConfig.MANDATE_P2_PROJ_TINT
	_trail.modulate.a = 0.25
	var th := maxf(float(trail_tex.get_height()), 1.0)
	var tk := (_radius * 2.0) / th
	_trail.scale = Vector2(tk, tk)
	_trail.z_index = -1
	add_child(_trail)

	var star := ArenaArt.cradle_star_texture()
	_sprite.texture = star
	_sprite.modulate = ArenaConfig.MANDATE_P2_PROJ_TINT
	var side := minf(star.get_width(), star.get_height())
	var k := (_radius * 2.0) / maxf(side, 1.0)
	_sprite.scale = Vector2(k, k)
	add_child(_sprite)
	_apply_depth(ArenaConfig.MANDATE_P2_PROJ_START_SCALE)


## Sudah bisa melukai? (selesai muncul dari latar)
func is_dangerous() -> bool:
	return not _dead and _phase != Phase.EMERGE


## Majukan `dt` detik (waktu dunia). true = sudah lenyap (diserap bola / kena).
func advance(dt: float, pl: ArenaActor) -> bool:
	if _dead:
		return true
	_t += dt
	match _phase:
		Phase.EMERGE:
			var k := clampf(_t / maxf(ArenaConfig.MANDATE_P2_PROJ_EMERGE, 0.01), 0.0, 1.0)
			_apply_depth(lerpf(ArenaConfig.MANDATE_P2_PROJ_START_SCALE, 1.0, k))
			position += _vel * dt
			if k >= 1.0:
				_phase = Phase.SETTLE
				_t = 0.0
		Phase.SETTLE:
			# Melambat ke diam; begitu hampir berhenti, mulai merayap ke bola.
			_vel = _vel.move_toward(Vector2.ZERO,
				ArenaConfig.MANDATE_P2_PROJ_DRIFT / maxf(ArenaConfig.MANDATE_P2_PROJ_SETTLE, 0.01) * dt)
			position += _vel * dt
			if _vel.length() <= 2.0:
				_phase = Phase.CRAWL
		Phase.CRAWL:
			var to := target - position
			var step := ArenaConfig.MANDATE_P2_PROJ_CRAWL * dt
			if to.length() <= step:
				_vanish()
				return true
			position += to.normalized() * step
	_hit_player(pl)
	return _dead


func _apply_depth(s: float) -> void:
	# Skala & kegelapan menipu kedalaman: kecil + gelap = jauh di latar.
	scale = Vector2.ONE * s
	var dark := lerpf(ArenaConfig.MANDATE_P2_PROJ_FAR_DARK, 1.0,
		clampf((s - ArenaConfig.MANDATE_P2_PROJ_START_SCALE)
			/ maxf(1.0 - ArenaConfig.MANDATE_P2_PROJ_START_SCALE, 0.01), 0.0, 1.0))
	modulate = Color(dark, dark, dark, 1.0)


func _hit_player(pl: ArenaActor) -> void:
	if not is_dangerous() or arena == null or not is_instance_valid(arena):
		return
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return
	if pl.center().distance_to(position) <= pl.radius + _radius * scale.x - ArenaConfig.CRADLE_HIT_GRACE:
		arena.on_enemy_projectile_hit(ArenaConfig.MANDATE_P2_PROJ_DAMAGE,
			(pl.center() - position).normalized(), ArenaConfig.MANDATE_P2_PROJ_KNOCKBACK)
		_vanish()


func _vanish() -> void:
	if _dead:
		return
	_dead = true
	queue_free()
