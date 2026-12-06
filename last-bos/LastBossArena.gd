class_name LastBossArena
extends BattleArena
## ARENA BOS TERAKHIR — Sang Mata Seribu. Jalankan last-bos/LastBossArena.tscn (F6).
##
## Turunan BattleArena (battle-new/), jadi Bara, kontrol, HUD, drum ultimate,
## jeda, panel kontrol, efek, dan bunyi SAMA PERSIS dengan arena biasa. Yang
## diganti hanya: tidak ada gelombang — yang muncul satu bos besar.
## battle-new/ tidak diubah sama sekali.
##
## Dua keadaan khusus pemain diurus di sini (bukan di ArenaPlayer, supaya
## battle-new/ tetap utuh):
##   BUTA      layar gelap kecuali lingkaran kecil (kena bola mata merah)
##   TERSEDOT  Bara terkunci di tengah portal 2 detik, tidak bisa bergerak
##
## API sama dengan BattleArena, jadi bisa dipanggil dari Management:
##     var battle := preload("res://last-bos/LastBossArena.tscn").instantiate()
##     add_child(battle)
##     var result: Dictionary = await battle.battle_finished
##
## DUA MODE KALAH (khusus arena ini). Sebelum bertarung muncul panel PILIH MODE
## (LastBossModePanel.gd):
##   RESTART  Bara tumbang = KALAH, lalu pertarungan dimuat ulang dari awal
##   RESPAWN  Bara tumbang = Reyhan menolong, bangkit di tempat (HP bos tetap)
## Pemanggil bisa melewati panel dengan menyetel `defeat_mode` sebelum
## add_child (lihat `ask_defeat_mode`).

signal boss_spawned(boss: LastBoss)
signal player_rooted(seconds: float)
signal player_blinded(seconds: float)
## Animasi kalah Amora dimulai (dipakai tes / skrip foto).
signal defeat_started
## Mode kalah sudah dipilih (dipakai tes).
signal defeat_mode_chosen(mode: int)

## Apa yang terjadi kalau Bara tumbang di arena ini.
##   ASK      belum dipilih (panel PILIH MODE akan muncul)
##   RESTART  KALAH lalu ulang dari awal
##   RESPAWN  bangkit di tempat, pertarungan jalan terus
enum DefeatMode { ASK, RESTART, RESPAWN }

## Mode kalah. Biarkan ASK supaya panel PILIH MODE muncul; setel ke
## RESTART/RESPAWN sebelum add_child untuk melewati panel (tes / cerita).
@export var defeat_mode: DefeatMode = DefeatMode.ASK
## false = jangan pernah tampilkan panel; mode ASK dianggap RESPAWN.
@export var ask_defeat_mode := true
## Berapa kali Bara bangkit di tempat (mode RESPAWN). Untuk tes / layar hasil.
var respawns := 0

## Sinematik kalah yang sedang jalan (null kalau belum).
var defeat_cinematic: AmoraDefeat = null
const PLAYER_START := Vector2(480.0, 400.0)
const BOSS_START := Vector2(480.0, 150.0)
## Kamera digeser sebagian ke arah bos (0 = ikut Bara saja, 0.5 = tepat di tengah).
const CAMERA_BOSS_BIAS := 0.4

## Geseran kamera ke arah bos paling jauh segini (px), supaya Bara tetap di layar.
const CAMERA_BOSS_PULL_MAX := 48.0
var boss: LastBoss = null
## Glow/bloom khusus arena ini (lihat LastBossBloom.gd).
var bloom: LastBossBloom = null
## Efek seluruh layar (lensa lubang hitam, hitam-putih, jumpscare).
var screen_fx: LastBossScreenFx = null
var _blind: LastBossBlind = null
var _last_hud: LastBossHud = null
## Sisa waktu Bara tidak bisa bergerak (tersedot portal).
var _root_left := 0.0

