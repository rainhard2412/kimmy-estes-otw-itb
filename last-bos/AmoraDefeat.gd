class_name AmoraDefeat
extends Node2D
## FASE 3 AMORA — HP habis BUKAN berarti Amora mati. Wujud sejatinya bangkit,
## Bara sadar dia tidak punya peluang, lalu KABUR. Semua digambar/dianimasikan
## lewat kode; wujud galaksi memakai shader last-bos/shaders/galaxy_body.gdshader.
##
## URUTAN (lihat enum Step):
##   RISE     waktu berhenti, kamera mundur, Amora membesar & naik, tubuhnya
##            perlahan menjadi GALAKSI, rambut & pakaian menjadi MERAH
##   PHASE3   wujud FASE 3 bangkit: membesar lagi (PHASE3_GROW), gambar
##            asset/LastBoss/fase3.png (amoraV2) menggantikan wujud galaksi.
##            HANYA memperlihatkan Amora BERUBAH — tidak ada lagi animasi tangan
##            raksasa melingkari robot (dihapus atas permintaan pemilik 5 Des
##            2026 sesi 4).
##   VIDEO    animasi buatan pemilik "Amora masuk V3" (AmoraMasukV3.ogv) diputar
##            layar penuh. Habis video LANGSUNG pindah dimensi putih (tanpa
##            cutscene "Amora menunjuk" lagi — permintaan pemilik 6 Des 2026).
##   FLEE     **BARA KABUR** di DIMENSI PUTIH. Pemain MEMEGANG KONTROL (gerak +
##            dash) tapi SERANGANNYA DIMATIKAN. Lorong berlajur + berbaris
##            (atas/bawah juga), Amora menembaki dari belakang. Lolos / waktu
##            habis -> kabur sendiri (tidak ada game over — ini jalan cerita).
##   WHITEOUT layar memutih
##   WHITE    hening sejenak di DIMENSI PUTIH, lalu selesai (signal `finished`)
##
## Pemicu: LastBoss._die() -> LastBossArena._on_boss_died() membuat node ini.
## Setelah `finished`, arena melanjutkan ke layar menang seperti biasa.

signal finished
## Fase kabur dimulai (dipakai tes / skrip foto).
signal flee_started
## Bara berhasil lolos (atau waktunya habis dan dia kabur sendiri).
signal fled(escaped: bool)

enum Step { RISE, PHASE3, VIDEO, FLEE, WHITEOUT, WHITE, DONE }

## Animasi "Amora masuk v3" buatan pemilik. Godot hanya memutar Ogg Theora, jadi
## mp4 aslinya (AmoraMasukV3.mp4) harus dikonversi ke .ogv. Kalau file ini belum
## ada, tahap VIDEO dilewati begitu saja.
const VIDEO_PATH := "res://asset/LastBoss/AmoraMasukV3.ogv"
## Pengaman: video dipaksa selesai kalau tak kunjung memanggil `finished`.
const VIDEO_MAX_TIME := 40.0

const RISE_TIME := 3.2
const PHASE3_TIME := 2.6
const WHITEOUT_TIME := 1.1
const WHITE_TIME := 2.0

## Pembesaran puncak wujud Aeon.
const BOSS_GROW := 2.6
## Seberapa jauh Amora naik saat membesar (px dunia).
const RISE_LIFT := 46.0

var arena: LastBossArena = null
var boss: LastBoss = null

var step := Step.RISE
var _t := 0.0
var _total := 0.0
## Node layar putih di CanvasLayer UI (ruang layar), di atas segalanya.
var _white: ColorRect = null
var _overlay: Node2D = null
var _shake := 0.0

var _boss_base_scale := Vector2.ONE
var _boss_base_pos := Vector2.ZERO
var _cam_base_zoom := Vector2.ONE
var _galaxy_mat: ShaderMaterial = null

## Sprite gambar fase 3 milik pemilik (null kalau belum ada -> wujud galaksi).
var _phase3_sprite: Sprite2D = null
## Skala dasar sprite fase 3 (dihitung dari tinggi gambar), sebelum pembesaran.
var _phase3_base_scale := Vector2.ONE
## Kabur: Bara lolos dengan menghindar sendiri (true) atau mode sinematik (false).
var escaped := false
## Lorong kabur berlajur (LastBossChase) selama tahap FLEE.
var chase: LastBossChase = null
## Latar DIMENSI PUTIH selama tahap FLEE (menutupi angkasa).
var _white_world: ColorRect = null


static func make(arena_node: LastBossArena, boss_node: LastBoss) -> AmoraDefeat:
	var d := AmoraDefeat.new()
	d.arena = arena_node
	d.boss = boss_node
	return d


