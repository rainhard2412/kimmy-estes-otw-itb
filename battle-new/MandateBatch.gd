class_name MandateBatch
extends Node2D
## Satu rentetan retakan kecil Mandate of Heaven, setelah retakan besar pecah.
## Pemilik (ArenaEnemy) membuatnya dengan MandateBatch.start() lalu memanggil
## advance(dt, bara) tiap frame (dt = waktu dunia) sampai mengembalikan true.
##
## LASER   : 8-12 retakan di sudut/jarak acak sekeliling tempat Bara berdiri,
##           semuanya menghadap titik itu (bidikan TERKUNCI, tidak mengikuti).
##           Membuka bersama (garis peringatan makin terang) -> menembak serentak
##           saat frame 5 -> menyala sebentar -> menutup. Uji kena SEKALI saat
##           tembak, MENEMBUS kebal dash.
## TENTAKEL: empat retakan di utara/timur/selatan/barat Bara, mengikutinya.
##           Searah jarum jam dari utara, bergiliran memanjangkan tentakel lurus
##           sepanjang sumbunya. Kena pukul biasa (dash menyelamatkan).
## Semua angka: ArenaConfig.MANDATE_*.

enum Kind { LASER, TENTACLE }

var kind := Kind.LASER
var arena: BattleArena = null
var boss: ArenaEnemy = null
var t := 0.0
var done := false
var fractures: Array[MandateFracture] = []
## Titik yang dibidik semua laser (tempat Bara berdiri saat rentetan dimulai).
var aim_point := Vector2.ZERO

var _fired := false
var _tent_hit: Array[bool] = [false, false, false, false]


## Mulai rentetan di lapisan efek arena. null kalau arena tidak siap.
static func start(arena_node: BattleArena, boss_node: ArenaEnemy, k: Kind,
		pl: ArenaActor, rng: RandomNumberGenerator) -> MandateBatch:
	if arena_node == null or not is_instance_valid(arena_node) or not arena_node.is_inside_tree():
		return null
	var b := MandateBatch.new()
	b.arena = arena_node
	b.boss = boss_node
	b.kind = k
	arena_node.fx_layer().add_child(b)
	b.build(pl, rng)
	return b


## Satu bunyi sekali putar di `host` (bukan di node yang bisa lenyap duluan).
static func play_sfx(host: Node, stream: AudioStream, db: float) -> void:
	if host == null or not host.is_inside_tree() or stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func clamp_to_arena(p: Vector2) -> Vector2:
	var m := ArenaConfig.MANDATE_FRACTURE_MARGIN
	return p.clamp(Vector2(m, m), ArenaConfig.ARENA_SIZE - Vector2(m, m))


## Tata letak laser: 8-12 retakan, sudut & jarak bebas acak (boleh bertumpuk),
## dijepit ke arena. Tiap `dir` menunjuk ke `aim` dari posisi yang SUDAH dijepit.
## Statis & murni supaya bisa disimulasikan tanpa arena.
static func laser_layout(aim: Vector2, rng: RandomNumberGenerator, count := -1) -> Array[Dictionary]:
	var n := count if count > 0 else rng.randi_range(ArenaConfig.MANDATE_LASER_COUNT.x, ArenaConfig.MANDATE_LASER_COUNT.y)
	var out: Array[Dictionary] = []
	for i in n:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(ArenaConfig.MANDATE_LASER_DISTANCE.x, ArenaConfig.MANDATE_LASER_DISTANCE.y)
		var pos := clamp_to_arena(aim + Vector2.from_angle(ang) * dist)
		var to := aim - pos
		var d := to.normalized() if to.length() > 1.0 else -Vector2.from_angle(ang)
		out.append({"pos": pos, "dir": d})
	return out