## Titik Bara ditahan selama tersedot.
var _root_at := Vector2.ZERO

## Kebal sedotan sebentar setelah lepas (tidak langsung tersedot lagi).
var _root_immune := 0.0
func _ready() -> void:
	# Sengaja TIDAK memanggil super._ready(): itu membuat spawner gelombang.
	# Selain gelombang, isinya disalin dari BattleArena._ready() apa adanya.
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	ArenaInput.install()
	_sfx = ArenaSfx.new()
	add_child(_sfx)
	
	_backdrop = ArenaBackdrop.new()
	_world.add_child(_backdrop)
	_world.move_child(_backdrop, 0)
	_backdrop.build(obstacle_count, rng_seed)
	_obstacles = _backdrop.obstacle_list()
	_player = ArenaPlayer.new()
	_player.arena = self
	_player.position = PLAYER_START
	_actors.add_child(_player)
	_player.died.connect(_on_player_died)

	_hud = ArenaHud.new()
	_hud.player = _player
	_hud.arena = self
	_ui.add_child(_hud)
	# Buta digambar di bawah HUD, supaya bar HP bos, tabung, dan slot skill
	# tetap terbaca saat gelap.
	_blind = LastBossBlind.new()
	_blind.player = _player
	_blind.arena = self
	_ui.add_child(_blind)
	# UI PERTARUNGAN yang sama dengan pertarungan awal (BossHud / ArenaHudBaru):
	# HUD lama (_hud) tetap hidup — arena menulis banner/petunjuk ke sana — tapi
	# disembunyikan, dan HUD ini yang menggambar datanya.
	_last_hud = LastBossHud.new()
	_last_hud.arena = self
	_ui.add_child(_last_hud)
	Bab1Font.pasang(_hud)

	_controls = ControlsPanel.new()
	_controls.closed.connect(_on_controls_closed)
	_ui.add_child(_controls)
	Bab1Font.pasang(_controls)

	_camera.position = _player.position
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(ArenaConfig.ARENA_SIZE.x)
	_camera.limit_bottom = int(ArenaConfig.ARENA_SIZE.y)

	state = State.INTRO
	# GLOW khusus arena ini (HDR 2D + bloom). Dinyalakan saat runtime supaya
	# project.godot dan arena lain (bos 1, battle-new) tidak ikut berubah.
	# Yang menyala HANYA serangan: badan Bara dijepit (LastBossShade.no_glow).
	bloom = LastBossBloom.make()
	add_child(bloom)
	LastBossShade.no_glow(_player.rig)

	# EFEK SELURUH LAYAR (lensa lubang hitam yang menekuk map, hitam-putih super
	# nova, jumpscare). Perlu membaca layar yang sudah digambar, jadi dipasang di
	# CanvasLayer sendiri (layer 1) DI ATAS dunia; HUD dinaikkan ke layer 5 supaya
	# bar HP & slot tidak ikut tertekuk/abu-abu. Keduanya khusus arena ini —
	# battle-new/ tidak diubah.
	_ui.layer = 5
	screen_fx = LastBossScreenFx.new()
	add_child(screen_fx)

	# PILIH MODE kalah dulu (dunia beku selama panel terbuka).
	await _ask_mode()
	if _over or not is_inside_tree():
		return

	_spawn_boss()
	_hud.show_banner("BOS TERAKHIR: %s" % LastBossConfig.BOSS_NAME, 1.8 * pace)
	_hud.show_hint("dia melayang di langit...", 3.0)
	await _wait(LastBossConfig.ENTER_TIME)
	if _over or not is_inside_tree():
		return
	if state == State.INTRO:
		state = State.FIGHT
	_hud.show_hint("hindari bola merah (bikin BUTA), portal hitam (terkunci 2 dtk), dan pilar petir (damage besar)", 8.0)


