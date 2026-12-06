class_name LastBossShade
extends RefCounted
## Pembuat node ber-shader untuk efek Bos Terakhir. Satu-satunya tempat yang
## menyebut path .gdshader, jadi hazard tidak perlu tahu detailnya.
##
## Semua shader di last-bos/shaders/ memakai `blend_add` dan menulis warna di
## ATAS 1.0, supaya ikut memancar lewat glow (lihat LastBossBloom.gd). Tanpa
## glow efeknya tetap jalan, hanya tidak memancar.
##
## Kenapa ColorRect: shader canvas_item butuh permukaan untuk digambar. Rect
## diberi pivot di TENGAH (offset -size/2) supaya `position` node = pusat efek,
## sama seperti draw_circle(Vector2.ZERO, ...) yang dipakai kode lama.

const AURA_BLAST := "res://last-bos/shaders/aura_blast.gdshader"
const DANGER_ZONE := "res://last-bos/shaders/danger_zone.gdshader"
const AMORA_LASER := "res://last-bos/shaders/amora_laser.gdshader"
const NO_GLOW := "res://last-bos/shaders/no_glow.gdshader"
## Versi GELAP (blend_mix) untuk dimensi putih: laser hitam, tanda & aura gelap.
const AURA_BLAST_DARK := "res://last-bos/shaders/aura_blast_dark.gdshader"
const DANGER_ZONE_DARK := "res://last-bos/shaders/danger_zone_dark.gdshader"
const AMORA_LASER_DARK := "res://last-bos/shaders/amora_laser_dark.gdshader"


## Badan TIDAK MENYALA: pasang shader penjepit (warna <= 1.0) ke semua sprite
## di dalam `rig` (PoseAnimator: sprite utama + sprite crossfade). Dipakai untuk
## Bara & Amora — yang menyala di arena ini hanya serangan bos.
## Sprite yang sudah punya material sendiri (mis. shader galaksi fase 3) tidak
## ditimpa.
static func no_glow(rig: Node) -> void:
	if rig == null or not is_instance_valid(rig):
		return
	var sh: Shader = load(NO_GLOW)
	if sh == null:
		push_warning("LastBossShade: shader tidak ada: %s" % NO_GLOW)
		return
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var stack: Array[Node] = [rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Sprite2D and (n as Sprite2D).material == null:
			(n as Sprite2D).material = mat
		stack.append_array(n.get_children())


## Sprite ini sudah memakai shader "tidak menyala"?
static func is_no_glow(spr: CanvasItem) -> bool:
	if spr == null or not is_instance_valid(spr):
		return false
	var mat := spr.material as ShaderMaterial
	return mat != null and mat.shader != null and mat.shader.resource_path == NO_GLOW


## ColorRect ber-shader, berpusat di origin node, ukuran `size` px.
static func rect(shader_path: String, size: Vector2, z := 0) -> ColorRect:
	var r := ColorRect.new()
	r.size = size
	r.position = -size * 0.5
	# Control berputar di sekitar pivot_offset, yang bawaannya SUDUT kiri-atas.
	# Tanpa ini pita tanda bahaya yang diputar (laser tegak di lorong) terayun
	# jauh dari lajurnya sendiri.
	r.pivot_offset = size * 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.z_index = z
	var mat := ShaderMaterial.new()
	var sh: Shader = load(shader_path)
	if sh == null:
		push_warning("LastBossShade: shader tidak ada: %s" % shader_path)
	mat.shader = sh
	r.material = mat
	return r


## Cakram ledakan aura (pengganti bola batu). `radius` = setengah lebar rect.
static func aura_blast(radius: float, seed_value := 0.0, z := 40, dark := false) -> ColorRect:
	var r := rect(AURA_BLAST_DARK if dark else AURA_BLAST, Vector2.ONE * radius * 2.0, z)
	set_param(r, "seed", seed_value)
	set_param(r, "progress", 0.0)
	return r


## Tanda bahaya berbentuk LINGKARAN, `radius` = setengah lebar rect.
static func zone_circle(radius: float, col: Color, z := 1, dark := false) -> ColorRect:
	var r := rect(DANGER_ZONE_DARK if dark else DANGER_ZONE, Vector2.ONE * radius * 2.0, z)
	set_param(r, "shape", 0)
	set_param(r, "color", col)
	return r


## Tanda bahaya berbentuk PITA/LAJUR (panjang x tebal).
static func zone_band(length: float, thickness: float, col: Color, z := 1, dark := false) -> ColorRect:
	var r := rect(DANGER_ZONE_DARK if dark else DANGER_ZONE, Vector2(length, thickness), z)
	set_param(r, "shape", 1)
	set_param(r, "color", col)
	set_param(r, "aspect", thickness / maxf(length, 0.001))
	return r


## Sinar laser: rect sepanjang `length`, tinggi = lebar GLOW maksimum.
## Pangkal di origin node, memanjang ke +x (putar node untuk membidik).
static func laser(length: float, glow_height: float, z := 20, dark := false) -> ColorRect:
	var r := rect(AMORA_LASER_DARK if dark else AMORA_LASER, Vector2(length, glow_height), z)
	# Pangkal di origin (bukan tengah): sinar memanjang ke depan, dan diputar
	# di sekitar PANGKAL itu.
	r.position = Vector2(0.0, -glow_height * 0.5)
	r.pivot_offset = Vector2(0.0, glow_height * 0.5)
	set_param(r, "beam_length", length)
	return r


## Ubah satu uniform shader (aman kalau node/material sudah hilang).
static func set_param(node: CanvasItem, name: String, value: Variant) -> void:
	if node == null or not is_instance_valid(node):
		return
	var mat := node.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter(name, value)


## Taruh node ber-shader supaya PUSATNYA tepat di `center`.
##
## Penting: `rect()` membuat pivot tengah dengan menggeser `position` ke
## -size/2. Jadi menulis `node.position = center` langsung justru menghapus
## pivot itu dan efeknya bergeser setengah ukurannya (dulu auranya muncul ~60 px
## di kanan-bawah titik yang benar). Selalu lewat fungsi ini.
static func place(node: Control, center: Vector2) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.position = center - node.size * 0.5


## Geser hanya KETINGGIAN (y) pusat node, x dibiarkan.
static func place_y(node: Control, center_y: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.position.y = center_y - node.size.y * 0.5


## Taruh PANGKAL sinar laser (buatan `laser()`) di `base`. Rotasi node tetap
## berputar di sekitar pangkal itu.
static func place_laser(node: Control, base: Vector2) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.position = base - node.pivot_offset
