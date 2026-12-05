class_name LastBossBloom
extends Node
## GLOW (bloom) khusus arena Bos Terakhir.
##
## Proyek ini aslinya TIDAK punya glow sama sekali — itu sebab terbesar efek
## serangan terasa "datar": warna terang cuma piksel terang, tidak memancar.
## Node ini menyalakan HDR 2D + WorldEnvironment ber-glow saat runtime, jadi:
##   - `project.godot` TIDAK diubah
##   - arena lain (bos 1, battle-new) TIDAK ikut berubah sama sekali
##
## Cara kerja bloom: warna di ATAS ambang (`GLOW_THRESHOLD`) ikut memancar.
## Karena HDR 2D aktif, shader boleh menulis warna > 1.0 (mis. `COLOR.rgb * 3.0`)
## dan bagian itulah yang menyala. Jadi shader efek di folder ini sengaja
## mengalikan warna intinya lebih dari 1.0.
##
## Dipasang LastBossArena._ready(). Saat node ini keluar tree, HDR dikembalikan
## ke keadaan semula supaya scene lain (menu, bab) tidak terpengaruh.
##
## ATURAN (5 Des 2026, permintaan pemilik): yang menyala HANYA SERANGAN —
## badan Bara & Amora tidak boleh "menyala-menyala". Karena itu ambangnya
## dipasang di 1.0: gambar biasa (sprite) paling terang hanya 1.0, jadi tidak
## pernah lewat ambang, dan hanya shader serangan yang menulis > 1.0 yang
## memancar. Penjaganya dua lapis:
##   1. ambang 1.0 di sini;
##   2. shader `shaders/no_glow.gdshader` (LastBossShade.no_glow) di sprite
##      Bara & Amora, yang menjepit warna badan ke <= 1.0 — kedip "kena
##      serangan" di battle-new/ menulis 3.0-5.0, dan battle-new/ tidak boleh
##      diubah. Shader galaksi fase 3 juga dijepit ke <= 1.0.
## Jangan turunkan ambang di bawah 1.0 tanpa mengubah aturan itu.

## Ambang kecerahan yang mulai memancar. 1.0 = hanya warna HDR (> 1.0, yaitu
## shader serangan) yang menyala; sprite biasa tidak.
const GLOW_THRESHOLD := 1.02
## Serangan yang masih digambar lewat `_draw` (bola mata, portal, petir, laser
## pamungkas, mata raksasa, lubang hitam) warnanya <= 1.0, jadi dengan ambang
## 1.0 mereka tidak menyala lagi. LastBoss._spawn_hazard memberi node serangan
## `self_modulate` sebesar ini (> 1.0) supaya bagian terangnya tetap memancar.
## self_modulate hanya mengenai gambar node itu sendiri, bukan anak shadernya.
const ATTACK_GLOW := 1.3
## Kekuatan & lembutnya pancaran.
const GLOW_STRENGTH := 1.15
## HARUS 0: di Godot `glow_bloom` memancarkan SELURUH layar tanpa peduli ambang,
## jadi badan Bara & Amora ikut berpendar (dulu 0.25).
const GLOW_BLOOM := 0.0
const GLOW_INTENSITY := 1.35

var _env_node: WorldEnvironment = null
var _hdr_before := false
var _vp: Viewport = null


static func make() -> LastBossBloom:
	return LastBossBloom.new()


func _ready() -> void:
	_vp = get_viewport()
	if _vp != null:
		_hdr_before = _vp.use_hdr_2d
		# HDR 2D: tanpa ini warna di atas 1.0 dipotong dan bloom nyaris tak terlihat.
		_vp.use_hdr_2d = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = GLOW_INTENSITY
	env.glow_strength = GLOW_STRENGTH
	env.glow_bloom = GLOW_BLOOM
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = GLOW_THRESHOLD
	env.glow_hdr_scale = 2.0
	# Tingkat 1-3 = pancaran halus & dekat; 4-5 = kabut lebar. Dicampur supaya
	# sinar tetap tajam tapi punya halo.
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 0.8)
	env.set_glow_level(3, 0.55)
	env.set_glow_level(4, 0.25)
	env.set_glow_level(5, 0.1)
	_env_node = WorldEnvironment.new()
	_env_node.environment = env
	add_child(_env_node)


func _exit_tree() -> void:
	# Kembalikan HDR ke keadaan semula: scene lain tidak boleh terpengaruh.
	if _vp != null and is_instance_valid(_vp):
		_vp.use_hdr_2d = _hdr_before


## Environment yang dipakai (untuk tes / penalaan).
func environment() -> Environment:
	return _env_node.environment if _env_node != null and is_instance_valid(_env_node) else null
