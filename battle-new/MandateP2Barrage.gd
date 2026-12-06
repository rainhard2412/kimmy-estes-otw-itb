class_name MandateP2Barrage
extends Node2D
## Serangan LASER BARRAGE Mandate fase 2: retakan laser (MandateFracture, sama
## seperti fase 1) tersebar DI MANA SAJA di arena — boleh ratusan pixel dari Bara —
## lalu menembak SERENTAK tiga kali. Sebelum tiap tembakan semuanya MEMBIDIK ULANG
## ke tempat Bara berdiri saat itu, jadi berdiri diam = mati; garis peringatan
## selalu tampak supaya tiap tembakan bisa dibaca.
##
## Pemilik (MandatePhase2) membuatnya dengan start() lalu memanggil advance(dt, bara)
## tiap frame sampai mengembalikan true. Laser MENEMBUS kebal dash (aturan fase 1).
## Semua angka: ArenaConfig.MANDATE_P2_BARRAGE_*.

var arena: BattleArena = null
var boss: ArenaEnemy = null
var fractures: Array[MandateFracture] = []
var t := 0.0
var done := false
## Tembakan yang sudah dilepas (0..MANDATE_P2_BARRAGE_VOLLEYS).
var volleys_fired := 0

var _aim := Vector2.ZERO
## Bidikan sudah dikunci untuk tembakan ke berapa (1-based; 0 = belum sama sekali).
var _aimed_for := 0


static func start(arena_node: BattleArena, boss_node: ArenaEnemy,
		rng: RandomNumberGenerator) -> MandateP2Barrage:
	if arena_node == null or not is_instance_valid(arena_node) or not arena_node.is_inside_tree():
		return null
	var b := MandateP2Barrage.new()
	b.arena = arena_node
	b.boss = boss_node
	arena_node.fx_layer().add_child(b)
	b.build(rng)
	return b


## Titik-titik retakan: acak DI SELURUH arena (bukan lingkaran sekitar Bara).
## Statis & murni supaya bisa diuji tanpa arena.
static func layout(rng: RandomNumberGenerator, count := -1) -> Array[Vector2]:
	var n := count if count > 0 else rng.randi_range(
		ArenaConfig.MANDATE_P2_BARRAGE_COUNT.x, ArenaConfig.MANDATE_P2_BARRAGE_COUNT.y)
	var m := ArenaConfig.MANDATE_FRACTURE_MARGIN
	var out: Array[Vector2] = []
	for i in n:
		out.append(Vector2(
			rng.randf_range(m, ArenaConfig.ARENA_SIZE.x - m),
			rng.randf_range(m, ArenaConfig.ARENA_SIZE.y - m)))
	return out


## Detik (sejak mulai) tembakan ke-i dilepas: retakan membuka dulu, lalu satu
## tembakan setiap MANDATE_P2_BARRAGE_INTERVAL.
static func volley_time(i: int) -> float:
	return ArenaConfig.MANDATE_FRACTURE_OPEN_TIME + float(i + 1) * ArenaConfig.MANDATE_P2_BARRAGE_INTERVAL


## Total lama serangan (membuka + semua tembakan + menutup).
static func total_time() -> float:
	return volley_time(ArenaConfig.MANDATE_P2_BARRAGE_VOLLEYS - 1) \
		+ ArenaConfig.MANDATE_LASER_LINGER + ArenaConfig.MANDATE_FRACTURE_CLOSE_TIME


func build(rng: RandomNumberGenerator) -> void:
	for pos in layout(rng):
		var f := MandateFracture.new()
		f.dir = Vector2.DOWN   # dibidik ulang sebelum tembakan pertama
		f.has_laser = true
		add_child(f)
		f.global_position = pos
		f.refresh()
		fractures.append(f)


## Semua retakan menghadap `at` (dipanggil sebelum tiap tembakan).
func aim_all(at: Vector2) -> void:
	_aim = at
	for f in fractures:
		var to := at - f.global_position
		if to.length() > 1.0:
			f.dir = to.normalized()