## Posisi dan arah tusukan empat tentakel: utara, timur, selatan, barat (searah
## jarum jam). `offset` = letak retakan terhadap Bara; tentakel menuju Bara.
static func tentacle_slots() -> Array[Dictionary]:
	var d := ArenaConfig.MANDATE_TENTACLE_DISTANCE
	var out: Array[Dictionary] = []
	for off: Vector2 in [Vector2(0, -d), Vector2(d, 0), Vector2(0, d), Vector2(-d, 0)]:
		out.append({"offset": off, "dir": -off.normalized()})
	return out


## Lama satu tusukan (memanjang + bertahan + menarik). Tusukan berikutnya mulai
## persis setelah ini; garis peringatan berikutnya muncul begitu ini mulai.
static func tentacle_slot_time() -> float:
	return ArenaConfig.MANDATE_TENTACLE_EXTEND + ArenaConfig.MANDATE_TENTACLE_HOLD + ArenaConfig.MANDATE_TENTACLE_RETRACT


## Detik (sejak rentetan mulai) tusukan ke-i dimulai.
static func tentacle_start(i: int) -> float:
	return ArenaConfig.MANDATE_FRACTURE_OPEN_TIME + ArenaConfig.MANDATE_TENTACLE_FIRST_TELEGRAPH \
		+ float(i) * tentacle_slot_time()


## Detik garis peringatan tusukan ke-i mulai tampak: yang pertama begitu retakan
## terbuka penuh, sisanya begitu tusukan sebelumnya MULAI memanjang.
static func telegraph_start(i: int) -> float:
	return ArenaConfig.MANDATE_FRACTURE_OPEN_TIME if i == 0 else tentacle_start(i - 1)


## Total lama rentetan tentakel (membuka + 4 tusukan + menutup).
static func tentacle_total_time() -> float:
	return tentacle_start(4) + ArenaConfig.MANDATE_FRACTURE_CLOSE_TIME


## Total lama rentetan laser.
static func laser_total_time() -> float:
	return ArenaConfig.MANDATE_FRACTURE_OPEN_TIME + ArenaConfig.MANDATE_LASER_LINGER \
		+ ArenaConfig.MANDATE_FRACTURE_CLOSE_TIME


## Panjang tentakel 0..1 pada detik `u` sejak tusukannya mulai (negatif = belum).
static func tentacle_extension(u: float) -> float:
	var ext := ArenaConfig.MANDATE_TENTACLE_EXTEND
	var hold := ArenaConfig.MANDATE_TENTACLE_HOLD
	var ret := ArenaConfig.MANDATE_TENTACLE_RETRACT
	if u <= 0.0:
		return 0.0
	if u < ext:
		var k := u / maxf(ext, 0.001)
		return 1.0 - (1.0 - k) * (1.0 - k)   # menusuk cepat, melambat di ujung
	if u < ext + hold:
		return 1.0
	if u < ext + hold + ret:
		return 1.0 - (u - ext - hold) / maxf(ret, 0.001)
	return 0.0


## Tentakel selebar penuh sampai TAPER_START panjangnya, lalu meruncing ke ujung.
## Uji lingkaran (pusat `pos`, radius `r`) terhadap daerah kena: lebar = lebar
## gambar x MANDATE_TENTACLE_HIT_WIDTH. `grace` dikurangi dari jangkauan.
static func tentacle_hits(base: Vector2, dir: Vector2, length: float, pos: Vector2,
		r: float, grace := 0.0) -> bool:
	var d := dir.normalized()
	if length <= 0.0 or d.length_squared() < 0.0001:
		return false
	var rel := pos - base
	var along := rel.dot(d)
	if along < -r or along > length + r:
		return false
	var tt := clampf(along, 0.0, length) / length
	var ts := ArenaConfig.MANDATE_TENTACLE_TAPER_START
	var taper := 1.0 if tt <= ts else clampf((1.0 - tt) / maxf(1.0 - ts, 0.001), 0.0, 1.0)
	var half := ArenaConfig.MANDATE_TENTACLE_WIDTH * 0.5 * ArenaConfig.MANDATE_TENTACLE_HIT_WIDTH * taper
	return absf(rel.cross(d)) <= maxf(half + r - grace, 0.0)


