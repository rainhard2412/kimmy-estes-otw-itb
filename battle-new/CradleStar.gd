class_name CradleStar
extends Node2D
## Bintang serangan attack_4 A Cradle. Bukan ArenaProjectile biasa: ia punya
## gerak empat fase sendiri (ArenaProjectile tidak bisa melambat / mengejar untuk
## pihak musuh). Fase:
##   1) SEBAR  : terbang ke samping Cradle dengan laju tetap selama OUT_TIME.
##   2) LAMBAT : melambat ke SLOW_MULT x laju, lalu mulai membidik Bara.
##   3) KEJAR  : belok lembut ke Bara (HOME_TURN rad/dtk) sambil kembali ke laju
##               penuh. Homing BERHENTI kira-kira HOME_STOP_LEAD detik sebelum
##               mengenai Bara, jadi dodge saat terakhir selalu berhasil.
##   4) LURUS  : setelah homing berhenti, terbang lurus pada arah terkunci.
## Menembus asteroid (sesuai desain). Melukai Bara sekali lalu lenyap; hilang
## juga kalau keluar arena atau umurnya habis.
##
## Semua angka di ArenaConfig (CRADLE_SWARM_*). Ukuran bintang = hitbox-nya;
## gambar & ekor diskalakan supaya yang tampak = yang melukai.

enum Phase { OUT, SLOW, CHASE, STRAIGHT }

var arena: BattleArena = null
var velocity := Vector2.ZERO
var radius := 6.0
var damage := 4
var knockback := 90.0
var out_speed := 150.0    ## laju fase SEBAR bintang ini (diacak saat dibuat)

var _phase := Phase.OUT
var _life := 0.0
var _dead := false
var _held := true    ## true = masih menempel di ujung jari (belum dilepas)
var _sprite := Sprite2D.new()
var _trail_sprite := Sprite2D.new()


## Buat satu bintang yang MENEMPEL di ujung jari. Pemiliknya menaruhnya di
## tempat tiap frame sampai memanggil release(). `dir_out` = arah sebar nanti,
## `speed` = laju sebarnya (0 = ambil tengah rentang CRADLE_SWARM_OUT_SPEED).
static func fire(parent: Node, arena_node: BattleArena, from: Vector2, dir_out: Vector2,
		speed := 0.0) -> CradleStar:
	var s := CradleStar.new()
	s.arena = arena_node
	s.position = from
	s.radius = ArenaConfig.CRADLE_SWARM_STAR_RADIUS
	s.damage = ArenaConfig.CRADLE_SWARM_DAMAGE
	s.knockback = ArenaConfig.CRADLE_SWARM_KNOCKBACK
	var d := dir_out.normalized() if dir_out.length_squared() > 0.0001 else Vector2.RIGHT
	var spd := speed
	if spd <= 0.0:
		spd = (ArenaConfig.CRADLE_SWARM_OUT_SPEED.x + ArenaConfig.CRADLE_SWARM_OUT_SPEED.y) * 0.5
	s.out_speed = spd
	s.velocity = d * spd
	s.z_index = 8
	parent.add_child(s)
	return s


## Tetap menempel di ujung jari (tidak bergerak) sampai dilepas.
func hold() -> void:
	_held = true


## Masih menempel di ujung jari (belum terbang)?
func is_held() -> bool:
	return _held


## Mulai terbang menyebar. `straight` = langsung fase LURUS: terbang lurus
## dengan laju tetap, tanpa melambat & tanpa mengejar (ledakan kepala attack_4).
func release(straight := false) -> void:
	_held = false
	_life = 0.0
	_phase = Phase.STRAIGHT if straight else Phase.OUT


