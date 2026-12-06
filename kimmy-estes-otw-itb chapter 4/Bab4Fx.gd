class_name Bab4Fx
extends RefCounted
## Efek & pemandangan bersama untuk adegan luar angkasa Bab 4.
## Semuanya animasi / partikel / gradien cahaya — TIDAK ada gambar baru.

const TEX_BINTANG := preload("res://asset/SBS - Seamless Space Backgrounds - Large 1024x1024/Large 1024x1024/Starfields/Starfield_03-1024x1024.png")
const TEX_NEBULA_MERAH := preload("res://asset/FelixArea/Nebula Red.png")
const TEX_NEBULA_BIRU := preload("res://asset/FelixArea/Nebula Blue.png")
const TEX_NEBULA_AQUA := preload("res://asset/FelixArea/Nebula Aqua-Pink.png")
const TEX_KAPAL := preload("res://asset/pesawat/PesawatSampingAlpha.png")
const TEX_PORTAL := preload("res://asset/LastBoss/efekSerangan/portalkaburfase3.png")

static var _cahaya: Texture2D


## Gradien radial lembut (untuk cahaya & kilau). Bukan aset gambar.
static func tekstur_cahaya() -> Texture2D:
	if _cahaya != null:
		return _cahaya
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_cahaya = tex
	return tex


## Kilau bulat aditif di `parent`. Kembalikan spritenya.
static func kilau(parent: Node, di: Vector2, ukuran: float, warna: Color, z := 20) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tekstur_cahaya()
	s.position = di
	s.scale = Vector2.ONE * (ukuran / 128.0)
	s.modulate = warna
	s.z_index = z
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	parent.add_child(s)
	return s


## Latar angkasa: nebula + bintang (tengah layar 320x180).
static func angkasa(dunia: Node2D, nebula: Texture2D, warna_nebula: Color) -> Dictionary:
	var n := Sprite2D.new()
	n.texture = nebula
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.position = Vector2(160, 80)
	n.scale = Vector2.ONE * 0.6
	n.modulate = warna_nebula
	n.z_index = -20
	dunia.add_child(n)
	var b := Sprite2D.new()
	b.texture = TEX_BINTANG
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.position = Vector2(160, 90)
	b.scale = Vector2.ONE * 0.4
	b.modulate = Color(1, 1, 1, 0.55)
	b.z_index = -19
	dunia.add_child(b)
	return {"nebula": n, "bintang": b}


## Kapal Wijayakusuma (gambar milik pemilik). `lebar` px di layar.
static func kapal(dunia: Node, lebar: float, di: Vector2, balik := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = TEX_KAPAL
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k := lebar / float(TEX_KAPAL.get_width())
	s.scale = Vector2(-k if balik else k, k)
	s.position = di
	dunia.add_child(s)
	return s


## Pecahan logam / debu terlempar (partikel).
static func pecahan(host: Node, parent: Node, di: Vector2, jumlah: int, warna: Color, cepat := 150.0, z := 12) -> void:
	var p := CPUParticles2D.new()
	p.position = di
	p.z_index = z
	p.amount = jumlah
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.92
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = cepat * 0.3
	p.initial_velocity_max = cepat
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.6
	p.color = warna
	parent.add_child(p)
	p.emitting = true
	# one_shot: bebaskan sendiri begitu selesai (tanpa timer yang menangkap node).
	p.finished.connect(p.queue_free)


## Ledakan: ArenaFx BOOM + kilau + cincin + pecahan.
static func ledakan(host: Node, parent: Node2D, di: Vector2, skala := 1.0) -> void:
	ArenaFx.spawn(parent, ArenaFx.Kind.BOOM, di, Vector2.RIGHT, 1.6 * skala)
	ArenaFx.ring(parent, di, 40.0 * skala, Color(1.0, 0.8, 0.5), 0.6)
	var k := kilau(parent, di, 70.0 * skala, Color(1.0, 0.85, 0.55, 0.9), 30)
	var t := host.create_tween()
	t.tween_property(k, "scale", k.scale * 2.2, 0.5)
	t.parallel().tween_property(k, "modulate:a", 0.0, 0.5)
	t.tween_callback(k.queue_free)
	pecahan(host, parent, di, int(18.0 * skala), Color(1.0, 0.7, 0.35), 120.0 * skala, 31)


## Getar kamera yang memudar.
static func goyang(host: Node, cam: Camera2D, kuat: float, lama: float) -> void:
	if not is_instance_valid(cam):
		return
	var t := host.create_tween()
	var langkah := maxi(int(lama / 0.04), 1)
	for i in langkah:
		var pudar := 1.0 - float(i) / float(langkah)
		t.tween_property(cam, "offset",
			Vector2(randf_range(-kuat, kuat), randf_range(-kuat, kuat)) * pudar, 0.04)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.05)


## Kilatan layar penuh lewat ColorRect `kilat`.
static func kedip(host: Node, kilat: ColorRect, kuat: float, naik: float, turun: float,
		warna := Color.WHITE) -> void:
	if not is_instance_valid(kilat):
		return
	var t := host.create_tween()
	t.tween_property(kilat, "color", Color(warna.r, warna.g, warna.b, kuat), naik)
	t.tween_property(kilat, "color:a", 0.0, turun)


## Lapisan efek standar untuk scene luar angkasa: kilatan + fade (CanvasLayer 40).
static func lapisan_fx(host: Node) -> Dictionary:
	var fx := CanvasLayer.new()
	fx.layer = 40
	host.add_child(fx)
	var kilat := ColorRect.new()
	kilat.color = Color(1, 1, 1, 0)
	kilat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kilat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.add_child(kilat)
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.add_child(fade)
	return {"kilat": kilat, "fade": fade}


## Teks kecil berlapis (untuk label HUD / hologram). Font Poppins.
static func label(teks: String, ukuran: int, warna: Color, berat := "medium") -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06))
	l.add_theme_constant_override("outline_size", 3)
	var f := Bab1Font.font(berat)
	if f != null:
		l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
