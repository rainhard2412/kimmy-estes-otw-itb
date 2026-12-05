class_name AmoraDefeat
extends Node2D
## FASE 3 AMORA — HP habis BUKAN berarti Amora mati. Wujud sejatinya bangkit,
## Bara sadar dia tidak punya peluang, lalu KABUR. Semua digambar/dianimasikan
## lewat kode; wujud galaksi memakai shader last-bos/shaders/galaxy_body.gdshader.
##
## URUTAN (lihat enum Step):
##   RISE     waktu berhenti, kamera mundur, Amora membesar & naik, tubuhnya
##            perlahan menjadi GALAKSI, rambut & pakaian menjadi MERAH
##   GRIP     dua tangan raksasa + kubus rubik rangka 3x3 mengelilingi robot
##            Bara (seperti akan menggenggam, tapi belum tergenggam penuh)
##   PHASE3   wujud FASE 3 bangkit: membesar lagi (PHASE3_GROW). Kalau pemilik
##            sudah menaruh asset/LastBoss/fase3.png, gambar itu yang dipakai
##            (lihat LastBossArt.phase3_texture); kalau belum, wujud galaksi.
##   FLEE     **BARA KABUR.** Pemain MEMEGANG KONTROL (gerak + dash) tapi
##            SERANGANNYA DIMATIKAN — arena dipindah ke State.INTRO, dan semua
##            serangan di BattleArena dijaga `state != State.FIGHT`. Jadi
##            frustrasi Bara jadi frustrasi pemain: tombol serang tidak berguna,
##            yang tersisa hanya berlari. Amora melayang mengejar pelan (tidak
##            melukai). Lolos kalau cukup jauh / sampai tepi arena; kalau waktu
##            habis Bara kabur sendiri (tidak ada game over — ini jalan cerita).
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

enum Step { RISE, GRIP, PHASE3, FLEE, WHITEOUT, WHITE, DONE }

const RISE_TIME := 3.2
const GRIP_TIME := 3.4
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
## Titik pusat genggaman di layar (sekitar robot Bara).
var _grip_screen := Vector2.ZERO

## Sprite gambar fase 3 milik pemilik (null kalau belum ada -> wujud galaksi).
var _phase3_sprite: Sprite2D = null
## Skala dasar sprite fase 3 (dihitung dari tinggi gambar), sebelum pembesaran.
var _phase3_base_scale := Vector2.ONE
## Kabur: Bara lolos dengan menghindar sendiri (true) atau mode sinematik (false).
var escaped := false
## Lorong kabur berlajur (LastBossChase) selama tahap FLEE.
var chase: LastBossChase = null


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
		Step.GRIP:
			_tick_grip()
		Step.PHASE3:
			_tick_phase3()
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
		if arena != null and is_instance_valid(arena):
			arena.sfx().ult()
			arena.shake_screen(7.0, 0.5)
		_grip_screen = _player_screen()
		_enter(Step.GRIP)


func _tick_grip() -> void:
	# Tangan + rubik rangka mengepung (digambar di _draw_overlay). Robot Bara
	# diguncang sedikit; genggaman berhenti SEBELUM penuh (85%).
	_grip_screen = _player_screen()
	if _t >= GRIP_TIME:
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


func _tick_phase3() -> void:
	var k := _ease_out(_t / PHASE3_TIME)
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
		_begin_flee()


# ------------------------------------------------------------------ BARA KABUR (lorong berlajur)

func _begin_flee() -> void:
	_enter(Step.FLEE)
	if arena == null or not is_instance_valid(arena):
		return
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
	if step == Step.GRIP:
		_draw_grip(_overlay)
	elif step == Step.PHASE3 and _t < PHASE3_TIME * 0.5:
		# Genggaman pecah saat wujud sejati bangkit: tangan & rubik memudar.
		_overlay.modulate.a = 1.0 - _t / (PHASE3_TIME * 0.5)
		_draw_grip(_overlay)
	elif step == Step.FLEE:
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


