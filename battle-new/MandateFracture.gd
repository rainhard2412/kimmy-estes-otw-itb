class_name MandateFracture
extends Node2D
## Satu retakan kecil Mandate of Heaven (mini-fractures.png). Bisa membawa:
##   - LASER (CradleLaser berinti hitam): garis peringatan makin terang selama
##     retakan membuka, lalu satu tembakan.
##   - TENTAKEL (tentakel.png): mengintip sedikit, atau memanjang sejauh
##     `tentacle_len`; plus garis peringatan "lajur" tentakelnya (`lane_alpha`).
## Node ini HANYA visual. Waktu, serangan, dan uji kena diatur MandateBatch.
##
## mini-fractures.png = kisi 4x2, 5 frame (1-4 membuka, 5 = celah hitam).
## Celah menghadap tegak lurus `dir` (sinar/tentakel keluar lewat celah).

const GRID := Vector2(4.0, 2.0)
const FRAMES := 5
## Titik tengah celah di dalam sel (pecahan lebar/tinggi sel), diukur dari gambar.
const PIVOT := Vector2(0.5195, 0.1685)
## Lebar glow frame 5 sebagai pecahan lebar sel (1920 dari 4096 px).
const ART_W := 1920.0 / 4096.0
## tentakel.png (kanvas 4096): kotak potong, titik pangkal (di dalam kotak), dan
## ukuran gambar tentakelnya sendiri. Semua dalam px kanvas 4096; dikali
## (lebar texture asli / 4096) karena import boleh memperkecil gambarnya.
const TENT_CANVAS := 4096.0
const TENT_REGION := Rect2(1880.0, 390.0, 460.0, 3160.0)
const TENT_PIVOT := Vector2(236.0, 18.0)
const TENT_ART := Vector2(392.0, 3128.0)

static var _frame_cache: Array[AtlasTexture] = []
static var _tent_cache: AtlasTexture = null

## Arah sinar / tentakel (dunia, ternormalisasi). Celah diputar tegak lurus ini.
var dir := Vector2.DOWN
## Membawa laser? Harus diisi SEBELUM masuk tree.
var has_laser := false
var laser: CradleLaser = null
## Panjang tentakel yang tampak sekarang (px). <= 0.5 = tidak tampak.
var tentacle_len := 0.0
## 0..1: garis peringatan (0 = tidak digambar). Lajur tentakel, atau jalur laser.
var lane_alpha := 0.0
## Garis peringatan: panjang & setengah lebar (px) dan berkedip atau tidak.
## Default (panjang 0) = lajur tentakel, berkedip. Laser: sepanjang sinar, mantap.
var lane_length := 0.0
var lane_half_width := 1.0
var lane_blink := true
## Posisi relatif terhadap Bara (formasi tentakel).
var offset := Vector2.ZERO

var _body := Sprite2D.new()
var _tent := Sprite2D.new()
var _lane := Node2D.new()
var _frame := 0


static func frame_tex(i: int) -> AtlasTexture:
	if _frame_cache.is_empty():
		var tex := ArenaArt.MANDATE_FRACTURES
		var cw := float(tex.get_width()) / GRID.x
		var ch := float(tex.get_height()) / GRID.y
		for n in FRAMES:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(float(n % 4) * cw, floorf(n / 4.0) * ch, cw, ch)
			at.filter_clip = true   # jangan mengambil pixel sel sebelah
			_frame_cache.append(at)
	return _frame_cache[clampi(i, 0, FRAMES - 1)]


