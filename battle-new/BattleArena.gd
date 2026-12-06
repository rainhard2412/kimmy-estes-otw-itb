class_name BattleArena
extends Node2D
## ARENA PERTARUNGAN REAL-TIME (pengganti battle/ yang turn-based).
##
## Jalankan battle-new/BattleArena.tscn dengan F6 untuk langsung main.
##
## API-nya sama dengan BattleManager lama, jadi nanti tinggal ganti satu baris
## preload di management/Management.gd:
##     var battle := preload("res://battle-new/BattleArena.tscn").instantiate()
##     battle.waves = Encounter.build(datas)      # Array[WaveData], sama
##     battle.pace = 1.0                          # <1 = lebih cepat (untuk tes)
##     add_child(battle)
##     var result: Dictionary = await battle.battle_finished
##     # result: {won, score, waves_cleared, enemies_killed, time, damage_taken}
##
## Alur:  gelombang 1 -> bertarung real-time -> bersih -> jeda singkat ->
##        gelombang berikutnya ... habis -> MENANG.  HP 0 -> KALAH
##        (kecuali GameState.story_mode: Haikal menolong, HP terisi lagi).
##
## Isi folder ini dan tugas tiap file: lihat battle-new/README.md
## Catatan untuk yang melanjutkan: battle-new/HANDOFF.md

signal battle_finished(result: Dictionary)
signal wave_changed(index: int, total: int)

## Jeda BUKAN state (lihat `paused`). Dulu jeda ditumpuk di sini, dan itu
## membuat menutup panel kontrol bisa "membangunkan" state yang salah, mis.
## keluar dari CASTING atau dari pertolongan Haikal di tengah jalan.
enum State { INTRO, FIGHT, CASTING, REVIVE, WIN, LOSE }

## Gelombang yang dimainkan. Kosong = ArenaWaves.standard() (5 gelombang).
var waves: Array[WaveData] = []

## Pengali semua jeda. Tes memakai angka kecil supaya pertarungan instan.
@export var pace := 1.0
## Jumlah asteroid rintangan.
@export var obstacle_count := 7
## 0 = acak. Angka lain = tata letak & pola selalu sama (enak untuk tes).
@export var rng_seed := 0
## Pengaturan minigame drum. Kosong = default RhythmConfig.
@export var rhythm_config: RhythmConfig
## Tes: >= 0 melewati minigame drum dan menganggap sebanyak ini not PERFECT.
@export var auto_rhythm_perfects := -1
## Tes/demo: true = Bara tidak bisa mati.
@export var invincible := false
## Gelombang (indeks 0) tempat meriam Reyhan menembak sekali. -1 = tidak ada.
## WaveData.cannon_help juga menyalakannya untuk gelombang itu.
@export var cannon_wave := -1
## KOMPATIBILITAS saja: management/Management.gd menyetel `battle.auto_block`
## ke setiap battle. Arena real-time tidak punya Perfect Block berbasis giliran,
## jadi nilai ini diabaikan — tapi propertinya harus ada, kalau tidak, menukar
## preload di Management.gd akan crash ("Invalid assignment of property").
@export var auto_block := -1
## Musuh menjatuhkan bahan (EnemyData.drops) ke Inventory. Mati = dicatat
## mentah; saat pertarungan selesai hanya seperempatnya yang masuk tas.
## Default MATI: hanya pertarungan cerita sungguhan yang menyalakannya
## (bukan mimpi, bukan Endless, bukan tes F6).
@export var collect_drops := false

## Skala waktu arena: 1.0 normal, kecil saat slow-mo ultimate / hitstop.
## Semua aktor & peluru mengalikan delta-nya dengan ini (bukan Engine.time_scale,
## supaya HUD, minigame, dan tween tetap berjalan normal).
var time_scale := 1.0
## true = dunia berhenti total (freeze-frame ultimate tebasan).
var frozen := false

var state := State.INTRO
var score := 0
var enemies_killed := 0
var waves_cleared := 0
var elapsed := 0.0
## Meriam Reyhan sudah menembak di pertarungan ini.
var cannon_fired := false
## true kalau pemain baru menggerakkan mouse (untuk Aim.AUTO).
var mouse_active := false

var _enemies: Array[ArenaEnemy] = []
var _obstacles: Array = []
## true = dunia berhenti (tombol jeda atau panel kontrol terbuka). Berlaku di
## state apa pun, termasuk saat minigame drum (minigame ikut dibekukan).
var paused := false

