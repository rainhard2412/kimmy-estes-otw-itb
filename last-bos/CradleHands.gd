class_name LastBossHands
extends Node2D
## TANGAN CANGKANG A-CRADLE — penjaga jarak Amora.
##
## Cerita: Amora adalah fase kedua A-Cradle; dia keluar dari cangkang yang
## membungkusnya. Sepasang tangan cangkang itu masih melindunginya, jadi kalau
## Bara MENEMPEL di badan Amora terlalu lama, tangan bangun dan MENAMPAR dengan
## dorongan jauh.
##
## Tujuan desain: TIDAK melarang Bara mendekat — dash-tusuk (0,26 dtk) tetap
## aman karena ambangnya HAND_DWELL (0,5 dtk). Yang dihukum hanya "parkir" di
## badan bos. Jadi mendekat tetap boleh, tapi harus berirama: masuk, pukul,
## keluar.
##
## Gambar: asset/a-cradle/a-cradle-hand.png (telapak, 2 frame bergetar). Lengan
## TIDAK memakai sprite: gambar a-cradle-arm.png berupa coretan hitam tipis yang
## hilang di latar angkasa gelap, jadi lengan digambar lewat kode sebagai dua
## ruas pucat. Sudut sikunya tetap dihitung IK 2-ruas seperti
## battle-new/ACradleRig.gd, jadi lengan tidak pernah melar.
##
## Node ini anak dari BOS, jadi ikut berpindah & teleport sendirinya.

signal slapped(at: Vector2)

enum Step { SLEEP, WAKE, WINDUP, SLAP, RECOVER }

const HAND_TEX := preload("res://asset/a-cradle/a-cradle-hand.png")
## Panjang satu ruas lengan (px layar). Di LastBossConfig supaya ikut tertala
## kalau jangkauan tangan diubah.
const ARM_SEGMENT := LastBossConfig.HAND_ARM_SEGMENT
## Ujung telapak pada gambar tangan 256x512 (2 frame bertumpuk, jadi tiap frame
## 256x256), relatif pusat frame. Kuku menunjuk ke -y lokal.
const WRIST_LOCAL := Vector2(22.0, 95.0)
## Kecepatan tukar frame sheet (getaran garis, sama seperti ACradleRig).
const FRAME_FPS := 8.0

var boss: LastBoss = null

var step := Step.SLEEP
var _t := 0.0
## Lama Bara menempel tanpa jeda.
var _dwell := 0.0
var _cooldown := 0.0
## Sudah melukai Bara pada sapuan ini? (satu tamparan = satu kali kena)
var _hit_done := false
## Arah tamparan (dari bos ke Bara saat ancang-ancang dimulai).
var _aim := Vector2.DOWN
var _frame_time := 0.0

## Sprite telapak (2 buah).
var _hands: Array[Sprite2D] = []
## Pangkal lengan (pundak) tiap tangan, relatif pusat bos.
var _shoulders: Array[Vector2] = []
## Siku tiap tangan (hasil IK), untuk digambar.
var _elbows: Array[Vector2] = []
## Pergelangan tiap tangan (hasil IK), untuk digambar.
var _wrists: Array[Vector2] = []


static func make(boss_node: LastBoss) -> LastBossHands:
	var h := LastBossHands.new()
	h.boss = boss_node
	return h


func _ready() -> void:
	# DI DEPAN badan bos. Pangkal lengan ada di dalam badan, jadi kalau node ini
	# di belakang (z_index negatif) separuh lengan tertutup badan dan telapaknya
	# terlihat "terlepas". Di depan = lengan terlihat menjulur keluar dari balik
	# cangkang. Saat tidur semua sprite disembunyikan, jadi tidak mengganggu.
	z_index = 2
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_shoulders.append(Vector2(side * 14.0, -6.0))
		_elbows.append(Vector2.ZERO)
		_wrists.append(Vector2.ZERO)
		var hand := Sprite2D.new()
		hand.texture = HAND_TEX
		hand.vframes = 2
		hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hand.scale = Vector2(LastBossConfig.HAND_SCALE * side, LastBossConfig.HAND_SCALE)
		hand.z_index = 1   # telapak di atas lengan yang digambar kode
		add_child(hand)
		_hands.append(hand)
	_set_visible(false)


func _set_visible(on: bool) -> void:
	for s in _hands:
		s.visible = on


