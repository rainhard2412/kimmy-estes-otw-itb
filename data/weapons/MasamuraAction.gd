class_name MasamuraAction
extends WeaponAction
## Masamura (penghormatan untuk Muramasa di Terraria): pedang darah di RMB.
##
## Satu tekan = dua tebasan beruntun dalam satu animasi 11 frame:
##   tebasan 1 (melengkung) kena di frame `slash1_frames`
##   tebasan 2 (mendatar)   kena di frame `slash2_frames`
## Di antaranya (frame 7) tidak ada yang kena: ancang-ancang tebasan kedua.
## Tiap tebasan mengenai tiap musuh di dalam busurnya paling banyak SEKALI, dan
## menyembuhkan Bara sebagian dari damage-nya (tebasan kedua lebih banyak).
##
## Busur selalu mengikuti bidikan manual (mouse / arah gerak), auto-aim diabaikan.
## Tanpa mana, tanpa melangkah maju, tanpa kebal; kena pukul tidak membatalkan.
##
## Semua angka di bawah diatur di data/items/masamura.tres.

## Lama tiap frame (detik), urut frame 1..11 (total 0.65 detik). Panjang list = jumlah frame.
@export var frame_times: Array[float] = [0.05, 0.05, 0.05, 0.05, 0.05, 0.1, 0.1, 0.05, 0.05, 0.05, 0.05]
## Frame (mulai 1) saat tebasan 1 bisa kena: x = dari, y = sampai (termasuk).
@export var slash1_frames := Vector2i(1, 6)
@export var slash2_frames := Vector2i(8, 11)
@export var slash1_damage := 8
@export var slash2_damage := 8
## Bagian dari damage yang masuk yang jadi HP Bara (0.1 = 10%).
@export_range(0.0, 1.0, 0.01) var slash1_lifesteal := 0.1
@export_range(0.0, 1.0, 0.01) var slash2_lifesteal := 0.3
## Jangkauan busur dari tengah badan Bara (pixel) dan lebarnya (derajat).
## Dipakai kedua tebasan, KECUALI tebasan itu punya angkanya sendiri di bawah.
@export var reach := 45.0
@export_range(10.0, 360.0, 1.0) var arc_degrees := 150.0
@export_group("Hitbox per tebasan")
## > 0 = timpa `reach` / `arc_degrees` khusus tebasan itu. 0 = pakai angka umum.
@export var slash1_reach := 0.0
@export_range(0.0, 360.0, 1.0) var slash1_arc_degrees := 0.0
@export var slash2_reach := 0.0
@export_range(0.0, 360.0, 1.0) var slash2_arc_degrees := 0.0
@export_group("")
@export var knockback := 70.0
## Besar gambar tebasan. Isi frame terlebar ~94px, jadi 0.9 = ~85px di layar
## (Bara sendiri ~36px). Naikkan kalau mau pedangnya lebih gagah, tapi naikkan
## `reach` juga supaya yang kelihatan sama dengan yang benar-benar kena.
@export var fx_scale := 0.9
## Jarak gambar dari tengah badan Bara (pixel).
@export var fx_offset := 16.0
@export_group("Bunyi")
## Frame (mulai 1) saat bunyi ancang-ancang tebasan kedua mulai.
@export var charge_frame := 6
@export_range(-40.0, 12.0, 0.5) var sfx_volume_db := 0.0
## Paling banyak sekian bunyi "kena" berbunyi bersamaan: satu tebasan yang
## mengenai banyak musuh kalau tidak dibatasi jadi bising & keras berlipat.
@export_range(1, 8, 1) var max_hit_sounds := 2
@export_group("")
@export_group("Debug")
## Tampilkan hitbox (busur merah) saat menebas. Matikan sebelum rilis.
@export var show_hitbox := false
@export_group("")

const SFX_SLASH1 := preload("res://asset/weapon/masamura/masamura-slash-1.ogg")
const SFX_CHARGE := preload("res://asset/weapon/masamura/masamura-charge.ogg")
const SFX_HIT := preload("res://asset/weapon/masamura/murasama-hit.ogg")
const SFX_SLASH2 := preload("res://asset/weapon/masamura/masamura-slash-2.ogg")

var _time := 0.0
## Frame terakhir yang sudah diproses: bunyi diputar sekali saat frame berganti.
var _last_frame := 0
var _running := false
var _fx: Sprite2D = null
var _debug: WeaponHitboxDebug = null
## Musuh yang sudah kena per tebasan (index 0 = tebasan 1, 1 = tebasan 2).
var _hit: Array = [[], []]


func start(player: ArenaPlayer, dir: Vector2, _button: String) -> bool:
	if _running or player == null or player.arena == null:
		return false
	_time = 0.0
	_last_frame = 0
	_running = true
	_hit = [[], []]
	if absf(dir.x) > 0.1:
		player.rig.facing_right = dir.x > 0.0
	player.rig.play(&"attack", 1.5)
	_fx = Sprite2D.new()
	_fx.scale = Vector2.ONE * fx_scale
	player.arena.fx_layer().add_child(_fx)
	if show_hitbox:
		_debug = WeaponHitboxDebug.new()
		player.arena.fx_layer().add_child(_debug)
	tick(player, 0.0)   # frame 1 langsung tampil & langsung bisa kena
	return true


