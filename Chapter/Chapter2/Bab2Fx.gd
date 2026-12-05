class_name Bab2Fx
extends RefCounted
## Alat cutscene kecil khas Bab 2. Melengkapi Bab1Fx (yang dipakai apa adanya,
## tidak diubah): di sini hanya efek yang baru dibutuhkan Bab 2 —
##
##   `kapal_terserang`  kilatan + getar + percikan: kapal kena serangan
##   `pengumuman`       kotak transmisi dari pusat (garis statis, teks diketik)
##   `retak`            garis retakan putih yang merambat (lambung kapal rusak)
##   `jahitan_las`      nyala las + percikan di satu titik
##
## Semuanya digambar lewat kode & memakai bunyi yang sudah ada (aturan lomba:
## tidak ada file aset baru).

const BUNYI_ALARM := Bab1Fx.BUNYI_ALARM


## Kapal kena serangan: layar memerah sekejap, getar keras, lalu redup.
## `host` = scene pemilik, `cam` boleh null (mis. di arena yang mengurus getarnya sendiri).
static func kapal_terserang(host: Node, cam: Camera2D = null) -> void:
	var tirai := Bab1Fx.tirai(host, Color(1.0, 0.45, 0.3, 0.0), 44)
	if cam != null and is_instance_valid(cam):
		ShipCutscene.shake(host, cam, 6.0, 0.8)
	var t := host.create_tween()
	t.tween_property(tirai, "color:a", 0.75, 0.08)
	t.tween_property(tirai, "color:a", 0.0, 0.7)
	t.tween_callback(func() -> void:
		var cl := tirai.get_parent()
		if is_instance_valid(cl):
			cl.queue_free())


## Garis retakan putih yang merambat dari `dari` ke `ke` (lambung yang pecah).
## Node-nya tinggal di `host`; bebaskan lewat parent-nya kalau mau dihapus.
static func retak(host: Node2D, dari: Vector2, ke: Vector2, lama := 0.6) -> Node2D:
	var n := Node2D.new()
	n.z_index = 60
	host.add_child(n)
	var maju := {"v": 0.0}
	# Titik-titik zigzag tetap (seed tetap), supaya retakannya tidak berkedip.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(dari.x * 131.0 + dari.y * 17.0)) + 1
	var titik := PackedVector2Array()
	var jml := 9
	for i in jml + 1:
		var p := dari.lerp(ke, float(i) / float(jml))
		if i > 0 and i < jml:
			p += (ke - dari).normalized().orthogonal() * rng.randf_range(-4.0, 4.0)
		titik.append(p)
	n.draw.connect(func() -> void:
		var sampai: float = maju["v"] * float(jml)
		var jalur := PackedVector2Array()
		for i in titik.size():
			if float(i) <= sampai:
				jalur.append(titik[i])
		if sampai > 0.0 and int(sampai) + 1 < titik.size():
			var sisa: float = sampai - floorf(sampai)
			jalur.append(titik[int(sampai)].lerp(titik[int(sampai) + 1], sisa))
		if jalur.size() >= 2:
			n.draw_polyline(jalur, Color(0.05, 0.04, 0.06, 0.9), 3.0)
			n.draw_polyline(jalur, Color(1.0, 0.85, 0.6, 0.85), 1.2))
	var t := host.create_tween()
	t.tween_method(func(v: float) -> void:
		maju["v"] = v
		n.queue_redraw(), 0.0, 1.0, lama)
	return n


## Nyala & percikan las di satu titik (dipakai minigame & cutscene bengkel).
static func percik_las(host: Node2D, di: Vector2, jumlah := 6) -> void:
	for i in jumlah:
		var p := Node2D.new()
		p.z_index = 70
		p.position = di
		host.add_child(p)
		var r := randf_range(0.8, 1.8)
		p.draw.connect(func() -> void:
			p.draw_circle(Vector2.ZERO, r, Color(1.0, 0.92, 0.6, 0.95)))
		p.queue_redraw()
		var arah := Vector2.from_angle(randf() * TAU) * randf_range(6.0, 18.0)
		var t := host.create_tween().set_parallel(true)
		t.tween_property(p, "position", di + arah, 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "modulate:a", 0.0, 0.35)
		t.chain().tween_callback(p.queue_free)


