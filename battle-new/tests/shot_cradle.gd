extends Node
## Alat debug (BUTUH jendela): A Cradle di arena sungguhan. Memotret saat
## mengitari, mengangkat tangan, dan mencakar, plus mencetak angka perilakunya.
##   godot --path . res://battle-new/tests/ShotCradle.tscn
## PNG: %TEMP%/cradle_*.png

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
		print("FAIL: Cradle tidak muncul"); get_tree().quit(); return
	var pl := arena.player_actor()
	print("rig is ACradleRig: ", c.rig is ACradleRig, "  windup=", c._windup, "  hand_r=", c._cradle.hand_radius())
	var seen := {}
	var max_claw_speed := 0.0
	var orbit_d: Array = []
	for i in 900:
		await get_tree().physics_frame
		if not is_instance_valid(c):
			break
		var st: int = c.state
		if st == ArenaEnemy.State.MOVE:
			orbit_d.append(c.center().distance_to(pl.center()))
		if st == ArenaEnemy.State.ATTACK:
			max_claw_speed = maxf(max_claw_speed, c.velocity.length())
		var tag: String = {ArenaEnemy.State.MOVE: "orbit", ArenaEnemy.State.WINDUP: "windup", ArenaEnemy.State.ATTACK: "claw"}.get(st, "")
		if tag != "" and not seen.has(tag) and c._state_time > (0.5 if tag != "claw" else 0.2):
			seen[tag] = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/cradle_%s.png" % [out, tag])
			print("saved ", tag, "  aim_rot=", c._cradle.get_node("%Aim").rotation,
				"  to_player_angle=", (pl.center() - c.center()).angle())
	var avg := 0.0
	for d in orbit_d: avg += d
	var prof := ""
	for i in range(0, orbit_d.size(), 20):
		prof += "%.0f " % orbit_d[i]
	print("orbit dist profile: ", prof)
	print("orbit avg dist = %.1f (target %.0f), samples %d" % [avg / maxf(orbit_d.size(), 1), ArenaConfig.CRADLE_ORBIT_RANGE, orbit_d.size()])
	print("claw max speed = %.1f (player max %.0f)" % [max_claw_speed, ArenaConfig.PLAYER_MAX_SPEED])
	print("states seen: ", seen.keys())
	get_tree().quit()