func _ready() -> void:
	set_physics_process(true)
	_overlay = Node2D.new()
	_overlay.z_index = 60
	_overlay.draw.connect(_draw_overlay)

	# Lapisan putih di CanvasLayer UI arena (ruang layar), supaya menutupi dunia.
	var ui := _arena_ui()
	if ui != null:
		ui.add_child(_overlay)   # overlay ikut UI (ruang layar)
		_white = ColorRect.new()
		_white.color = Color(1, 1, 1, 0)
		_white.set_anchors_preset(Control.PRESET_FULL_RECT)
		_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_white.z_index = 80
		ui.add_child(_white)

	if boss != null and is_instance_valid(boss):
		_boss_base_scale = boss.rig.scale
		_boss_base_pos = boss.global_position
		_install_galaxy()
	if arena != null and is_instance_valid(arena):
		var cam := arena.camera()
		if cam != null:
			_cam_base_zoom = cam.zoom
	if arena != null and is_instance_valid(arena):
		arena.sfx().ult()
		arena.shake_screen(5.0, 0.4)


func _arena_ui() -> CanvasLayer:
	if arena == null or not is_instance_valid(arena):
		return null
	return arena.ui_layer()


## Pasang shader galaksi ke sprite bos. Kalau ada mask (asset/LastBoss/amora_mask.png)
## otomatis dipakai; kalau tidak, shader menebak dari kecerahan.
func _install_galaxy() -> void:
	var shader: Shader = load("res://last-bos/shaders/galaxy_body.gdshader")
	if shader == null:
		return
	_galaxy_mat = ShaderMaterial.new()
	_galaxy_mat.shader = shader
	_galaxy_mat.set_shader_parameter("progress", 0.0)
	_galaxy_mat.set_shader_parameter("seed", randf() * 10.0)
	var mask: Texture2D = load("res://asset/LastBoss/amora_mask.png") if ResourceLoader.exists("res://asset/LastBoss/amora_mask.png") else null
	_galaxy_mat.set_shader_parameter("use_mask", mask != null)
	if mask != null:
		_galaxy_mat.set_shader_parameter("mask_tex", mask)
	var spr := boss.rig.sprite()
	if spr != null:
		spr.material = _galaxy_mat


func _physics_process(delta: float) -> void:
	# Animasi kalah berjalan di waktu NYATA (bukan time_scale arena): arena sudah
	# dibekukan oleh kematian bos, tapi sinematik tetap harus berjalan.
	_t += delta
	_total += delta
	_shake = maxf(_shake - delta * 3.0, 0.0)
	match step:
		Step.RISE:
			_tick_rise()
		Step.PHASE3:
			_tick_phase3()
		Step.VIDEO:
			_tick_video()
		Step.FLEE:
			_tick_flee(delta)
		Step.WHITEOUT:
			_tick_whiteout()
		Step.WHITE:
			_tick_white()
	if _overlay != null:
		_overlay.queue_redraw()


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


func _tick_rise() -> void:
	var k := _ease_out(_t / RISE_TIME)
	_aim_camera_at_boss()
	if boss != null and is_instance_valid(boss):
		boss.rig.scale = _boss_base_scale * lerpf(1.0, BOSS_GROW, k)
		boss.global_position = _boss_base_pos - Vector2(0.0, RISE_LIFT * k)
		boss.modulate.a = 1.0
		if _galaxy_mat != null:
			_galaxy_mat.set_shader_parameter("progress", k)
	# Kamera mundur sedikit supaya wujud raksasa muat.
	if arena != null and is_instance_valid(arena):
		var cam := arena.camera()
		if cam != null:
			cam.zoom = _cam_base_zoom.lerp(_cam_base_zoom * 0.82, k)
	if _t >= RISE_TIME:
		# Langsung ke wujud sejati: TIDAK ada lagi tangan raksasa yang melingkari
		# robot Bara — hanya Amora yang berubah.
		_begin_phase3()


# ------------------------------------------------------------------ FASE 3 bangkit

func _begin_phase3() -> void:
	_enter(Step.PHASE3)
	if boss != null and is_instance_valid(boss):
		var tex := LastBossArt.phase3_texture()
		if tex != null:
			# Gambar fase 3 milik pemilik muncul di atas badan galaksi lalu
			# menggantikannya.
			_phase3_sprite = Sprite2D.new()
			_phase3_sprite.texture = tex
			_phase3_sprite.texture_filter = LastBossArt.FILTER
			var k := LastBossArt.PHASE3_HEIGHT / float(maxi(tex.get_height(), 1))
			_phase3_base_scale = Vector2(k, k)
			_phase3_sprite.scale = _phase3_base_scale * BOSS_GROW
			_phase3_sprite.modulate.a = 0.0
			_phase3_sprite.z_index = 1
			boss.add_child(_phase3_sprite)
	if arena != null and is_instance_valid(arena):
		arena.sfx().ult()
		arena.shake_screen(9.0, 0.9)
		arena.show_boss_banner("WUJUD SEJATI %s..." % LastBossConfig.BOSS_NAME)