var _hitstop := 0.0
var _mouse_idle := 0.0
## Dipasang SEKETIKA di awal _end(). Semua coroutine yang sedang menunggu
## (ultimate, jeda antar gelombang, pertolongan Haikal) memeriksanya setelah
## await, supaya tidak ada yang lanjut jalan setelah menang/kalah.
var _over := false
## Dipasang setelah battle_finished benar-benar dikirim.
var _result_sent := false
## Keadaan jeda sebelum panel kontrol dibuka (dipulihkan saat panel ditutup).
var _paused_before_menu := false
var _rng := RandomNumberGenerator.new()

var _player: ArenaPlayer
var _spawner: WaveSpawner
var _hud: ArenaHud
## Lapisan putih penuh Mandate of Heaven (dibuat saat pertama dipakai).
var _white: ColorRect = null
var _black: ColorRect = null
## Zoom kamera dari scene, untuk kembali setelah zoom ganti dimensi Mandate.
var _base_zoom := Vector2.ONE
var _scene_zoom := Vector2.ONE
## Titik kunci kamera (INF = ikut Bara seperti biasa).
var _camera_focus := Vector2.INF
var _zoom_tween: Tween = null
var _controls: ControlsPanel
var _sfx: ArenaSfx
var _backdrop: ArenaBackdrop
var _rhythm: RhythmUltimate = null

## Meriam Reyhan: radius ledakan, damage, dan jarak aman dari Bara.
const CANNON_RADIUS := 150.0
const CANNON_DAMAGE := 90
const CANNON_SAFE_RADIUS := 170.0

@onready var _camera: Camera2D = %Camera
@onready var _world: Node2D = %World
@onready var _fx_layer: Node2D = %Fx
@onready var _projectiles: Node2D = %Projectiles
@onready var _actors: Node2D = %Actors
@onready var _ui: CanvasLayer = %UI
@onready var _flash: ColorRect = %ScreenFlash


func _ready() -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	ArenaInput.install()
	if collect_drops:
		Inventory.pending.clear()   # sisa pertarungan yang dibatalkan tidak ikut
	if waves.is_empty():
		waves = ArenaWaves.cradle_test()

	_sfx = ArenaSfx.new()
	add_child(_sfx)

	_backdrop = ArenaBackdrop.new()
	_world.add_child(_backdrop)
	_world.move_child(_backdrop, 0)
	_backdrop.build(obstacle_count, rng_seed)
	_obstacles = _backdrop.obstacle_list()

	_player = ArenaPlayer.new()
	_player.arena = self
	_player.position = ArenaConfig.ARENA_SIZE * 0.5
	_actors.add_child(_player)
	_player.died.connect(_on_player_died)

	_hud = ArenaHud.new()
	_hud.player = _player
	_hud.arena = self
	_ui.add_child(_hud)

	_controls = ControlsPanel.new()
	_controls.closed.connect(_on_controls_closed)
	_ui.add_child(_controls)

	_spawner = WaveSpawner.new()
	_spawner.setup(self, waves, rng_seed)
	add_child(_spawner)
	_spawner.enemy_spawned.connect(_on_enemy_spawned)
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	_spawner.all_cleared.connect(_on_all_cleared)

	_camera.position = _player.position
	_base_zoom = _camera.zoom
	_scene_zoom = _camera.zoom
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(ArenaConfig.ARENA_SIZE.x)
	_camera.limit_bottom = int(ArenaConfig.ARENA_SIZE.y)

	_hud.show_banner("SIAP?", 0.9 * pace)
	state = State.INTRO
	await _wait(0.9)
	# Jeda di atas boleh disela: pemain keluar, atau (di tes) Bara sudah mati
	# sebelum gelombang pertama dimulai.
	if _over or not is_inside_tree():
		return
	# Hanya dari INTRO: jangan menimpa state yang sudah berganti selama intro
	# (mis. ultimate dipicu kode lain), kalau tidak CASTING dibalik ke FIGHT.
	if state == State.INTRO:
		state = State.FIGHT
	_spawner.next_wave()


func _exit_tree() -> void:
	# Jangan tinggalkan action "rt_" di InputMap untuk scene lain. Dihitung,
	# karena beberapa arena bisa hidup bersamaan (mis. di tes) dan arena yang
	# ditutup tidak boleh mencabut input arena yang masih berjalan.
	ArenaInput.release()


# ------------------------------------------------------------------ loop utama

func _process(delta: float) -> void:
	_mouse_idle += delta
	if _mouse_idle > 2.0:
		mouse_active = false
	_update_time_scale(delta)
	var dt := delta * time_scale
	if state == State.FIGHT:
		elapsed += dt
		_spawner.tick(dt)
	_update_camera(delta)
	_prune_enemies()
	_hud.score = score
	_hud.wave_text = "GELOMBANG %d/%d" % [clampi(_spawner.current + 1, 1, waves.size()), waves.size()]