## Kotak transmisi dari pusat di tengah layar: bingkai + garis statis + teks
## diketik baris per baris. Menunggu sampai semua baris selesai, lalu hilang.
## `baris` = Array[String].
static func pengumuman(host: Node, baris: Array, warna := Color(1.0, 0.55, 0.35)) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 46
	host.add_child(cl)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.03, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(dim)

	var kotak := Control.new()
	kotak.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(kotak)

	var vs: Vector2 = host.get_viewport().get_visible_rect().size
	var papan := Rect2(Vector2(vs.x * 0.12, vs.y * 0.24), Vector2(vs.x * 0.76, vs.y * 0.46))
	var denyut := {"t": 0.0}
	kotak.draw.connect(func() -> void:
		kotak.draw_rect(papan, Color(0.02, 0.04, 0.09, 0.9))
		kotak.draw_rect(papan, Color(warna, 0.75), false, 1.0)
		# Sudut bingkai yang lebih tebal (gaya layar transmisi).
		var s := 7.0
		for sudut: Array in [[papan.position, Vector2(1, 1)],
				[Vector2(papan.end.x, papan.position.y), Vector2(-1, 1)],
				[Vector2(papan.position.x, papan.end.y), Vector2(1, -1)],
				[papan.end, Vector2(-1, -1)]]:
			var p: Vector2 = sudut[0]
			var d: Vector2 = sudut[1]
			kotak.draw_line(p, p + Vector2(d.x * s, 0.0), warna, 1.6)
			kotak.draw_line(p, p + Vector2(0.0, d.y * s), warna, 1.6)
		# Garis statis yang bergerak pelan.
		var fase: float = denyut["t"]
		for i in 7:
			var y: float = papan.position.y + fposmod(fase * 22.0 + i * papan.size.y / 7.0, papan.size.y)
			kotak.draw_line(Vector2(papan.position.x + 2.0, y), Vector2(papan.end.x - 2.0, y),
				Color(warna, 0.07), 1.0))
	var putar := host.create_tween().set_loops()
	putar.tween_method(func(v: float) -> void:
		denyut["t"] = v
		kotak.queue_redraw(), 0.0, 1.0, 2.0)

	var judul := Label.new()
	judul.text = "// TRANSMISI PUSAT KOMANDO"
	judul.add_theme_font_size_override("font_size", 6)
	judul.add_theme_color_override("font_color", warna)
	var f := Bab1Font.font("medium")
	if f != null:
		judul.add_theme_font_override("font", f)
	judul.position = papan.position + Vector2(8, 5)
	judul.size = Vector2(papan.size.x - 16.0, 10.0)
	kotak.add_child(judul)

	var isi := Label.new()
	isi.add_theme_font_size_override("font_size", 7)
	isi.add_theme_color_override("font_color", Color(0.9, 0.93, 1.0))
	isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var fr := Bab1Font.font("regular")
	if fr != null:
		isi.add_theme_font_override("font", fr)
	isi.position = papan.position + Vector2(8, 18)
	isi.size = Vector2(papan.size.x - 16.0, papan.size.y - 26.0)
	kotak.add_child(isi)

	var t_dim := host.create_tween()
	t_dim.tween_property(dim, "color:a", 0.55, 0.4)
	await t_dim.finished

	for b in baris:
		isi.text = String(b)
		isi.visible_ratio = 0.0
		var t := host.create_tween()
		t.tween_property(isi, "visible_ratio", 1.0, clampf(String(b).length() / 38.0, 0.8, 3.2))
		await t.finished
		if not host.is_inside_tree():
			break
		await Bab1Fx.wait(host, 1.1)

	if host.is_inside_tree():
		var keluar := host.create_tween().set_parallel(true)
		keluar.tween_property(dim, "color:a", 0.0, 0.4)
		keluar.tween_property(kotak, "modulate:a", 0.0, 0.4)
		await keluar.finished
	putar.kill()
	if is_instance_valid(cl):
		cl.queue_free()
