class_name GBossHud
extends Control
## HUD arena bos, digambar lewat kode (TIDAK ada aset baru). Layout mengikuti
## mockup pemilik:
##
##   atas tengah    : nama bos + bar HP bos berbentuk bilah berduri merah
##   bawah bar bos  : status bos menetap (kreasi aktif / LUMPUH + hitung mundur)
##   tengah bawah   : sorotan sesaat gaya "SUPER MASSIVE ATTACK" (banner arena,
##                    kreasi baru) + petunjuk tutorial kecil di bawahnya
##   kiri bawah     : 2 tabung tegak (HP merah + ikon hati, mana jingga + ikon petir)
##                    lalu ikon medali + skor
##   kanan bawah    : garis hias (lengkung + bintang + 2 titik) di atas 4 slot skill
##                    berbingkai baja, lalu potret Bara dalam cincin bergemata
##
## HUD lama (battle-new/ArenaHud.gd) tetap ada dan tetap dipakai arena untuk
## menyimpan banner/petunjuk/kilau slot, tapi DISEMBUNYIKAN: HUD ini membaca
## datanya lalu menggambar ulang dengan layout baru. battle-new/ tidak diubah.

# ------------------------------------------------------------------ warna

const COLOR_TEXT := Color(0.95, 0.92, 1.0)
const COLOR_OUTLINE := Color(0.02, 0.01, 0.04)
const COLOR_DIM := Color(0.5, 0.5, 0.66)
const COLOR_BOSS_NAME := Color(0.62, 0.63, 0.8)
const COLOR_BOSS_NAME_ENRAGED := Color(1.0, 0.42, 0.32)
const COLOR_DECOR := Color(0.78, 0.78, 0.92, 0.85)

# bar bos
const BOSS_FRAME := Color(0.13, 0.035, 0.035)
const BOSS_EDGE := Color(0.45, 0.13, 0.09)
const BOSS_EMPTY := Color(0.06, 0.02, 0.03)
const BOSS_FILL := Color(0.72, 0.1, 0.05)
const BOSS_FILL_HI := Color(0.98, 0.32, 0.2)
const BOSS_FILL_ENRAGED := Color(0.95, 0.3, 0.05)
const BOSS_TRAIL := Color(1.0, 0.82, 0.6, 0.7)

# tabung HP & mana
const TUBE_FRAME := Color(0.2, 0.1, 0.08)
const TUBE_EMPTY := Color(0.11, 0.06, 0.06)
const HP_FILL := Color(0.78, 0.07, 0.07)
const HP_FILL_HI := Color(1.0, 0.36, 0.3)
const HP_TRAIL := Color(1.0, 0.8, 0.8, 0.55)
const MANA_FILL := Color(0.95, 0.55, 0.08)
const MANA_FILL_HI := Color(1.0, 0.88, 0.4)
const MANA_SEG := Color(0.28, 0.13, 0.05)
const MEDAL := Color(1.0, 0.86, 0.3)

# slot skill
const SLOT_BORDER := Color(0.4, 0.43, 0.6)
const SLOT_BORDER_HI := Color(0.68, 0.72, 0.9)
const SLOT_BG_TOP := Color(0.07, 0.08, 0.19)
const SLOT_BG_BOTTOM := Color(0.15, 0.17, 0.32)

# potret
const RING := Color(0.22, 0.43, 0.63)
const RING_DARK := Color(0.1, 0.17, 0.3)
const RING_HI := Color(0.6, 0.8, 0.98, 0.75)
const GEM := Color(0.55, 0.4, 0.62)
const GEM_HI := Color(0.78, 0.62, 0.84)
const GEM_EDGE := Color(0.88, 0.74, 0.92)
const PORTRAIT_BG := Color(0.1, 0.12, 0.25)
## Potongan wajah Bara dari sprite sheet yang sudah ada (pose diam, kepala).
## Pusatnya digeser ke kanan-bawah wajah, karena hanya sisi kiri-atas lingkaran
## yang kelihatan (sisanya terpotong tepi layar, seperti di mockup).
const PORTRAIT_REGION := Rect2(194.0, 59.0, 132.0, 132.0)

const COLOR_ENEMY_ARROW := Color(1.0, 0.4, 0.35)
const COLOR_ARCHER_ARROW := Color(0.85, 0.5, 1.0)

# ------------------------------------------------------------------ tata letak atas

## Susunan tegak panel bos, dari atas ke bawah. Semua di satu tempat supaya
## kalau salah satu digeser/diubah ukurannya, yang lain tidak ikut tertimpa:
##
##   y=1..4    garis hias tepi atas (_draw_top_frame)
##   y=13      titik tengah nama bos, tinggi huruf 12 -> memakai y 7..19
##   y=25      atas bilah HP; duri & mahkota naik 3.5 px -> mulai y 21.5
##   y=25..31  bilah + isi HP; taring menjulur ~5 px -> sampai y 36
##   y=38      bar hitung mundur lumpuh (hanya saat lumpuh)
##   y=47      titik tengah chip status (kreasi / LUMPUH / merakit)
##
## Nama diberi jarak 6 px dari puncak duri bilah, dan chip 6 px dari ujung taring.

## Titik tengah tulisan nama bos.
const BOSS_NAME_Y := 13.0
## Garis atas bilah HP bos.
const BAR_Y0 := 25.0
## Bar hitung mundur lumpuh (di bawah ujung taring bilah).
const PARALYZE_BAR_Y := 38.0
## Titik tengah chip status.
const STATUS_Y := 47.0

# ------------------------------------------------------------------ teks

## Font teks HUD: font SISTEM yang tebal & rapat (bukan aset baru di proyek).
## Dicoba berurutan; kalau tak satu pun ada (mis. bukan Windows), dipakai font
## bawaan Godot yang ditebalkan lewat FontVariation.
const FONT_HEAVY := ["Impact", "Bahnschrift", "Arial Black"]
const FONT_HINT := ["Bahnschrift", "Segoe UI", "Arial"]

