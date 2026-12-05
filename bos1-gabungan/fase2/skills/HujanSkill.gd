extends GFase2Skill
## HUJAN KOTAK — kotak putih berjejer di atas, bayangan tanda muncul di tanah,
## lalu kotak jatuh satu per satu ke bayangannya. Ide pemilik: "kotak putih
## berjejer terus nurunin hujan kotak putih".
##
##   GATHER  kotak muncul berjejer di atas layar, di atas titik jatuh masing2
##   DROP    kotak jatuh bergelombang (RAIN_DROP_GAP), mendarat di bayangannya
##   END     selesai saat semua kotak mendarat / dipecah Bara
##
## Titik jatuh: sebagian TEPAT di Bara, sisanya di sekitarnya — jadi diam di
## tempat = kena, bergerak keluar dari bayangan = aman. Kotak yang dipecah Bara
## saat jatuh tidak melukai (hadiah membaca tanda).

enum Step { GATHER, DROP, END }

var step := Step.GATHER
var _step_t := 0.0
var _points: Array[Vector2] = []
var _cubes: Array[GFase2Cube] = []
var _dropped := 0
var _next_drop := 0.0


func cubes_needed() -> int:
	return _count()


func _count() -> int:
	return GFase2Config.RAIN_CUBES_B if is_b() else GFase2Config.RAIN_CUBES


func score(brain: GFase2Brain) -> float:
	# Bagus melawan Bara yang jaga jarak (hantam tidak sampai).
	var s := 1.0
	if brain.player_far():
		s += 0.6
	if boss.is_desperate():
		s += 1.2
	return s


func _on_start() -> void:
	windup = GFase2Config.RAIN_TELEGRAPH_DESPERATE if boss.is_desperate() else GFase2Config.RAIN_TELEGRAPH
	boss.play_pose(&"summon")
	var pc := player_pos()
	var n := _count()
	var r := rng()
	var want: Array[Vector2] = []
	for i in n:
		var p := pc
		if i > 0:
			# Pertama tepat di Bara, sisanya menyebar: cincin dalam & luar.
			var ring := 26.0 if i <= 4 else 52.0
			p = pc + Vector2.from_angle(r.randf() * TAU) * r.randf_range(ring * 0.6, ring)
		p.x = clampf(p.x, 10.0, ArenaConfig.ARENA_SIZE.x - 10.0)
		p.y = clampf(p.y, 24.0, ArenaConfig.ARENA_SIZE.y - 10.0)
		want.append(p)
	# Kotak lahir di ATAS titik jatuhnya. Tingginya dihitung dari titik jatuh
	# TERTINGGI, bukan dari Bara: kalau Bara di dekat tepi atas arena, kotak yang
	# lahir "di atas layar" bisa berada DI BAWAH titik jatuhnya, dan langsung
	# pecah sebelum sempat jatuh (hujan tidak pernah terlihat).
	var top := want[0].y
	for p in want:
		top = minf(top, p.y)
	var spawn_y := top - 70.0
	for p in want:
		var made := take_cubes(1, Vector2(p.x, spawn_y))
		if made.is_empty():
			continue   # stok habis: titik ini dilewati
		var c := made[0]
		c.set_follow(Vector2(p.x, spawn_y))
		c.hostile = false
		# Belum boleh ditembak: kotak masih berkumpul di luar layar, kalau
		# ditarget auto-aim Bara terbuang menembak ke langit.
		c.aimable = false
		# Titik dicatat BERSAMAAN dengan kotaknya, supaya indeksnya tidak
		# pernah bergeser kalau ada take_cubes yang gagal.
		_points.append(p)
		_cubes.append(c)
	cue("f2_hujan_kumpul")


func _on_tick(dt: float) -> void:
	_step_t += dt
	match step:
		Step.GATHER:
			if _step_t >= windup:
				step = Step.DROP
				_step_t = 0.0
		Step.DROP:
			_next_drop -= dt
			while _next_drop <= 0.0 and _dropped < _cubes.size():
				var c := _cubes[_dropped]
				if is_instance_valid(c) and c.is_alive():
					var p := _points[_dropped]
					c.aimable = true   # sekarang di layar: boleh ditembak
					c.launch(Vector2(0.0, GFase2Config.RAIN_SPEED), p.y)
					c.touch_damage = GFase2Config.RAIN_DAMAGE
					c.touch_knockback = GFase2Config.RAIN_KNOCKBACK
					c.hostile = true
				_dropped += 1
				_next_drop += GFase2Config.RAIN_DROP_GAP
			if _dropped >= _cubes.size():
				var any := false
				for c in _cubes:
					if is_instance_valid(c) and c.is_alive():
						any = true
						break
				if not any or _step_t > 4.0:
					step = Step.END
					finish()


func _on_end() -> void:
	# Kotak yang belum jatuh saat skill dipotong: lenyap.
	for i in _cubes.size():
		var c := _cubes[i]
		if is_instance_valid(c) and c.is_alive() and i >= _dropped:
			c.vanish()


## Bayangan tanda di tanah: lingkaran tiap titik jatuh, makin pekat menjelang jatuh.
func _on_draw(c: CanvasItem) -> void:
	var t := windup_ratio() if step == Step.GATHER else 1.0
	for i in _points.size():
		if step == Step.DROP and i < _dropped:
			var cube := _cubes[i] if i < _cubes.size() else null
			if cube == null or not is_instance_valid(cube) or not cube.is_alive():
				continue
		var local := _points[i] - head_pos()
		var r := GFase2Art.CUBE_HALF + 6.0
		c.draw_circle(local, r * (0.5 + 0.5 * t), Color(0.0, 0.0, 0.0, 0.25 + 0.25 * t))
		GBossFx.circle(c, local, r, Color(1, 1, 1), t, step == Step.DROP)
