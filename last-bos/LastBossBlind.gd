class_name LastBossBlind
extends Node2D
## Efek BUTA: layar menjadi gelap kecuali lingkaran kecil di sekitar Bara.
## Dipasang di CanvasLayer UI arena (ruang layar), jadi menutupi dunia tapi
## tetap di bawah HUD. Lubang terangnya mengikuti posisi Bara di layar.
##
## Digambar lewat kode: gelap = cincin (annulus) dari tepi lubang sampai jauh
## keluar layar, jadi hanya bagian tengah yang tembus pandang.

var player: ArenaActor = null
var arena: BattleArena = null

## Sisa waktu buta (detik). <= 0 = tidak buta.
var _left := 0.0
## Transparansi efek yang sedang tampil (muncul & hilang halus).
var _amount := 0.0
var _center := Vector2.ZERO


func _ready() -> void:
	z_index = 40
	# Timer memakai PHYSICS, sama seperti aktor & hazard arena: kalau pakai
	# _process, lama buta ikut berubah mengikuti FPS (dan di tes headless yang
	# berjalan secepat mungkin, buta tidak pernah habis).
	set_physics_process(true)
	set_process(false)
	visible = false


func is_blinded() -> bool:
	return _left > 0.0


## Sisa waktu buta (detik).
func left() -> float:
	return _left


func blind(seconds: float) -> void:
	if _left > 0.0:
		_left = minf(_left + LastBossConfig.BLIND_EXTRA, LastBossConfig.BLIND_MAX)
	else:
		_left = clampf(seconds, 0.0, LastBossConfig.BLIND_MAX)
	visible = true


func clear() -> void:
	_left = 0.0


func _physics_process(delta: float) -> void:
	var dt := delta
	if arena != null and is_instance_valid(arena):
		dt *= arena.time_scale
	if _left > 0.0:
		_left = maxf(_left - dt, 0.0)
	# Muncul cepat, memudar pelan di akhir.
	var target := 1.0 if _left > 0.0 else 0.0
	_amount = move_toward(_amount, target, dt * (6.0 if target > 0.0 else 2.2))
	if _amount <= 0.001 and _left <= 0.0:
		visible = false
		return
	visible = true
	if player != null and is_instance_valid(player) and player.is_alive():
		# Pusat BADAN (bukan kaki/origin): lubang yang kecil terlihat jelas
		# bergeser kalau memakai origin.
		_center = player.get_canvas_transform() * player.center()
	queue_redraw()


func _draw() -> void:
	if _amount <= 0.001:
		return
	var vp := get_viewport_rect().size
	var darkness := LastBossConfig.BLIND_DARKNESS * _amount
	var r := LastBossConfig.BLIND_RADIUS
	var soft := LastBossConfig.BLIND_SOFT
	var big := vp.length() + r + soft + 40.0
	var dark := Color(0.0, 0.0, 0.02, darkness)
	# Cincin gelap: dari tepi lubang (r+soft) sampai jauh keluar layar.
	var segs := 56
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var inner := r + soft
		var poly := PackedVector2Array([
			_center + Vector2.from_angle(a0) * inner,
			_center + Vector2.from_angle(a1) * inner,
			_center + Vector2.from_angle(a1) * big,
			_center + Vector2.from_angle(a0) * big,
		])
		draw_colored_polygon(poly, dark)
	# Tepi lembut: beberapa cincin tipis antara lubang bening dan gelap penuh.
	var rings := 5
	for i in range(rings):
		var f := float(i) / float(rings)
		var rr := r + soft * f
		draw_arc(_center, rr, 0.0, TAU, 40, Color(0.0, 0.0, 0.02, darkness * (1.0 - f)), soft / float(rings) + 1.0)
	# Bingkai lubang samar supaya pemain tahu pusat pandangnya.
	draw_arc(_center, r, 0.0, TAU, 40, Color(0.7, 0.75, 0.95, 0.12 * _amount), 1.0)
	# Di dalam lubang pun redup: pandangan yang tersisa ikut kabur & gelap.
	if LastBossConfig.BLIND_INNER_DIM > 0.0:
		draw_circle(_center, r + 1.0, Color(0.0, 0.0, 0.02, LastBossConfig.BLIND_INNER_DIM * _amount))