## Hitstop dan slow-mo ultimate. Keduanya hanya mengubah time_scale arena,
## bukan Engine.time_scale, supaya HUD/minigame/tween tidak ikut melambat.
func _update_time_scale(delta: float) -> void:
	# Berhenti total didahulukan: hitstop tidak boleh membuat dunia merayap
	# selama jeda atau di layar hasil.
	if paused or state == State.REVIVE or state == State.WIN or state == State.LOSE:
		time_scale = 0.0
		return
	if frozen:
		time_scale = 0.0
		return
	if _hitstop > 0.0:
		_hitstop = maxf(_hitstop - delta, 0.0)
		time_scale = 0.05
		return
	if state == State.CASTING:
		time_scale = ArenaConfig.ULT_SLOWMO
		return
	time_scale = 1.0


func _update_camera(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	# Kamera dikunci ke satu titik (dimensi Mandate fase 2): tidak ikut Bara.
	if _camera_focus != Vector2.INF:
		_camera.position = _camera_focus
		return
	# Kamera melihat sedikit ke depan arah gerak supaya tidak terasa "telat".
	var lead := _player.velocity * ArenaConfig.CAMERA_LOOKAHEAD
	if lead.length() > ArenaConfig.CAMERA_LOOKAHEAD_MAX:
		lead = lead.normalized() * ArenaConfig.CAMERA_LOOKAHEAD_MAX
	var want := _player.center() + lead
	_camera.position = _camera.position.lerp(want, 1.0 - exp(-ArenaConfig.CAMERA_SMOOTH * delta))


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_active = true
		_mouse_idle = 0.0
		return
	if event.is_action_pressed(ArenaInput.CONTROLS):
		_open_controls()
		return
	if state == State.WIN or state == State.LOSE:
		if event.is_action_pressed(ArenaInput.RESTART):
			_restart()
		return
	if event.is_action_pressed(ArenaInput.PAUSE):
		_toggle_pause()
		return
	if paused or state != State.FIGHT:
		return

	if event.is_action_pressed(ArenaInput.ATTACK) and _player.weapon("lmb") != null 			and not _player.weapon_repeats("lmb"):
		# Senjata ini tidak bisa ditahan: satu tekan = satu pemakaian.
		_use_attack()
	elif event.is_action_pressed(ArenaInput.SKILL1) and not _player.weapon_repeats("rmb"):
		_use_skill1()
	elif event.is_action_pressed(ArenaInput.ULT):
		_use_ultimate()
	elif event.is_action_pressed(ArenaInput.DASH):
		if _player.try_dash():
			_hud.pulse(3)
			_sfx.dash()
		else:
			_hud.deny(3)


func _physics_process(_delta: float) -> void:
	if paused or state != State.FIGHT or _player == null or not is_instance_valid(_player):
		return
	# Serangan dasar bawaan, senjata yang `repeat_on_hold`, dan guard boleh
	# ditahan, jadi dibaca per frame. Senjata sekali-tekan dilayani _input().
	if Input.is_action_pressed(ArenaInput.ATTACK) 			and (_player.weapon("lmb") == null or _player.weapon_repeats("lmb")):
		_use_attack()
	if Input.is_action_pressed(ArenaInput.SKILL1) and _player.weapon_repeats("rmb"):
		if _player.try_skill1():
			_hud.pulse(1)
			if not _player.weapon_has_own_sfx("rmb"):
				_sfx.slash()
	_player.set_guarding(Input.is_action_pressed(ArenaInput.GUARD))
	_player.sprinting = Input.is_action_pressed(ArenaInput.SPRINT)


func _use_attack() -> void:
	if _player.try_attack():
		_hud.pulse(0)
		if _player.weapon("lmb") != null:
			if not _player.weapon_has_own_sfx("lmb"):
				_sfx.slash()
		else:
			_sfx.shot()
	elif _player.weapon("lmb") != null and not _player.weapon_repeats("lmb"):
		# Yang boleh ditahan "gagal" tiap frame selama cooldown: itu normal,
		# jangan dikedipkan merah.
		_hud.deny(0)


func _use_skill1() -> void:
	if _player.try_skill1():
		_hud.pulse(1)
		if not _player.weapon_has_own_sfx("rmb"):
			_sfx.slash()
		_shake(1.5, 0.1)
	else:
		_hud.deny(1)


# ------------------------------------------------------------------ ultimate + minigame drum

func _use_ultimate() -> void:
	if _player.weapon("ult") != null:
		if _player.try_ult_weapon():
			_hud.pulse(2)
		else:
			_hud.deny(2)
		return
	if not _player.can_ult():
		_hud.deny(2)
		return
	_hud.pulse(2)
	_player.begin_cast()
	state = State.CASTING
	# Mode tes: lewati minigame.
	if auto_rhythm_perfects >= 0:
		var cfg := rhythm_config if rhythm_config != null else RhythmConfig.new()
		_finish_ultimate(RhythmUltimate.fake_result(auto_rhythm_perfects, cfg.note_count))
		return
	_hud.minigame = true
	_rhythm = RhythmUltimate.create(_sfx)
	_rhythm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_rhythm)
	# Pindahkan ke bawah panel kontrol supaya panel tetap di atas.
	_ui.move_child(_rhythm, _controls.get_index())
	_rhythm.start(rhythm_config)
	if paused:
		_rhythm.set_frozen(true)
	var mg := _rhythm
	var result: Dictionary = await mg.finished
	# Bersihkan overlay di SEMUA jalur keluar (dulu bocor saat keluar awal).
	_hud.minigame = false
	if is_instance_valid(mg):
		mg.queue_free()
	if _rhythm == mg:
		_rhythm = null
	# Dibatalkan karena pertarungan berakhir: JANGAN lepaskan ultimate.
	# cancel() memancarkan `finished` secara sinkron dari dalam _end(), jadi
	# tanpa penjagaan ini ledakan ultimate bisa meletus setelah layar MENANG.
	if _over or not is_inside_tree() or bool(result.get("cancelled", false)):
		if is_instance_valid(_player):
			_player.cancel_cast()
		if not _over and state == State.CASTING:
			state = State.FIGHT
		return
	_finish_ultimate(result)


