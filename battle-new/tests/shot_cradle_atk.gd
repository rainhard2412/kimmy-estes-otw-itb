extends Node
## Alat debug (BUTUH jendela): memaksa A Cradle melakukan attack_2 lalu attack_4,
## mencetak apa yang terjadi, dan memotret tiap momen penting.
##   godot --path . res://battle-new/tests/ShotCradleAtk.tscn
## PNG: %TEMP%/cradle_atk_*.png

const ArenaScene := preload("res://battle-new/BattleArena.tscn")


func _ready() -> void:
	var out := OS.get_environment("TEMP").replace("\\", "/")
	var arena: BattleArena = ArenaScene.instantiate()
	arena.waves = ArenaWaves.cradle_test()
	arena.obstacle_count = 0
	arena.invincible = true
	add_child(arena)
	var c: ArenaEnemy = null
	for i in 400:
		await get_tree().physics_frame
		for e in arena.living_enemies():
			if e is ArenaEnemy and e.kind == ArenaEnemy.Kind.CRADLE and e.state == ArenaEnemy.State.MOVE:
				c = e
		if c != null:
			break
	if c == null:
		print("FAIL: no Cradle"); get_tree().quit(); return
	var pl := arena.player_actor()
	pl.global_position = Vector2(480, 300)

	await _force(arena, c, &"attack_2", "beam", out)
	await _force(arena, c, &"attack_4", "swarm", out)
	await _lasers(arena, c, out)
	get_tree().quit()


## attack_6: potret garis bidik, saat melebar (tell), dan saat menembak.
## Bara digerakkan ke bawah supaya bidikan prediktifnya tampak.
func _lasers(arena: BattleArena, c: ArenaEnemy, out: String) -> void:
	var pl := arena.player_actor()
	pl.global_position = Vector2(480, 260)
	var prev := c._laser_side
	c._attack_cd = 0.0
	c._enter(ArenaEnemy.State.WINDUP)
	c._current_attack = &"attack_6"
	c._reset_cradle_attack()
	c._laser_side = -prev
	c.rig.play(c._cradle_windup_pose())
	c._windup = maxf(c.rig.pose_length(c._cradle_windup_pose()), 0.2)
	var got := {}
	for i in 600:
		pl.global_position.y += 0.9   # Bara turun pelan -> bidikan menebak ke bawah
		await get_tree().physics_frame
		if not is_instance_valid(c):
			break
		var tag := ""
		if c.state == ArenaEnemy.State.WINDUP and c._state_time > 0.3:
			tag = "aim"
		elif c._laser != null and is_instance_valid(c._laser):
			if c._laser.is_firing() and c._shots_done == 1:
				tag = "fire"
			elif c._laser._tell > 0.6 and c._shots_done == 1:
				tag = "tell"
		if tag != "" and not got.has(tag):
			got[tag] = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/cradle_atk_laser_%s.png" % [out, tag])
			print("[laser %s] side=%+.0f cradle=%s player=%s aim=%s tip=%s tip->cradle=%.0fpx shots=%d" % [tag, c._laser_side,
				c.center().round(), pl.center().round(), c._laser_aim_point(pl).round(),
				c._cradle.fingertip(false).round(), c._cradle.fingertip(false).distance_to(c.center()), c._shots_done])
		if c.state == ArenaEnemy.State.RECOVER:
			break
	print("[laser] shots=%d end=%s" % [c._shots_done, ArenaEnemy.State.keys()[c.state]])


func _force(arena: BattleArena, c: ArenaEnemy, atk: StringName, tag: String, out: String) -> void:
	# paksa serangan tertentu. _enter(WINDUP) memilih acak, jadi kita timpa
	# SETELAHNYA lalu mainkan ulang pose + hitung ulang _windup.
	c.global_position = arena.player_actor().center() + Vector2(ArenaConfig.CRADLE_ORBIT_RANGE, -20)
	c._attack_cd = 0.0
	c._enter(ArenaEnemy.State.WINDUP)
	c._current_attack = atk
	c._reset_cradle_attack()
	var wp := c._cradle_windup_pose()
	c.rig.play(wp if wp != &"" else atk)
	c._windup = maxf(c.rig.pose_length(wp), 0.2) if wp != &"" else 0.0
	var beams := 0
	var stars_seen := 0
	var shot := false
	var last_at := -1.0
	for i in 360:
		await get_tree().physics_frame
		if not is_instance_valid(c):
			break
		beams = max(beams, c._shots_done)
		stars_seen = max(stars_seen, c._swarm_spawned)
		if i == 20:
			last_at = c.rig.anim_position()
		if c.state == ArenaEnemy.State.ATTACK and not shot and c._state_time > 0.15:
			shot = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/cradle_atk_%s.png" % [out, tag])
		if (c.state == ArenaEnemy.State.RECOVER or c.state == ArenaEnemy.State.MOVE) and i > 20:
			break
	var proj := 0
	var cradle_stars := 0
	for n in arena.get_node("%World/Projectiles").get_children():
		proj += 1
		if n is CradleStar:
			cradle_stars += 1
	print("[%s] cur_attack=%s anim_pos@20f=%.2f beams=%d swarm=%d/%d live_proj=%d live_stars=%d end=%s"
		% [tag, c._current_attack, last_at, beams, stars_seen, c._swarm_total, proj, cradle_stars, ArenaEnemy.State.keys()[c.state]])