static func tent_tex() -> AtlasTexture:
	if _tent_cache == null:
		var tex := ArenaArt.MANDATE_TENTACLE
		var k := float(tex.get_width()) / TENT_CANVAS
		_tent_cache = AtlasTexture.new()
		_tent_cache.atlas = tex
		_tent_cache.region = Rect2(TENT_REGION.position * k, TENT_REGION.size * k)
		_tent_cache.filter_clip = true
	return _tent_cache


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 7
	_body.centered = false
	_body.texture = frame_tex(0)
	var cell := frame_tex(0).region.size
	_body.offset = -PIVOT * cell
	_body.scale = Vector2.ONE * (ArenaConfig.MANDATE_FRACTURE_SIZE / (cell.x * ART_W))
	add_child(_body)

	_tent.centered = false
	_tent.texture = tent_tex()
	_tent.offset = -TENT_PIVOT * (float(ArenaArt.MANDATE_TENTACLE.get_width()) / TENT_CANVAS)
	_tent.z_index = -1   # di bawah celah: tentakel tampak keluar dari dalamnya
	_tent.visible = false
	add_child(_tent)

	_lane.z_index = -2
	_lane.visible = false
	_lane.draw.connect(_draw_lane)
	add_child(_lane)

	if has_laser:
		laser = CradleLaser.new()
		laser.half_width = ArenaConfig.MANDATE_LASER_HALF_WIDTH
		laser.rest_half_width = ArenaConfig.MANDATE_LASER_LINE_HALF_WIDTH
		laser.linger = ArenaConfig.MANDATE_LASER_LINGER
		laser.pop = 1.0                    # lebar yang tampak = lebar daerah kena
		laser.ripple_amp_px = 0.0
		laser.glow_color = ArenaConfig.MANDATE_LASER_GLOW
		laser.core_color = ArenaConfig.MANDATE_LASER_CORE
		laser.opaque_core = true
		laser.core_ratio = ArenaConfig.MANDATE_LASER_CORE_RATIO
		laser.blink_dim = 1.0              # garis peringatan terang halus, tidak berkedip
		laser.blink_boost = 1.0
		laser.z_index = 2
		add_child(laser)
	set_open(0.0)
	refresh()


## p: 0 = tertutup .. 1 = frame 5 terbuka penuh. Frame mengikuti p, alpha ikut
## menipis di dekat 0 (menutup = memudar).
func set_open(p: float) -> void:
	p = clampf(p, 0.0, 1.0)
	# Frame 1-4 selama membuka; frame 5 (celah hitam) baru saat terbuka penuh.
	_frame = FRAMES - 1 if p >= 1.0 else int(p * float(FRAMES - 1))
	_body.texture = frame_tex(_frame)
	modulate.a = clampf(p * 2.5, 0.0, 1.0)


## Frame yang tampak (0..4).
func frame_index() -> int:
	return _frame


## Dipanggil batch tiap frame setelah posisi / panjang diatur.
func refresh() -> void:
	rotation = dir.angle() + PI * 0.5
	if laser != null:
		laser.aim_at(global_position, dir)
	if lane_length <= 0.0:   # default: lajur tentakel
		lane_length = ArenaConfig.MANDATE_TENTACLE_LENGTH
		lane_half_width = ArenaConfig.MANDATE_TENTACLE_WIDTH * 0.5 * ArenaConfig.MANDATE_TENTACLE_HIT_WIDTH
	var show_tent := tentacle_len > 0.5
	_tent.visible = show_tent
	if show_tent:
		var k := float(ArenaArt.MANDATE_TENTACLE.get_width()) / TENT_CANVAS
		_tent.global_rotation = dir.angle() - PI * 0.5   # gambar menunjuk ke bawah
		_tent.scale = Vector2(
			ArenaConfig.MANDATE_TENTACLE_WIDTH / (TENT_ART.x * k),
			tentacle_len / (TENT_ART.y * k))
	var show_lane := lane_alpha > 0.0
	_lane.visible = show_lane
	if show_lane:
		_lane.global_rotation = dir.angle()
		_lane.queue_redraw()


## Garis peringatan: pita tipis seukuran daerah kena + garis tengah terang.
func _draw_lane() -> void:
	var blink := 1.0 if not lane_blink or int(Time.get_ticks_msec() / 70) % 2 == 0 else 0.45
	var a := lane_alpha * blink
	var c := ArenaConfig.MANDATE_LASER_GLOW
	var hw := lane_half_width
	_lane.draw_rect(Rect2(0.0, -hw, lane_length, hw * 2.0), Color(c.r, c.g, c.b, 0.22 * a))
	_lane.draw_line(Vector2.ZERO, Vector2(lane_length, 0.0), Color(0.75, 0.92, 1.0, 0.95 * a), 1.5)