## Dua tangan raksasa + kubus rubik rangka 3x3 mengelilingi robot, "seperti akan
## menggenggam tapi belum tergenggam". Ukuran membesar lalu berhenti di 85%.
func _draw_grip(c: CanvasItem) -> void:
	var k := _ease_out(clampf(_t / (GRIP_TIME * 0.6), 0.0, 1.0)) * 0.85
	var center := _grip_screen
	var spin := _total * 0.6
	var reach := lerpf(130.0, 54.0, k)   # tangan menutup dari luar ke dalam

	# Kubus rubik rangka 3x3 (proyeksi isometrik sederhana) berputar di sekeliling.
	_draw_rubik(c, center, lerpf(70.0, 40.0, k), spin, k)

	# Dua tangan raksasa (kiri-bawah & kanan-atas), jari-jari melengkung ke dalam.
	var red := Color(0.9, 0.1, 0.14)
	var glow := Color(1.0, 0.35, 0.3, 0.5)
	_draw_hand(c, center + Vector2(-reach, reach * 0.7), 0.6, k, red, glow)
	_draw_hand(c, center + Vector2(reach, -reach * 0.7), 0.6 + PI, k, red, glow)


func _draw_rubik(c: CanvasItem, center: Vector2, radius: float, spin: float, k: float) -> void:
	# Kubus 3x3 rangka dalam proyeksi miring, berputar pelan.
	var a := 0.35 + 0.4 * k
	var col := Color(0.75, 0.85, 1.0, a)
	var ax := Vector2(cos(spin), sin(spin) * 0.5) * radius
	var ay := Vector2(cos(spin + TAU / 3.0), sin(spin + TAU / 3.0) * 0.5) * radius
	var az := Vector2(0.0, -radius * 0.9)
	# 4 garis rusuk utama per sumbu untuk kisi 3x3 (cukup untuk kesan kubus).
	for i in 4:
		var f := lerpf(-1.0, 1.0, float(i) / 3.0)
		# bidang depan: garis sejajar ax & ay
		c.draw_line(center + ax * -1.0 + ay * f + az, center + ax * 1.0 + ay * f + az, col, 1.0)
		c.draw_line(center + ay * -1.0 + ax * f + az, center + ay * 1.0 + ax * f + az, col, 1.0)
		# rusuk kedalaman
		c.draw_line(center + ax * f + ay * -1.0 - az, center + ax * f + ay * -1.0 + az, Color(col, a * 0.6), 1.0)
	# Simpul bercahaya di 8 sudut.
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var corner: Vector2 = center + ax * float(sx) + ay * float(sy) + az * float(sz)
				c.draw_circle(corner, 1.6, Color(1.0, 0.9, 0.7, a))


func _draw_hand(c: CanvasItem, at: Vector2, rot: float, k: float, red: Color, glow: Color) -> void:
	# Telapak + 5 jari melengkung ke pusat (digayakan, bukan realistis). Jari
	# "belum tergenggam": ujungnya berhenti sebelum menutup.
	var scale := lerpf(26.0, 40.0, k)
	var close := k   # 0 terbuka, 1 menggenggam (dibatasi 0.85 di pemanggil)
	# Telapak.
	var palm := at
	c.draw_circle(palm, scale * 0.55, glow)
	c.draw_circle(palm, scale * 0.42, red)
	# 5 jari.
	for i in 5:
		var spread := lerpf(-0.9, 0.9, float(i) / 4.0)
		var base_ang := rot + spread
		var len_f := scale * (1.5 if i == 2 else (1.2 if i == 1 or i == 3 else 0.9))
		var curl := lerpf(0.1, 1.1, close)
		var p0 := palm + Vector2.from_angle(base_ang) * scale * 0.4
		var p1 := p0 + Vector2.from_angle(base_ang) * len_f * 0.6
		var p2 := p1 + Vector2.from_angle(base_ang + curl) * len_f * 0.5
		c.draw_line(palm, p0, red, scale * 0.16)
		c.draw_line(p0, p1, red, scale * 0.14)
		c.draw_line(p1, p2, red, scale * 0.12)
		c.draw_circle(p2, scale * 0.07, Color(1.0, 0.5, 0.4))