## Lepaskan dentuman ultimate dengan pengali dari hasil drum.
func _finish_ultimate(result: Dictionary) -> void:
	if _over:
		return
	if _player == null or not is_instance_valid(_player) or not _player.is_alive():
		state = State.FIGHT if state == State.CASTING else state
		return
	var mult := float(result.get("multiplier", 1.0))
	var damage := maxi(int(round(ArenaConfig.ULT_DAMAGE * mult)), 1)
	var at := _player.center()
	_player.release_cast()
	state = State.FIGHT

	_sfx.ult()
	_flash_screen(0.45)
	_shake(7.0, 0.4)
	_hitstop = ArenaConfig.HITSTOP_BIG
	ArenaFx.ring(_fx_layer, at, ArenaConfig.ULT_RADIUS, Color(1.0, 0.85, 0.4), 0.5)
	ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM, at, Vector2.RIGHT, ArenaConfig.ULT_RADIUS / 42.0)

	var hit := 0
	for e: ArenaEnemy in living_enemies():
		var to: Vector2 = e.center() - at
		if to.length() <= ArenaConfig.ULT_RADIUS + e.radius:
			hit += 1
			var dir: Vector2 = to.normalized() if to.length() > 0.1 else Vector2.RIGHT
			_damage_enemy(e, damage, dir, ArenaConfig.ULT_KNOCKBACK, ArenaFx.Kind.BOOM)
	# Rangkuman di tengah layar: terlihat jelas bahwa Perfect = damage besar.
	var perfects := int(result.get("perfects", 0))
	var notes := int(result.get("notes", 0))
	var grade_text := "SEMPURNA!" if perfects == notes and notes > 0 else "%d/%d PERFECT" % [perfects, notes]
	_hud.show_banner("%s  x%.2f" % [grade_text, mult], 1.3 * pace)
	if hit == 0:
		ArenaFx.number(_fx_layer, at + Vector2(0.0, -22.0), "tidak ada yang kena", Color(0.8, 0.8, 0.9))


# ------------------------------------------------------------------ tabrakan: dipanggil aktor & peluru

## Peluru Bara kena musuh. Mengembalikan damage yang benar-benar masuk.
func on_player_projectile_hit(e: ArenaActor, damage: int, dir: Vector2, knockback: float) -> int:
	return _damage_enemy(e as ArenaEnemy, damage, dir, knockback, ArenaFx.Kind.HIT)


## Serangan jarak dekat Bara (skill 1) kena musuh. Mengembalikan damage masuk;
## 0 berarti musuh sedang kebal, jadi pemanggil boleh mencoba lagi.
## quiet = tanpa hitstop/getar/bunyi (serangan yang kena puluhan kali sedetik).
func on_player_melee_hit(e: ArenaActor, damage: int, dir: Vector2, knockback: float, kind: int, quiet := false) -> int:
	return _damage_enemy(e as ArenaEnemy, damage, dir, knockback, kind, quiet)