func build(pl: ArenaActor, rng: RandomNumberGenerator) -> void:
	aim_point = pl.center() if pl != null else ArenaConfig.ARENA_SIZE * 0.5
	if kind == Kind.LASER:
		for slot in laser_layout(aim_point, rng):
			_add_fracture(slot["pos"], slot["dir"], true, Vector2.ZERO)
	else:
		for slot in tentacle_slots():
			var off: Vector2 = slot["offset"]
			# Formasi tidak dijepit ke arena: dekat dinding retakan boleh di luar layar.
			_add_fracture(aim_point + off, slot["dir"], false, off)


func _add_fracture(pos: Vector2, d: Vector2, laser: bool, off: Vector2) -> void:
	var f := MandateFracture.new()
	f.dir = d
	f.has_laser = laser
	f.offset = off
	add_child(f)
	f.global_position = pos
	f.refresh()
	fractures.append(f)


## Majukan `dt` detik (waktu dunia). true = rentetan selesai (node sudah dibebaskan).
func advance(dt: float, pl: ArenaActor) -> bool:
	if done:
		return true
	t += dt
	if kind == Kind.LASER:
		_step_laser(dt, pl)
	else:
		_step_tentacle(dt, pl)
	if t >= (laser_total_time() if kind == Kind.LASER else tentacle_total_time()):
		done = true
		queue_free()
	return done


func _open_progress(end_open: float, end_total: float) -> float:
	var open := ArenaConfig.MANDATE_FRACTURE_OPEN_TIME
	if t < open:
		return t / maxf(open, 0.001)
	if t < end_open:
		return 1.0
	return 1.0 - (t - end_open) / maxf(end_total - end_open, 0.001)


# ------------------------------------------------------------------ laser

func _step_laser(dt: float, pl: ArenaActor) -> void:
	var open := ArenaConfig.MANDATE_FRACTURE_OPEN_TIME
	var end_open := open + ArenaConfig.MANDATE_LASER_LINGER
	var p := _open_progress(end_open, laser_total_time())
	if t >= open and not _fired:
		_fire_lasers(pl)
	var warn := minf(t / maxf(open, 0.001), 1.0)
	for f in fractures:
		f.set_open(p)
		# Garis peringatan terkunci sejak frame 1, makin terang sampai menembak;
		# begitu menembak diganti sinarnya, dan setelah sinar surut tidak ada sisa.
		f.lane_length = CradleLaser.LENGTH
		f.lane_half_width = ArenaConfig.MANDATE_LASER_HALF_WIDTH
		f.lane_blink = false
		f.lane_alpha = 0.0 if _fired else lerpf(ArenaConfig.MANDATE_LASER_WARN_MIN_ALPHA, 1.0, warn)
		if f.laser != null:
			f.laser.advance(dt)
			f.laser.visible = _fired and f.laser.is_firing()
		f.refresh()


func _fire_lasers(pl: ArenaActor) -> void:
	_fired = true
	MandateBatch.play_sfx(arena.fx_layer() if arena != null else null,
		ArenaConfig.MANDATE_SFX_LASER, ArenaConfig.MANDATE_SFX_LASER_DB)
	for f in fractures:
		f.laser.fire()
		# Hitscan: diuji SEKALI, menembus dash. Kebal setelah kena pukul tetap
		# berlaku, jadi satu rentetan melukai paling banyak sekali.
		if arena != null and is_instance_valid(arena) and pl is ArenaPlayer and pl.is_alive() \
				and not (pl as ArenaPlayer).is_hurt_invulnerable() \
				and CradleBeam.hits(f.global_position, f.dir, ArenaConfig.MANDATE_LASER_HALF_WIDTH,
					pl.center(), pl.radius, ArenaConfig.CRADLE_HIT_GRACE):
			arena.on_enemy_piercing_hit(boss, ArenaConfig.MANDATE_LASER_DAMAGE, f.dir,
				ArenaConfig.MANDATE_LASER_KNOCKBACK)