## SOROTAN (tengah-bawah, posisi "SUPER MASSIVE ATTACK" di mockup): tampil
## sebentar saat ada kejadian (banner arena / kreasi bos baru), lalu hilang.
## Pendek = besar, panjang = mengecil dari SIZE_MAX sampai SIZE_MIN.
const CALLOUT_SIZE_MAX := 15
const CALLOUT_SIZE_MIN := 9
## Lebar maksimal sorotan: tidak menyentuh tabung (kiri) maupun potret (kanan).
const CALLOUT_MAX_W := 228.0
## Titik tengah tegak sorotan, sebagai bagian dari tinggi layar (mockup ~0.72).
const CALLOUT_Y := 0.72
## Lama sorotan nama kreasi baru (detik).
const MOVE_CALL_TIME := 1.2
## Lama animasi muncul (membesar lalu kembali ke ukuran normal).
const POP_TIME := 0.14

## STATUS (tepat di bawah bar HP bos, menetap selama keadaannya berlaku):
## kreasi yang sedang dipakai, LUMPUH + hitung mundur, atau merakit ulang.
## Jadi semua info bos berkumpul di satu tempat: atas layar.
const STATUS_SIZE := 8

## PETUNJUK tutorial: baris kecil di bawah sorotan.
const HINT_SIZE_MAX := 8
const HINT_SIZE_MIN := 6

var arena: BattleArena = null
var boss: GBossHead = null

var _hp_shown := 1.0
var _trail := 1.0
var _php_shown := 1.0
var _mana_shown := 1.0
var _last_php := -1
var _hurt := 0.0

## Font sorotan & status (lihat _make_fonts) + kemiringannya, untuk ukur lebar.
var _font_title: Font
var _font_callout: Font
var _font_status: Font
var _font_hint: Font
var _slant_title := 0.0
var _slant_callout := 0.0
var _slant_status := 0.0

## Pelacak sorotan: banner arena terakhir + umurnya (untuk animasi muncul).
var _seen_banner := ""
var _seen_banner_time := 0.0
var _banner_age := 99.0
## Sorotan nama kreasi yang baru dimulai.
var _prev_moves: PackedStringArray = []
var _move_call := ""
var _move_call_left := 0.0
var _move_call_double := false
var _slot_box: StyleBoxFlat
var _slot_inner: StyleBoxFlat
## Potret digambar di node anak supaya filter tekstur (mipmap) tidak ikut
## memengaruhi teks HUD.
var _portrait: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	_make_fonts()

	_slot_box = StyleBoxFlat.new()
	_slot_box.bg_color = SLOT_BG_TOP
	_slot_box.border_color = SLOT_BORDER
	_slot_box.set_border_width_all(1)
	_slot_box.set_corner_radius_all(2)
	_slot_box.anti_aliasing = false

	_slot_inner = StyleBoxFlat.new()
	_slot_inner.bg_color = Color(0, 0, 0, 0)
	_slot_inner.border_color = Color(0.2, 0.22, 0.38)
	_slot_inner.set_border_width_all(1)
	_slot_inner.set_corner_radius_all(1)
	_slot_inner.anti_aliasing = false

	_portrait = Control.new()
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait.texture_filter = ArenaArt.GUNDAM_FILTER
	_portrait.draw.connect(_draw_portrait)
	add_child(_portrait)


func _ready() -> void:
	_hide_old_hud()


func _hud() -> ArenaHud:
	if arena == null or not is_instance_valid(arena):
		return null
	var h: Variant = arena.get("_hud")
	return h as ArenaHud if h is ArenaHud else null


func _player() -> ArenaPlayer:
	var h := _hud()
	if h == null or h.player == null or not is_instance_valid(h.player):
		return null
	return h.player


## HUD lama tetap hidup (arena menulis banner/petunjuk/kilau slot ke sana),
## tapi tidak digambar. Bar bos kecilnya juga dimatikan.
func _hide_old_hud() -> void:
	var h := _hud()
	if h != null:
		h.visible = false
		h.boss = null


func _process(delta: float) -> void:
	_hide_old_hud()
	if boss != null and is_instance_valid(boss):
		var r := boss.hp_ratio()
		_hp_shown = lerpf(_hp_shown, r, 1.0 - exp(-14.0 * delta))
		# Ekor kerusakan menyusul pelan: pemain lihat berapa besar damage barusan.
		_trail = lerpf(_trail, r, 1.0 - exp(-2.2 * delta)) if _trail > r else r
	var p := _player()
	if p != null:
		var hp_ratio := float(p.hp) / float(maxi(p.max_hp, 1))
		_php_shown = lerpf(_php_shown, hp_ratio, 1.0 - exp(-8.0 * delta))
		_mana_shown = lerpf(_mana_shown, p.mana / ArenaConfig.MANA_MAX, 1.0 - exp(-14.0 * delta))
		if _last_php >= 0 and p.hp < _last_php:
			_hurt = 1.0
		_last_php = p.hp
	_hurt = maxf(_hurt - delta * 3.0, 0.0)
	_track_callouts(delta)
	queue_redraw()
	_portrait.queue_redraw()


func _vs() -> Vector2:
	return size if size != Vector2.ZERO else Vector2(320.0, 180.0)


func _draw() -> void:
	var vs := _vs()
	var h := _hud()
	_draw_offscreen(vs)
	_draw_top_frame(vs)
	_draw_boss_bar(vs)
	var p := _player()
	if p != null:
		_draw_tubes(vs, p)
		# Selama minigame drum slot disembunyikan (sama seperti HUD lama).
		if h == null or not h.minigame:
			_draw_slots(vs, p, h)
	_draw_score(vs, h)
	_draw_status(vs)
	_draw_hint(vs, h)
	_draw_callout(vs, h)


# ------------------------------------------------------------------ hiasan atas

## Garis tipis di tepi atas dengan zig-zag kecil di tengah.
func _draw_top_frame(vs: Vector2) -> void:
	var cx := vs.x * 0.5
	var col := Color(0.85, 0.85, 0.95, 0.55)
	draw_line(Vector2(cx - 68.0, 1.0), Vector2(cx - 10.0, 1.0), col, 1.0)
	draw_line(Vector2(cx + 10.0, 1.0), Vector2(cx + 68.0, 1.0), col, 1.0)
	var zz := PackedVector2Array()
	for i in 7:
		zz.append(Vector2(cx - 9.0 + i * 3.0, 1.0 if i % 2 == 0 else 3.5))
	draw_polyline(zz, col, 1.0)


