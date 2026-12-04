class_name LanceAction
extends WeaponAction
## A Certain Lance: tombak di LMB. Satu tekan = ancang-ancang, lalu menusuk
## sambil meluncur ke arah bidikan.
##
##   ancang-ancang : tombak ditahan di frame 1, di sisi SEBERANG arah bidikan
##                   (membidik kanan -> tombak di kiri Bara). Bara belum
##                   bergerak; arah masih bisa diubah sampai tusukan mulai.
##   tusukan       : frame 2..7 berjalan, Bara meluncur ke arah yang dibidik dan
##                   MENEMBUS semua musuh yang dilewati (masing-masing sekali).
##                   Dari ujung tombak berhamburan kelopak yang ikut sedikit
##                   kecepatan Bara. Tanpa kebal: Bara masih bisa kena.
##
## Bidikan: auto-aim nyala -> musuh terdekat; kalau tidak ada musuh (atau
## auto-aim mati) -> mouse / arah gerak seperti senjata lain.
##
## Lifesteal RATA: tiap musuh yang kena menyembuhkan `lifesteal_flat` HP, tidak
## bergantung damage (karena itu dipakai heal langsung, bukan heal_from()).
##
## Semua angka di bawah diatur di data/items/a_certain_lance.tres.

## Lama tombak ditahan di frame 1 sebelum menusuk (detik).
## (LMB boleh ditahan: lihat `repeat_on_hold` yang dinyalakan di .tres.)
@export var windup_time := 0.35
## Lama tiap frame tusukan (frame 2..7), urut. Panjang list = jumlah frame tusukan.
@export var thrust_frame_times: Array[float] = [0.05, 0.05, 0.06, 0.06, 0.05, 0.05]
@export var damage := 16
## Jeda antar-ketuk ke musuh yang SAMA (detik). Selama menusuk, tiap musuh di
## busur kena berulang tiap jeda ini (multi-hit).
@export var hit_interval := 0.08
## HP yang didapat saat musuh PERTAMA kali kena (ketuk berikutnya tidak heal).
@export var lifesteal_flat := 1
## Kecepatan luncuran saat menusuk (pixel/detik).
@export var dash_speed := 420.0
## Jangkauan hitbox dari tengah badan Bara (pixel) selama menusuk.
@export var reach := 60.0
@export_range(10.0, 360.0, 1.0) var arc_degrees := 70.0
@export var knockback := 160.0

@export_group("Tampilan")
@export var fx_scale := 0.9
## Jarak gambar dari tengah badan Bara saat menusuk (pixel).
@export var fx_offset := 20.0
## Saat ancang-ancang: jarak tombak ke SISI SEBERANG bidikan (pixel).
@export var windup_side_offset := 14.0
## Ujung tombak di dalam gambar (pixel, dari tengah sel 128x64) -> tempat
## kelopak lahir. Hasil ukur: ujung di x=120, tengah sel x=64.
@export var tip_offset := Vector2(56.0, -3.0)

@export_group("Kelopak")
@export var petals_enabled := true
## Kelopak per detik selama menusuk.
@export var petal_rate := 70.0
@export var petal_lifetime := 0.55
@export var petal_scale := 0.5
## Kecepatan hamburan sendiri (pixel/detik) dan sebaran sudutnya (derajat).
@export var petal_speed := Vector2(25.0, 70.0)
@export_range(0.0, 180.0, 1.0) var petal_spread := 55.0
## Berapa bagian kecepatan Bara yang diwarisi kelopak (0.15 = sedikit saja).
@export_range(0.0, 1.0, 0.01) var petal_inherit_velocity := 0.15
@export var petal_gravity := Vector2(0.0, 40.0)

@export_group("Bunyi")
## Tiap bunyi punya volume (desibel: 0 = asli, -6 = separuh) & pitch sendiri.
@export_range(-40.0, 12.0, 0.5) var windup_volume_db := 0.0
@export_range(0.1, 3.0, 0.01) var windup_pitch := 1.0
@export_range(-40.0, 12.0, 0.5) var dash_volume_db := 0.0
@export_range(0.1, 3.0, 0.01) var dash_pitch := 1.0
@export_range(-40.0, 12.0, 0.5) var hit_volume_db := 0.0
@export_range(0.1, 3.0, 0.01) var hit_pitch := 1.0
## Ketukan multi-hit terdengar monoton kalau pitch-nya persis sama; angka ini
## mengacaknya sedikit (0.06 = +-6%). 0 = tanpa acak.
@export_range(0.0, 0.5, 0.01) var hit_pitch_jitter := 0.06

