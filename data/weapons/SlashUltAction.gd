class_name SlashUltAction
extends WeaponAction
## Ultimate tebasan beruntun (VFX: try/slash/SlashVFX.tscn), pengganti drum.
##
## Tiap sabetan kecil = hitbox garis persis di garis diam yang tergambar.
## Damage sabetan ke-i = first_damage * decay^i (makin rapat, makin kecil).
## Setelah sabetan diagonal pembelah layar + freeze-frame: satu pukulan ke
## semua musuh yang kelihatan di layar.
## Bara terkunci & kebal selama urutan (ArenaPlayer.State.CASTING).
##
## Semua angka di bawah diatur di data/items/tebasan_seribu.tres.

const VFX := preload("res://try/slash/SlashVFX.tscn")
const SFX_SLASH := preload("res://asset/SFX/ult-slash/masamura-ult-slash-1.ogg")
const SFX_FINALE_1 := preload("res://asset/SFX/ult-slash/masamura-ult-finale-1.ogg")
const SFX_FINALE_2 := preload("res://asset/SFX/ult-slash/masamura-ult-finale-2-2.ogg")

@export var first_damage := 20.0
## Pengali damage per sabetan berikutnya (0.85 = tiap sabetan 15% lebih lemah).
@export_range(0.1, 1.0, 0.01) var decay := 0.9
@export var min_damage := 1
@export var finale_damage := 100.0
## Setengah tebal hitbox garis (pixel dunia), ditambah radius musuh.
@export var hit_width := 500.0
@export var knockback := 30.0
@export var finale_knockback := 210.0
## Besar seluruh VFX di dunia arena.
@export var vfx_scale := 1.0
@export_group("Waktu VFX")
## Lama tebasan beruntun sebelum sabetan pembelah layar (detik).
@export var buildup_time := 5.0
## Interval capai interval_end pada detik ini (lalu tetap sampai buildup_time).
@export var ramp_time := 2.0
## Jarak antar sabetan di awal dan di akhir buildup (detik).
@export var interval_start := 0.4
@export var interval_end := 0.02
## Lama freeze-frame sebelum percikan (detik).
@export var freeze_time := 0.75
@export_group("Bunyi")
## Pitch tiap sabetan kecil diacak di antara dua angka ini.
@export_range(0.4, 2.5, 0.01) var slash_pitch_min := 0.85
@export_range(0.4, 2.5, 0.01) var slash_pitch_max := 1.25
## Sabetan baru dipelankan sekian dB tiap kali jumlah bunyi sabetan yang sedang
## berbunyi berlipat dua. 3 = total keras tetap seperti satu sabetan; 0 = tanpa peredam.
@export_range(0.0, 12.0, 0.5) var slash_duck_db := 3.0
@export_group("")

@export var sfx_volume_db := 1.0

var _running := false
var _count := 0
var _vfx: Node2D = null

func _play_sfx(player: ArenaPlayer, stream: AudioStream, pitch = 1.0, volume_offset := 0.0) -> void:
	if player == null or not is_instance_valid(player) or player.arena == null:
		return
	var sp := AudioStreamPlayer.new()
	sp.pitch_scale = pitch
	sp.stream = stream
	sp.volume_db = sfx_volume_db + volume_offset
	player.arena.fx_layer().add_child(sp)
	sp.finished.connect(sp.queue_free)
	sp.play()

func start(player: ArenaPlayer, _dir: Vector2, _button: String) -> bool:
	if _running or player == null or player.arena == null:
		return false
	_running = true
	_count = 0
	player.state = ArenaPlayer.State.CASTING   # terkunci + kebal (is_invulnerable)
	player.velocity = Vector2.ZERO
	player.guarding = false
	player.sprinting = false
	player.rig.play(&"cast")
	_run(player)
	return true