func _spawn_boss() -> void:
	boss = LastBoss.make(self, BOSS_START, rng_seed)
	boss.died.connect(_on_boss_died)
	_last_hud.last_boss = boss
	_actors.add_child(boss)   # _ready bos memanggil register_enemy()
	# Badan Amora tidak ikut menyala (yang menyala hanya serangannya).
	LastBossShade.no_glow(boss.rig)
	# Bar bos milik HUD lama dimatikan: LastBossHud menggambar bar sendiri.
	_hud.boss = null
	boss_spawned.emit(boss)


# ------------------------------------------------------------------ pilih mode kalah

## Mode yang dibawa dari pertarungan sebelumnya saat "ULANG DARI AWAL" memuat
## ulang scene: pemain tidak ditanya lagi tiap kali kalah.
static var _carry_mode := DefeatMode.ASK


## Tampilkan panel PILIH MODE (kalau belum dipilih) dan tunggu jawabannya.
## Dunia dibekukan (`paused`) selama panel terbuka.
func _ask_mode() -> void:
	if defeat_mode == DefeatMode.ASK and _carry_mode != DefeatMode.ASK:
		defeat_mode = _carry_mode
	_carry_mode = DefeatMode.ASK
	if defeat_mode == DefeatMode.ASK and not ask_defeat_mode:
		defeat_mode = DefeatMode.RESPAWN
	if defeat_mode != DefeatMode.ASK:
		defeat_mode_chosen.emit(defeat_mode)
		return
	mode_panel = LastBossModePanel.new()
	_ui.add_child(mode_panel)
	paused = true
	_update_time_scale(0.0)
	var picked: int = await mode_panel.chosen
	mode_panel = null
	if not is_inside_tree():
		return
	defeat_mode = picked as DefeatMode
	paused = false
	defeat_mode_chosen.emit(defeat_mode)


## Panel PILIH MODE yang sedang terbuka (null kalau tidak ada). Untuk tes.
var mode_panel: LastBossModePanel = null


## Nama mode untuk layar / log.
func defeat_mode_name() -> String:
	match defeat_mode:
		DefeatMode.RESTART:
			return "ULANG DARI AWAL"
		DefeatMode.RESPAWN:
			return "TETAP BANGKIT"
	return "BELUM DIPILIH"


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	_mouse_idle += delta
	if _mouse_idle > 2.0:
		mouse_active = false
	_update_time_scale(delta)
	var dt := delta * time_scale
	if state == State.FIGHT:
		elapsed += dt
	_update_camera(delta)
	_prune_enemies()
	_hud.score = score
	_hud.wave_text = "BOS TERAKHIR"