# ------------------------------------------------------------------ bar HP bos

func _draw_boss_bar(vs: Vector2) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if boss.dead and boss.modulate.a < 0.05:
		return
	var cx := vs.x * 0.5
	var enraged := boss.is_enraged()

	# Nama. Font sama dengan teks status/sorotan supaya HUD terasa satu keluarga.
	# Titik tengah nama = BOSS_NAME_Y; bilah mulai di BAR_Y0 dengan jeda jelas.
	# Nama & kata keadaan diambil dari bos kalau dia menyediakannya (fase 2
	# memakai "TIMIRA" + "(NEKAT)"); kalau tidak, pakai fase 1.
	var title := GBossConfig.BOSS_NAME
	var tag := "  (MARAH)"
	if boss.has_method("hud_name"):
		title = String(boss.call("hud_name"))
	if boss.has_method("hud_state_tag"):
		tag = String(boss.call("hud_state_tag"))
	if enraged:
		title += tag
	_draw_text_fx(_font_title, Vector2(cx, BOSS_NAME_Y), title,
		12, _slant_title, COLOR_BOSS_NAME_ENRAGED if enraged else COLOR_BOSS_NAME, 2)

	var w := 110.0
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var y0 := BAR_Y0

	# Duri kecil di atas, menghadap keluar (kiri ke kiri, kanan ke kanan).
	for f: float in [0.05, 0.15]:
		var lx := x0 + w * f
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 1.0, y0 - 0.5), Vector2(lx - 4.0, y0 - 3.5), Vector2(lx + 2.5, y0 - 0.5)]), BOSS_EDGE)
		var rx := x1 - w * f
		draw_colored_polygon(PackedVector2Array([Vector2(rx + 1.0, y0 - 0.5), Vector2(rx + 4.0, y0 - 3.5), Vector2(rx - 2.5, y0 - 0.5)]), BOSS_FRAME.lightened(0.15))
	# Mahkota trapesium di tengah atas.
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 19.0, y0 - 0.5), Vector2(cx - 15.0, y0 - 3.5),
		Vector2(cx + 15.0, y0 - 3.5), Vector2(cx + 19.0, y0 - 0.5)]), Color(0.2, 0.06, 0.05))
	draw_line(Vector2(cx - 15.0, y0 - 3.5), Vector2(cx + 15.0, y0 - 3.5), BOSS_EDGE, 1.0)
	# Taring di bawah (tengah paling besar).
	for f: float in [0.12, 0.29, 0.5, 0.71, 0.88]:
		var tx := x0 + w * f
		var big := 1.5 if f == 0.5 else 1.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx - 3.0 * big, y0 + 5.0), Vector2(tx + 3.0 * big, y0 + 5.0),
			Vector2(tx, y0 + 5.0 + 3.5 * big)]), BOSS_FRAME)
		draw_line(Vector2(tx - 2.0 * big, y0 + 5.5), Vector2(tx, y0 + 5.0 + 3.0 * big), BOSS_EDGE, 1.0)

	# Bilah utama: ujung lancip melengkung ke atas.
	var blade := PackedVector2Array([
		Vector2(x0 - 6.0, y0 - 2.0), Vector2(x0 + 3.0, y0 - 1.0),
		Vector2(x1 - 3.0, y0 - 1.0), Vector2(x1 + 6.0, y0 - 2.0),
		Vector2(x1 - 1.0, y0 + 6.0), Vector2(x0 + 1.0, y0 + 6.0)])
	draw_colored_polygon(blade, BOSS_FRAME)
	var edge := blade.duplicate()
	edge.append(blade[0])
	draw_polyline(edge, BOSS_EDGE, 1.0)

	# Isi
	var inner := Rect2(Vector2(x0 + 1.0, y0 + 0.5), Vector2(w - 2.0, 4.0))
	draw_rect(inner, BOSS_EMPTY)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x * _trail, inner.size.y)), BOSS_TRAIL)
	var fill := BOSS_FILL
	if enraged:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
		fill = BOSS_FILL.lerp(BOSS_FILL_ENRAGED, pulse)
	var fw := inner.size.x * _hp_shown
	draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y)), fill)
	draw_rect(Rect2(inner.position, Vector2(fw, 1.0)), BOSS_FILL_HI)
	draw_rect(Rect2(inner.position + Vector2(0.0, 3.0), Vector2(fw, 1.0)), fill.darkened(0.35))
	# Garis ambang marah, supaya pemain tahu kapan bos berubah.
	var ex := inner.position.x + inner.size.x * GBossConfig.ENRAGE_HP_RATIO
	draw_line(Vector2(ex, y0), Vector2(ex, y0 + 5.0), Color(1, 1, 1, 0.45), 1.0)
	# Permata kecil di tengah bilah.
	draw_colored_polygon(PackedVector2Array([Vector2(cx, y0 - 1.5), Vector2(cx + 1.5, y0 + 0.5), Vector2(cx, y0 + 2.0), Vector2(cx - 1.5, y0 + 0.5)]),
		Color(0.55, 0.2, 0.15))


# ------------------------------------------------------------------ font

func _make_fonts() -> void:
	var heavy := _system_font(FONT_HEAVY, 700, 100)
	var hint := _system_font(FONT_HINT, 400, 100)
	# Kemiringan sedang: pada ukuran 9-15 px kemiringan curam membuat huruf
	# saling bertumpuk dan susah dibaca. Nama bos nyaris tegak (lebih berwibawa).
	_slant_title = 0.08
	_slant_callout = 0.18
	_slant_status = 0.12
	_font_title = _variant(heavy, _slant_title, 2)
	_font_callout = _variant(heavy, _slant_callout, 1)
	_font_status = _variant(heavy, _slant_status, 1)
	var hv := FontVariation.new()
	hv.base_font = hint if hint != null else ThemeDB.fallback_font
	_font_hint = hv


## Font sistem pertama yang benar-benar ada di komputer ini, atau null.
static func _system_font(names: Array, weight: int, stretch: int) -> Font:
	for n: String in names:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray([n])
		sf.font_weight = weight
		sf.font_stretch = stretch
		sf.fallbacks = [ThemeDB.fallback_font]   # huruf yang tak ada -> bawaan
		if sf.get_font_name().to_lower().begins_with(n.to_lower().split(" ")[0]):
			return sf
	return null


