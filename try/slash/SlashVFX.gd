extends Node2D
# Urutan VFX: sabetan acak makin cepat (1.5s) -> sabetan besar membelah layar,
# freeze-frame + warna terbalik (0.5s) -> percikan memenuhi layar.
# SlashA/SlashB/StreakA = templat tersembunyi; tiap sabetan salinannya sendiri.

@export var slash_time := 0.5
@export var buildup_time := 5.0
@export var interval_start := 0.4
@export var interval_end := 0.02
# Interval mencapai interval_end pada detik ini, lalu tetap sampai buildup_time.
@export var ramp_time := 2.0
## Sebaran sudut sabetan pertama dari arah kursor (radian); melebar ke acak penuh di ramp_time.
@export var aim_spread_min := 0.05
@export var spawn_radius := 30.0 # sebaran posisi acak dari tengah
@export var shake_strength := 10.0
@export var split_amount := 4.0 # geser tiap sisi saat sabetan kecil, piksel layar
@export var split_time := 0.4
# Pembelahan besar di akhir.
@export var finale_angle := -0.6 # radian, arah garis di ruang layar
@export var finale_split := 40.0 # geser tiap sisi menjauh, piksel layar
@export var finale_slide := 10.0 # geser searah garis
@export var freeze_time := 0.75
@export var finale_streak_thickness := 5.0
@export var restart_delay := 0.8
## false = tidak berulang sendiri; panggil play_once() (dipakai ultimate di arena).
@export var autoplay := true
## false = freeze-frame TIDAK memakai Engine.time_scale (arena membekukan dunianya sendiri lewat sinyal split).
@export var engine_freeze := true

## Tiap sabetan kecil muncul (garis diamnya = hitbox).
signal slashed(streak: Node2D)
## Sabetan besar membelah layar, tepat sebelum freeze-frame.
signal screen_split(streak: Node2D)
## Freeze-frame usai, percikan meledak.
signal split_done(streak: Node2D)

@onready var templates: Array[Node2D] = [$SlashA, $SlashB]
@onready var streak_template: Node2D = $StreakA
@onready var sparks: CPUParticles2D = $InitSparks
@onready var flash: Sprite2D = $Flash
# Kamera aktif: Camera2D scene ini sendiri, atau kamera arena (Camera2D-nya dibuang).
@onready var camera: Camera2D = get_viewport().get_camera_2d()
@onready var split: ShaderMaterial = $SplitLayer/Split.material

var _fx_tween: Tween


func _ready() -> void:
	for t in templates + [streak_template, $StreakB]:
		t.hide()
	while autoplay and is_inside_tree():
		await play_once()
		await get_tree().create_timer(restart_delay).timeout


func play_once() -> void:
	_reset()
	var start := Time.get_ticks_msec()
	var t := 0.0
	while t < buildup_time:
		# Makin dekat ramp_time, makin ngawur; sesudahnya acak penuh.
		spawn_slash(1.0, true, lerpf(aim_spread_min, PI, minf(t / ramp_time, 1.0)))
		await get_tree().create_timer(lerpf(interval_start, interval_end, minf(t / ramp_time, 1.0))).timeout
		t = (Time.get_ticks_msec() - start) / 1000.0
	await _finale()


func _reset() -> void:
	if _fx_tween:
		_fx_tween.kill()
	split.set_shader_parameter("amount", 0.0)
	split.set_shader_parameter("slide", 0.0)
	split.set_shader_parameter("invert", 0.0)
	flash.modulate.a = 0.0
	camera.offset = Vector2.ZERO