## Pembesaran total wujud sekarang (BOSS_GROW di akhir RISE -> PHASE3_GROW).
func _phase3_grow(k: float) -> float:
	return lerpf(BOSS_GROW, LastBossConfig.PHASE3_GROW, k)


## Kunci kamera arena ke Amora selama dia berubah wujud.
func _aim_camera_at_boss() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	if boss == null or not is_instance_valid(boss):
		return
	arena.cine_cam_on = true
	arena.cine_cam_target = boss.global_position


# ------------------------------------------------------------------ VIDEO "AMORA MASUK V3"

var _video: VideoStreamPlayer = null


## Putar animasi buatan pemilik, tepat setelah Amora selesai berubah ke V2.
## Tidak ada file .ogv -> langsung lanjut ke sinematik berikutnya.
func _begin_video() -> void:
	var ui := _arena_ui()
	if ui == null or not ResourceLoader.exists(VIDEO_PATH):
		_begin_dimension_shift()
		return
	var stream := load(VIDEO_PATH) as VideoStream
	if stream == null:
		_begin_dimension_shift()
		return
	_enter(Step.VIDEO)
	_video = VideoStreamPlayer.new()
	_video.stream = stream
	_video.expand = true
	_video.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.z_index = 75
	ui.add_child(_video)
	_video.finished.connect(_on_video_done, CONNECT_ONE_SHOT)
	_video.play()


func _tick_video() -> void:
	if _video == null or not is_instance_valid(_video) or _t >= VIDEO_MAX_TIME:
		_on_video_done()


func _on_video_done() -> void:
	if step != Step.VIDEO:
		return
	if _video != null and is_instance_valid(_video):
		_video.queue_free()
	_video = null
	_begin_dimension_shift()


func _tick_phase3() -> void:
	var k := _ease_out(_t / PHASE3_TIME)
	_aim_camera_at_boss()
	if boss != null and is_instance_valid(boss):
		var grow := _phase3_grow(k)
		boss.rig.scale = _boss_base_scale * grow
		if _phase3_sprite != null:
			_phase3_sprite.scale = _phase3_base_scale * grow
			_phase3_sprite.modulate.a = k
			boss.rig.modulate.a = 1.0 - k
	# Getar terus selama bangkit: sesuatu yang sangat besar sedang bangun.
	if arena != null and is_instance_valid(arena) and int(_t * 10.0) % 4 == 0:
		arena.shake_screen(2.0 + 4.0 * k, 0.12)
	if _t >= PHASE3_TIME:
		_begin_video()


# ------------------------------------------------------------------ PINDAH KE DIMENSI PUTIH

## Setelah video selesai LANGSUNG pindah dimensi (permintaan pemilik 6 Des 2026:
## "habis videonya langsung pindah dimensi, tidak perlu cutscene lagi"). Layar
## dibuat putih penuh, dunia diganti dimensi putih, lalu putih memudar dan
## lorong kabur dimulai.
func _begin_dimension_shift() -> void:
	if _white != null and is_instance_valid(_white):
		_white.color.a = 1.0
	_install_white_world()
	if _white != null and is_instance_valid(_white):
		var t := _white.create_tween()
		t.tween_property(_white, "color:a", 0.0, 0.6)
	_begin_flee()

## Latar DIMENSI PUTIH: ColorRect putih raksasa di DUNIA, di belakang aktor &
## serangan (z negatif) tapi di depan latar bintang. Jadi Bara, Amora, dan
## serangan lorong tetap terlihat — hanya angkasanya yang jadi putih.
func _install_white_world() -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var world := arena.actors_layer().get_parent() if arena.actors_layer() != null else null
	if world == null:
		return
	_white_world = ColorRect.new()
	var big := 200000.0
	_white_world.size = Vector2(big, big)
	_white_world.position = Vector2(-big * 0.5, -big * 0.5)
	_white_world.color = Color(0.93, 0.94, 0.97, 1.0)
	_white_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white_world.z_index = -50
	world.add_child(_white_world)
	world.move_child(_white_world, mini(1, world.get_child_count() - 1))


## Sedang di DIMENSI PUTIH (tes)?
func in_white_dimension() -> bool:
	return _white_world != null and is_instance_valid(_white_world)


## Node yang dipasang DI LUAR node ini (latar putih di dunia, sinematik di UI)
## harus ikut dibuang — kalau tidak, mode ULANG DARI AWAL meninggalkan dunia
## putih & gambar sinematik menempel di arena baru.
func _exit_tree() -> void:
	if _white_world != null and is_instance_valid(_white_world):
		_white_world.queue_free()
	_white_world = null
	if _video != null and is_instance_valid(_video):
		_video.queue_free()
	_video = null
	if arena != null and is_instance_valid(arena):
		arena.cine_cam_on = false
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	if _white != null and is_instance_valid(_white):
		_white.queue_free()


