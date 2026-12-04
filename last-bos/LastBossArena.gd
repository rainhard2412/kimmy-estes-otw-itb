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

signal boss_spawned(boss: LastBoss)
signal player_rooted(seconds: float)
signal player_blinded(seconds: float)
## Animasi kalah Amora dimulai (dipakai tes / skrip foto).
signal defeat_started

## Sinematik kalah yang sedang jalan (null kalau belum).
var defeat_cinematic: AmoraDefeat = null
const PLAYER_START := Vector2(480.0, 400.0)
const BOSS_START := Vector2(480.0, 150.0)
## Kamera digeser sebagian ke arah bos (0 = ikut Bara saja, 0.5 = tepat di tengah).
const CAMERA_BOSS_BIAS := 0.4

## Geseran kamera ke arah bos paling jauh segini (px), supaya Bara tetap di layar.
const CAMERA_BOSS_PULL_MAX := 48.0
var boss: LastBoss = null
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

	#var w := Inventory.item("a_certain_lance") as WeaponData
	#var q := Inventory.item("masamura") as WeaponData
	#Inventory.add(w, 1)
	#Inventory.equip(w)
	#Inventory.add(q, 1)
	#Inventory.equip(q)
	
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
	# Buta digambar di atas HUD lama tapi di bawah HUD bos, supaya bar HP bos,
	# skor, dan slot skill tetap terbaca saat gelap.
	_blind = LastBossBlind.new()
	_blind.player = _player
	_blind.arena = self
	_ui.add_child(_blind)
	_last_hud = LastBossHud.new()
	_last_hud.arena = self
	_ui.add_child(_last_hud)

	_controls = ControlsPanel.new()
	_controls.closed.connect(_on_controls_closed)
	_ui.add_child(_controls)

	_camera.position = _player.position
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(ArenaConfig.ARENA_SIZE.x)
	_camera.limit_bottom = int(ArenaConfig.ARENA_SIZE.y)

	state = State.INTRO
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
	_last_hud.boss = boss
	_actors.add_child(boss)   # _ready bos memanggil register_enemy()
	# Bar bos milik HUD lama dimatikan: LastBossHud menggambar bar sendiri, dan
	# dua bar di tempat yang sama saling menimpa.
	_hud.boss = null
	boss_spawned.emit(boss)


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


## Bara terkena bola mata merah: pengelihatannya jadi gelap.
func blind_player(seconds := LastBossConfig.BLIND_TIME) -> void:
	if _over or _blind == null or not is_instance_valid(_blind):
		return
	_blind.blind(seconds)
	_sfx.hurt()
	_flash_screen(0.2)
	_hud.show_hint("BUTA! pandanganmu menyempit...", 2.0)
	player_blinded.emit(seconds)


func clear_blind() -> void:
	if _blind != null and is_instance_valid(_blind):
		_blind.clear()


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


func show_boss_banner(text: String) -> void:
	if _over:
		return
	_hud.show_banner(text, 1.5 * pace)


func shake_screen(strength: float, duration := 0.2) -> void:
	_shake(strength, duration)


func boss_actor() -> LastBoss:
	return boss if boss != null and is_instance_valid(boss) else null


func _on_boss_died(_actor: ArenaActor) -> void:
	if _over:
		return
	clear_blind()
	release_player()
	_flash_screen(0.8)
	_shake(9.0, 0.7)
	# Animasi kalah Amora (wujud Aeon -> dimensi putih). Bara dibuat kebal &
	# dibekukan inputnya selama sinematik (state REVIVE = dunia berhenti, tapi
	# sinematik berjalan di waktu nyata).
	if _player != null and is_instance_valid(_player):
		_player.grant_invuln(99.0)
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
