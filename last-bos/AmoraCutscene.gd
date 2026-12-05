class_name AmoraCutscene
extends Node2D
## SINEMATIK FASE 3 — gambar "Amora menunjuk" milik pemilik
## (asset/LastBoss/fase3_cutscene.jpeg: Amora raksasa bertubuh galaksi sedang
## MENUNJUK robot gundam kecil di hadapannya).
##
## Permintaan pemilik 5 Des 2026 sesi 4:
##   "di gambar itu ada amora yang sedang menunjuk gundam yang kecil, saya ingin
##    di telunjuknya nanti muncul cahaya, habis itu cahayanya membesar hingga
##    menutupi semuanya, baru pindah dimensi ke putih putih."
##
## URUTAN (enum Step):
##   SHOW   gambar masuk (fade + zoom pelan ke arah telunjuk)
##   SPARK  TITIK CAHAYA lahir di ujung telunjuk, berdenyut makin terang
##   GROW   cahaya MEMBESAR sampai MENUTUPI SELURUH LAYAR -> putih penuh
##   DONE   selesai (signal `finished`); pemanggil lanjut ke dimensi putih
##
## Semuanya di ruang LAYAR (node ini dipasang di CanvasLayer UI), jadi tidak
## terpengaruh kamera/zoom arena.

signal finished

enum Step { SHOW, SPARK, GROW, DONE }

const CUTSCENE_PATH := "res://asset/LastBoss/fase3_cutscene.jpeg"

## Lama tiap tahap (detik nyata).
const SHOW_TIME := 2.2
const SPARK_TIME := 1.5
const GROW_TIME := 1.3

## Posisi ujung TELUNJUK Amora pada gambar, sebagai pecahan ukuran gambar
## (0..1). Diukur dari gambar: tangan yang menunjuk ada di tengah-kiri, jari
## telunjuknya menunjuk ke bawah ke arah gundam kecil.
const FINGER_UV := Vector2(0.506, 0.60)

var step := Step.SHOW
var _t := 0.0
var _total := 0.0

var _pic: TextureRect = null
var _overlay: Node2D = null
## Lapisan putih yang menutup layar di akhir (cahaya yang membesar penuh).
var _white: ColorRect = null
## Ukuran layar saat ini.
var _vs := Vector2(320.0, 180.0)


static func make() -> AmoraCutscene:
	return AmoraCutscene.new()


func _ready() -> void:
	_vs = _viewport_size()
	# Gambar: menutupi layar, dipotong rapi (aspek gambar 16:9, layar juga).
	var tex: Texture2D = load(CUTSCENE_PATH) as Texture2D if ResourceLoader.exists(CUTSCENE_PATH) else null
	if tex != null:
		_pic = TextureRect.new()
		_pic.texture = tex
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pic.modulate.a = 0.0
		_pic.z_index = 0
		add_child(_pic)
	# Cahaya digambar di atas gambar.
	_overlay = Node2D.new()
	_overlay.z_index = 1
	_overlay.draw.connect(_draw_light)
	add_child(_overlay)
	# Putih penuh di paling atas (dipakai di akhir GROW).
	_white = ColorRect.new()
	_white.color = Color(1, 1, 1, 0)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.z_index = 2
	add_child(_white)
	set_process(true)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2(320.0, 180.0)
	var s := vp.get_visible_rect().size
	return s if s != Vector2.ZERO else Vector2(320.0, 180.0)


## Titik ujung telunjuk di LAYAR. Gambar dipasang STRETCH_KEEP_ASPECT_COVERED,
## jadi bagian yang terlihat dipotong di sisi terpanjang — titiknya dihitung
## dengan skala & potongan yang sama supaya cahaya selalu tepat di jarinya.
func finger_screen() -> Vector2:
	_vs = _viewport_size()
	if _pic == null or _pic.texture == null:
		return _vs * FINGER_UV
	var tex_size := _pic.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return _vs * FINGER_UV
	# "Covered": skala = maks, supaya gambar menutupi layar.
	var scale := maxf(_vs.x / tex_size.x, _vs.y / tex_size.y)
	var drawn := tex_size * scale
	var origin := (_vs - drawn) * 0.5     # negatif di sisi yang terpotong
	return origin + drawn * FINGER_UV