## Kamera: bos ini besar (~93 px, layar cuma 180 px tinggi), jadi kamera
## menengahi Bara & bos (condong ke Bara) supaya bos tetap kelihatan. Saat
## masuk, kamera fokus penuh ke bos.
func _update_camera(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	# LORONG KABUR: kamera naik bersama Bara. Bara ditaruh di sepertiga bawah
	# layar supaya serangan yang datang dari depan (atas) terlihat lebih awal.
	# Batas kamera dilepas: lorong sengaja keluar dari arena.
	if chase != null and is_instance_valid(chase) and not chase.is_done():
		_camera.limit_top = -1000000
		_camera.limit_bottom = 1000000
		_camera.limit_left = -1000000
		_camera.limit_right = 1000000
		# Ikuti GARIS DASAR lorong (bukan Bara): Bara bisa pindah BARIS atas/bawah,
		# dan kalau kamera ikut Bara, perpindahan baris itu tidak terlihat.
		var want_c := Vector2(ArenaConfig.ARENA_SIZE.x * 0.5, chase.baseline_y() - 36.0)
		_camera.position = _camera.position.lerp(want_c, 1.0 - exp(-12.0 * delta))
		return
	# SINEMATIK AMORA BERUBAH: kamera dikunci ke Amora (bukan Bara).
	if cine_cam_on:
		_camera.position = _camera.position.lerp(cine_cam_target, 1.0 - exp(-5.0 * delta))
		return
	var want := _player.center()
	if boss != null and is_instance_valid(boss) and boss.is_alive() and boss.phase == LastBoss.Phase.ENTER:
		want = boss.center() + Vector2(0.0, 10.0)
	else:
		var lead := _player.velocity * ArenaConfig.CAMERA_LOOKAHEAD
		if lead.length() > ArenaConfig.CAMERA_LOOKAHEAD_MAX:
			lead = lead.normalized() * ArenaConfig.CAMERA_LOOKAHEAD_MAX
		want += lead
		if boss != null and is_instance_valid(boss) and boss.is_alive():
			# Geser ke arah bos, tapi Bara tidak pernah keluar dari tengah layar.
			var pull := (boss.center() - _player.center()) * CAMERA_BOSS_BIAS
			want += pull.limit_length(CAMERA_BOSS_PULL_MAX)
		elif fleeing and boss != null and is_instance_valid(boss):
			# Kabur: wujud raksasa Amora tetap terlihat membayang di belakang Bara.
			var pull := (boss.center() - _player.center()) * 0.3
			want += pull.limit_length(40.0)
	_camera.position = _camera.position.lerp(want, 1.0 - exp(-ArenaConfig.CAMERA_SMOOTH * delta))


## Menahan Bara selama tersedot portal. Dilakukan di sini (bukan di ArenaPlayer)
## supaya battle-new/ tidak berubah. Saat tertangkap, fisika Bara DIMATIKAN
## (capture_player), jadi dia benar-benar tidak bergerak; di sini hanya hitung
## mundur, menjaga posisinya, dan melepaskannya saat waktu habis.
##
## Catatan urutan: _physics_process node anak (Bara) berjalan SETELAH induk
## (arena ini), jadi memaksa posisi di sini saja tidak cukup — fisika Bara
## sengaja dimatikan supaya tidak menimpa penahanan ini.
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var dt := delta * time_scale
	_root_immune = maxf(_root_immune - dt, 0.0)
	if _root_left <= 0.0:
		return
	if _player == null or not is_instance_valid(_player) or not _player.is_alive():
		_end_root()
		return
	_root_left -= dt
	# Fisika Bara mati, jadi kebal-setelah-kena miliknya juga tidak berkurang:
	# selama tersedot Bara paling banyak kena SATU serangan (tidak dirantai mati).
	_player.global_position = _root_at
	_player.velocity = Vector2.ZERO
	_player.knock = Vector2.ZERO
	if _root_left <= 0.0:
		_end_root()


## Lepaskan penahanan: nyalakan lagi fisika Bara, beri kebal sedotan sebentar.
func _end_root() -> void:
	_root_left = 0.0
	_root_immune = LastBossConfig.ROOT_IMMUNE
	if _player != null and is_instance_valid(_player):
		_player.set_physics_process(true)
		_player.state = ArenaPlayer.State.FREE
		if _player.is_alive():
			_player.grant_invuln(0.4)
			_player.rig.play(&"idle")
			ArenaFx.spawn(_fx_layer, ArenaFx.Kind.GUARD, _player.center(), Vector2.UP, 1.2)


# ------------------------------------------------------------------ keadaan khusus pemain

## Bara sedang terkunci di portal?
func is_player_rooted() -> bool:
	return _root_left > 0.0


func root_left() -> float:
	return _root_left


## Portal boleh menangkap Bara sekarang? (tidak sedang terkunci / baru lepas)
func can_capture_player() -> bool:
	return _root_left <= 0.0 and _root_immune <= 0.0 and not _over


## Bara tersedot ke portal di `at` dan tidak bisa bergerak `seconds` detik.
## false kalau tidak bisa (sudah terkunci / baru saja lepas).
func capture_player(at: Vector2, seconds := LastBossConfig.ROOT_TIME) -> bool:
	if not can_capture_player():
		return false
	if _player == null or not is_instance_valid(_player) or not _player.is_alive():
		return false
	_root_left = maxf(seconds, 0.1)
	# Kaki Bara ditahan sedikit di bawah pusat portal (origin = kaki).
	_root_at = at - ArenaActor.CENTER_OFFSET
	_player.velocity = Vector2.ZERO
	_player.knock = Vector2.ZERO
	_player.set_guarding(false)
	_player.state = ArenaPlayer.State.FREE
	_player.global_position = _root_at
	_player.set_physics_process(false)
	_player.rig.play(&"hurt", 1.2)
	_sfx.hurt()
	_shake(3.5, 0.25)
	ArenaFx.spawn(_fx_layer, ArenaFx.Kind.SPAWN, at, Vector2.UP, 1.5)
	_hud.show_hint("TERSEDOT! tidak bisa bergerak...", maxf(seconds, 0.1))
	player_rooted.emit(_root_left)
	return true


func release_player() -> void:
	if _root_left > 0.0:
		_end_root()


## Bara terkena bola mata merah: pengelihatannya jadi gelap DAN gerakannya
## melambat (status SLOW bawaan battle-new/, jadi dash tetap bisa dipakai —
## kebutaan + lambat yang dihukum, bukan kemampuan mengelaknya).
func blind_player(seconds := LastBossConfig.BLIND_TIME) -> void:
	if _over or _blind == null or not is_instance_valid(_blind):
		return
	_blind.blind(seconds)
	if _player != null and is_instance_valid(_player) and _player.is_alive():
		_player.apply_status(ArenaActor.Status.SLOW, LastBossConfig.BLIND_SLOW_TIME,
			LastBossConfig.BLIND_SLOW_MULT)
	_sfx.hurt()
	_flash_screen(0.2)
	_hud.show_hint("BUTA & LAMBAT! pandanganmu menyempit...", 2.0)
	player_blinded.emit(seconds)


func clear_blind() -> void:
	if _blind != null and is_instance_valid(_blind):
		_blind.clear()


## Bara sedang lambat karena buta?
func is_player_slowed() -> bool:
	return _player != null and is_instance_valid(_player) \
		and _player.has_status(ArenaActor.Status.SLOW)


# ------------------------------------------------------------------ dunia menggelap (LASER SUPER NOVA)

## Lapisan gelap di DUNIA, tepat di atas latar bintang tapi DI BAWAH aktor &
## serangan (z_index -1): langit menggelap sementara tiang nova, Bara, dan
## Amora tetap terang. Dipakai LASER SUPER NOVA supaya terasa "skill dewa".
var _dim: Polygon2D = null


## Gelapkan langit ke `amount` (0..1) selama `seconds` transisi. 0 = normal lagi.
func dim_world(amount: float, seconds := 0.3) -> void:
	if _over or not is_inside_tree():
		return
	if _dim == null or not is_instance_valid(_dim):
		_dim = Polygon2D.new()
		var big := 4000.0
		_dim.polygon = PackedVector2Array([Vector2(-big, -big), Vector2(big, -big),
			Vector2(big, big), Vector2(-big, big)])
		_dim.color = Color(0.01, 0.0, 0.04, 1.0)
		_dim.modulate.a = 0.0
		_dim.z_index = -1
		_world.add_child(_dim)
		_world.move_child(_dim, 1)   # setelah latar (indeks 0)
	var t := create_tween()
	t.tween_property(_dim, "modulate:a", clampf(amount, 0.0, 1.0), maxf(seconds, 0.01))


## Seberapa gelap langit sekarang (tes).
func world_dim() -> float:
	return _dim.modulate.a if _dim != null and is_instance_valid(_dim) else 0.0


## Layar hitam-putih (aba-aba super nova). 1 = penuh, 0 = normal.
## `spread_time` > 0: lingkaran hitam-putih menyebar dari tengah layar selama itu.
func set_gray(amount: float, speed := 4.0, spread_time := -1.0) -> void:
	if screen_fx != null and is_instance_valid(screen_fx):
		screen_fx.set_gray(amount, speed, spread_time)


func gray_amount() -> float:
	return screen_fx.gray_amount() if screen_fx != null and is_instance_valid(screen_fx) else 0.0


## Super nova merobek layar hitam-putih di lajur `x` (piksel viewport, tiap frame).
func tear_screen(x: float, half_width: float, open: float, seed_value := 0.0, id := 0) -> void:
	if screen_fx != null and is_instance_valid(screen_fx):
		screen_fx.push_tear(x, half_width, open, seed_value, id)


## JUMPSCARE: layar tiba-tiba gelap sebentar lalu balik normal.
func jumpscare(seconds := 0.1, fade := 0.12) -> void:
	if _over or screen_fx == null or not is_instance_valid(screen_fx):
		return
	screen_fx.jumpscare(seconds, fade)


## Lubang hitam minta map ditekuk di titik dunia `at` (dipanggil tiap frame).
func bend_space(at: Vector2, radius: float, strength: float) -> void:
	if screen_fx != null and is_instance_valid(screen_fx):
		screen_fx.push_hole(at, radius, strength)


## Kembalikan layar normal (bos mati / pertarungan diulang).
func clear_screen_fx() -> void:
	if screen_fx != null and is_instance_valid(screen_fx):
		screen_fx.set_gray(0.0, 50.0)


func is_player_blinded() -> bool:
	return _blind != null and is_instance_valid(_blind) and _blind.is_blinded()


# ------------------------------------------------------------------ target & HUD

## HUD lama menulis "musuh N"; di pertarungan bos itu membingungkan.
func enemies_remaining() -> int:
	return 0


# ------------------------------------------------------------------ dipakai bos & hazard

func actors_layer() -> Node2D:
	return _actors


## CanvasLayer UI arena (ruang layar) — dipakai sinematik kalah & efek buta.
func ui_layer() -> CanvasLayer:
	return _ui


func show_boss_banner(_text: String) -> void:
	pass  # pengumuman serangan bos dimatikan


func shake_screen(strength: float, duration := 0.2) -> void:
	_shake(strength, duration)


func boss_actor() -> LastBoss:
	return boss if boss != null and is_instance_valid(boss) else null


func _on_boss_died(_actor: ArenaActor) -> void:
	if _over:
		return
	clear_blind()
	release_player()
	dim_world(0.0, 0.3)
	clear_screen_fx()
	_flash_screen(0.8)
	_shake(9.0, 0.7)
	# FASE 3 (AmoraDefeat.gd): wujud sejati bangkit, lalu Bara KABUR. Selama
	# bagian bangkit, Bara dibuat kebal & dunia dibekukan (state REVIVE; sinematik
	# berjalan di waktu nyata). Bagian kabur memanggil begin_flee().
	if _player != null and is_instance_valid(_player):
		# Selama tahap bangkit dunia BEKU (State.REVIVE), jadi kebal Bara juga
		# tidak berkurang — dan memang tidak ada yang bisa mengenainya. Kebal kecil
		# ini baru berjalan saat lorong kabur dimulai = jeda singkat sebelum
		# serangan pertama. (Jangan diberi besar: sisanya akan habis DI DALAM
		# lorong dan Bara kebal separuh lorong.)
		_player.grant_invuln(1.0)
		_player.set_guarding(false)
	state = State.REVIVE
	_hud.show_hint("")
	_hud.show_banner("%s BERUBAH WUJUD..." % LastBossConfig.BOSS_NAME, 2.0)
	defeat_cinematic = AmoraDefeat.make(self, boss)
	add_child(defeat_cinematic)
	defeat_started.emit()
	await defeat_cinematic.finished
	if _over or not is_inside_tree():
		return
	_end(true)


# ------------------------------------------------------------------ fase 3: Bara kabur

## Kamera dikunci ke titik sinematik (dipakai AmoraDefeat saat Amora berubah).
var cine_cam_on := false
var cine_cam_target := Vector2.ZERO
## Sedang fase kabur (pemain bergerak, serangan mati)?
var fleeing := false
## Lorong kabur berlajur yang sedang jalan (null kalau tidak).
var chase: LastBossChase = null


## Mulai fase kabur. State.INTRO = dunia berjalan (time_scale 1, Bara bisa
## bergerak), tapi BattleArena menolak SEMUA input serangan karena
## `state != State.FIGHT`. Sayangnya dash juga ikut ditolak di sana, jadi dash
## dilayani sendiri oleh _unhandled_input di bawah — battle-new/ tetap utuh.
func begin_flee() -> void:
	fleeing = true
	state = State.INTRO
	if _player != null and is_instance_valid(_player):
		# Catatan: kebal selama fase bangkit diberi BERDURASI (lihat _on_boss_died),
		# bukan 99 dtk, supaya di lorong ini serangan benar-benar bisa mengenai
		# Bara tanpa perlu menyentuh variabel privat battle-new/.
		_player.set_guarding(false)
		_player.state = ArenaPlayer.State.FREE


func end_flee() -> void:
	fleeing = false
	chase = null
	state = State.REVIVE   # bekukan lagi selama layar memutih
	# Pulihkan batas kamera & dinding arena yang dilepas selama lorong.
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(ArenaConfig.ARENA_SIZE.x)
	_camera.limit_bottom = int(ArenaConfig.ARENA_SIZE.y)
	if _player != null and is_instance_valid(_player):
		_player.velocity = Vector2.ZERO
		_player.free_of_walls = false


func show_hint(text: String, seconds := 0.0) -> void:
	if _hud != null:
		_hud.show_hint(text, seconds)


## Bara tumbang. Di LORONG KABUR tidak boleh memakai _revive() bawaan: itu
## mengembalikan state ke FIGHT (serangan hidup lagi) dan membekukan dunia.
## Jadi Bara langsung bangkit di tempat, lorong tetap berjalan sampai lolos —
## kabur adalah jalan cerita, bukan ujian yang bisa gagal.
func _on_player_died(actor: ArenaActor) -> void:
	if not fleeing or _player == null or not is_instance_valid(_player):
		if _over:
			return
		# Bertarung biasa: ikut mode yang dipilih pemain di panel PILIH MODE.
		clear_blind()
		release_player()
		if defeat_mode == DefeatMode.RESTART:
			_lose_and_restart()
			return
		if defeat_mode == DefeatMode.RESPAWN:
			respawns += 1
			_revive()   # BattleArena: Reyhan menolong, HP penuh, lanjut FIGHT
			return
		super._on_player_died(actor)
		return
	chase_falls += 1
	_flash_screen(0.5)
	_shake(6.0, 0.4)
	_hud.show_hint("REYHAN: BARA, BERTAHAN! TERUS LARI!", 2.0)
	_player.dead = false
	_player.state = ArenaPlayer.State.FREE
	_player.hp = _player.max_hp
	_player.collision_layer = ArenaActor.LAYER_PLAYER
	_player.collision_mask = ArenaActor.LAYER_SOLID
	_player.grant_invuln(1.5)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)


