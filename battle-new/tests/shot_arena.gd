extends Node
## Alat debug (BUTUH jendela, bukan --headless): main otomatis di arena dan
## menyimpan screenshot di momen penting, untuk memeriksa tampilan.
##   godot --path . res://battle-new/tests/ShotArena.tscn
## PNG disimpan ke folder sementara user (%TEMP%/arena_shot_*.png).
##
## Bot di sini sengaja sederhana: bergerak memutar, menembak terus, dan memakai
## skill 1 + ultimate supaya semua efek sempat muncul di layar.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

var _arena: BattleArena
var _out_dir := ""


func _ready() -> void:
	_out_dir = OS.get_environment("TEMP").replace("\\", "/")
	if _out_dir == "":
		_out_dir = OS.get_user_data_dir()
	_arena = ArenaScene.instantiate()
	_arena.rng_seed = 777
	_arena.invincible = true
	add_child(_arena)
	await _secs(0.3)
	await _shot("00_intro")
	await _secs(1.6)
	await _shot("01_wave1_spawn")

	var pl: ArenaPlayer = _arena.player_actor()
	# Gerak + tembak beberapa detik
	for i in 90:
		pl.velocity = Vector2.from_angle(i * 0.07) * 80.0
		pl.try_attack()
		await get_tree().physics_frame
	await _shot("02_fighting")

	# Skill 1 ke musuh terdekat
	var target := pl.nearest_enemy()
	if target != null:
		pl.facing = (target.center() - pl.center()).normalized()
	ArenaInput.aim_mode = ArenaInput.Aim.FACING
	pl.mana = ArenaConfig.MANA_MAX
	pl.cd_skill1 = 0.0
	pl.try_skill1()
	await _secs(0.08)
	await _shot("03_skill1")

	# Ultimate: buka minigame drum sungguhan, pukul sebagian not
	await _secs(0.6)
	pl.mana = ArenaConfig.MANA_MAX
	pl.cd_ult = 0.0
	pl.state = ArenaPlayer.State.FREE
	_arena._use_ultimate()
	await _secs(0.9)
	await _shot("04_rhythm")
	var mg := _arena.rhythm_minigame()
	if mg != null:
		mg.auto_play = true
	await _secs(1.2)
	await _shot("05_rhythm_mid")
	while _arena.rhythm_minigame() != null:
		await get_tree().process_frame
	await _secs(0.05)
	await _shot("06_ult_boom")

	# Tunggu panah pemanah (gelombang 2) dengan membersihkan gelombang 1
	for e: ArenaEnemy in _arena.living_enemies():
		e._invuln = 0.0
		e.hurt(9999, Vector2.RIGHT, 0.0)
	var t := 0.0
	var got_arrow := false
	while t < 9.0 and not got_arrow:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		pl.velocity = Vector2.ZERO
		for c in _arena.projectile_layer().get_children():
			if c is ArenaProjectile and (c as ArenaProjectile).team == ArenaProjectile.Team.ENEMY:
				got_arrow = true
		for e: ArenaEnemy in _arena.living_enemies():
			if e.state == ArenaEnemy.State.WINDUP and e.kind == ArenaEnemy.Kind.ARCHER and t > 3.0:
				await _shot("07_archer_windup")
	await _secs(0.15)
	await _shot("08_arrow")

	# Panel kontrol
	_arena._open_controls()
	await _secs(0.2)
	await _shot("09_controls")
	get_tree().quit()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/arena_shot_%s.png" % [_out_dir, name]
	img.save_png(path)
	print("saved ", path)