func is_done() -> bool:
	return step == Step.DONE


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


func _process(delta: float) -> void:
	# Sinematik berjalan di waktu NYATA (dunia sudah dibekukan pemanggil).
	_t += delta
	_total += delta
	match step:
		Step.SHOW:
			_tick_show()
		Step.SPARK:
			if _t >= SPARK_TIME:
				_enter(Step.GROW)
		Step.GROW:
			_tick_grow()
	if _overlay != null:
		_overlay.queue_redraw()


func _tick_show() -> void:
	var k := clampf(_t / SHOW_TIME, 0.0, 1.0)
	if _pic != null:
		# Masuk perlahan + zoom halus ke arah telunjuk (terasa "mendekat").
		_pic.modulate.a = _ease_out(minf(k * 1.6, 1.0))
		var grow := 1.0 + 0.06 * _ease_out(k)
		_pic.scale = Vector2(grow, grow)
		# Jaga titik telunjuk tetap di tempat saat gambar membesar.
		_pic.pivot_offset = finger_screen()
	if _t >= SHOW_TIME:
		_enter(Step.SPARK)


func _tick_grow() -> void:
	var k := clampf(_t / GROW_TIME, 0.0, 1.0)
	# Di akhir, cahaya sudah menutupi layar: tutup dengan putih pekat supaya
	# perpindahan ke DIMENSI PUTIH tidak berkedip.
	if _white != null:
		_white.color.a = _ease_in(clampf((k - 0.55) / 0.45, 0.0, 1.0))
	if _t >= GROW_TIME:
		_enter(Step.DONE)
		finished.emit()


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


func _ease_in(x: float) -> float:
	return pow(clampf(x, 0.0, 1.0), 2.0)


## Radius cahaya sekarang (px layar). Dipakai juga oleh tes.
func light_radius() -> float:
	_vs = _viewport_size()
	# Cukup untuk menutupi layar dari titik mana pun.
	var full := _vs.length()
	match step:
		Step.SHOW:
			return 0.0
		Step.SPARK:
			# Titik kecil yang berdenyut makin besar & terang.
			var k := clampf(_t / SPARK_TIME, 0.0, 1.0)
			var pulse := 1.0 + 0.25 * sin(_total * 14.0)
			return lerpf(1.5, 16.0, k * k) * pulse
		Step.GROW:
			var k := clampf(_t / GROW_TIME, 0.0, 1.0)
			# Mekar cepat lalu menutupi semuanya (ease-in: "meledak" keluar).
			return lerpf(16.0, full, _ease_in(k))
		Step.DONE:
			return full
	return 0.0


## CAHAYA di ujung telunjuk: inti putih + halo + kilau bintang, lalu membesar
## sampai menutupi layar.
func _draw_light() -> void:
	var r := light_radius()
	if r <= 0.0:
		return
	var at := finger_screen()
	var c := _overlay
	# Halo lembut berlapis (lebih murah daripada gradient shader, dan cuma
	# beberapa lingkaran).
	c.draw_circle(at, r * 2.2, Color(1.0, 0.92, 0.75, 0.10))
	c.draw_circle(at, r * 1.5, Color(1.0, 0.95, 0.85, 0.22))
	c.draw_circle(at, r, Color(1.0, 0.99, 0.95, 0.85))
	c.draw_circle(at, r * 0.6, Color(1.0, 1.0, 1.0, 1.0))
	# Kilau bintang 4 sudut (hanya saat masih kecil; saat membesar tidak terlihat).
	if step == Step.SPARK:
		var spin := _total * 1.6
		var arm := r * 5.5
		for i in 4:
			var ang := spin + TAU * float(i) / 4.0
			var dir := Vector2.from_angle(ang)
			var w := maxf(r * 0.22, 0.6)
			var perp := Vector2(-dir.y, dir.x) * w
			c.draw_colored_polygon(PackedVector2Array([
				at + perp, at + dir * arm, at - perp]),
				Color(1.0, 0.96, 0.82, 0.55))