## Berapa kali Bara tumbang di lorong kabur (tes / statistik).
var chase_falls := 0
## Berapa kali pertarungan diulang dari awal (mode RESTART).
var restarts := 0
## Lama layar KALAH sebelum pertarungan diulang (detik nyata).
const RESTART_DELAY := 2.2


## Mode ULANG DARI AWAL: layar KALAH sebentar, lalu pertarungan diulang dari
## awal DI TEMPAT (arena tidak dimuat ulang, jadi pemanggil yang menunggu
## `battle_finished` tidak terputus): bos lama & semua serangannya dibuang,
## Bara pulih di titik awal, Amora baru masuk dengan HP penuh.
func _lose_and_restart() -> void:
	state = State.LOSE   # dunia beku (BattleArena._update_time_scale)
	_player.set_guarding(false)
	_player.cancel_cast()
	_sfx.lose()
	_flash_screen(0.6)
	_shake(6.0, 0.4)
	_hud.show_hint("")
	_hud.show_banner("KALAH...", RESTART_DELAY)
	await get_tree().create_timer(RESTART_DELAY * maxf(pace, 0.05)).timeout
	if _over or not is_inside_tree():
		return
	_hud.show_banner("ULANG DARI AWAL", 1.4 * pace)
	await _reset_fight()