func _damage_enemy(e: ArenaEnemy, damage: int, dir: Vector2, knockback: float, kind: int, quiet := false) -> int:
	if e == null or not is_instance_valid(e) or not e.is_alive():
		return 0
	var at := e.center()
	var dealt := e.hurt(damage, dir, knockback)
	if dealt <= 0:
		return 0
	_player.damage_dealt += dealt
	var big := kind == ArenaFx.Kind.BOOM
	ArenaFx.spawn(_fx_layer, kind, at, dir, e.size_scale)
	ArenaFx.number(_fx_layer, at + Vector2(0.0, -8.0), str(dealt),
		Color(1.0, 0.45, 0.15) if big else Color(1.0, 0.85, 0.3), big)
	if quiet:
		return dealt
	if not big:
		_sfx.hit()   # ledakan ultimate punya bunyinya sendiri
	_hitstop = maxf(_hitstop, ArenaConfig.HITSTOP_BIG if big else ArenaConfig.HITSTOP_SMALL)
	_shake(3.0 if big else 1.2, 0.12)
	return dealt   # skor/hitungan kematian: lihat _on_enemy_died


## Serangan jarak dekat musuh kena Bara.
func on_enemy_melee_hit(_from: ArenaEnemy, damage: int, dir: Vector2, knockback: float) -> void:
	_hurt_player(damage, dir, knockback)


## Panah musuh kena Bara.
func on_enemy_projectile_hit(damage: int, dir: Vector2, knockback: float) -> void:
	_hurt_player(damage, dir, knockback)


func on_enemy_shot(_e: ArenaEnemy) -> void:
	_sfx.shot()


## Serangan musuh yang MENEMBUS dodge (laser attack_6 A Cradle): dash & skill
## tidak membuat Bara kebal terhadapnya. Kebal setelah kena pukul tetap berlaku.
func on_enemy_piercing_hit(_from: ArenaEnemy, damage: int, dir: Vector2, knockback: float) -> void:
	_hurt_player(damage, dir, knockback, true)


func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	if _over or _player == null or not is_instance_valid(_player) or not _player.is_alive():
		return   # setelah menang/kalah tidak ada damage lagi
	if invincible:
		_sfx.guard()
		ArenaFx.spawn(_fx_layer, ArenaFx.Kind.GUARD, _player.center(), -dir)
		return
	var guarded := _player.guarding
	var dealt := _player.hurt_through_dodge(damage, dir, knockback) if pierce else _player.hurt(damage, dir, knockback)
	if dealt <= 0:
		return
	ArenaFx.number(_fx_layer, _player.center() + Vector2(0.0, -12.0), "-%d" % dealt,
		Color(0.6, 0.9, 1.0) if guarded else Color(1.0, 0.35, 0.3))
	if guarded:
		_sfx.guard()
	else:
		_sfx.hurt()
	_shake(2.5 if guarded else 4.0, 0.2)
	_flash_screen(0.12 if guarded else 0.3)
	_hitstop = maxf(_hitstop, ArenaConfig.HITSTOP_SMALL)


# ------------------------------------------------------------------ gelombang

func _on_wave_started(index: int, wave: WaveData) -> void:
	var text: String = wave.intro_text if wave.intro_text != "" else "GELOMBANG %d" % (index + 1)
	_hud.show_banner(text, 1.4 * pace)
	_hud.show_hint(wave.hint_text, 7.0)
	_sfx.wave_start()
	wave_changed.emit(index, waves.size())
	if not cannon_fired and (wave.cannon_help or index == cannon_wave):
		_cannon_help()