## Varian miring. Tanpa font sistem, bawaan Godot ditebalkan supaya tetap berbobot.
static func _variant(base: Font, slant: float, spacing: int) -> FontVariation:
	var fv := FontVariation.new()
	if base != null:
		fv.base_font = base
	else:
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = 0.8
	fv.variation_transform = Transform2D(Vector2(1.0, slant), Vector2(0.0, 1.0), Vector2.ZERO)
	fv.spacing_glyph = spacing
	return fv


# ------------------------------------------------------------------ sorotan / status / petunjuk

## Catat kapan banner arena & kreasi baru muncul, untuk animasi "pop".
func _track_callouts(delta: float) -> void:
	var h := _hud()
	if h != null:
		var bt: float = h.banner_time
		if bt > 0.0 and (h.banner != _seen_banner or bt > _seen_banner_time + 0.05):
			_banner_age = 0.0
		_seen_banner = h.banner
		_seen_banner_time = bt
	_banner_age += delta

	var labels := _move_labels()
	for l in labels:
		if not _prev_moves.has(l):
			_move_call = " + ".join(labels)
			_move_call_double = labels.size() > 1
			_move_call_left = MOVE_CALL_TIME
			break
	_prev_moves = labels
	_move_call_left = maxf(_move_call_left - delta, 0.0)


## Nama kreasi yang sedang berjalan (kosong saat bos lumpuh / mati).
func _move_labels() -> PackedStringArray:
	var out: PackedStringArray = []
	if boss == null or not is_instance_valid(boss) or not boss.is_alive() or boss.is_paralyzed():
		return out
	# Fase 2 tidak memakai `moves` (kreasi balok) tapi skill; dia menyediakan
	# labelnya sendiri.
	if boss.has_method("hud_move_labels"):
		return boss.call("hud_move_labels")
	for m in boss.moves:
		if not m.finished:
			out.append(m.label)
	return out


## SOROTAN: teks besar sesaat di tengah-bawah (gaya "SUPER MASSIVE ATTACK").
## Banner arena didahulukan; kalau tidak ada, nama kreasi bos yang baru mulai.
func _draw_callout(vs: Vector2, h: ArenaHud) -> void:
	var text := ""
	var col := Color(1.0, 0.92, 0.6)
	var alpha := 1.0
	var age := 99.0
	if h != null and h.banner_time > 0.0 and h.banner != "":
		text = h.banner
		alpha = clampf(h.banner_time / 0.3, 0.0, 1.0)
		age = _banner_age
	elif _move_call_left > 0.0 and _move_call != "":
		text = _move_call
		col = Color(1.0, 0.62, 0.4) if _move_call_double else Color(1.0, 0.95, 0.78)
		alpha = clampf(_move_call_left / 0.3, 0.0, 1.0)
		age = MOVE_CALL_TIME - _move_call_left
	if text == "":
		return
	text = text.to_upper()

	var font := _font_callout
	var slant := _slant_callout
	# Sebesar mungkin sampai muat; kalau di ukuran terkecil masih kepanjangan,
	# baru dipecah jadi 2 baris.
	var fs := CALLOUT_SIZE_MAX
	while fs > CALLOUT_SIZE_MIN and _width(font, text, fs, slant) > CALLOUT_MAX_W:
		fs -= 1
	var lines := _wrap(font, text, fs, CALLOUT_MAX_W, slant)

	var cx := vs.x * 0.5
	# Saat minigame drum bagian bawah dipakai jalur not, jadi sorotan naik.
	var minigame := h != null and h.minigame
	var cy := vs.y * (0.43 if minigame else CALLOUT_Y)
	var line_h := fs * 1.05
	var block_h := line_h * lines.size()

	# Muncul: membesar sedikit lalu kembali normal.
	var t := clampf(age / POP_TIME, 0.0, 1.0)
	var pop := 1.0 + 0.22 * (1.0 - t) * (1.0 - t)
	alpha *= clampf(age / 0.06, 0.0, 1.0)
	draw_set_transform(Vector2(cx, cy) * (1.0 - pop), 0.0, Vector2(pop, pop))

	var widest := 0.0
	for ln in lines:
		widest = maxf(widest, _width(font, ln, fs, slant))
	_draw_band(Vector2(cx, cy), widest + fs * 2.2, block_h + fs * 0.5, alpha)
	_draw_flourish(Vector2(cx, cy), widest, fs, col, alpha)
	for i in lines.size():
		var mid_y := cy - block_h * 0.5 + line_h * (i + 0.5)
		_draw_text_fx(font, Vector2(cx, mid_y), lines[i], fs, slant, Color(col, alpha), 3)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## STATUS: "chip" kecil menetap di bawah bar HP bos selama keadaannya berlaku.
## Sengaja ringkas & berlatar supaya terbaca di atas bos tanpa menutupinya.
## Saat sorotan sedang menyebut kreasi yang sama, chip disembunyikan (tidak dobel).
func _draw_status(vs: Vector2) -> void:
	if boss == null or not is_instance_valid(boss) or not boss.is_alive():
		return
	var cx := vs.x * 0.5
	var fs := STATUS_SIZE
	if boss.is_paralyzed():
		# Bar mundur: di bawah taring bilah, selebar bilah, lalu chip di bawahnya.
		var ratio := boss.paralyze_left() / GBossConfig.PARALYZE_TIME
		var bw := 108.0
		var by := PARALYZE_BAR_Y
		draw_rect(Rect2(Vector2(cx - bw * 0.5 - 1.0, by - 1.0), Vector2(bw + 2.0, 4.0)), Color(0.05, 0.03, 0.1, 0.85))
		draw_rect(Rect2(Vector2(cx - bw * 0.5, by), Vector2(bw * ratio, 2.0)), Color(1.0, 0.9, 0.35))
		var blink := int(Time.get_ticks_msec() / 160) % 2 == 0
		var col := Color(1.0, 0.95, 0.4) if blink else Color(1.0, 0.78, 0.3)
		_draw_chip(Vector2(cx, STATUS_Y + 4.0), "LUMPUH %.1f" % boss.paralyze_left(), fs, col, "LUMPUH 10.0")
		return
	var labels := _move_labels()
	if not labels.is_empty():
		if _move_call_left > 0.0:
			return
		var col := Color(1.0, 0.68, 0.48) if labels.size() > 1 else Color(0.92, 0.9, 1.0)
		_draw_chip(Vector2(cx, STATUS_Y), " + ".join(labels).to_upper(), fs, col, "")
	elif boss.phase == GBossHead.Phase.REBUILD:
		_draw_chip(Vector2(cx, STATUS_Y), "MERAKIT ULANG", fs, Color(0.6, 0.88, 1.0), "")


