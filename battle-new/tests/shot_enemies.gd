extends Node
## Alat debug (BUTUH jendela, bukan --headless): memotret musuh baru di momen
## penting, untuk memeriksa ukuran, pivot (kaki menapak), dan tanda-tandanya.
##   godot --path . res://battle-new/tests/ShotEnemies.tscn
## PNG: %TEMP%/enemy_shot_*.png

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

var _out := ""


func _ready() -> void:
	_out = OS.get_environment("TEMP").replace("\\", "/")
	if _out == "":
		_out = OS.get_user_data_dir()
	await _size_compare()
	await _tombak()
	await _mbah()
	await _healer()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/enemy_shot_%s.png" % [_out, tag])
	print("saved ", tag)


## Arena dengan gelombang berisi `datas`; menunggu semuanya muncul.
func _arena(datas: Array) -> Array:
	var w := WaveData.new()
	var list: Array[EnemyData] = []
	for d in datas:
		list.append(d)
	w.enemies = list
	var wl: Array[WaveData] = [w]
	var a: BattleArena = ArenaScene.instantiate()
	a.waves = wl
	a.obstacle_count = 0
	a.rng_seed = 2024
	a.invincible = true
	add_child(a)
	var guard := 0
	while a.living_enemies().size() < datas.size() and guard < 1500:
		guard += 1
		await get_tree().physics_frame
	var out: Array = [a, a.player_actor()]
	for e in a.living_enemies():
		out.append(e)
	return out


## Musuh diam di tempat, terlihat penuh. (ArenaEnemy mulai transparan dan
## memudar masuk selama SPAWNING; mengambil alih state melewati proses itu,
## jadi alpha-nya harus diisi sendiri.)
func _park(e: ArenaEnemy, pos: Vector2) -> void:
	_take_over(e, pos)
	e.state = ArenaEnemy.State.RECOVER
	e._state_time = -100000.0
	e.rig.play(&"idle")


## Musuh siap bergerak di posisi tertentu, terlihat penuh.
func _take_over(e: ArenaEnemy, pos: Vector2) -> void:
	e.global_position = pos
	e.velocity = Vector2.ZERO
	e.knock = Vector2.ZERO
	e._invuln = 0.0
	e.modulate.a = 1.0
	e.state = ArenaEnemy.State.MOVE
	e._state_time = 0.0


## Semua musuh berdiri berjajar: tinggi badan & kaki menapak harus sebanding.
func _size_compare() -> void:
	var r := await _arena([ArenaWaves.KAPAK, ArenaWaves.PANAH, ArenaWaves.healer(),
			ArenaWaves.tombak(), ArenaWaves.mbah()])
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	pl.global_position = Vector2(120, 300)
	pl.velocity = Vector2.ZERO
	var x := 200.0
	for i in range(2, r.size()):
		_park(r[i], Vector2(x, 300))
		x += 52.0
	a.camera().position = Vector2(300, 285)
	await _frames(120)   # tunggu banner gelombang hilang
	await _shot("0_lineup")
	a.queue_free()
	await _frames(2)


func _tombak() -> void:
	var r := await _arena([ArenaWaves.tombak()])
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var t: ArenaEnemy = r[2]
	pl.global_position = Vector2(300, 240)
	_take_over(t, Vector2(388, 268))   # dekat: kamera mengikuti Bara
	t._idle_timer = ArenaConfig.TOMBAK_IDLE_TIME
	var shown := {}
	# Bara bergerak melingkar kecil: ada kecepatan untuk ditebak, tapi tidak
	# kabur dari layar (kamera mengikutinya).
	var centre := pl.global_position
	for i in 400:
		var ang := i * 0.06
		pl.global_position = centre + Vector2(cos(ang), sin(ang)) * 26.0
		pl.velocity = Vector2(-sin(ang), cos(ang)) * 26.0 * 3.6
		await get_tree().physics_frame
		if t.state == ArenaEnemy.State.WINDUP and not shown.has("w"):
			shown["w"] = true
			await _shot("1_tombak_windup")
		if t.state == ArenaEnemy.State.WINDUP and t._aim_locked and not shown.has("l"):
			shown["l"] = true
			await _shot("2_tombak_locked")
		if t.state == ArenaEnemy.State.ATTACK and not shown.has("a"):
			shown["a"] = true
			await _frames(4)
			await _shot("3_tombak_charge")
		if t.state == ArenaEnemy.State.RECOVER:
			break
	a.queue_free()
	await _frames(2)


func _mbah() -> void:
	var r := await _arena([ArenaWaves.mbah()])
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var m: ArenaEnemy = r[2]
	pl.global_position = Vector2(300, 300)
	pl.velocity = Vector2.ZERO
	_take_over(m, Vector2(300 + 95, 300))   # dalam layar, di luar jarak batal
	m._start_fireball()
	var marks := [0.15, 0.55, 0.95]
	var idx := 0
	for i in 500:
		pl.global_position = Vector2(300, 300)
		await get_tree().physics_frame
		if m.fireball != null and is_instance_valid(m.fireball) and idx < marks.size() \
				and m.fireball.progress >= marks[idx]:
			await _shot("4_mbah_charge_%d" % int(marks[idx] * 100))
			idx += 1
		if m.state == ArenaEnemy.State.ATTACK:
			await _frames(6)
			await _shot("5_mbah_fireball_flying")
			break
	a.queue_free()
	await _frames(2)


func _healer() -> void:
	var r := await _arena([ArenaWaves.healer(), ArenaWaves.KAPAK])
	var a: BattleArena = r[0]
	var pl: ArenaPlayer = r[1]
	var h: ArenaEnemy = null
	var k: ArenaEnemy = null
	for i in range(2, r.size()):
		var e: ArenaEnemy = r[i]
		if e.kind == ArenaEnemy.Kind.HEALER:
			h = e
		else:
			k = e
	pl.global_position = Vector2(305, 230)   # cukup dekat supaya ketiganya terlihat
	pl.velocity = Vector2.ZERO
	_park(k, Vector2(340, 300))
	_take_over(h, Vector2(270, 300))
	h._heal_cd = 0.0
	k.hp = int(k.max_hp * 0.4)
	await _frames(120)
	await _shot("6_healer_circle")
	for i in 400:
		await get_tree().physics_frame
		if h.state == ArenaEnemy.State.WINDUP:
			await _frames(25)
			await _shot("7_healer_casting")
			break
	for i in 400:
		await get_tree().physics_frame
		if h.state == ArenaEnemy.State.ATTACK:
			await _frames(2)
			await _shot("8_healer_pulse")
			break
	a.queue_free()
	await _frames(2)