## Reyhan menembak meriam dari kapal perang: satu ledakan di kerumunan musuh,
## tapi selalu menyisakan musuh terakhir supaya pemain tetap yang menutup
## gelombang. Dipanggil di tengah gelombang, bukan di awal, supaya terasa
## seperti pertolongan saat Bara mulai kewalahan.
func _cannon_help() -> void:
	cannon_fired = true
	# Tunggu sampai pertarungan benar-benar berjalan dan musuh sudah berkerumun.
	await _wait(6.0)
	if _over or not is_inside_tree() or state != State.FIGHT:
		cannon_fired = false   # coba lagi di gelombang berikutnya
		return
	var targets := living_enemies()
	if targets.size() < 2:
		cannon_fired = false
		return

	_hud.show_banner("REYHAN: BAR, MINGGIR!", 1.3 * pace)
	await _wait(1.3)
	if _over or not is_inside_tree() or state != State.FIGHT:
		return

	# Titik tembak: pusat kerumunan, tapi jauh dari Bara supaya dia tidak kena.
	targets = living_enemies()
	if targets.size() < 2:
		return
	var at := Vector2.ZERO
	for e in targets:
		at += e.center()
	at /= float(targets.size())
	var me := _player.center() if is_instance_valid(_player) else at
	if at.distance_to(me) < CANNON_SAFE_RADIUS:
		at = me + (at - me).normalized() * CANNON_SAFE_RADIUS if at.distance_to(me) > 1.0 \
			else me + Vector2(CANNON_SAFE_RADIUS, 0.0)
		at = at.clamp(Vector2.ZERO, ArenaConfig.ARENA_SIZE)

	_sfx.ult()
	_flash_screen(0.6)
	_shake(9.0, 0.5)
	_hitstop = ArenaConfig.HITSTOP_BIG
	ArenaFx.ring(_fx_layer, at, CANNON_RADIUS, Color(1.0, 0.6, 0.25), 0.6)
	ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM, at, Vector2.RIGHT, CANNON_RADIUS / 42.0)

	# Selalu sisakan satu musuh: yang terjauh dari ledakan bertahan.
	var in_range: Array = []
	for e: ArenaEnemy in living_enemies():
		if e.center().distance_to(at) <= CANNON_RADIUS + e.radius:
			in_range.append(e)
	if in_range.size() >= living_enemies().size() and not in_range.is_empty():
		in_range.sort_custom(func(a, b) -> bool:
			return a.center().distance_to(at) < b.center().distance_to(at))
		in_range.pop_back()
	for e: ArenaEnemy in in_range:
		var to: Vector2 = e.center() - at
		var dir: Vector2 = to.normalized() if to.length() > 0.1 else Vector2.RIGHT
		_damage_enemy(e, CANNON_DAMAGE, dir, ArenaConfig.ULT_KNOCKBACK, ArenaFx.Kind.BOOM)


func _on_enemy_spawned(e: ArenaEnemy) -> void:
	_actors.add_child(e)   # _ready musuh memanggil register_enemy()
	_sfx.spawn()


## Dipanggil sendiri oleh tiap ArenaEnemy saat masuk tree.
func register_enemy(e: ArenaEnemy) -> void:
	if e in _enemies:
		return
	_enemies.append(e)
	# Skor & hitungan dari sinyal `died`, bukan dari jalur damage: apa pun yang
	# membunuh musuh (peluru, ultimate, event cerita) selalu terhitung sekali.
	e.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
	if e.is_boss:
		_hud.boss = e


func _on_enemy_died(actor: ArenaActor) -> void:
	var e := actor as ArenaEnemy
	if e == null:
		return
	score += e.score_value
	enemies_killed += 1
	_roll_drops(e)
	_sfx.death()
	_shake(2.0, 0.15)


## Bahan jatuhan satu musuh: dicatat ke Inventory.pending + teks melayang.
func _roll_drops(e: ArenaEnemy) -> void:
	if not collect_drops or e.is_boss or e.data == null:
		return
	var row := 0
	for d: DropEntry in e.data.drops:
		var n := d.roll(_rng) if d != null else 0
		if n <= 0:
			continue
		Inventory.add_pending(d.item, n)
		ArenaFx.number(_fx_layer, e.center() + Vector2(0, -10 * row),
			"+%d %s" % [n, d.item.label()], d.item.color)
		row += 1


func _on_wave_cleared(index: int) -> void:
	waves_cleared += 1
	score += 100 * (index + 1)
	_hud.show_hint("")
	if index + 1 >= waves.size():
		return   # all_cleared menangani kemenangan
	_hud.show_banner("GELOMBANG BERSIH!", 1.0 * pace)
	await _wait(1.6)
	if _over or not is_inside_tree():
		return
	# Hadiah kecil antar gelombang supaya pemain bisa bertahan 5 gelombang.
	_player.heal(6)
	_player.spend_mana(-25.0)
	_spawner.next_wave()


func _on_all_cleared() -> void:
	if _over:
		return
	_end(true)


func _on_player_died(_actor: ArenaActor) -> void:
	if _over:
		return   # mis. panah mengenai Bara di frame yang sama dengan kemenangan
	if GameState.story_mode:
		# Sama seperti battle lama: di mode cerita Haikal menolong, tidak game over.
		_revive()
		return
	_end(false)


func _revive() -> void:
	state = State.REVIVE
	_hud.show_banner("REYHAN: BARA, MUNDUR, BANTUAN AKAN DATANG!", 1.6 * pace)
	_flash_screen(0.5)
	await _wait(1.6)
	if _over or not is_inside_tree() or not is_instance_valid(_player):
		return
	# Bersihkan musuh di sekitar supaya tidak langsung mati lagi.
	for e: ArenaEnemy in living_enemies():
		if e.center().distance_to(_player.center()) < 90.0:
			e.knock += (e.center() - _player.center()).normalized() * 220.0
	_player.dead = false
	_player.state = ArenaPlayer.State.FREE
	_player.hp = _player.max_hp
	_player.collision_layer = ArenaActor.LAYER_PLAYER
	_player.collision_mask = ArenaActor.LAYER_SOLID
	_player.grant_invuln(1.5)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	state = State.FIGHT