## Kotak kecil berlatar gelap dengan teks status. `measure` (opsional) = teks
## patokan lebar, supaya kotak tidak berdenyut saat angka berubah.
func _draw_chip(c: Vector2, text: String, fs: int, col: Color, measure: String) -> void:
	var w := _width(_font_status, measure if measure != "" else text, fs, _slant_status)
	var hgt := fs + 3.0
	var r := Rect2(Vector2(c.x - w * 0.5 - 5.0, c.y - hgt * 0.5), Vector2(w + 10.0, hgt))
	var sk := 2.5
	var poly := PackedVector2Array([
		Vector2(r.position.x + sk, r.position.y), Vector2(r.end.x + sk, r.position.y),
		Vector2(r.end.x - sk, r.end.y), Vector2(r.position.x - sk, r.end.y)])
	draw_colored_polygon(poly, Color(0.04, 0.02, 0.08, 0.7))
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, Color(col, 0.45), 1.0)
	_draw_text_fx(_font_status, c, text, fs, _slant_status, col, 1)


## PETUNJUK tutorial: baris kecil di bawah sorotan. Mengecil kalau panjang;
## kalau masih tidak muat, dipecah 2 baris. Disembunyikan saat minigame drum.
func _draw_hint(vs: Vector2, h: ArenaHud) -> void:
	if h == null or h.hint == "" or h.minigame:
		return
	var left: float = h.get("_hint_left")
	var ha := 0.85 if left < 0.0 else 0.85 * clampf(left / 0.8, 0.0, 1.0)
	var max_w := CALLOUT_MAX_W + 12.0
	var fs := HINT_SIZE_MAX
	while fs > HINT_SIZE_MIN and _width(_font_hint, h.hint, fs, 0.0) > max_w:
		fs -= 1
	var lines := _wrap(_font_hint, h.hint, fs, max_w, 0.0)
	var top := vs.y * CALLOUT_Y + CALLOUT_SIZE_MAX * 0.5 + 4.0
	for i in lines.size():
		_draw_text_fx(_font_hint, Vector2(vs.x * 0.5, top + fs * (i + 0.5) * 1.1), lines[i], fs, 0.0,
			Color(0.75, 0.9, 1.0, ha), 2)


## Pita gelap di belakang sorotan: pudar di kedua ujung, sisinya miring
## mengikuti kemiringan huruf.
func _draw_band(c: Vector2, w: float, hgt: float, alpha: float) -> void:
	var dark := Color(0.03, 0.01, 0.07, 0.55 * alpha)
	var clear := Color(dark, 0.0)
	var half := w * 0.5
	var fade := minf(28.0, half * 0.5)
	var sk := hgt * 0.25
	var top := c.y - hgt * 0.5
	var bot := c.y + hgt * 0.5
	var xs := [c.x - half, c.x - half + fade, c.x + half - fade, c.x + half]
	var cols := [clear, dark, dark, clear]
	for k in 3:
		var x0: float = xs[k]
		var x1: float = xs[k + 1]
		draw_polygon(PackedVector2Array([
			Vector2(x0 + sk, top), Vector2(x1 + sk, top), Vector2(x1 - sk, bot), Vector2(x0 - sk, bot)]),
			PackedColorArray([cols[k], cols[k + 1], cols[k + 1], cols[k]]))


## Garis kecepatan kecil di kiri & kanan teks sorotan.
func _draw_flourish(c: Vector2, text_w: float, fs: int, col: Color, alpha: float) -> void:
	var lc := Color(col, 0.75 * alpha)
	var gap := 4.0
	for side: float in [-1.0, 1.0]:
		var x := c.x + side * (text_w * 0.5 + gap)
		draw_line(Vector2(x, c.y - fs * 0.12), Vector2(x + side * fs * 0.9, c.y - fs * 0.12), lc, 1.0)
		draw_line(Vector2(x + side * 2.0, c.y + fs * 0.16), Vector2(x + side * fs * 0.55, c.y + fs * 0.16),
			Color(lc, lc.a * 0.6), 1.0)


## Teks dengan garis luar tebal + bayangan. `c` = titik tengah teks
## (tengah tegak dihitung dari tinggi huruf kapital, bukan kotak font).
func _draw_text_fx(font: Font, c: Vector2, text: String, fs: int, slant: float, col: Color, outline: int) -> void:
	var w := _width(font, text, fs, slant)
	var base := Vector2(c.x - w * 0.5, c.y + font.get_ascent(fs) * 0.36)
	var shadow := Color(0.0, 0.0, 0.0, 0.5 * col.a)
	draw_string_outline(font, base + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline + 1, shadow)
	draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(COLOR_OUTLINE, col.a))
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Lebar teks + tambahan karena huruf miring melebar ke kanan.
func _width(font: Font, text: String, fs: int, slant: float) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * slant


## Pecah teks per kata supaya tiap baris muat selebar `max_w`.
func _wrap(font: Font, text: String, fs: int, max_w: float, slant: float) -> PackedStringArray:
	if _width(font, text, fs, slant) <= max_w:
		return PackedStringArray([text])
	var out: PackedStringArray = []
	var line := ""
	for word in text.split(" ", false):
		var test := word if line == "" else line + " " + word
		if line == "" or _width(font, test, fs, slant) <= max_w:
			line = test
		else:
			out.append(line)
			line = word
	if line != "":
		out.append(line)
	return out


# ------------------------------------------------------------------ tabung HP & mana

