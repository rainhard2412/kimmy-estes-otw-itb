class_name LastBossScreenFx
extends Node
## EFEK SELURUH LAYAR untuk Bos Terakhir: lensa lubang hitam (menekuk map),
## layar HITAM-PUTIH (aba-aba super nova), dan JUMPSCARE (layar tiba-tiba gelap).
##
## Kenapa satu node untuk ketiganya: semuanya perlu membaca layar yang sudah
## digambar, dan itu butuh `BackBufferCopy`. Menyalin layar itu MAHAL, jadi
## di sini hanya ADA SATU salinan, dipakai bersama, dan hanya aktif kalau ada
## efek yang benar-benar jalan (`_refresh_active`). Saat tidak ada efek, seluruh
## rantai disembunyikan dan biayanya nol.
##
## DUA CanvasLayer, karena dua efek ini perlu tempat yang berbeda:
##
##   _canvas (layer 1, DI BAWAH HUD) — yang hanya boleh mengubah DUNIA:
##     BackBufferCopy  menyalin dunia yang sudah digambar ke screen_tex
##     _lens           menekuk map di sekitar lubang hitam
##     _dark           ColorRect hitam biasa: jumpscare (tidak perlu baca layar)
##
##   _top (layer 6, DI ATAS HUD) — hitam-putih super nova:
##     BackBufferCopy  menyalin layar LENGKAP (dunia + HUD)
##     _gray           membuang warna dari SEMUANYA, termasuk bar darah & slot
##                     skill (permintaan pemilik 6 Des 2026)
##
## Lensa tetap di bawah HUD supaya bar HP & slot skill tidak ikut tertekuk.

## Batas jumlah lubang yang bisa ditekuk sekaligus (sama dengan array shader).
const MAX_HOLES := 8
## Batas jumlah SOBEKAN hitam-putih sekaligus (sama dengan array shader).
const MAX_TEARS := 8

const LENS_SHADER := "res://last-bos/shaders/black_hole_lens.gdshader"
const GRAY_SHADER := "res://last-bos/shaders/gray_world.gdshader"

## CanvasLayer dunia: DI ATAS dunia (dunia di layer default 0) tapi DI BAWAH HUD
## arena (HUD dinaikkan ke layer 5 oleh LastBossArena).
const LAYER := 1
## CanvasLayer hitam-putih: DI ATAS HUD, supaya UI ikut jadi hitam-putih.
const TOP_LAYER := 6

var _canvas: CanvasLayer = null
var _bbc: BackBufferCopy = null
var _lens: ColorRect = null
var _dark: ColorRect = null
var _top: CanvasLayer = null
var _top_bbc: BackBufferCopy = null
var _gray: ColorRect = null

## Lubang hitam yang sedang minta lensa (diisi tiap frame oleh BlackHole.gd).
var _holes: Array[Dictionary] = []
## Kekuatan hitam-putih sekarang (0..1) dan tujuannya.
var _gray_amount := 0.0
var _gray_target := 0.0
var _gray_speed := 4.0
## Jari-jari lingkaran hitam-putih (0 = titik di tengah, 1 = seluruh layar) dan
## kecepatan menyebarnya. Dipisah dari `amount` supaya hitam-putih bisa MENYEBAR
## bundar dari tengah layar, bukan muncul serentak di semua piksel.
var _spread := 0.0
var _spread_target := 0.0
var _spread_speed := 2.5
## Sobekan yang sedang minta merobek hitam-putih (diisi tiap frame oleh
## SuperNova.gd, seperti _holes).
var _tears: Array[Dictionary] = []
## Jumpscare: sisa waktu gelap & lama pudarnya.
var _dark_left := 0.0
var _dark_fade := 0.12