# Satu sabetan: busur + garis diam di tepinya. Node menghapus diri saat usai.
# aim_spread < PI = busurnya menghadap kursor, diacak ±aim_spread; PI = acak penuh.
func spawn_slash(thickness := 1.0, with_fx := true, aim_spread := PI) -> Node2D:
	var slash := (templates.pick_random() as Node2D).duplicate() as Node2D
	var arc: ColorRect = slash.get_node("Arc")
	var mat := arc.material.duplicate() as ShaderMaterial
	arc.material = mat
	mat.set_shader_parameter("progress", 0.0)
	var a: float = mat.get_shader_parameter("arc_start") + 0.5 * mat.get_shader_parameter("arc_span")
	if aim_spread >= PI:
		slash.rotation = randf() * TAU
	else:
		var aim := (get_global_mouse_position() - global_position).angle()
		slash.rotation = aim + randf_range(-aim_spread, aim_spread)
	slash.position = Vector2.from_angle(randf() * TAU) * randf() * spawn_radius
	slash.show()
	slash.add_to_group("slash_fx")
	add_child(slash)
	move_child(slash, flash.get_index()) # di bawah flash, partikel, garis

	# Garis diam di tepi busur (pertengahan busur), searah garis singgung di sana.
	var streak := streak_template.duplicate() as Node2D
	streak.position = slash.transform * (Vector2.from_angle(a) * mat.get_shader_parameter("radius") * 100.0)
	streak.rotation = slash.transform.basis_xform(Vector2.from_angle(a + PI / 2)).angle()
	streak.scale.y = thickness
	streak.modulate.a = 1.0
	#streak.add_to_group("slash_fx")
	streak.show()
	# streak.add_to_group("slash_fx")
	add_child(streak)

	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, slash_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(streak, "modulate:a", 0.0, slash_time)
	tw.chain().tween_callback(slash.queue_free)
	tw.tween_callback(streak.queue_free)
	if with_fx:
		_impact(streak)
		slashed.emit(streak)
	return streak


func _finale() -> void:
	_reset() # tween sabetan kecil terakhir masih menulis `amount` tiap frame
	# Garis tebal diagonal melintasi layar, lalu layar benar-benar terbelah.
	var streak := streak_template.duplicate() as Node2D
	streak.rotation = finale_angle
	streak.scale.y = finale_streak_thickness
	streak.modulate.a = 1.0
	streak.show()
	add_child(streak)
	# Belahan lewat titik garisnya (di arena Bara tidak selalu di tengah layar).
	split.set_shader_parameter("center", get_viewport().get_canvas_transform() * streak.global_position / get_viewport_rect().size)
	split.set_shader_parameter("angle", finale_angle)
	split.set_shader_parameter("amount", finale_split)
	split.set_shader_parameter("slide", finale_slide)
	split.set_shader_parameter("invert", 1.0)
	# Freeze-frame: time_scale 0 menghentikan tween/partikel; timer ini mengabaikannya.
	screen_split.emit(streak)
	if engine_freeze:
		Engine.time_scale = 0.0
	await get_tree().create_timer(freeze_time, true, false, true).timeout
	if engine_freeze:
		Engine.time_scale = 1.0
	split_done.emit(streak)

	sparks.restart()
	streak.queue_free()
	_clear_slashes() # setelah freeze hanya percikan yang tersisa
	split.set_shader_parameter("invert", 0.0)
	# Percikan memenuhi layar, belahan merapat kembali.
	if _fx_tween:
		_fx_tween.kill()
	_fx_tween = create_tween().set_parallel()
	_fx_tween.tween_method(func(v: float) -> void: split.set_shader_parameter("amount", v), finale_split, 0.0, 0.5) \
			.set_trans(Tween.TRANS_CUBIC)
	_fx_tween.tween_method(func(v: float) -> void: split.set_shader_parameter("slide", v), finale_slide, 0.0, 0.5)
	_fx_tween.tween_method(func(k: float) -> void:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_strength * 2.0 * k, 1.0, 0.0, 0.4)
	await _fx_tween.finished


func _impact(streak: Node2D) -> void:
	flash.modulate.a = 1.0
	flash.scale = Vector2.ONE * 0.5
	# Layar terbelah tepat di sepanjang garis sabetan terbaru.
	var screen_pos := get_viewport().get_canvas_transform() * streak.global_position
	split.set_shader_parameter("center", screen_pos / get_viewport_rect().size)
	split.set_shader_parameter("angle", streak.rotation)
	if _fx_tween:
		_fx_tween.kill() # sabetan baru menimpa getar/belah yang lama
	_fx_tween = create_tween().set_parallel()
	_fx_tween.tween_property(flash, "modulate:a", 0.0, 0.18)
	_fx_tween.tween_property(flash, "scale", Vector2.ONE * 1.3, 0.18)
	_fx_tween.tween_method(func(k: float) -> void:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_strength * k, 1.0, 0.0, 0.15)
	_fx_tween.tween_method(func(k: float) -> void:
		split.set_shader_parameter("amount", split_amount * sin(PI * k)), 0.0, 1.0, split_time)


func _clear_slashes() -> void:
	for n in get_tree().get_nodes_in_group("slash_fx"):
		n.queue_free()