func _draw_tubes(vs: Vector2, p: ArenaPlayer) -> void:
	var icon_y := vs.y - 10.0
	var hp_ratio := float(p.hp) / float(maxi(p.max_hp, 1))
	var low := hp_ratio < 0.3 and int(Time.get_ticks_msec() / 180) % 2 == 0
	_draw_tube(Vector2(13.0, icon_y), hp_ratio, _php_shown,
		HP_FILL.lightened(0.25) if low else HP_FILL, HP_FILL_HI, false, p)
	_draw_tube(Vector2(26.5, icon_y), _mana_shown, -1.0, MANA_FILL, MANA_FILL_HI, true, p)
	_draw_round_icon(Vector2(13.0, icon_y), Color(0.42, 0.03, 0.04), Color(0.7, 0.12, 0.1), 0)
	_draw_round_icon(Vector2(26.5, icon_y), Color(0.38, 0.17, 0.04), Color(0.8, 0.45, 0.1), 1)
	if p.guarding:
		_text(ThemeDB.fallback_font, Vector2(6.0, icon_y - 57.0), "GUARD", Color(0.6, 0.9, 1.0), 7)


## Satu tabung tegak. `trail` < 0 = tanpa ekor kerusakan.
func _draw_tube(icon: Vector2, ratio: float, trail: float, fill: Color, hi: Color, segmented: bool, p: ArenaPlayer) -> void:
	var cx := icon.x
	var bottom := icon.y - 3.0
	var top := icon.y - 46.0
	var hgt := bottom - top
	# Bingkai + tutup lancip
	draw_rect(Rect2(Vector2(cx - 3.0, top), Vector2(6.0, hgt)), TUBE_FRAME)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 2.5, top), Vector2(cx, top - 3.0), Vector2(cx + 2.5, top)]), TUBE_FRAME)
	draw_line(Vector2(cx - 3.0, top), Vector2(cx - 3.0, bottom), Color(0.38, 0.2, 0.16), 1.0)
	var inner := Rect2(Vector2(cx - 2.0, top + 1.0), Vector2(4.0, hgt - 1.0))
	draw_rect(inner, TUBE_EMPTY)
	if trail >= 0.0 and trail > ratio:
		var th := inner.size.y * clampf(trail, 0.0, 1.0)
		draw_rect(Rect2(Vector2(inner.position.x, inner.end.y - th), Vector2(inner.size.x, th)), HP_TRAIL)
	var fh := inner.size.y * clampf(ratio, 0.0, 1.0)
	var fy := inner.end.y - fh
	draw_rect(Rect2(Vector2(inner.position.x, fy), Vector2(inner.size.x, fh)), fill)
	draw_rect(Rect2(Vector2(inner.position.x + 1.0, fy), Vector2(1.0, fh)), hi)
	if fh > 1.0:
		draw_rect(Rect2(Vector2(inner.position.x, fy), Vector2(inner.size.x, 1.0)), hi)
	if segmented:
		# Ruas-ruas seperti mockup.
		for i in range(1, 6):
			var sy := inner.end.y - inner.size.y * float(i) / 6.0
			draw_line(Vector2(inner.position.x, sy), Vector2(inner.end.x, sy), MANA_SEG, 1.0)
		# Takik biaya skill 1 / ultimate di sisi kanan: emas kalau sudah terjangkau.
		for cost: float in [ArenaConfig.SKILL1_MANA, ArenaConfig.ULT_MANA]:
			var ty := inner.end.y - inner.size.y * cost / ArenaConfig.MANA_MAX
			var reached: bool = p.mana >= cost
			draw_line(Vector2(cx + 3.0, ty), Vector2(cx + 5.0, ty), MANA_FILL_HI if reached else COLOR_DIM, 1.0)


## Lingkaran ikon di kaki tabung. kind 0 = hati, 1 = petir.
func _draw_round_icon(c: Vector2, base: Color, glow: Color, kind: int) -> void:
	draw_circle(c, 5.5, Color(0.12, 0.05, 0.05))
	draw_circle(c, 4.6, base)
	draw_circle(c + Vector2(0.0, 0.8), 3.4, glow.darkened(0.25))
	draw_circle(c + Vector2(0.0, 1.2), 2.2, glow)
	draw_arc(c, 5.0, 0.0, TAU, 20, Color(0.45, 0.22, 0.18), 1.0)
	var white := Color(1.0, 0.97, 0.95)
	if kind == 0:
		draw_circle(c + Vector2(-1.15, -0.7), 1.35, white)
		draw_circle(c + Vector2(1.15, -0.7), 1.35, white)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-2.45, -0.3), c + Vector2(2.45, -0.3), c + Vector2(0.0, 2.6)]), white)
	else:
		var bolt := PackedVector2Array([
			Vector2(1.0, -3.2), Vector2(-1.9, 0.5), Vector2(-0.1, 0.5),
			Vector2(-1.0, 3.2), Vector2(1.9, -0.6), Vector2(0.1, -0.6)])
		for i in bolt.size():
			bolt[i] += c
		draw_colored_polygon(bolt, Color(1.0, 0.95, 0.82))


# ------------------------------------------------------------------ skor

func _draw_score(vs: Vector2, h: ArenaHud) -> void:
	var c := Vector2(38.5, vs.y - 10.5)
	# Pita medali
	draw_colored_polygon(PackedVector2Array([c + Vector2(-1.8, 1.0), c + Vector2(-0.2, 1.5), c + Vector2(-1.2, 5.0), c + Vector2(-2.4, 4.0)]), MEDAL.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([c + Vector2(1.8, 1.0), c + Vector2(0.2, 1.5), c + Vector2(1.2, 5.0), c + Vector2(2.4, 4.0)]), MEDAL.darkened(0.15))
	draw_circle(c, 2.6, MEDAL)
	draw_circle(c, 1.5, MEDAL.darkened(0.3))
	draw_circle(c, 0.7, MEDAL.lightened(0.4))
	var score := h.score if h != null else (arena.score if arena != null else 0)
	_text(ThemeDB.fallback_font, Vector2(43.5, c.y - 6.0), "%d" % score, COLOR_TEXT, 10)


# ------------------------------------------------------------------ slot skill

