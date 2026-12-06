class_name GBossArena
extends BattleArena
## ARENA BOS 1 FASE 1 — Good Boy. Jalankan bos1-fase1/BossArena.tscn (F6).
##
## Turunan BattleArena (battle-new/), jadi Bara, kontrol, HUD, drum ultimate,
## jeda, panel kontrol, efek, dan bunyi semuanya SAMA PERSIS dengan arena
## biasa. Yang diganti hanya: tidak ada gelombang — yang muncul satu bos.
## battle-new/ tidak diubah sama sekali.
##
## API sama dengan BattleArena, jadi nanti bisa dipanggil dari Management:
##     var battle := preload("res://bos1-gabungan/fase1/BossArena.tscn").instantiate()
##     add_child(battle)
##     var result: Dictionary = await battle.battle_finished
##     # result: {won, score, time, damage_taken, damage_dealt, paralyzed_count, ...}

signal boss_spawned(boss: GBossHead)
signal boss2_spawned(boss2: GFase2Head)

## Posisi awal Bara & tempat bos berhenti setelah masuk.
const PLAYER_START := Vector2(480.0, 340.0)
const BOSS_START := Vector2(480.0, 130.0)

## Setelah fase 1 kalah, lanjut ke fase 2 (Timira)? Tes mematikan ini kalau
## hanya ingin menguji fase 1.
var phase2_enabled := true

var boss: GBossHead = null
var boss2: GFase2Head = null
var _boss_hud: GBossHud = null
var _music: GBossMusic = null


func _ready() -> void:
	# Sengaja TIDAK memanggil super._ready(): itu membuat spawner gelombang.
	# Selain gelombang, isinya disalin dari BattleArena._ready() apa adanya.
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	ArenaInput.install()

	_sfx = GBossSfx.new()
	add_child(_sfx)
	_music = GBossMusic.new()
	add_child(_music)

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

	_boss_hud = GBossHud.new()
	_boss_hud.arena = self
	_ui.add_child(_boss_hud)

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
	_music.play_track(GBossMusic.Track.FASE1, 0.6)
	_hud.show_banner("BOS: GOOD BOY", 1.6 * pace)
	_hud.show_hint("dia kelihatan ramah...", 3.0)
	await _wait(GBossHead.ENTER_TIME + GBossHead.SPLIT_TIME)
	if _over or not is_inside_tree():
		return
	if state == State.INTRO:
		state = State.FIGHT
	_hud.show_hint("cuma KEPALANYA yang bisa dilukai. pecahkan balok kreasinya -> dia lumpuh 10 detik", 7.0)


func _spawn_boss() -> void:
	_buat_bos1()


func _buat_bos1() -> void:
	boss = GBossHead.make(self, BOSS_START, rng_seed)
	boss.died.connect(_on_boss_died)
	boss.paralyzed.connect(_on_boss_paralyzed)
	_boss_hud.boss = boss
	_actors.add_child(boss)   # _ready bos memanggil register_enemy()
	boss_spawned.emit(boss)


# ------------------------------------------------------------------ mati (Story Mode)

## Story Mode: NORMAL = ulang dari awal FASE yang sedang dilawan (fase 1 -> fase 1,
## fase 2 -> fase 2). BABY = bangkit di tempat (BattleArena._revive), tanpa mengulang.
func _on_player_died(actor: ArenaActor) -> void:
	if _over or not GameState.story_mode or GameState.is_baby():
		super(actor)
		return
	_ulang_fase()


var _mengulang := false

func _ulang_fase() -> void:
	if _mengulang:
		return
	_mengulang = true
	state = State.LOSE
	_player.set_guarding(false)
	_player.cancel_cast()
	_sfx.lose()
	_flash_screen(0.6)
	_shake(6.0, 0.4)
	_hud.show_hint("")
	_hud.show_banner("KALAH...", 2.0)
	await get_tree().create_timer(2.0).timeout
	if _over or not is_inside_tree():
		return
	var fase2 := boss2 != null and is_instance_valid(boss2)
	var at := BOSS_START
	if fase2:
		at = boss2.global_position
	# Buang bos, anak-anaknya, dan semua serangan yang masih hidup.
	for layer: Node in [_actors, _projectiles]:
		for c in layer.get_children():
			if c != _player:
				c.queue_free()
	_enemies.clear()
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
	_player.grant_invuln(1.5)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	await get_tree().process_frame
	if _over or not is_inside_tree():
		return
	_hud.show_banner("ULANG FASE %d" % (2 if fase2 else 1), 1.4 * pace)
	state = State.INTRO
	if fase2:
		boss2 = GFase2Head.make_f2(self, at, rng_seed)
		boss2.died.connect(_on_boss2_died)
		boss2.form_changed.connect(func(_form_b: bool): _music.play_track(GBossMusic.Track.FASE2_B, 0.8))
		_boss_hud.boss = boss2
		_actors.add_child(boss2)
		boss2_spawned.emit(boss2)
		_music.play_track(GBossMusic.Track.FASE2_A, 1.0)
		await _wait(1.5)
	else:
		_buat_bos1()
		_music.play_track(GBossMusic.Track.FASE1, 0.6)
		await _wait(GBossHead.ENTER_TIME + GBossHead.SPLIT_TIME)
	_mengulang = false
	if _over or not is_inside_tree():
		return
	if state == State.INTRO:
		state = State.FIGHT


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
	_hud.wave_text = "BOS 1 - FASE 2" if boss2 != null else "BOS 1 - FASE 1"