# ------------------------------------------------------------------ tentakel

## Indeks (0..3) tusukan yang sedang / akan berjalan; menentukan sumbu cepat.
func attacker_index() -> int:
	var rel := t - tentacle_start(0)
	return clampi(floori(rel / tentacle_slot_time()), 0, 3)


## Kecepatan ikut Bara (px/detik): `which` = &"fast" | &"slow". Angka dari data
## bos (bisa ditimpa di Inspector), kalau tidak ada dari ArenaConfig.
func follow_speed(which: StringName) -> float:
	var k := ArenaConfig.MANDATE_TENTACLE_FOLLOW_FAST
	if which == &"fast":
		k = boss.tentacle_follow_fast if boss != null else ArenaConfig.MANDATE_TENTACLE_FOLLOW_FAST
	else:
		k = boss.tentacle_follow_slow if boss != null else ArenaConfig.MANDATE_TENTACLE_FOLLOW_SLOW
	return k * ArenaConfig.PLAYER_MAX_SPEED


func _step_tentacle(dt: float, pl: ArenaActor) -> void:
	var open := ArenaConfig.MANDATE_FRACTURE_OPEN_TIME
	var slot := tentacle_slot_time()
	var p := _open_progress(tentacle_start(4), tentacle_total_time())
	var a := attacker_index()
	# Keempat retakan mengikuti Bara dengan kecepatan yang sama, ditentukan tentakel
	# yang sedang giliran: sumbu SEARAH tentakel itu lebih cepat dari Bara (tidak bisa
	# mundur menghindar), sumbu melintang lebih lambat (bisa menyamping).
	if pl != null and pl.is_alive():
		var vertical := a == 0 or a == 2   # utara / selatan menyerang
		var fast := follow_speed(&"fast")
		var slow := follow_speed(&"slow")
		var vx := slow if vertical else fast
		var vy := fast if vertical else slow
		for i in fractures.size():
			var f := fractures[i]
			var goal := pl.center() + f.offset   # tanpa jepitan: formasi tetap utuh di dekat dinding
			var at := f.global_position
			f.global_position = Vector2(move_toward(at.x, goal.x, vx * dt), move_toward(at.y, goal.y, vy * dt))
	for i in fractures.size():
		var f := fractures[i]
		var u := t - tentacle_start(i)
		var ext := tentacle_extension(u)
		f.set_open(p)
		# Sebelum retakan terbuka penuh belum ada tentakel; sesudahnya mengintip.
		f.tentacle_len = 0.0 if t < open else lerpf(ArenaConfig.MANDATE_TENTACLE_PEEK,
			ArenaConfig.MANDATE_TENTACLE_LENGTH, ext)
		# Garis peringatan: hanya untuk yang giliran berikutnya; hilang begitu
		# tentakelnya mulai memanjang dan tidak kembali.
		f.lane_alpha = 1.0 if t >= telegraph_start(i) and u < 0.0 else 0.0
		if u > 0.0 and u < slot and not _tent_hit[i]:
			_tentacle_hit_test(i, f, pl)
		f.refresh()


func _tentacle_hit_test(i: int, f: MandateFracture, pl: ArenaActor) -> void:
	if arena == null or not is_instance_valid(arena) or pl == null or not pl.is_alive() or pl.is_invulnerable():
		return   # kebal (dash) = lolos; belum dihitung kena, boleh kena nanti
	if tentacle_hits(f.global_position, f.dir, f.tentacle_len, pl.center(), pl.radius,
			ArenaConfig.CRADLE_HIT_GRACE):
		_tent_hit[i] = true   # satu tusukan melukai sekali
		arena.on_enemy_melee_hit(boss, ArenaConfig.MANDATE_TENTACLE_DAMAGE, f.dir,
			ArenaConfig.MANDATE_TENTACLE_KNOCKBACK)