## Bersihkan arena dan mulai lagi pertarungan dari awal (dipakai mode RESTART).
func _reset_fight() -> void:
	restarts += 1
	# Bos lama + tangannya + semua serangan yang masih hidup.
	for layer: Node in [_actors, _projectiles]:
		for c in layer.get_children():
			if c != _player:
				c.queue_free()
	if defeat_cinematic != null and is_instance_valid(defeat_cinematic):
		defeat_cinematic.queue_free()
	defeat_cinematic = null
	boss = null
	_last_hud.last_boss = null
	_enemies.clear()
	clear_blind()
	release_player()
	dim_world(0.0, 0.01)
	clear_screen_fx()
	_root_immune = 0.0
	# Bara utuh lagi di titik awal.
	_player.dead = false
	_player.state = ArenaPlayer.State.FREE
	_player.hp = _player.max_hp
	_player.spend_mana(-ArenaConfig.MANA_MAX)
	_player.collision_layer = ArenaActor.LAYER_PLAYER
	_player.collision_mask = ArenaActor.LAYER_SOLID
	_player.velocity = Vector2.ZERO
	_player.knock = Vector2.ZERO
	_player.global_position = PLAYER_START
	_player.set_physics_process(true)
	_player.grant_invuln(1.0)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	_camera.position = PLAYER_START
	score = 0
	elapsed = 0.0
	await get_tree().process_frame
	if _over or not is_inside_tree():
		return
	state = State.INTRO
	_spawn_boss()
	_hud.show_hint("dia melayang di langit lagi...", 3.0)
	await _wait(LastBossConfig.ENTER_TIME)
	if _over or not is_inside_tree():
		return
	if state == State.INTRO:
		state = State.FIGHT