func _draw_slots(vs: Vector2, p: ArenaPlayer, h: ArenaHud) -> void:
	var slots := [
		{"action": ArenaInput.ATTACK, "cd": p.cd_attack, "max": ArenaConfig.ATTACK_INTERVAL, "cost": 0.0, "col": Color(1.0, 0.6, 0.2)},
		{"action": ArenaInput.SKILL1, "cd": p.cd_skill1, "max": ArenaConfig.SKILL1_COOLDOWN, "cost": ArenaConfig.SKILL1_MANA, "col": Color(1.0, 0.45, 0.15)},
		{"action": ArenaInput.ULT, "cd": p.cd_ult, "max": ArenaConfig.ULT_COOLDOWN, "cost": ArenaConfig.ULT_MANA, "col": Color(1.0, 0.85, 0.3)},
		{"action": ArenaInput.DASH, "cd": p.cd_dash, "max": ArenaConfig.DASH_COOLDOWN, "cost": 0.0, "col": Color(0.55, 0.85, 1.0)},
	]
	var box := 14.5
	var gap := 3.5
	var sx := vs.x - 107.0
	var sy := vs.y - 19.0
	_draw_slot_decor(vs, sx, sy)

	var flash: Array = h.get("_flash") if h != null else [0.0, 0.0, 0.0, 0.0]
	var deny: Array = h.get("_deny") if h != null else [0.0, 0.0, 0.0, 0.0]
	for i in slots.size():
		var s: Dictionary = slots[i]
		var shake := Vector2(randf_range(-1.0, 1.0), 0.0) * 2.0 * float(deny[i])
		var pos := Vector2(sx + i * (box + gap), sy) + shake
		var r := Rect2(pos, Vector2(box, box))
		var cd: float = s["cd"]
		var cd_max: float = s["max"]
		var cost: float = s["cost"]
		var col: Color = s["col"]
		var ready: bool = cd <= 0.0 and p.mana >= cost

		# Bingkai baja + dalam biru tua bergradasi
		_slot_box.border_color = SLOT_BORDER_HI if ready else SLOT_BORDER
		draw_style_box(_slot_box, r)
		var inner := r.grow(-2.0)
		draw_rect(Rect2(inner.position + Vector2(0.0, inner.size.y * 0.5), Vector2(inner.size.x, inner.size.y * 0.5)), SLOT_BG_BOTTOM)
		draw_style_box(_slot_inner, r.grow(-1.5))
		draw_line(r.position + Vector2(2.0, 1.0), r.position + Vector2(box - 2.0, 1.0), Color(0.75, 0.8, 1.0, 0.5), 1.0)
		draw_line(r.position + Vector2(2.0, box - 1.0), r.position + Vector2(box - 2.0, box - 1.0), Color(0.55, 0.62, 0.85, 0.45), 1.0)

		var icon_c := pos + Vector2(box * 0.5, box * 0.5 - 1.5)
		_draw_slot_icon(i, icon_c, col if ready else COLOR_DIM)

		if cd > 0.0 and cd_max > 0.0:
			var frac := clampf(cd / cd_max, 0.0, 1.0)
			_draw_pie(pos + Vector2(box, box) * 0.5, box * 0.5 - 2.0, frac, Color(0.0, 0.0, 0.0, 0.6))
			if cd > 0.95:
				_text_center(ThemeDB.fallback_font, pos + Vector2(box * 0.5, 2.0), "%d" % ceili(cd), COLOR_TEXT, 8)
		elif p.mana < cost:
			draw_rect(inner, Color(0.05, 0.1, 0.35, 0.55))
		if float(flash[i]) > 0.0:
			draw_rect(r.grow(0.5), Color(1, 1, 1, float(flash[i]) * 0.8), false, 1.0)
		if float(deny[i]) > 0.0:
			draw_rect(r, Color(1, 0.2, 0.2, float(deny[i]) * 0.35))
		# Nama tombol (mengikuti setting pemain), kecil di dasar slot.
		var key := ArenaHud._short_key(ArenaInput.slot_text(s["action"], 0))
		_text_center(ThemeDB.fallback_font, pos + Vector2(box * 0.5, box - 7.5), key, Color(0.85, 0.87, 1.0, 0.9), 5)


## Garis hias di atas slot: lengkung dari bawah, bintang, dua titik, garis lurus.
func _draw_slot_decor(vs: Vector2, sx: float, sy: float) -> void:
	var col := COLOR_DECOR
	var arc_c := Vector2(sx + 5.0, sy + 3.5)
	var r := 9.0
	var line_y := arc_c.y - r
	draw_line(Vector2(arc_c.x - r, vs.y), Vector2(arc_c.x - r, arc_c.y), col, 1.0)
	draw_arc(arc_c, r, PI, PI * 1.5, 10, col, 1.0)
	draw_line(Vector2(arc_c.x, line_y), Vector2(sx + 7.5, line_y), col, 1.0)
	# Lengkung luar pendek + garis kecil di sebelah dalam
	draw_arc(arc_c, r + 3.0, PI * 0.98, PI * 1.28, 6, col, 1.0)
	draw_line(Vector2(sx - 1.5, sy + 4.0), Vector2(sx - 1.5, sy + 11.0), col, 1.0)
	# Bintang 4 sudut
	var st := Vector2(sx + 11.0, line_y)
	draw_colored_polygon(PackedVector2Array([
		st + Vector2(0, -3.0), st + Vector2(0.8, -0.8), st + Vector2(3.0, 0), st + Vector2(0.8, 0.8),
		st + Vector2(0, 3.0), st + Vector2(-0.8, 0.8), st + Vector2(-3.0, 0), st + Vector2(-0.8, -0.8)]), col)
	draw_circle(Vector2(sx + 16.0, line_y), 1.1, col)
	draw_circle(Vector2(sx + 19.5, line_y), 1.1, col)
	draw_line(Vector2(sx + 24.0, line_y), Vector2(sx + 63.0, line_y), col, 1.0)


