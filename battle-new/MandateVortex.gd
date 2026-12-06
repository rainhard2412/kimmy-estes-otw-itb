class_name MandateVortex
extends CPUParticles2D
## Pusaran bintang di sekitar retakan besar Mandate saat retakan terbentuk:
## bintang-bintang Cradle (cradle-star.png) muncul di area luas lalu berputar
## masuk ke pusat retakan. HANYA visual; tarikan ke Bara diurus
## ArenaEnemy._mandate_pull().
##
## SEMUA parameter pemancar ada di scene battle-new/MandateVortex.tscn: buka di
## editor (jumlah, umur, besar area muncul = Emission > Sphere Radius, kecepatan
## putar = Orbit Velocity, tarikan ke pusat = Radial Accel, ukuran, warna).
## Kode ini hanya mengikuti waktu arena dan menyediakan kill().

var arena: BattleArena = null


## Mulai pusaran di `at` (dunia), di lapisan efek arena.
static func start(arena_node: BattleArena, at: Vector2) -> MandateVortex:
	if arena_node == null or not is_instance_valid(arena_node) or not arena_node.is_inside_tree():
		return null
	# load() saat dipakai, bukan preload: scene ini memakai skrip ini (rujukan melingkar).
	var v := (load("res://battle-new/MandateVortex.tscn") as PackedScene).instantiate() as MandateVortex
	v.arena = arena_node
	v.position = at
	arena_node.fx_layer().add_child(v)
	return v


## Hapus SEKARANG: pemancar dan semua partikel yang sedang terbang (retakan pecah).
func kill() -> void:
	emitting = false
	restart()   # buang partikel yang masih hidup
	queue_free()


## Hitstop & jeda ikut membekukan pusaran.
func _process(_delta: float) -> void:
	speed_scale = arena.time_scale if arena != null and is_instance_valid(arena) else 1.0