func _run(player: ArenaPlayer) -> void:
	var vfx := VFX.instantiate()
	vfx.autoplay = false
	vfx.engine_freeze = false   # arena yang membeku, bukan seluruh game
	# Kamera & latar milik scene demo; di arena dipakai kamera arena.
	vfx.get_node("Camera2D").free()
	vfx.get_node("Background").free()
	vfx.scale = Vector2.ONE * vfx_scale
	vfx.position = player.center()
	# Timing dari .tres menimpa nilai yang tersimpan di scene VFX.
	vfx.buildup_time = buildup_time
	vfx.ramp_time = ramp_time
	vfx.interval_start = interval_start
	vfx.interval_end = interval_end
	vfx.freeze_time = freeze_time
	vfx.slashed.connect(func(s: Node2D) -> void:
		_play_sfx(player, SFX_SLASH, randf_range(slash_pitch_min, slash_pitch_max), slash_duck(_voices(player, SFX_SLASH)))
		_hit_line(player, s))
	vfx.screen_split.connect(func(_s: Node2D) -> void:
		if is_instance_valid(player):
			_play_sfx(player, SFX_FINALE_2)
			player.arena.frozen = true)
	vfx.split_done.connect(func(_s: Node2D) -> void:
		if is_instance_valid(player):
			player.arena.frozen = false
			_play_sfx(player, SFX_FINALE_1)   # setelah freeze-frame, bersama percikan
			_hit_screen(player))
	_vfx = vfx
	player.arena.fx_layer().add_child(vfx)
	await vfx.play_once()
	stop(player)


func stop(player: ArenaPlayer) -> void:
	_running = false
	if is_instance_valid(_vfx):
		_vfx.queue_free()
	_vfx = null
	if player == null or not is_instance_valid(player):
		return
	if player.arena != null and is_instance_valid(player.arena):
		player.arena.frozen = false
	if player.is_alive() and player.state == ArenaPlayer.State.CASTING:
		player.state = ArenaPlayer.State.FREE
		player.rig.play(&"smash", 1.25)


func is_running() -> bool:
	return _running


## Damage sabetan ke-`i` (mulai 0).
func slash_damage(i: int) -> int:
	return maxi(int(round(first_damage * pow(decay, i))), min_damage)


func _hit_line(player: ArenaPlayer, streak: Node2D) -> void:
	if not _running or not is_instance_valid(player):
		return
	var dmg := slash_damage(_count)
	_count += 1
	var dir := Vector2.from_angle(streak.global_rotation)
	var half_len := 400.0 * streak.global_scale.x   # Line di Streak: 800px
	for e: ArenaActor in player.arena.living_enemies():
		var to := e.center() - streak.global_position
		if absf(to.dot(dir)) <= half_len + e.radius and absf(to.cross(dir)) <= hit_width + e.radius:
			var push := dir.orthogonal() * signf(to.cross(dir))
			player.arena.on_player_melee_hit(e, dmg, push, knockback, ArenaFx.Kind.SLASH, true)


func _hit_screen(player: ArenaPlayer) -> void:
	if not _running or not is_instance_valid(player):
		return
	var view := player.get_canvas_transform().affine_inverse() * player.get_viewport_rect()
	for e: ArenaActor in player.arena.living_enemies():
		if view.grow(e.radius).has_point(e.center()):
			var to := e.center() - player.center()
			var dir := to.normalized() if to.length() > 0.1 else Vector2.RIGHT
			player.arena.on_player_melee_hit(e, int(round(finale_damage)), dir, finale_knockback, ArenaFx.Kind.BOOM)


## Peredam sabetan: N bunyi sama yang tumpang tindih ~ +3 dB tiap berlipat dua,
## jadi bunyi ke-(n+1) dipelankan supaya totalnya tidak terus naik.
func slash_duck(playing: int) -> float:
	return -slash_duck_db * log(playing + 1.0) / log(2.0)


## Berapa bunyi `stream` yang masih berbunyi sekarang.
func _voices(player: ArenaPlayer, stream: AudioStream) -> int:
	if player == null or not is_instance_valid(player) or player.arena == null:
		return 0
	var n := 0
	for c: Node in player.arena.fx_layer().get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).stream == stream and (c as AudioStreamPlayer).playing:
			n += 1
	return n