@export_group("Bintang kena")
## Bintang merah empat sudut yang muncul di musuh tiap ketukan: langsung besar,
## lalu mengecil pelan sampai hilang. Memanjang searah tusukan.
@export var star_enabled := true
@export var star_length := 46.0
@export var star_width := 14.0
## Tebal pinggang bintang (0..1 dari ukuran); kecil = sudut lebih runcing.
@export_range(0.05, 1.0, 0.01) var star_waist := 0.18
@export var star_color := Color(1.0, 0.12, 0.18, 0.95)
## Lama mengecil sampai tak terlihat (detik).
@export var star_shrink_time := 0.45
## Putaran acak saat muncul (derajat, +/-), dari arah tusukan.
@export_range(0.0, 180.0, 1.0) var star_random_rotation := 15.0
@export_group("")
@export_group("Debug")
## Tampilkan hitbox (busur merah) saat menusuk. Matikan sebelum rilis.
@export var show_hitbox := false
@export_group("")

const SFX_WINDUP := preload("res://asset/weapon/a-certain-lance/lance-windup.ogg")
const SFX_DASH := preload("res://asset/weapon/a-certain-lance/lance-dash.ogg")
const SFX_HIT := preload("res://asset/weapon/a-certain-lance/lance-hit.ogg")

enum Phase { WINDUP, THRUST }

var _phase := Phase.WINDUP
var _time := 0.0
var _running := false
var _dir := Vector2.RIGHT
var _fx: Sprite2D = null
var _petals: GPUParticles2D = null
var _debug: WeaponHitboxDebug = null
## Sisa jeda sebelum musuh ini boleh kena lagi: ArenaActor -> detik.
var _hit_cd := {}
## Musuh yang sudah pernah kena tusukan ini (lifesteal cuma ketukan pertama).
var _healed: Array = []


func start(player: ArenaPlayer, dir: Vector2, _button: String) -> bool:
	if _running or player == null or player.arena == null:
		return false
	_running = true
	_phase = Phase.WINDUP
	_time = 0.0
	_hit_cd.clear()
	_healed.clear()
	_dir = _aim(player, dir)
	_fx = Sprite2D.new()
	_fx.scale = Vector2.ONE * fx_scale
	player.arena.fx_layer().add_child(_fx)
	if show_hitbox:
		_debug = WeaponHitboxDebug.new()
		player.arena.fx_layer().add_child(_debug)
	_place_fx(player, 0)
	_play_sfx(player, SFX_WINDUP, windup_volume_db, windup_pitch)
	return true


func tick(player: ArenaPlayer, dt: float) -> void:
	if not _running:
		return
	if player == null or not is_instance_valid(player) or not player.is_alive():
		stop(player)
		return
	_time += dt
	if _phase == Phase.WINDUP:
		# Masih boleh membidik ulang selama menahan.
		_dir = _aim(player, player.aim_direction())
		_place_fx(player, 0)
		if is_instance_valid(_debug):
			_debug.hide_arc()   # ancang-ancang belum melukai
		if _time >= maxf(windup_time, 0.0):
			_begin_thrust(player)
		return

	# Tusukan: Bara meluncur ke arah yang dikunci saat tusukan mulai.
	var frame := _thrust_frame(_time)
	if frame < 0:
		stop(player)
		return
	player.velocity = _dir * dash_speed
	_place_fx(player, frame)
	if is_instance_valid(_debug):
		_debug.show_arc(player.center(), _dir, reach, arc_degrees)
	_hit_arc(player, dt)