func tick(player: ArenaPlayer, dt: float) -> void:
	if not _running:
		return
	_time += dt
	var frame := frame_at(_time)
	if frame < 0:
		stop(player)
		return
	if player == null or not is_instance_valid(player) or not player.is_alive():
		stop(player)
		return
	if frame != _last_frame:
		_last_frame = frame
		if frame == slash1_frames.x:
			_play_sfx(player, SFX_SLASH1)
		elif frame == charge_frame:
			_play_sfx(player, SFX_CHARGE)
		elif frame == slash2_frames.x:
			_play_sfx(player, SFX_SLASH2, 1.25)
	var dir := player.aim_direction()
	if is_instance_valid(_fx):
		_fx.texture = ArenaArt.masamura_frame(frame - 1)
		_fx.global_position = player.center() + dir * fx_offset
		_fx.rotation = dir.angle()
		_fx.flip_v = dir.x < 0.0   # ayunan ke kiri dicerminkan, bukan terbalik
	var slash := slash_at(frame)
	if is_instance_valid(_debug):
		if slash >= 0:
			_debug.show_arc(player.center(), dir, reach_of(slash), arc_of(slash))
		else:
			_debug.hide_arc()   # frame tanpa hitbox (mis. frame 7): penanda hilang
	if slash >= 0:
		_hit_arc(player, dir, slash)


func stop(_player: ArenaPlayer) -> void:
	_running = false
	if is_instance_valid(_fx):
		_fx.queue_free()
	_fx = null
	if is_instance_valid(_debug):
		_debug.queue_free()
	_debug = null


func is_running() -> bool:
	return _running


## Frame ke berapa (mulai 1) pada waktu `t` sejak ditekan; -1 = animasi selesai.
func frame_at(t: float) -> int:
	var acc := 0.0
	for i in frame_times.size():
		acc += maxf(frame_times[i], 0.0)
		if t < acc:
			return i + 1
	return -1


## Tebasan mana yang aktif di `frame`: 0, 1, atau -1 (tidak ada yang kena).
func slash_at(frame: int) -> int:
	if frame >= slash1_frames.x and frame <= slash1_frames.y:
		return 0
	if frame >= slash2_frames.x and frame <= slash2_frames.y:
		return 1
	return -1


## Jangkauan busur tebasan `slash` (0 / 1): angka khususnya, atau `reach`.
func reach_of(slash: int) -> float:
	var own := slash1_reach if slash == 0 else slash2_reach
	return own if own > 0.0 else reach


func arc_of(slash: int) -> float:
	var own := slash1_arc_degrees if slash == 0 else slash2_arc_degrees
	return own if own > 0.0 else arc_degrees


func _hit_arc(player: ArenaPlayer, dir: Vector2, slash: int) -> void:
	var done: Array = _hit[slash]
	var r := reach_of(slash)
	var half := deg_to_rad(arc_of(slash)) * 0.5
	for e: ArenaActor in player.arena.living_enemies():
		if e in done:
			continue
		var to := e.center() - player.center()
		if to.length() > r + e.radius:
			continue
		# Musuh yang menempel di badan Bara selalu kena, apa pun sudutnya.
		if to.length() > e.radius and absf(dir.angle_to(to)) > half:
			continue
		var dmg := slash1_damage if slash == 0 else slash2_damage
		var dealt := player.arena.on_player_melee_hit(e, dmg, dir, knockback, ArenaFx.Kind.SLASH)
		# 0 = musuh sedang kebal (baru muncul): jangan ditandai, boleh kena nanti.
		if dealt > 0:
			done.append(e)
			_play_hit_sfx(player)
			heal_from(player, dealt, slash1_lifesteal if slash == 0 else slash2_lifesteal)


## Bunyi sekali-pakai (pola sama dengan LanceAction): pemutar sendiri per bunyi,
## jadi bunyi ancang-ancang tidak dipotong tebasan kedua.
func _play_sfx(player: ArenaPlayer, stream: AudioStream, pitch = 1.0) -> void:
	if player == null or not is_instance_valid(player) or player.arena == null:
		return
	var sp := AudioStreamPlayer.new()
	sp.pitch_scale = pitch
	sp.stream = stream
	sp.volume_db = sfx_volume_db
	player.arena.fx_layer().add_child(sp)
	sp.finished.connect(sp.queue_free)
	sp.play()


## Bunyi "kena", kecuali sudah ada `max_hit_sounds` yang sedang berbunyi.
func _play_hit_sfx(player: ArenaPlayer) -> void:
	if player != null and is_instance_valid(player) and player.arena != null 			and _hit_sounds_playing(player) < max_hit_sounds:
		_play_sfx(player, SFX_HIT)


## Berapa bunyi "kena" yang masih berbunyi sekarang.
func _hit_sounds_playing(player: ArenaPlayer) -> int:
	var n := 0
	for c: Node in player.arena.fx_layer().get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).stream == SFX_HIT 				and (c as AudioStreamPlayer).playing:
			n += 1
	return n