func _end(won: bool) -> void:
	if _over:
		return
	_over = true   # paling awal: cancel() di bawah langsung membangunkan _use_ultimate
	state = State.WIN if won else State.LOSE
	paused = false
	_controls.close_panel()
	_hud.show_hint("")
	_player.set_guarding(false)
	_player.sprinting = false
	_player.cancel_cast()
	if _rhythm != null and is_instance_valid(_rhythm):
		_rhythm.cancel()
	_hud.minigame = false
	if won:
		_sfx.win()
	else:
		_sfx.lose()
	var summary := "MENANG!" if won else "KALAH..."
	_hud.show_banner(summary, 3.0)
	await _wait(0.6)
	if not is_inside_tree() or _result_sent:
		return
	var loot: Dictionary = {}
	if collect_drops:
		loot = Inventory.commit_pending()
	_hud.show_hint("skor %d  -  %d musuh  -  %s: main lagi" % [
		score, enemies_killed, ArenaInput.binding_text(ArenaInput.RESTART)])
	_result_sent = true
	battle_finished.emit({
		"won": won,
		"score": score,
		"waves_cleared": waves_cleared,
		"enemies_killed": enemies_killed,
		"time": elapsed,
		"damage_taken": _player.damage_taken,
		"damage_dealt": _player.damage_dealt,
		"loot": loot,   # id barang -> jumlah yang MASUK tas (sudah dibagi 4)
	})


func _restart() -> void:
	# Hanya untuk tes mandiri (F6). Dalam cerita, pemanggilnya yang memutuskan.
	# _exit_tree melepas input; scene baru memasangnya lagi di _ready.
	if battle_finished.get_connections().is_empty():
		get_tree().reload_current_scene()


# ------------------------------------------------------------------ jeda & panel

## Jeda berlaku di state apa pun kecuali layar hasil, termasuk saat drum.
func _toggle_pause() -> void:
	if _over:
		return
	_set_paused(not paused)


func _set_paused(on: bool) -> void:
	paused = on
	# Langsung, jangan tunggu _process berikutnya: kalau frame fisika jalan
	# lebih dulu (game sedang berat), dunia sempat bergerak 1 langkah saat jeda.
	_update_time_scale(0.0)
	if _rhythm != null and is_instance_valid(_rhythm):
		_rhythm.set_frozen(on)   # minigame berhenti persis di tempatnya
	if on:
		_hud.show_hint("JEDA  -  %s: lanjut  -  %s: kontrol & auto-aim" % [
			ArenaInput.binding_text(ArenaInput.PAUSE), ArenaInput.binding_text(ArenaInput.CONTROLS)])
	else:
		_hud.show_hint("")


func _open_controls() -> void:
	if _controls.visible:
		return
	_paused_before_menu = paused
	if not _over:
		_set_paused(true)
	_controls.open_panel()


func _on_controls_closed() -> void:
	if _over:
		return
	# Pulihkan keadaan sebelum panel dibuka: kalau tadinya sudah dijeda
	# (mis. jeda lalu buka panel), tetap dijeda.
	_set_paused(_paused_before_menu)


# ------------------------------------------------------------------ dipakai aktor / peluru / HUD

## Musuh hidup (salinan, aman untuk di-loop).
func living_enemies() -> Array:
	var out: Array = []
	for e in _enemies:
		if is_instance_valid(e) and e.is_alive():
			out.append(e)
	return out


func obstacles() -> Array:
	return _obstacles


func player_actor() -> ArenaActor:
	return _player if is_instance_valid(_player) else null


func enemies_remaining() -> int:
	return _spawner.remaining() if _spawner != null else 0


func camera() -> Camera2D:
	return _camera


func fx_layer() -> Node2D:
	return _fx_layer


## Lapisan dunia (tempat latar, aktor, peluru). Dipakai latar dimensi Mandate fase 2.
func world_layer() -> Node2D:
	return _world


func backdrop() -> ArenaBackdrop:
	return _backdrop


## Mandate fase 2: arena berganti "dimensi" — asteroid dibuang dan angkasa
## disembunyikan. Salinan rintangan ikut dikosongkan supaya peluru & AI berhenti
## melihat batu yang sudah tidak ada. Petunjuk fase 1 ikut dihapus.
func enter_empty_dimension() -> void:
	if _hud != null and is_instance_valid(_hud):
		_hud.show_hint("")
	if _backdrop == null or not is_instance_valid(_backdrop):
		return
	_backdrop.clear_asteroids()
	_obstacles = _backdrop.obstacle_list()