## Selama bos masuk, kamera menengahi Bara & bos supaya goyangannya kelihatan.
func _update_camera(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var want := _player.center()
	if boss != null and is_instance_valid(boss) and boss.is_alive() \
			and (boss.phase == GBossHead.Phase.ENTER or boss.phase == GBossHead.Phase.SPLIT):
		# X tingginya hampir satu layar: kamera fokus ke bos (pusat kamera sedikit di atas bos,
		# karena bar HP bos menutupi bagian atas layar).
		want = boss.center() - Vector2(0.0, 16.0)
	else:
		var lead := _player.velocity * ArenaConfig.CAMERA_LOOKAHEAD
		if lead.length() > ArenaConfig.CAMERA_LOOKAHEAD_MAX:
			lead = lead.normalized() * ArenaConfig.CAMERA_LOOKAHEAD_MAX
		want += lead
	_camera.position = _camera.position.lerp(want, 1.0 - exp(-ArenaConfig.CAMERA_SMOOTH * delta))


# ------------------------------------------------------------------ target

## Yang bisa ditarget Bara (auto-aim, tendangan, ultimate, panah penunjuk HUD).
## Balok yang sedang dirakit atau terkapar tidak ikut: kalau ikut, auto-aim
## menembaki balok mati saat bos lumpuh, padahal saat itulah kepala terbuka.
func living_enemies() -> Array:
	var out: Array = []
	for e in _enemies:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		if e is GBossBlock and not (e as GBossBlock).is_targetable():
			continue
		if e is GBossChild and not (e as GBossChild).is_targetable():
			continue
		if e is GFase2Cube and not (e as GFase2Cube).is_targetable():
			continue
		if e is GFase2Minion and not (e as GFase2Minion).is_targetable():
			continue
		out.append(e)
	return out


## HUD lama menulis "musuh N" kalau > 0. Di pertarungan bos itu membingungkan
## (balok bukan musuh terpisah), jadi disembunyikan; GBossHud menampilkan balok.
func enemies_remaining() -> int:
	return 0


# ------------------------------------------------------------------ dipakai bos

func actors_layer() -> Node2D:
	return _actors


func show_boss_banner(_text: String) -> void:
	pass  # pengumuman serangan bos dimatikan


func shake_screen(strength: float, duration := 0.2) -> void:
	_shake(strength, duration)


func boss_actor() -> GBossHead:
	if boss2 != null and is_instance_valid(boss2):
		return boss2
	return boss if boss != null and is_instance_valid(boss) else null


func _on_boss_paralyzed(_seconds: float) -> void:
	_flash_screen(0.25)


func _on_boss_died(_actor: ArenaActor) -> void:
	if _over:
		return
	_hitstop = ArenaConfig.HITSTOP_BIG * 3.0
	_shake(8.0, 0.6)
	_flash_screen(0.7)
	_hud.show_banner("GOOD BOY TUMBANG!", 1.6 * pace)
	await _wait(1.4)
	if _over or not is_inside_tree():
		return
	# FASE 2: kalau diizinkan, pertarungan belum selesai — Timira bangkit
	# dari reruntuhan fase 1 di arena yang sama.
	if phase2_enabled and boss2 == null:
		_begin_phase2()
		return
	_end(true)


# ------------------------------------------------------------------ FASE 2

## Fase 1 kalah -> Timira bangkit. HP Bara diisi sebagian (keputusan
## pemilik: ada hadiah, tapi main ceroboh di fase 1 tetap dihukum).
func _begin_phase2() -> void:
	var at := boss.global_position if boss != null and is_instance_valid(boss) else BOSS_START
	_flash_screen(0.5)
	_shake(5.0, 0.5)
	_hud.show_banner("TAPI SESUATU BANGKIT...", 2.0 * pace)
	_hud.show_hint("tidak ada lagi balok yang bisa dipecah. serang KEPALANYA", 6.0)
	if _player != null and is_instance_valid(_player) and _player.is_alive():
		var heal := int(round(_player.max_hp * GFase2Config.PLAYER_HEAL_FRAC))
		_player.heal(heal)
	boss2 = GFase2Head.make_f2(self, at, rng_seed)
	boss2.died.connect(_on_boss2_died)
	_music.play_track(GBossMusic.Track.FASE2_A, 1.5)
	# Bentuk B (pecah -> bangkit PUTIH): lagu paling intens.
	boss2.form_changed.connect(func(_form_b: bool): _music.play_track(GBossMusic.Track.FASE2_B, 0.8))
	_boss_hud.boss = boss2
	_actors.add_child(boss2)
	boss2_spawned.emit(boss2)


func _on_boss2_died(_actor: ArenaActor) -> void:
	if _over:
		return
	_hitstop = ArenaConfig.HITSTOP_BIG * 3.0
	_shake(9.0, 0.7)
	_flash_screen(0.8)
	_hud.show_banner("SUNYA TENANG...", 2.0 * pace)
	await _wait(1.8)
	if _over or not is_inside_tree():
		return
	_end(true)


func _end(won: bool) -> void:
	if _over:
		return
	if _music != null:
		_music.stop(2.0 if won else 0.8)
	super._end(won)


## Hasil pertarungan + statistik bos (berapa kali lumpuh, kreasi favorit).
## battle_finished dikirim BattleArena._end(); di sini hanya dicatat untuk tes.
func boss_stats() -> Dictionary:
	if boss == null or not is_instance_valid(boss) or boss.brain == null:
		return {}
	var out := {
		"paralyzed": boss.brain.paralyze_count,
		"moves": boss.brain.stats(),
		"hp": boss.hp,
		"blocks": boss.living_blocks().size(),
	}
	if boss2 != null and is_instance_valid(boss2):
		out["phase2"] = {
			"hp": boss2.hp,
			"form_b": boss2.is_form_b(),
			"skills": boss2.brain2.stats() if boss2.brain2 != null else {},
			"cubes": boss2.cubes.live_count() if boss2.cubes != null else 0,
			"minions": boss2.living_minions().size(),
		}
	return out