func stop(player: ArenaPlayer) -> void:
	_running = false
	if is_instance_valid(_fx):
		_fx.queue_free()
	_fx = null
	if is_instance_valid(_debug):
		_debug.queue_free()
	_debug = null
	if is_instance_valid(_petals):
		# Biarkan kelopak yang sudah lahir memudar sendiri, jangan dihapus mendadak.
		_petals.emitting = false
		var p := _petals
		# Callable ke method node (bukan lambda): Godot memutusnya sendiri kalau
		# node-nya sudah hilang duluan (mis. arena ditutup), tanpa error.
		p.get_tree().create_timer(petal_lifetime + 0.2).timeout.connect(p.queue_free)
	_petals = null
	if player != null and is_instance_valid(player) and player.is_alive() 			and player.state == ArenaPlayer.State.WEAPON:
		player.state = ArenaPlayer.State.FREE
		# Luncuran berhenti bertahap, tidak mematung.
		player.velocity = _dir * dash_speed * 0.35


func is_running() -> bool:
	return _running


## Arah tusukan: auto-aim -> musuh terdekat, kalau tidak ada pakai bidikan manual.
func _aim(player: ArenaPlayer, fallback: Vector2) -> Vector2:
	if ArenaInput.auto_aim:
		var target := player.nearest_enemy(ArenaConfig.ATTACK_RANGE)
		if target != null:
			return (target.center() - player.center()).normalized()
	return fallback.normalized() if fallback.length() > 0.01 else _dir


func _begin_thrust(player: ArenaPlayer) -> void:
	_phase = Phase.THRUST
	_time = 0.0
	# Gerak Bara dipegang tombak selama menusuk (lihat ArenaPlayer.State.WEAPON).
	# Kalau Bara sedang dash, dash-nya diganti tusukan.
	player.state = ArenaPlayer.State.WEAPON
	player.guarding = false
	if absf(_dir.x) > 0.1:
		player.rig.facing_right = _dir.x > 0.0
	player.rig.play(&"kick", 1.2)   # pose menerjang
	_play_sfx(player, SFX_DASH, dash_volume_db, dash_pitch)
	if petals_enabled:
		_petals = _make_petals(player)
		player.arena.fx_layer().add_child(_petals)


## Letakkan gambar tombak. `frame` 0 = ancang-ancang (di sisi seberang bidikan),
## 1.. = frame tusukan (di depan badan).
func _place_fx(player: ArenaPlayer, frame: int) -> void:
	if not is_instance_valid(_fx):
		return
	_fx.texture = ArenaArt.lance_frame(frame)
	_fx.rotation = _dir.angle()
	_fx.flip_v = _dir.x < 0.0
	if frame == 0:
		# Tombak ditahan di SISI SEBERANG arah bidikan: membidik kanan ->
		# tombak di kiri Bara. Tegak lurus arah bidikan, jadi ikut berputar.
		var side := Vector2(-_dir.y, _dir.x) * (-windup_side_offset if _dir.x >= 0.0 else windup_side_offset)
		_fx.global_position = player.center() + side - _dir * windup_side_offset * 0.5
	else:
		_fx.global_position = player.center() + _dir * fx_offset
	if is_instance_valid(_petals):
		_petals.global_position = _tip_position()


## Posisi ujung tombak di dunia (tempat kelopak lahir).
func _tip_position() -> Vector2:
	if not is_instance_valid(_fx):
		return Vector2.ZERO
	var local := tip_offset
	if _fx.flip_v:
		local.y = -local.y
	return _fx.global_position + local.rotated(_fx.rotation) * fx_scale


## Frame tusukan (1..n) pada waktu `t`; -1 = tusukan selesai.
func _thrust_frame(t: float) -> int:
	var acc := 0.0
	for i in thrust_frame_times.size():
		acc += maxf(thrust_frame_times[i], 0.0)
		if t < acc:
			return i + 1
	return -1