func _ready() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = LAYER
	add_child(_canvas)

	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_canvas.add_child(_bbc)

	_lens = _full_rect(LENS_SHADER)
	_canvas.add_child(_lens)

	_dark = ColorRect.new()
	_dark.color = Color(0.0, 0.0, 0.0, 1.0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	_canvas.add_child(_dark)

	_top = CanvasLayer.new()
	_top.layer = TOP_LAYER
	add_child(_top)
	_top_bbc = BackBufferCopy.new()
	_top_bbc.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	_top.add_child(_top_bbc)
	_gray = _full_rect(GRAY_SHADER)
	_top.add_child(_gray)

	_refresh_active()
	set_process(true)


## ColorRect fullscreen ber-shader (menutupi layar, tidak menangkap mouse).
func _full_rect(shader_path: String) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	var mat := ShaderMaterial.new()
	var sh: Shader = load(shader_path)
	if sh == null:
		push_warning("LastBossScreenFx: shader tidak ada: %s" % shader_path)
	mat.shader = sh
	r.material = mat
	return r


# ------------------------------------------------------------------ lensa lubang hitam

## Lubang hitam melaporkan dirinya untuk frame ini. `center` = posisi DUNIA,
## `radius` = jangkauan lensa (px dunia), `strength` 0..1.
## Dipanggil tiap frame oleh tiap lubang yang aktif; daftar dikosongkan setelah
## dipakai, jadi lubang yang mati otomatis berhenti menekuk.
func push_hole(center: Vector2, radius: float, strength: float) -> void:
	if _holes.size() >= MAX_HOLES or strength <= 0.0:
		return
	_holes.append({"at": center, "r": radius, "s": clampf(strength, 0.0, 1.0)})


# ------------------------------------------------------------------ hitam-putih

## Layar jadi hitam-putih (1.0) atau normal (0.0), dengan transisi `speed`/dtk.
## Hitam-putih MENYEBAR BUNDAR dari tengah layar: kalau dinyalakan dari nol,
## lingkarannya mulai dari titik tengah dan melebar selama `spread_time` detik.
## Saat dimatikan, lingkarannya tetap penuh — warnanya saja yang kembali.
func set_gray(target: float, speed := 4.0, spread_time := -1.0) -> void:
	_gray_target = clampf(target, 0.0, 1.0)
	_gray_speed = maxf(speed, 0.05)
	if _gray_target > 0.0:
		if _gray_amount <= 0.002:
			_spread = 0.0
			_gray_amount = _gray_target   # kekuatan langsung penuh; yang tumbuh lingkarannya
		var t := spread_time if spread_time > 0.0 else 1.0 / _gray_speed
		_spread_target = 1.0
		_spread_speed = 1.0 / maxf(t, 0.02)


func gray_amount() -> float:
	return _gray_amount


## Jari-jari lingkaran hitam-putih (0 = baru di tengah, 1 = seluruh layar).
func gray_spread() -> float:
	return _spread


## Supernova meminta SOBEKAN pada hitam-putih untuk frame ini.
## `x` = pusat lajur dan `half_width` = setengah lebarnya, keduanya dalam piksel
## VIEWPORT (sudah lewat kamera); `open` 0..1 (0..0.45 retakan merambat dari
## lantai ke langit, lalu melebar selebar tiang).
func push_tear(x: float, half_width: float, open: float, seed_value := 0.0, id := 0) -> void:
	if open <= 0.0:
		return
	var entry := {"x": x, "hw": half_width, "o": clampf(open, 0.0, 1.0), "s": seed_value,
		"f": Engine.get_physics_frames(), "id": id}
	# Satu tiang = satu sobekan: entri lama tiang yang sama diganti (posisinya
	# bisa bergeser tiap tick karena layar bergetar, jadi kuncinya `id`).
	for i in _tears.size():
		if (_tears[i]["id"] as int) == id:
			_tears[i] = entry
			return
	if _tears.size() >= MAX_TEARS:
		return
	_tears.append(entry)


## Jumlah sobekan yang sedang terbuka (tes).
func tear_count() -> int:
	return mini(_tears.size(), MAX_TEARS)


# ------------------------------------------------------------------ jumpscare

## JUMPSCARE: layar tiba-tiba GELAP `seconds` detik, lalu balik normal cepat.
## Dipakai saat laser lubang hitam menembak (permintaan pemilik).
func jumpscare(seconds := 0.1, fade := 0.12) -> void:
	_dark_left = maxf(_dark_left, maxf(seconds, 0.01))
	_dark_fade = maxf(fade, 0.01)
	_refresh_active()


## Sedang gelap karena jumpscare? (tes)
func is_jumpscaring() -> bool:
	return _dark_left > 0.0


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	# Hitam-putih bergerak ke tujuannya.
	if not is_equal_approx(_gray_amount, _gray_target):
		_gray_amount = move_toward(_gray_amount, _gray_target, _gray_speed * delta)
	# Lingkaran hitam-putih menyebar dari tengah.
	if not is_equal_approx(_spread, _spread_target):
		_spread = move_toward(_spread, _spread_target, _spread_speed * delta)
	# Jumpscare memudar.
	if _dark_left > 0.0:
		_dark_left = maxf(_dark_left - delta, 0.0)
	_apply()
	_holes.clear()
	# Sobekan dikirim tiap tick PHYSICS, sedangkan ini jalan tiap frame GAMBAR
	# (bisa 2x lebih sering di layar 120/144 Hz). Jadi sobekan tidak dihapus
	# tiap frame — hanya yang tidak diperbarui lagi di tick physics terakhir.
	var now := Engine.get_physics_frames()
	var keep: Array[Dictionary] = []
	for t in _tears:
		if (t["f"] as int) >= now - 1:
			keep.append(t)
	_tears = keep


func _apply() -> void:
	var vs := _viewport_size()
	# --- lensa
	var n := mini(_holes.size(), MAX_HOLES)
	if n > 0 and _lens != null:
		var centers := PackedVector2Array()
		var radii := PackedFloat32Array()
		var strengths := PackedFloat32Array()
		for h in _holes:
			var uv := _world_to_uv(h["at"] as Vector2, vs)
			centers.append(uv)
			# Radius dunia -> UV-x. Kamera bisa di-zoom, jadi ikut skalanya.
			radii.append(maxf((h["r"] as float) * _world_to_screen_scale() / maxf(vs.x, 1.0), 0.0005))
			strengths.append(h["s"] as float)
		# Array shader berukuran tetap: sisanya diisi nol (strength 0 = dilewati).
		while centers.size() < MAX_HOLES:
			centers.append(Vector2.ZERO)
			radii.append(0.001)
			strengths.append(0.0)
		var mat := _lens.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("aspect", maxf(vs.x, 1.0) / maxf(vs.y, 1.0))
			mat.set_shader_parameter("hole_count", n)
			mat.set_shader_parameter("holes", centers)
			mat.set_shader_parameter("radii", radii)
			mat.set_shader_parameter("strengths", strengths)
	# --- hitam-putih (lingkaran menyebar dari tengah + sobekan supernova)
	if _gray != null:
		var aspect := maxf(vs.x, 1.0) / maxf(vs.y, 1.0)
		LastBossShade.set_param(_gray, "amount", _gray_amount)
		LastBossShade.set_param(_gray, "spread", _spread)
		LastBossShade.set_param(_gray, "aspect", aspect)
		LastBossShade.set_param(_gray, "px", Vector2(1.0 / maxf(vs.x, 1.0), 1.0 / maxf(vs.y, 1.0)))
		var nt := mini(_tears.size(), MAX_TEARS)
		var txs := PackedFloat32Array()
		var ths := PackedFloat32Array()
		var tos := PackedFloat32Array()
		var tss := PackedFloat32Array()
		for t in _tears:
			# x & lebar sudah dalam piksel VIEWPORT (dihitung tiang sendiri).
			txs.append((t["x"] as float) / maxf(vs.x, 1.0))
			ths.append(maxf((t["hw"] as float) / maxf(vs.x, 1.0), 0.0005))
			tos.append(t["o"] as float)
			tss.append(t["s"] as float)
		# Array shader berukuran tetap: sisanya diisi nol (open 0 = dilewati).
		while txs.size() < MAX_TEARS:
			txs.append(0.0)
			ths.append(0.001)
			tos.append(0.0)
			tss.append(0.0)
		LastBossShade.set_param(_gray, "tear_count", nt)
		LastBossShade.set_param(_gray, "tear_x", txs)
		LastBossShade.set_param(_gray, "tear_half", ths)
		LastBossShade.set_param(_gray, "tear_open", tos)
		LastBossShade.set_param(_gray, "tear_seed", tss)
	# --- jumpscare
	if _dark != null:
		var a := 1.0 if _dark_left > _dark_fade else _dark_left / _dark_fade
		_dark.color.a = clampf(a, 0.0, 1.0)
	_refresh_active()


## Nyalakan hanya yang perlu: kalau tidak ada efek, seluruh rantai (termasuk
## salinan layar yang mahal) dimatikan.
func _refresh_active() -> void:
	var want_lens := not _holes.is_empty()
	var want_gray := _gray_amount > 0.002
	var want_dark := _dark_left > 0.0
	if _lens != null:
		_lens.visible = want_lens
	if _gray != null:
		_gray.visible = want_gray
	if _dark != null:
		_dark.visible = want_dark
	if _bbc != null:
		# Salinan layar dunia hanya dibutuhkan oleh lensa.
		_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if want_lens \
			else BackBufferCopy.COPY_MODE_DISABLED
	if _top_bbc != null:
		# Salinan layar LENGKAP (dunia + HUD) hanya untuk hitam-putih.
		_top_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if want_gray \
			else BackBufferCopy.COPY_MODE_DISABLED
	if _canvas != null:
		_canvas.visible = want_lens or want_dark
	if _top != null:
		_top.visible = want_gray


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2(320.0, 180.0)
	var s := vp.get_visible_rect().size
	return s if s != Vector2.ZERO else Vector2(320.0, 180.0)


## Skala dunia -> piksel layar (ikut zoom kamera).
func _world_to_screen_scale() -> float:
	var arena := get_parent() as BattleArena
	if arena == null or not is_instance_valid(arena):
		return 1.0
	var cam := arena.camera()
	if cam == null or not is_instance_valid(cam):
		return 1.0
	return cam.zoom.x


## Titik dunia -> UV layar (0..1).
func _world_to_uv(at: Vector2, vs: Vector2) -> Vector2:
	var arena := get_parent() as BattleArena
	if arena == null or not is_instance_valid(arena):
		return Vector2(0.5, 0.5)
	var cam := arena.camera()
	if cam == null or not is_instance_valid(cam):
		return Vector2(0.5, 0.5)
	var screen := (at - cam.get_screen_center_position()) * cam.zoom + vs * 0.5
	return Vector2(screen.x / maxf(vs.x, 1.0), screen.y / maxf(vs.y, 1.0))
