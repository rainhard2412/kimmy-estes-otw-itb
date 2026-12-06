extends Node
## Alat debug (BUTUH jendela): memotret FASE 2 Mandate of Heaven — ketiga latar
## "dimensi", wujud pecah, dua bola edgeball, terjangan, dan barrage laser.
##   godot --path . res://battle-new/tests/ShotMandateP2.tscn
## PNG: %TEMP%/mandate_p2_*.png
##
## Dipakai untuk memeriksa MATA: logikanya diuji test_new_enemies.gd.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

var _out := ""


func _ready() -> void:
	_out = OS.get_environment("TEMP").replace("\\", "/")
	var arena: BattleArena = ArenaScene.instantiate()
	arena.waves = ArenaWaves.mandate_test()
	arena.obstacle_count = 0
	arena.invincible = true
	arena.pace = 0.01
	add_child(arena)

	var m: ArenaEnemy = null
	for i in 600:
		await get_tree().physics_frame
		for e in arena.living_enemies():
			if e is ArenaEnemy and e.kind == ArenaEnemy.Kind.MANDATE:
				m = e
		if m != null:
			break
	if m == null:
		print("FAIL: Mandate tidak muncul")
		get_tree().quit()
		return

	# Fase 1 sebentar (retakan), lalu paksa masuk fase 2.
	while m.state != ArenaEnemy.State.WINDUP:
		await get_tree().physics_frame
	m._state_time = ArenaEnemy._mandate_windup_time()
	await frames(3)
	await shot("fase1_mata")
	m._invuln = 0.0
	m.hurt(m.max_hp + 50, Vector2.LEFT, 0.0)
	await frames(2)
	var p2: MandatePhase2 = m._mandate_p2
	if p2 == null:
		print("FAIL: fase 2 tidak dimulai")
		get_tree().quit()
		return
	print("fase 2 dimulai; HP = %d/%d" % [m.hp, m.max_hp])
	await shot("shift_phase2intro")   # wujud pecah + Bara ditarik

	# Satu putaran penuh: edgeball -> dash -> barrage.
	for want: int in [MandatePhase2.Attack.EDGEBALL, MandatePhase2.Attack.DASH,
			MandatePhase2.Attack.BARRAGE]:
		var names := {MandatePhase2.Attack.EDGEBALL: "edgeball",
			MandatePhase2.Attack.DASH: "dash", MandatePhase2.Attack.BARRAGE: "barrage"}
		var label: String = names[want]
		if not await until(func() -> bool: return p2.attack == want and not p2.shifting, 3000):
			print("FAIL: tidak sampai ke serangan ", label)
			break
		await shot("%s_dimensi_kosong" % label)
		if not await until(func() -> bool: return p2.step == MandatePhase2.Step.ATTACK, 1200):
			print("FAIL: serangan ", label, " tidak mulai")
			break
		match want:
			MandatePhase2.Attack.EDGEBALL:
				await until(func() -> bool: return p2._projectiles.size() >= 4, 1200)
				await shot("edgeball_proyektil")
				print("edgeball: bola=%d proyektil=%d" % [p2._orbs.size(), p2._projectiles.size()])
				# Percepat: habiskan lalu lanjut.
				p2._spawned = p2._to_spawn
				for q in p2._projectiles:
					if is_instance_valid(q):
						q.queue_free()
				p2._projectiles.clear()
			MandatePhase2.Attack.DASH:
				await shot("dash_telegraph")
				print("dash lane: from=%s to=%s dir=%s bara=%s" % [p2._dash_from,
					p2._dash_to, p2._dash_dir, arena.player_actor().center()])
				await until(func() -> bool: return p2._dash_running, 600)
				for k in 8:
					await frames(2)
					print("  dash pos=%s vis=%s scale=%s" % [p2.global_position,
						p2._sprite.visible, p2._sprite.scale])
				await shot("dash_menerjang")
				await until(func() -> bool: return p2._dash_index >= 1, 900)
				await frames(1)
				await shot("dash_pecah_terbalik")
				print("dash: terbalik=", p2.dimension.is_inverted())
			MandatePhase2.Attack.BARRAGE:
				await until(func() -> bool: return p2._barrage != null, 900)
				await frames(6)
				await shot("barrage_peringatan")
				var b: MandateP2Barrage = p2._barrage
				await until(func() -> bool: return not is_instance_valid(b) or b.volleys_fired >= 1, 900)
				await frames(1)
				await shot("barrage_tembakan")
				if is_instance_valid(b):
					print("barrage: retakan=%d tembakan=%d" % [b.fractures.size(), b.volleys_fired])
	print("selesai; PNG di ", _out)
	get_tree().quit()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/mandate_p2_%s.png" % [_out, name])
	print("saved ", name)
