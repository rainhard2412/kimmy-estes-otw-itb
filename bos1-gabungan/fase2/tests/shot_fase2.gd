extends Node
## Ambil foto layar Bos 1 Fase 2 "Timira" pada momen penting.
##   godot --path . res://bos1-gabungan/fase2/tests/ShotFase2.tscn
## Hasil: bos1-fase2/tests/_shots/*.png  (hanya untuk pemeriksaan mata, bukan aset game)

const BossScene := preload("res://bos1-gabungan/fase1/BossArena.tscn")

var arena: GBossArena = null
var b2: GFase2Head = null


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://bos1-gabungan/fase2/tests/_shots"))
	arena = BossScene.instantiate()
	arena.rng_seed = 20261204
	arena.invincible = true
	add_child(arena)
	await get_tree().physics_frame

	# Lewati fase 1 cepat: tunggu bertarung lalu bunuh kepalanya.
	for i in 600:
		await get_tree().physics_frame
		if arena.boss.phase == GBossHead.Phase.FIGHT:
			break
	arena.boss.guard_angle = NAN
	arena.boss._invuln = 0.0
	arena.boss.hurt(99999, Vector2.RIGHT, 0.0)
	for i in 900:
		await get_tree().physics_frame
		if arena.boss2 != null:
			break
	b2 = arena.boss2

	await shoot("1_bangkit", 0.5)
	await shoot("2_bangkit_akhir", 1.3)
	await shoot("3_bentukA", 1.0)
	await shoot_skill(["kurungan", "spiral", "summon"], "A")

	# Pindah ke Bentuk B.
	b2.hp = int(GFase2Config.HP * GFase2Config.FORM_B_AT) - 1
	await shoot("5_pecah", 0.25)
	await shoot("6_bangkit_putih", 1.2)
	await shoot("7_bentukB", 1.6)
	await shoot_skill(["kurungan", "spiral", "rudal"], "B")

	# Flip-blink.
	b2._flip_cd = 0.0
	for i in 20:
		b2._invuln = 0.0
		b2.hurt(3, Vector2.RIGHT, 0.0)
	await shoot("9_flip", 0.18)

	# Nekat.
	b2.hp = int(GFase2Config.HP * GFase2Config.DESPERATE_AT) - 1
	await shoot("10_nekat", 1.5)

	# Mati -> ending.
	b2._invuln = 0.0
	b2.hurt(99999, Vector2.RIGHT, 0.0)
	await shoot("11_terurai", 0.5)
	await shoot("12_ending", 1.4)
	print("selesai")
	get_tree().quit()


## Tunggu tiap skill di daftar muncul (paksa lewat otak), lalu foto di tengahnya.
func shoot_skill(ids: Array, form: String) -> void:
	for id: String in ids:
		# Paksa skill ini: buat langsung lewat otak.
		if b2.skill != null and not b2.skill.finished:
			b2.skill.cancel()
			b2.skill = null
		var s: GFase2Skill = b2.brain2._make(StringName(id))
		if s == null:
			continue
		b2.begin_skill(s)
		await shoot("8%s_%s_ancang" % [form, id], s.windup * 0.75)
		await shoot("8%s_%s_serang" % [form, id], s.windup * 0.4 + 0.15)
		for i in 240:
			await get_tree().physics_frame
			if b2.skill == null or b2.skill.finished:
				break


func shoot(name: String, wait: float) -> void:
	var n := int(ceil(wait * Engine.physics_ticks_per_second))
	for i in n:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://bos1-gabungan/fase2/tests/_shots/%s.png" % name)
	print("foto %s  fase=%s hp=%d kotak=%d kroco=%d" % [name,
		GFase2Head.F2.keys()[b2.f2_phase] if b2 else "-", b2.hp if b2 else -1,
		b2.cubes.live_count() if b2 and b2.cubes else -1,
		b2.living_minions().size() if b2 else -1])