## Tangan sedang berbahaya (jendela sapuan)?
func is_dangerous() -> bool:
	return step == Step.SLAP


func is_awake() -> bool:
	return step != Step.SLEEP


func cooldown_left() -> float:
	return _cooldown


## Lama Bara menempel sekarang (untuk tes/HUD).
func dwell() -> float:
	return _dwell


func _physics_process(delta: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss.dead:
		_set_visible(false)
		return
	var dt := delta
	if boss.arena != null and is_instance_valid(boss.arena):
		dt *= boss.arena.time_scale
	_frame_time += dt
	_cooldown = maxf(_cooldown - dt, 0.0)
	_t += dt
	var f := int(_frame_time * FRAME_FPS) % 2
	for s in _hands:
		s.frame = f

	match step:
		Step.SLEEP:
			_tick_sleep(dt)
		Step.WAKE:
			if _t >= LastBossConfig.HAND_WAKE:
				_enter(Step.WINDUP)
		Step.WINDUP:
			# Terus membidik ke Bara selama ancang-ancang (tangan "mengikuti").
			var pc := _player_center()
			if pc != Vector2.INF:
				var want := (pc - boss.global_position).normalized()
				if want != Vector2.ZERO:
					_aim = _aim.lerp(want, clampf(5.0 * dt, 0.0, 1.0)).normalized()
			if _t >= LastBossConfig.HAND_WINDUP:
				_enter(Step.SLAP)
				_hit_done = false
				if boss.arena != null and is_instance_valid(boss.arena):
					boss.arena.sfx().hurt()
					if boss.arena.has_method("shake_screen"):
						boss.arena.call("shake_screen", 3.5, 0.2)
				slapped.emit(boss.global_position + _aim * LastBossConfig.HAND_STRIKE_DIST)
		Step.SLAP:
			_try_hit()
			if _t >= LastBossConfig.HAND_SLAP:
				_enter(Step.RECOVER)
		Step.RECOVER:
			if _t >= LastBossConfig.HAND_RECOVER:
				_enter(Step.SLEEP)
				_cooldown = LastBossConfig.HAND_COOLDOWN_ENRAGED if boss.is_enraged() \
					else LastBossConfig.HAND_COOLDOWN
				_dwell = 0.0
				_set_visible(false)

	_update_arms()
	queue_redraw()


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


## Hitung lama Bara menempel; cukup lama = tangan bangun.
func _tick_sleep(dt: float) -> void:
	var pc := _player_center()
	if pc == Vector2.INF:
		_dwell = 0.0
		return
	# Bos sedang teleport: jangan bangun. Tangan menempel di badan bos, jadi
	# kalau bangun di tengah teleport ia ikut terbawa ke tempat baru dengan
	# bidikan lama dan menampar ke arah kosong.
	if boss.is_teleporting() or boss.is_hidden():
		_dwell = 0.0
		return
	var near := pc.distance_to(boss.global_position) <= LastBossConfig.HAND_RANGE
	if near:
		_dwell += dt
	else:
		# Keluar = hitungan direset, jadi masuk-pukul-keluar tidak pernah dihukum.
		_dwell = 0.0
		return
	if _cooldown > 0.0 or _dwell < LastBossConfig.HAND_DWELL:
		return
	# Bangun: bidik ke Bara dan tunjukkan tangannya.
	var want := (pc - boss.global_position).normalized()
	_aim = want if want != Vector2.ZERO else Vector2.DOWN
	_enter(Step.WAKE)
	_set_visible(true)
	if boss.arena != null and is_instance_valid(boss.arena):
		boss.arena.sfx().spawn()


func _player_center() -> Vector2:
	if boss == null or not is_instance_valid(boss):
		return Vector2.INF
	var pl := boss.player()
	if pl == null or not pl.is_alive():
		return Vector2.INF
	return pl.center()


func _try_hit() -> void:
	if _hit_done or boss == null or not is_instance_valid(boss):
		return
	var pl := boss.player()
	if pl == null or not pl.is_alive() or pl.is_invulnerable():
		return
	var palm := boss.global_position + _aim * _palm_distance()
	if pl.center().distance_to(palm) > LastBossConfig.HAND_HIT_RADIUS + pl.radius:
		return
	_hit_done = true
	boss.hit_player(LastBossConfig.HAND_DAMAGE, _aim, LastBossConfig.HAND_KNOCKBACK)
	# Menempel dihitung ulang: Bara sudah terlempar jauh.
	_dwell = 0.0
	if boss.arena != null and is_instance_valid(boss.arena):
		ArenaFx.spawn(boss.arena.fx_layer(), ArenaFx.Kind.HIT, palm, _aim, 1.4)


## Jarak telapak dari pusat bos pada tahap sekarang.
func _palm_distance() -> float:
	match step:
		Step.WAKE:
			var k := clampf(_t / maxf(LastBossConfig.HAND_WAKE, 0.01), 0.0, 1.0)
			return lerpf(LastBossConfig.HAND_REST_DIST, LastBossConfig.HAND_READY_DIST, k)
		Step.WINDUP:
			# Tertarik ke belakang sedikit lagi (ancang-ancang yang terlihat).
			var k := ease(clampf(_t / maxf(LastBossConfig.HAND_WINDUP, 0.01), 0.0, 1.0), 0.6)
			return lerpf(LastBossConfig.HAND_READY_DIST,
				LastBossConfig.HAND_READY_DIST + LastBossConfig.HAND_PULL, k)
		Step.SLAP:
			# Menyapu cepat ke arah Bara: dari jangkauan terjauh masuk ke badan,
			# jadi satu tamparan menyisir SELURUH lajur di antaranya.
			var k := ease(clampf(_t / maxf(LastBossConfig.HAND_SLAP, 0.01), 0.0, 1.0), 0.35)
			return lerpf(LastBossConfig.HAND_READY_DIST + LastBossConfig.HAND_PULL,
				LastBossConfig.HAND_STRIKE_DIST, k)
		Step.RECOVER:
			var k := clampf(_t / maxf(LastBossConfig.HAND_RECOVER, 0.01), 0.0, 1.0)
			return lerpf(LastBossConfig.HAND_STRIKE_DIST, LastBossConfig.HAND_REST_DIST, k)
	return LastBossConfig.HAND_REST_DIST


## Seberapa "mengepal" telapak: 0 terbuka (ancang-ancang), 1 mengepal.
func _grip() -> float:
	match step:
		Step.WAKE:
			return 1.0 - clampf(_t / maxf(LastBossConfig.HAND_WAKE, 0.01), 0.0, 1.0)
		Step.WINDUP:
			return 0.0
		Step.SLAP:
			return clampf(_t / maxf(LastBossConfig.HAND_SLAP, 0.01), 0.0, 1.0)
	return 1.0


# ------------------------------------------------------------------ lengan (IK 2 ruas)

## Tiap tangan: pundak -> siku -> pergelangan. Dua ruas sama panjang dan TIDAK
## pernah melar; siku dicari dengan hukum cosinus (sama seperti ACradleRig).
func _update_arms() -> void:
	if step == Step.SLEEP:
		return
	var dist := _palm_distance()
	for i in _hands.size():
		var side := -1.0 if i == 0 else 1.0
		# Kedua tangan menyebar ke sisi arah tamparan, jadi terlihat sepasang.
		var spread := _aim.rotated(side * 0.42)
		# Pundak ikut arah tamparan (di kiri & kanan garis bidik), supaya lengan
		# kiri tidak menyeberang ke kanan saat menampar ke samping.
		_shoulders[i] = _aim.rotated(side * PI * 0.5) * 12.0 - _aim * 4.0
		var palm := spread * dist
		var hand := _hands[i]
		hand.position = palm
		# Telapak menghadap arah tamparan (gambar menunjuk ke -y lokal).
		hand.rotation = spread.angle() + PI * 0.5
		_solve_arm(i, _wrist_world(hand), side)


## Posisi pergelangan (lokal node ini) dari sebuah sprite telapak.
func _wrist_world(hand: Sprite2D) -> Vector2:
	return to_local(hand.to_global(WRIST_LOCAL))


## Hitung siku tangan `i` (pundak -> siku -> pergelangan), hasilnya disimpan
## untuk digambar di _draw.
func _solve_arm(i: int, wrist: Vector2, side: float) -> void:
	var shoulder := _shoulders[i]
	var to := wrist - shoulder
	var seg := ARM_SEGMENT
	var d := clampf(to.length(), 0.001, seg * 2.0)
	# Sudut di pundak antara garis pundak->pergelangan dan ruas pertama. Siku
	# menekuk ke LUAR (menjauhi garis bidik), seperti ACradleRig.ELBOWS_OUT.
	var cos_s := clampf(d / (2.0 * seg), -1.0, 1.0)
	var upper_rot := to.angle() - acos(cos_s) * side
	_elbows[i] = shoulder + Vector2.from_angle(upper_rot) * seg
	_wrists[i] = wrist


# ------------------------------------------------------------------ gambar tanda

func _draw() -> void:
	if step == Step.SLEEP:
		# Peringatan dini: cincin tipis saat Bara sudah lama menempel.
		if _dwell > LastBossConfig.HAND_DWELL * 0.45 and _cooldown <= 0.0:
			var k := clampf(_dwell / LastBossConfig.HAND_DWELL, 0.0, 1.0)
			draw_arc(Vector2.ZERO, LastBossConfig.HAND_RANGE, -PI * 0.5, -PI * 0.5 + TAU * k,
				40, Color(1.0, 0.35, 0.3, 0.45 * k), 1.5)
		return
	var dist := _palm_distance()
	var col := Color(1.0, 0.3, 0.25)
	# Lengan: dua ruas pucat bergaris gelap (gaya coretan A-Cradle), lalu cahaya
	# pucat di belakang telapak. Gambar tangan berupa coretan hitam, jadi tanpa
	# cahaya ini nyaris tak terlihat di latar angkasa gelap. Digambar di node
	# ini = DI BAWAH sprite telapak, jadi coretannya tetap di depan.
	var jitter := 0.4 if int(_frame_time * FRAME_FPS) % 2 == 0 else -0.4
	for i in _hands.size():
		var s := _shoulders[i]
		var e := _elbows[i] + Vector2(jitter, -jitter)
		var w := _wrists[i]
		for pair in [[s, e], [e, w]]:
			var p0: Vector2 = pair[0]
			var p1: Vector2 = pair[1]
			draw_line(p0, p1, Color(1.0, 0.9, 0.82, 0.35), 6.0)
			draw_line(p0, p1, Color(0.95, 0.88, 0.8, 0.9), 3.0)
			draw_line(p0, p1, Color(0.12, 0.08, 0.1, 0.85), 1.0)
		draw_circle(e, 2.2, Color(0.95, 0.88, 0.8, 0.95))
		var p := _hands[i].position
		draw_circle(p, 13.0, Color(1.0, 0.85, 0.75, 0.16))
		draw_circle(p, 8.5, Color(1.0, 0.92, 0.85, 0.32))
	if step == Step.WINDUP:
		# Tanda: busur merah di jangkauan terjauh + lajur sapuan yang akan disisir
		# (dari jangkauan masuk ke badan), menebal mendekati sapuan.
		var k := clampf(_t / maxf(LastBossConfig.HAND_WINDUP, 0.01), 0.0, 1.0)
		var a := _aim.angle()
		var reach := LastBossConfig.HAND_READY_DIST + LastBossConfig.HAND_PULL
		draw_arc(Vector2.ZERO, reach + LastBossConfig.HAND_HIT_RADIUS * 0.5, a - 0.6, a + 0.6, 24,
			Color(col, 0.35 + 0.5 * k), 1.0 + 2.0 * k)
		draw_line(_aim * LastBossConfig.HAND_STRIKE_DIST, _aim * reach, Color(col, 0.12 + 0.12 * k),
			LastBossConfig.HAND_HIT_RADIUS * 1.6)
		draw_circle(_aim * reach, LastBossConfig.HAND_HIT_RADIUS,
			Color(col, 0.1 + 0.12 * k))
	elif step == Step.SLAP:
		# Sapuan: busur putih-merah lebar + kilatan di telapak.
		var k := clampf(_t / maxf(LastBossConfig.HAND_SLAP, 0.01), 0.0, 1.0)
		var a := _aim.angle()
		draw_arc(Vector2.ZERO, dist, a - 1.0, a + 1.0, 28, Color(1.0, 0.85, 0.8, 0.8 * (1.0 - k)), 5.0)
		draw_circle(_aim * dist, LastBossConfig.HAND_HIT_RADIUS * (0.7 + 0.3 * k),
			Color(1.0, 0.6, 0.5, 0.35 * (1.0 - k)))
