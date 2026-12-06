class_name ArenaBackdrop
extends Node2D
## Latar luar angkasa + asteroid rintangan, semuanya dari aset yang sudah ada
## (nebula & starfield seamless 1024x1024, batu 16-frame rotasi).
##
## Dibangun lewat kode supaya posisi asteroid bisa diacak per pertarungan tapi
## tetap bisa diulang (rng_seed), dan supaya StaticBody2D-nya otomatis cocok
## dengan gambar yang terpilih.
##
## Asteroid adalah RINTANGAN: menahan Bara, musuh, dan semua peluru. Itu yang
## membuat arena terasa seperti ruang nyata, bukan kotak kosong.

## Satu rintangan: posisi tengah + radius tabrakannya.
class Obstacle:
	var pos := Vector2.ZERO
	var radius := 0.0
	var node: Node2D

const PARALLAX_FAR := 0.12
const PARALLAX_NEAR := 0.35
## Batu diputar lambat dengan mengganti frame (16 frame = 1 putaran penuh).
const SPIN_MIN := 0.35
const SPIN_MAX := 1.1

var obstacles: Array[Obstacle] = []

var _rng := RandomNumberGenerator.new()
var _spinners: Array[Dictionary] = []
## Lapisan angkasa (nebula + bintang + batas), untuk disembunyikan saat dimensi berganti.
var _space: Array[Node] = []


## Bangun latar + rintangan. `count` 0 = tanpa asteroid (arena bersih).
func build(count := 7, rng_seed := 0) -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_build_space()
	_build_asteroids(count)


# ------------------------------------------------------------------ latar

func _build_space() -> void:
	var size := ArenaConfig.ARENA_SIZE
	# Lapisan paling jauh: nebula gelap, nyaris tidak bergerak.
	_add_layer(ArenaArt.NEBULA, PARALLAX_FAR, Color(0.5, 0.45, 0.72, 1.0), -100, false)
	# Lapisan bintang di depannya. Gambar starfield-nya tidak transparan (latar
	# hitam pekat), jadi digambar ADDITIVE: hitam = tidak menambah apa-apa,
	# bintang = menambah cahaya. Tanpa ini nebula di belakangnya tertutup total.
	_add_layer(ArenaArt.STARFIELD, PARALLAX_NEAR, Color(1.0, 1.0, 1.0, 1.0), -99, true)
	# Garis batas arena, supaya pemain tahu di mana dindingnya.
	var border := Line2D.new()
	border.points = PackedVector2Array([
		Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y), Vector2.ZERO])
	border.width = 1.0
	border.default_color = Color(0.45, 0.35, 0.7, 0.5)
	border.z_index = -98
	add_child(border)
	_space.append(border)


func _add_layer(tex: Texture2D, depth: float, tint: Color, z: int, additive: bool) -> void:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(depth, depth)
	layer.repeat_size = Vector2(1024.0, 1024.0)
	layer.repeat_times = 3
	layer.z_index = z
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.modulate = tint
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = mat
	layer.add_child(s)
	add_child(layer)
	_space.append(layer)


## Fase 2 Mandate "ganti dimensi": buang semua asteroid (badan + tabrakan) dan
## sembunyikan angkasa, supaya latar dimensi di belakang terlihat bersih. Peluru
## & AI ikut berhenti melihat rintangan karena `obstacles` dikosongkan — pemanggil
## memperbarui salinannya lewat BattleArena (_obstacles = obstacle_list()).
func clear_asteroids() -> void:
	for ob in obstacles:
		if ob.node != null and is_instance_valid(ob.node):
			ob.node.queue_free()
	obstacles.clear()
	_spinners.clear()
	for n in _space:
		if n != null and is_instance_valid(n):
			(n as CanvasItem).visible = false


# ------------------------------------------------------------------ asteroid

func _build_asteroids(count: int) -> void:
	var size := ArenaConfig.ARENA_SIZE
	var center := size * 0.5
	var tries := 0
	while obstacles.size() < count and tries < count * 40:
		tries += 1
		var big := _rng.randf() < 0.45
		var set_list: Array = ArenaArt.ASTEROID_SETS["medium" if big else "small"]
		var set_name: String = set_list[_rng.randi() % set_list.size()]
		var frames := ArenaArt.asteroid_frames("medium" if big else "small", set_name)
		if frames.is_empty():
			push_warning("ArenaBackdrop: frame asteroid '%s' tidak ditemukan" % set_name)
			return
		# Radius tampilan: medium 120px kanvas (isi ~62px), small 64px (isi ~32px).
		var draw_scale := _rng.randf_range(0.42, 0.62) if big else _rng.randf_range(0.5, 0.8)
		var r := (31.0 if big else 16.0) * draw_scale
		var pos := Vector2(
			_rng.randf_range(r + 30.0, size.x - r - 30.0),
			_rng.randf_range(r + 40.0, size.y - r - 30.0))
		# Jangan di tengah (tempat Bara mulai) dan jangan menempel batu lain.
		if pos.distance_to(center) < 70.0 + r:
			continue
		var clash := false
		for ob in obstacles:
			if pos.distance_to(ob.pos) < r + ob.radius + 34.0:
				clash = true
				break
		if clash:
			continue
		obstacles.append(_make_asteroid(pos, r, frames, draw_scale))


func _make_asteroid(pos: Vector2, r: float, frames: Array[Texture2D], draw_scale: float) -> Obstacle:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = ArenaActor.LAYER_SOLID
	body.collision_mask = 0
	body.z_index = -5
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = r
	shape.shape = circle
	body.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.texture = frames[0]
	sprite.scale = Vector2(draw_scale, draw_scale)
	sprite.modulate = Color(0.72, 0.68, 0.8)   # redup supaya tidak menyaingi karakter
	body.add_child(sprite)
	add_child(body)
	_spinners.append({
		"sprite": sprite,
		"frames": frames,
		"speed": _rng.randf_range(SPIN_MIN, SPIN_MAX) * (1.0 if _rng.randf() < 0.5 else -1.0),
		"phase": _rng.randf() * frames.size(),
	})
	var ob := Obstacle.new()
	ob.pos = pos
	ob.radius = r
	ob.node = body
	return ob


func _process(delta: float) -> void:
	# Putaran batu memakai waktu nyata: slow-mo ultimate tidak perlu
	# memperlambat latar, dan ini membuat arena tetap "hidup".
	for s in _spinners:
		var frames: Array = s["frames"]
		s["phase"] = fposmod(float(s["phase"]) + float(s["speed"]) * delta, float(frames.size()))
		var idx := clampi(int(s["phase"]), 0, frames.size() - 1)
		(s["sprite"] as Sprite2D).texture = frames[idx]


## Daftar rintangan dalam bentuk ringan untuk peluru & AI.
func obstacle_list() -> Array:
	var out: Array = []
	for ob in obstacles:
		out.append({"pos": ob.pos, "radius": ob.radius})
	return out