# ------------------------------------------------------------------ BARA KABUR (lorong berlajur)

func _begin_flee() -> void:
	_enter(Step.FLEE)
	if arena == null or not is_instance_valid(arena):
		return
	arena.cine_cam_on = false
	# INTRO = dunia berjalan (Bara bisa bergerak) TAPI semua serangan diblokir
	# oleh BattleArena (`state != State.FIGHT`).
	arena.begin_flee()
	arena.show_boss_banner("BARA: ...TIDAK MUNGKIN. AKU HARUS PERGI!")
	if not LastBossConfig.FLEE_PLAYER_CONTROL:
		# Sinematik murni: tidak ada lorong, Bara langsung dianggap lolos.
		flee_started.emit()
		_finish_flee(false)
		return
	# LORONG: kamera naik, Bara pindah lajur menghindari serangan Amora.
	chase = LastBossChase.make(arena, boss)
	chase.escaped.connect(func() -> void: _finish_flee(true))
	var layer := arena.actors_layer()
	if layer != null:
		layer.add_child(chase)
	else:
		arena.add_child(chase)
	arena.chase = chase
	flee_started.emit()


func _tick_flee(_delta: float) -> void:
	if arena == null or not is_instance_valid(arena):
		_finish_flee(false)
		return
	# Lorong (LastBossChase) mengurus semuanya; di sini hanya pengaman kalau
	# lorongnya hilang tanpa memanggil `escaped`.
	if chase == null or not is_instance_valid(chase):
		_finish_flee(false)


func _finish_flee(by_player: bool) -> void:
	if step != Step.FLEE:
		return
	escaped = by_player
	if chase != null and is_instance_valid(chase):
		chase.queue_free()
	if arena != null and is_instance_valid(arena):
		arena.chase = null
		arena.end_flee()
		arena.sfx().dash()
	fled.emit(by_player)
	_enter(Step.WHITEOUT)


func _tick_whiteout() -> void:
	var k := clampf(_t / WHITEOUT_TIME, 0.0, 1.0)
	if _white != null:
		_white.color.a = _ease_out(k)
	if _t >= WHITEOUT_TIME:
		# Di balik putih: sembunyikan dunia & bos (Bara sudah lolos).
		if boss != null and is_instance_valid(boss):
			boss.visible = false
		_enter(Step.WHITE)


func _tick_white() -> void:
	if _white != null:
		_white.color.a = 1.0
	if _t >= WHITE_TIME:
		_enter(Step.DONE)
		finished.emit()


# ------------------------------------------------------------------ gambar

func _player_screen() -> Vector2:
	if arena == null or not is_instance_valid(arena):
		return get_viewport().get_visible_rect().size * 0.5
	var pl := arena.player_actor()
	if pl == null or not is_instance_valid(pl):
		return get_viewport().get_visible_rect().size * 0.5
	return pl.get_global_transform_with_canvas().origin


## Semua digambar di ruang layar (overlay ada di CanvasLayer UI).
func _draw_overlay() -> void:
	if step == Step.FLEE:
		_overlay.modulate.a = 1.0
		_draw_flee_vignette(_overlay)


## Kabur: tepi layar berdenyut merah gelap (panik), makin pekat mendekati batas
## waktu. Murni tampilan — tidak melukai.
func _draw_flee_vignette(c: CanvasItem) -> void:
	var size := get_viewport().get_visible_rect().size
	var urgency := clampf(_t / maxf(LastBossConfig.FLEE_TIME, 0.01), 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_total * (6.0 + 6.0 * urgency))
	var a := (0.18 + 0.3 * urgency) * (0.6 + 0.4 * pulse)
	var band := size.y * 0.16
	for i in 6:
		var f := float(i) / 6.0
		var col := Color(0.35, 0.0, 0.05, a * (1.0 - f))
		var w := band * (1.0 - f)
		c.draw_rect(Rect2(0.0, 0.0, size.x, w), col)
		c.draw_rect(Rect2(0.0, size.y - w, size.x, w), col)
		c.draw_rect(Rect2(0.0, 0.0, w, size.y), col)
		c.draw_rect(Rect2(size.x - w, 0.0, w, size.y), col)

# Catatan: animasi TANGAN RAKSASA + kubus rubik yang melingkari robot Bara
# (dulu tahap GRIP, fungsi _draw_grip/_draw_rubik/_draw_hand) DIHAPUS atas
# permintaan pemilik 5 Des 2026 sesi 4: setelah Amora kalah, yang diperlihatkan
# hanya Amora BERUBAH, lalu video "Amora masuk V3", lalu pindah dimensi putih.