## Tombol "main lagi" di layar hasil: bawa mode yang sudah dipilih supaya
## panel tidak muncul lagi.
func _restart() -> void:
	_carry_mode = defeat_mode
	super._restart()


func _unhandled_input(event: InputEvent) -> void:
	if fleeing:
		# Saat kabur, lorong (LastBossChase) membaca input sendiri: kiri/kanan =
		# pindah lajur, dash = lompat dua lajur. Serangan sengaja tidak dilayani
		# — itulah inti frustrasinya; slotnya hanya berkedip merah.
		if event.is_action_pressed(ArenaInput.ATTACK):
			_hud.deny(0)
		elif event.is_action_pressed(ArenaInput.SKILL1):
			_hud.deny(1)
		elif event.is_action_pressed(ArenaInput.ULT):
			_hud.deny(2)
		elif event.is_action_pressed(ArenaInput.DASH):
			_hud.pulse(3)
		return
	super._unhandled_input(event)


func _end(won: bool) -> void:
	if _over:
		return
	clear_blind()
	release_player()
	super._end(won)


## Statistik bos untuk tes / layar hasil.
func boss_stats() -> Dictionary:
	if boss == null or not is_instance_valid(boss):
		return {}
	return {
		"hp": boss.hp,
		"enraged": boss.is_enraged(),
		"skills": boss.skill_counts.duplicate(),
	}