func _draw_slot_icon(i: int, c: Vector2, col: Color) -> void:
	match i:
		0:   # serang: bola api kecil
			draw_circle(c, 2.5, col)
			draw_line(c + Vector2(-5, 0), c + Vector2(-2.5, 0), col, 1.0)
		1:   # tendang: busur api
			draw_arc(c, 3.5, -2.2, 0.6, 10, col, 1.5)
			draw_line(c, c + Vector2(3.5, -2), col, 1.0)
		2:   # ultimate: dua not drum
			draw_circle(c + Vector2(-2, -1.5), 1.8, col)
			draw_circle(c + Vector2(2, 1.5), 1.8, col)
			draw_arc(c, 4.5, 0.0, TAU, 16, Color(col.r, col.g, col.b, 0.5), 1.0)
		3:   # dash: panah
			draw_line(c + Vector2(-4, 0), c + Vector2(4, 0), col, 1.0)
			draw_line(c + Vector2(4, 0), c + Vector2(1.5, -2.5), col, 1.0)
			draw_line(c + Vector2(4, 0), c + Vector2(1.5, 2.5), col, 1.0)
			draw_line(c + Vector2(-4, -2.5), c + Vector2(-1.5, -2.5), Color(col.r, col.g, col.b, 0.5), 1.0)
			draw_line(c + Vector2(-4, 2.5), c + Vector2(-1.5, 2.5), Color(col.r, col.g, col.b, 0.5), 1.0)


## Juring gelap untuk cooldown: `frac` 1.0 = penuh, 0.0 = kosong.
func _draw_pie(c: Vector2, r: float, frac: float, col: Color) -> void:
	if frac <= 0.0:
		return
	var pts := PackedVector2Array([c])
	var steps := maxi(int(24 * frac), 2)
	var start := -PI * 0.5
	for k in steps + 1:
		var a := start + TAU * frac * float(k) / float(steps)
		pts.append(c + Vector2.from_angle(a) * r)
	draw_colored_polygon(pts, col)


# ------------------------------------------------------------------ potret Bara

## Digambar di node `_portrait` (lihat _init). Wajah Bara diambil dari sprite
## sheet yang sudah ada, dipotong bundar lewat polygon ber-UV.
func _draw_portrait() -> void:
	var vs := _vs()
	var c := Vector2(vs.x - 9.5, vs.y - 9.0)
	var cv := _portrait
	# Cincin
	cv.draw_circle(c, 25.5, RING_DARK)
	cv.draw_arc(c, 22.6, 0.0, TAU, 48, RING, 4.2)
	# Guratan miring di cincin
	for k in 7:
		var a := PI * 0.95 + k * 0.23
		cv.draw_line(c + Vector2.from_angle(a) * 20.8, c + Vector2.from_angle(a + 0.12) * 24.6, RING.lightened(0.18), 1.0)
	cv.draw_arc(c, 24.8, PI * 1.05, PI * 1.6, 16, RING_HI, 1.0)
	cv.draw_arc(c, 20.4, 0.0, TAU, 48, Color(0.06, 0.1, 0.2), 1.0)

	# Foto
	var r := 20.0
	cv.draw_circle(c, r, PORTRAIT_BG)
	var tex: Texture2D = ArenaArt.GUNDAM_SHEET
	var ts := Vector2(tex.get_size())
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var reg := PORTRAIT_REGION
	for k in 40:
		var d := Vector2.from_angle(TAU * k / 40.0)
		pts.append(c + d * r)
		uvs.append((reg.get_center() + d * reg.size.x * 0.5) / ts)
	var tint := Color(1.0, 1.0 - 0.6 * _hurt, 1.0 - 0.6 * _hurt)
	cv.draw_polygon(pts, PackedColorArray([tint]), uvs, tex)
	cv.draw_arc(c, r, 0.0, TAU, 48, Color(0.35, 0.6, 0.85, 0.8), 1.0)

	# Permata segi enam: atas & kiri
	for a: float in [-1.43, PI]:
		_gem(cv, c + Vector2.from_angle(a) * 22.6, 4.0)


func _gem(cv: Control, at: Vector2, s: float) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in 6:
		var d := Vector2.from_angle(PI / 6.0 + TAU * k / 6.0)
		outer.append(at + d * s)
		inner.append(at + d * s * 0.55)
	cv.draw_colored_polygon(outer, GEM)
	cv.draw_colored_polygon(inner, GEM_HI)
	var edge := outer.duplicate()
	edge.append(outer[0])
	cv.draw_polyline(edge, GEM_EDGE, 1.0)


# ------------------------------------------------------------------ musuh di luar layar

func _draw_offscreen(vs: Vector2) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var cam: Camera2D = arena.camera()
	if cam == null:
		return
	var view_center: Vector2 = cam.get_screen_center_position()
	var half := vs * 0.5
	var margin := 8.0
	for e: ArenaEnemy in arena.living_enemies():
		var rel: Vector2 = e.center() - view_center
		if absf(rel.x) < half.x - 4.0 and absf(rel.y) < half.y - 4.0:
			continue
		var dir := rel.normalized()
		var t := minf((half.x - margin) / maxf(absf(dir.x), 0.001), (half.y - margin) / maxf(absf(dir.y), 0.001))
		var p := half + dir * t
		var col := COLOR_ARCHER_ARROW if e.kind == ArenaEnemy.Kind.ARCHER else COLOR_ENEMY_ARROW
		if e.kind == ArenaEnemy.Kind.HEALER:
			col = ArenaEnemy.COLOR_HEAL
		elif e.kind == ArenaEnemy.Kind.MBAH:
			col = ArenaEnemy.COLOR_WINDUP_MBAH
		if e.state == ArenaEnemy.State.WINDUP:
			col = Color(1.0, 1.0, 0.5) if int(Time.get_ticks_msec() / 90) % 2 == 0 else col
		var sz := 4.0 if not e.is_boss else 6.0
		var tip := p + dir * sz
		var side := dir.orthogonal() * sz * 0.7
		draw_colored_polygon(PackedVector2Array([tip, p - dir * 2.0 + side, p - dir * 2.0 - side]), col)


# ------------------------------------------------------------------ teks

func _text(font: Font, at: Vector2, text: String, color: Color, font_size: int) -> void:
	var p := at + Vector2(0.0, font_size)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(font, p + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(COLOR_OUTLINE, color.a))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_center(font: Font, at: Vector2, text: String, color: Color, font_size: int) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(font, at - Vector2(w * 0.5, 0.0), text, color, font_size)