func _hit_arc(player: ArenaPlayer, dt: float) -> void:
	var half := deg_to_rad(arc_degrees) * 0.5
	for e: ArenaActor in player.arena.living_enemies():
		# Hitung mundur jeda ketuk; belum nol = lewati musuh ini.
		if e in _hit_cd:
			_hit_cd[e] -= dt
			if _hit_cd[e] > 0.0:
				continue
		var to := e.center() - player.center()
		if to.length() > reach + e.radius:
			continue
		# Musuh yang menempel di badan selalu kena, apa pun sudutnya.
		if to.length() > e.radius and absf(_dir.angle_to(to)) > half:
			continue
		var dealt := player.arena.on_player_melee_hit(e, damage, _dir, knockback, ArenaFx.Kind.SLASH)
		# 0 = musuh sedang kebal: jangan dijadwal, masih boleh kena nanti.
		if dealt > 0:
			_hit_cd[e] = maxf(hit_interval, 0.0)
			# Lifesteal hanya ketukan PERTAMA tiap musuh.
			# Tiap ketukan berbunyi; pitch-nya diacak sedikit biar tidak monoton.
			var jitter := randf_range(-hit_pitch_jitter, hit_pitch_jitter)
			_play_sfx(player, SFX_HIT, hit_volume_db, hit_pitch * (1.0 + jitter))
			if star_enabled:
				_spawn_star(player, e.center())
			if e not in _healed:
				_healed.append(e)
				player.heal(lifesteal_flat)


## Bunyi sekali-pakai di layar efek arena; menghapus dirinya setelah selesai.
## Tiap pemanggilan memakai AudioStreamPlayer sendiri, jadi volume & pitch per
## bunyi bebas diatur dan ketukan yang bertumpuk tidak saling memotong.
func _play_sfx(player: ArenaPlayer, stream: AudioStream, volume_db: float, pitch: float) -> void:
	if stream == null or player == null or not is_instance_valid(player) or player.arena == null:
		return
	var sp := AudioStreamPlayer.new()
	sp.stream = stream
	sp.volume_db = volume_db
	sp.pitch_scale = maxf(pitch, 0.01)
	player.arena.fx_layer().add_child(sp)
	sp.finished.connect(sp.queue_free)
	sp.play()


## Pemancar kelopak di ujung tombak. Pemancarnya dipindah ke ujung tombak tiap
## frame; inherit_velocity_ratio mewariskan sebagian gerak pemancar itu (= gerak
## Bara) ke kelopak baru, jadi kelopak terasa tertinggal di udara.
func _make_petals(_player: ArenaPlayer) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.texture = ArenaArt.LANCE_PETAL
	p.amount = maxi(int(petal_rate * petal_lifetime), 1)
	p.lifetime = maxf(petal_lifetime, 0.05)
	p.explosiveness = 0.0
	p.local_coords = false   # kelopak tetap di tempat lahirnya saat Bara maju
	p.z_index = 1
	var m := ParticleProcessMaterial.new()
	m.particle_flag_disable_z = true
	m.direction = Vector3(_dir.x, _dir.y, 0.0)
	m.spread = petal_spread
	m.initial_velocity_min = petal_speed.x
	m.initial_velocity_max = petal_speed.y
	m.gravity = Vector3(petal_gravity.x, petal_gravity.y, 0.0)
	m.scale_min = petal_scale * 0.7
	m.scale_max = petal_scale
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -220.0
	m.angular_velocity_max = 220.0
	m.inherit_velocity_ratio = petal_inherit_velocity
	# Memudar di akhir umurnya supaya tidak hilang mendadak.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	m.color_ramp = tex
	p.process_material = m
	p.global_position = _tip_position()
	p.emitting = true
	return p


## Bintang merah empat sudut di titik kena: muncul penuh, mengecil ke nol.
func _spawn_star(player: ArenaPlayer, at: Vector2) -> void:
	var hl := star_length * 0.5
	var hw := star_width * 0.5
	var wx := hl * star_waist
	var wy := hw * star_waist
	var star := Polygon2D.new()
	star.polygon = PackedVector2Array([
		Vector2(hl, 0), Vector2(wx, -wy), Vector2(0, -hw), Vector2(-wx, -wy),
		Vector2(-hl, 0), Vector2(-wx, wy), Vector2(0, hw), Vector2(wx, wy)])
	star.color = star_color
	star.global_position = at
	star.rotation = _dir.angle() + deg_to_rad(randf_range(-star_random_rotation, star_random_rotation))
	star.z_index = 9
	player.arena.fx_layer().add_child(star)
	var t := star.create_tween()
	t.tween_property(star, "scale", Vector2.ZERO, maxf(star_shrink_time, 0.01)) 		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(star.queue_free)