func _ready() -> void:
	# Ekor: gambar cradle-star-trail, kepalanya di titik bintang dan badannya
	# memanjang ke BELAKANG arah gerak. Dipasang sebagai sprite (bukan garis
	# digambar kode) supaya ekornya memakai gambar buatan pemilik.
	var trail_tex := ArenaArt.cradle_star_trail_texture()
	_trail_sprite.texture = trail_tex
	_trail_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var th := maxf(float(trail_tex.get_height()), 1.0)
	var tk := (radius * 2.0) / th           # tinggi ekor = diameter bintang
	_trail_sprite.scale = Vector2(tk, tk)
	# Ekornya kira-kira simetris, jadi dipusatkan di bintang lalu diputar searah
	# gerak: terbaca sebagai garis cahaya yang menembus bintang.
	_trail_sprite.z_index = -2              # di bawah bintang
	_trail_sprite.modulate.a = 0.3
	add_child(_trail_sprite)

	_sprite.texture = ArenaArt.cradle_star_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var side := minf(_sprite.texture.get_width(), _sprite.texture.get_height())
	var k := (radius * 2.0) / maxf(side, 1.0)
	_sprite.scale = Vector2(k, k)
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var ts := 1.0
	if arena != null and is_instance_valid(arena):
		ts = arena.time_scale
	var dt := delta * ts
	if dt <= 0.0:
		return
	# Masih menempel di ujung jari: diam, tidak terbang & tidak melukai.
	if _held:
		_trail_sprite.visible = false
		return
	_trail_sprite.visible = true
	_life += dt
	if _life > ArenaConfig.CRADLE_SWARM_MAX_LIFE:
		_vanish()
		return

	_advance_phase(dt)

	var from := global_position
	var to := from + velocity * dt
	if _hit_player(from, to):
		return
	global_position = to

	# Bintang tidak berputar; ekornya selalu lurus di belakang arah gerak.
	_trail_sprite.rotation = velocity.angle() + PI   # dibalik: tanpa ini ekornya di DEPAN bintang

	var size := ArenaConfig.ARENA_SIZE
	var pad := 24.0
	if to.x < -pad or to.y < -pad or to.x > size.x + pad or to.y > size.y + pad:
		_vanish()
		return


## Gerak empat fase. Waktu fase dihitung dari _life (detik waktu dunia).
func _advance_phase(dt: float) -> void:
	var pl := _player()
	match _phase:
		Phase.OUT:
			if _life >= ArenaConfig.CRADLE_SWARM_OUT_TIME:
				_phase = Phase.SLOW
		Phase.SLOW:
			# Melambat cepat; begitu cukup pelan, mulai mengejar. Patokannya laju
			# SEBAR bintang ini sendiri (tiap bintang berbeda, lihat out_speed).
			var slow := out_speed * ArenaConfig.CRADLE_SWARM_SLOW_MULT
			var target := velocity.normalized() * slow
			velocity = velocity.move_toward(target, out_speed * 6.0 * dt)
			if velocity.length() <= slow + 1.0:
				_phase = Phase.CHASE
		Phase.CHASE:
			if pl == null or not pl.is_alive():
				_phase = Phase.STRAIGHT
				return
			# Homing berhenti kira-kira saat "hampir kena": jarak <= laju kejar x
			# jeda. Setelah itu arah terkunci (fase LURUS), jadi dodge terlambat tetap bisa.
			var to_pl := pl.center() - global_position
			if to_pl.length() <= ArenaConfig.CRADLE_SWARM_CHASE_SPEED * ArenaConfig.CRADLE_SWARM_HOME_STOP_LEAD:
				velocity = velocity.normalized() * ArenaConfig.CRADLE_SWARM_CHASE_SPEED
				_phase = Phase.STRAIGHT
				return
			var want := to_pl.angle()
			var cur := velocity.angle()
			var turn := clampf(wrapf(want - cur, -PI, PI),
				-ArenaConfig.CRADLE_SWARM_HOME_TURN * dt, ArenaConfig.CRADLE_SWARM_HOME_TURN * dt)
			var spd := move_toward(velocity.length(), ArenaConfig.CRADLE_SWARM_CHASE_SPEED,
				ArenaConfig.CRADLE_SWARM_CHASE_SPEED * 3.0 * dt)
			velocity = velocity.rotated(turn).normalized() * spd
		Phase.STRAIGHT:
			pass


func _hit_player(from: Vector2, to: Vector2) -> bool:
	if arena == null or not is_instance_valid(arena):
		return false
	var pl: ArenaActor = arena.player_actor()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return false
	var reach := pl.radius + radius - ArenaConfig.CRADLE_HIT_GRACE
	if ArenaProjectile._segment_hits(from, to, pl.center(), maxf(reach, 1.0)):
		arena.on_enemy_projectile_hit(damage, velocity.normalized(), knockback)
		_vanish()
		return true
	return false


func _player() -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.player_actor()


func _vanish() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.08)
	t.tween_callback(queue_free)