## Layar HITAM penuh (ganti dimensi Mandate fase 2): naik `fade_in`, tahan
## `hold`, turun `fade_out`. `await`-able: selesai setelah layar bening lagi.
## Lapisan sendiri di ATAS HUD, jadi selama hitam penuh HUD juga tersembunyi.
func fade_black(fade_in: float, hold: float, fade_out: float) -> Signal:
	if _black == null or not is_instance_valid(_black):
		_black = ColorRect.new()
		_black.color = Color.BLACK
		_black.set_anchors_preset(Control.PRESET_FULL_RECT)
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(_black)
	_black.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_black, "modulate:a", 1.0, maxf(fade_in, 0.01))
	t.tween_interval(maxf(hold, 0.0))
	t.tween_property(_black, "modulate:a", 0.0, maxf(fade_out, 0.01))
	return t.finished


## Layar sudah gelap penuh? Dipakai ganti latar tepat saat tidak kelihatan.
func is_black() -> bool:
	return _black != null and is_instance_valid(_black) and _black.modulate.a > 0.98


## Zoom kamera ke `mult` x zoom dasar selama `seconds`. `await`-able.
func zoom_camera(mult: float, seconds: float) -> Signal:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(_camera, "zoom", _base_zoom * maxf(mult, 0.01), maxf(seconds, 0.01)) \
		.set_trans(Tween.TRANS_CUBIC)
	return _zoom_tween.finished


## Kunci kamera di `at` dan zoom supaya `fit` bagian arena tampak (1 = seluruh
## arena). Seketika — dipanggil saat layar hitam. Dipakai dimensi Mandate fase 2.
func lock_camera(at: Vector2, fit: float) -> void:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	var view := get_viewport_rect().size
	var want := ArenaConfig.ARENA_SIZE * clampf(fit, 0.05, 1.0)
	var z := minf(view.x / want.x, view.y / want.y)
	_base_zoom = Vector2(z, z)
	_camera.zoom = _base_zoom
	_camera_focus = at
	_camera.position = at
	_camera.reset_smoothing()


## Kamera kembali ikut Bara dengan zoom scene semula.
func unlock_camera() -> void:
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_camera_focus = Vector2.INF
	_base_zoom = _scene_zoom
	_camera.zoom = _scene_zoom


func projectile_layer() -> Node2D:
	return _projectiles


func sfx() -> ArenaSfx:
	return _sfx


func rhythm_minigame() -> RhythmUltimate:
	return _rhythm


func _prune_enemies() -> void:
	_enemies = _enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e))


# ------------------------------------------------------------------ juice layar

## Getar layar (dipakai Mandate fase 2 dari luar).
func shake_screen(strength: float, duration := 0.2) -> void:
	_shake(strength, duration)


func _shake(strength: float, duration := 0.2) -> void:
	var t := create_tween()
	var steps := maxi(int(duration / 0.04), 1)
	for k in steps:
		var fade := 1.0 - float(k) / float(steps)
		t.tween_property(_camera, "offset",
			Vector2(randf_range(-strength, strength), randf_range(-strength, strength)) * fade, 0.04)
	t.tween_property(_camera, "offset", Vector2.ZERO, 0.04)


func _flash_screen(strength := 1.0) -> void:
	_flash.modulate.a = strength
	create_tween().tween_property(_flash, "modulate:a", 0.0, 0.35)


## Layar PUTIH penuh: tahan `hold` detik, lalu pudar selama `fade` (dipakai
## pecah pertama Mandate of Heaven). Lapisan sendiri, bukan ScreenFlash: kedip
## karena Bara kena serangan terjadi di frame yang sama dan akan memotongnya.
func white_out(hold := 0.25, fade := 0.9) -> void:
	if _white == null or not is_instance_valid(_white):
		_white = ColorRect.new()
		_white.color = Color.WHITE
		_white.set_anchors_preset(Control.PRESET_FULL_RECT)
		_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(_white)   # di atas HUD: benar-benar membutakan sesaat
	_white.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(maxf(hold, 0.0))
	t.tween_property(_white, "modulate:a", 0.0, maxf(fade, 0.01))


## Tunggu `seconds` (dikali pace), tapi BERHENTI menghitung selama jeda: intro,
## jeda antar gelombang, dan pertolongan Haikal tidak boleh diam-diam selesai
## di balik panel kontrol.
func _wait(seconds: float) -> void:
	var left := maxf(seconds * pace, 0.001)
	while left > 0.0:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not paused:
			left -= get_process_delta_time()
