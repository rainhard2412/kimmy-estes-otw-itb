extends Node
## Alat debug (BUTUH jendela): memainkan gelombang uji Tiang Dunia di arena dan
## menyimpan screenshot saat diam, ancang-ancang, terkunci, dan menyodok.
##   godot --path . res://battle-new/tests/ShotTiang.tscn
## PNG: %TEMP%/tiang_shot_*.png

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

var _arena: BattleArena
var _out := ""


func _ready() -> void:
	_out = OS.get_environment("TEMP").replace("\\", "/")
	_arena = ArenaScene.instantiate()
	_arena.rng_seed = 777
	_arena.invincible = true
	_arena.obstacle_count = 0
	_arena.waves = ArenaWaves.tiang_test()
	add_child(_arena)
	await _wait_physics(150)   # intro + banner + spawn
	var pl: ArenaPlayer = _arena.player_actor()
	var tiang: ArenaEnemy = null
	for e in _arena.living_enemies():
		tiang = e
	if tiang == null:
		print("NO TIANG SPAWNED")
		get_tree().quit(1)
		return
	pl.global_position = tiang.global_position + Vector2(-150.0, 20.0)
	await _wait_physics(10)
	await _shot("1_idle_or_early", tiang)
	var seen := {}
	for i in 900:
		await get_tree().physics_frame
		var key := "%s" % ArenaEnemy.State.keys()[tiang.state]
		if not seen.has(key):
			seen[key] = i
			print("frame %d: state %s" % [i, key])
			if key == "WINDUP":
				await _wait_physics(8)
				await _shot("2_windup_early", tiang)
			elif key == "ATTACK":
				await _wait_physics(3)
				await _shot("4_strike", tiang)
		if tiang.state == ArenaEnemy.State.WINDUP and tiang._aim_locked and not seen.has("locked"):
			seen["locked"] = i
			await _shot("3_windup_locked", tiang)
		if seen.has("RECOVER"):
			break
	print("states seen: ", seen.keys())
	get_tree().quit()


func _wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(tag: String, tiang: ArenaEnemy) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/tiang_shot_%s.png" % [_out, tag])
	print("saved %s  state=%s pose=%s aim_rot=%.2f" % [tag, ArenaEnemy.State.keys()[tiang.state], tiang.rig.current_pose, (tiang.rig as TiangRig).get_node("%Aim").rotation])