func advance(dt: float, pl: ArenaActor) -> bool:
	if done:
		return true
	t += dt
	var open := ArenaConfig.MANDATE_FRACTURE_OPEN_TIME
	var last := volley_time(ArenaConfig.MANDATE_P2_BARRAGE_VOLLEYS - 1) + ArenaConfig.MANDATE_LASER_LINGER
	# Membuka, bertahan, lalu menutup di akhir.
	var p := 1.0
	if t < open:
		p = t / maxf(open, 0.001)
	elif t > last:
		p = 1.0 - (t - last) / maxf(total_time() - last, 0.001)
	# Bidik ulang SEKALI di awal tiap jendela peringatan, lalu TERKUNCI sampai
	# tembak (kalau terus mengikuti, tembakan selalu tepat di Bara = tak bisa dihindari).
	if volleys_fired < ArenaConfig.MANDATE_P2_BARRAGE_VOLLEYS and _aimed_for <= volleys_fired \
			and t >= _warn_start(volleys_fired):
		_aimed_for = volleys_fired + 1
		aim_all(pl.center() if pl != null and pl.is_alive() else ArenaConfig.ARENA_SIZE * 0.5)
	if volleys_fired < ArenaConfig.MANDATE_P2_BARRAGE_VOLLEYS and t >= volley_time(volleys_fired):
		_fire(pl)
	# Garis peringatan makin terang menuju tembakan berikutnya; hilang saat sinar menyala.
	var warn := _warn_alpha()
	for f in fractures:
		f.set_open(clampf(p, 0.0, 1.0))
		f.lane_length = CradleLaser.LENGTH
		f.lane_half_width = ArenaConfig.MANDATE_LASER_HALF_WIDTH
		f.lane_blink = false
		f.lane_alpha = warn
		if f.laser != null:
			f.laser.advance(dt)
			f.laser.visible = f.laser.is_firing()
		f.refresh()
	if t >= total_time():
		done = true
		queue_free()
	return done


## 0..1 kecerahan garis peringatan: naik dari awal jendela peringatan ke
## tembakan berikutnya, 0 selama sinar masih menyala.
func _warn_alpha() -> float:
	if volleys_fired >= ArenaConfig.MANDATE_P2_BARRAGE_VOLLEYS:
		return 0.0
	var next := volley_time(volleys_fired)
	var prev := _warn_start(volleys_fired)
	if t < prev:
		return 0.0   # sinar tembakan sebelumnya masih menyala
	var k := clampf((t - prev) / maxf(next - prev, 0.001), 0.0, 1.0)
	return lerpf(ArenaConfig.MANDATE_LASER_WARN_MIN_ALPHA, 1.0, k)


## Detik jendela peringatan tembakan ke-i mulai (= saat bidikannya dikunci):
## yang pertama sejak awal, berikutnya begitu sinar tembakan sebelumnya surut.
static func _warn_start(i: int) -> float:
	return 0.0 if i <= 0 else volley_time(i - 1) + ArenaConfig.MANDATE_LASER_LINGER


func _fire(pl: ArenaActor) -> void:
	volleys_fired += 1
	var hit := false
	for f in fractures:
		f.laser.fire()
		# Hitscan sekali per retakan, MENEMBUS kebal dash. Kebal setelah kena pukul
		# tetap berlaku, jadi satu tembakan melukai paling banyak sekali.
		if hit or arena == null or not is_instance_valid(arena):
			continue
		if pl is ArenaPlayer and pl.is_alive() and not (pl as ArenaPlayer).is_hurt_invulnerable() \
				and CradleBeam.hits(f.global_position, f.dir, ArenaConfig.MANDATE_LASER_HALF_WIDTH,
					pl.center(), pl.radius, ArenaConfig.CRADLE_HIT_GRACE):
			hit = true
			arena.on_enemy_piercing_hit(boss, ArenaConfig.MANDATE_P2_BARRAGE_DAMAGE, f.dir,
				ArenaConfig.MANDATE_P2_BARRAGE_KNOCKBACK)
