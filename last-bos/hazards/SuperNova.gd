class_name LastBossNova
extends LastBossHazard
## LASER SUPER NOVA — satu TIANG CAHAYA RAKSASA yang meletus dari lantai arena
## sampai ke langit. Permintaan pemilik: "sangat besar, seperti skill dewa".
##
##   TELEGRAPH  garis tanah menyala SELEBAR tiangnya + energi terhisap ke lantai
##              (belum berbahaya) — ini waktu untuk pindah ke CELAH
##   RISE       tiang TUMBUH dari lantai ke langit, sangat cepat (sudah berbahaya)
##   HOLD       dinding cahaya penuh setinggi arena. Damage BESAR dan MENEMBUS
##              DASH: yang menyelamatkan adalah BERDIRI DI CELAH, bukan menekan
##              dash. Satu tiang = satu kali kena (tidak merantai sampai mati).
##   FADE       menyusut & memudar, tidak berbahaya
##
## Tiang berdiri tegak: `lane_x` = pusatnya di sumbu x dunia, lebarnya
## 2 x NOVA_HALF_WIDTH, tingginya seluruh arena. Jalur diacak oleh
## LastBoss.plan_nova_lanes(), yang menjamin selalu ada celah aman terjangkau.
##
## Visual: shader amora_laser (inti putih + tepi magenta + serat mengalir)
## dipakai TEGAK, ditambah kaki ledakan di lantai & percikan bintang (kode).

enum Step { TELEGRAPH, RISE, HOLD, FADE }

const COLOR_WARN := Color(1.0, 0.45, 0.9)
const COLOR_CORE := Color(1.0, 1.0, 1.0)
const COLOR_EDGE := Color(1.0, 0.35, 0.8)

## Pusat tiang di sumbu x dunia.
var lane_x := 0.0
var half_width := LastBossConfig.NOVA_HALF_WIDTH
var telegraph := LastBossConfig.NOVA_TELEGRAPH

var step := Step.TELEGRAPH
var _t := 0.0
var _hit_done := false
var _roared := false
var _tore := false
## Tiang gelombang TERAKHIR? Hanya tiang ini yang mengembalikan warna layar saat
## meletus, supaya gelombang berikutnya tetap merobek layar hitam-putih.
var last_wave := true
var _seed := 0.0
## Tinggi tiang sekarang sebagai bagian dari tinggi arena (0..1).
var _grow := 0.0
var _beam: ColorRect = null
var _sparks: Array[Dictionary] = []


static func make(x: float, warn_time := LastBossConfig.NOVA_TELEGRAPH, seed_value := 0) -> LastBossNova:
	var n := LastBossNova.new()
	n.lane_x = x
	n.telegraph = warn_time
	n._seed = float(absi(seed_value) % 97) * 0.41
	return n


func _ready() -> void:
	z_index = 16
	position = Vector2.ZERO
	# Sinar ber-shader dipakai TEGAK: dibuat memanjang ke +x lalu diputar 90°,
	# jadi pangkalnya di LANTAI dan ujungnya ke langit.
	var h := ArenaConfig.ARENA_SIZE.y
	_beam = LastBossShade.laser(h, half_width * 2.2, 2)
	LastBossShade.set_param(_beam, "width", (half_width * 2.0) / (half_width * 2.2))
	LastBossShade.set_param(_beam, "seed", _seed)
	LastBossShade.set_param(_beam, "core_ratio", 0.32)
	# Intensitas sengaja sedang: arena ini ber-glow HDR, dan nilai tinggi membuat
	# pancarannya membanjiri seluruh layar sampai CELAH AMAN tidak terlihat lagi.
	LastBossShade.set_param(_beam, "intensity", 1.15)
	LastBossShade.set_param(_beam, "charge", 0.0)
	LastBossShade.set_param(_beam, "flow_speed", 4.5)
	_beam.rotation = -PI * 0.5   # memanjang ke ATAS dari pangkalnya
	_beam.visible = false
	add_child(_beam)
	LastBossShade.place_laser(_beam, Vector2(lane_x, h))


## Tiang sedang berbahaya? (RISE sudah menyala, HOLD penuh)
func is_dangerous() -> bool:
	return step == Step.RISE or step == Step.HOLD


## Tiang sudah penuh setinggi arena?
func is_full() -> bool:
	return step == Step.HOLD


## Apakah titik `p` (jari-jari `r`) berada DI DALAM jalur tiang ini?
## Hanya sumbu x yang dihitung: tiang setinggi seluruh arena.
func covers(p: Vector2, r := 0.0) -> bool:
	return absf(p.x - lane_x) <= half_width + r


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


func _tick(dt: float) -> void:
	_t += dt
	match step:
		Step.TELEGRAPH:
			if _t >= telegraph:
				_enter(Step.RISE)
				_erupt()
		Step.RISE:
			_grow = clampf(_t / maxf(LastBossConfig.NOVA_RISE, 0.01), 0.0, 1.0)
			_try_hit()
			if _t >= LastBossConfig.NOVA_RISE:
				_grow = 1.0
				_enter(Step.HOLD)
		Step.HOLD:
			_grow = 1.0
			_try_hit()
			if _t >= LastBossConfig.NOVA_HOLD:
				_enter(Step.FADE)
		Step.FADE:
			_grow = 1.0 - clampf(_t / maxf(LastBossConfig.NOVA_FADE, 0.01), 0.0, 1.0)
			if _t >= LastBossConfig.NOVA_FADE:
				fizzle(0.01)
	_update_beam()
	_push_tear()


## Seberapa terbuka SOBEKAN hitam-putih di lajur ini (0..1).
## Retakan mulai NOVA_TEAR_TIME detik sebelum meletus, terbuka penuh tepat saat
## tiang naik, tetap terbuka selama tiang berdiri, lalu menutup saat memudar.
func tear_open() -> float:
	match step:
		Step.TELEGRAPH:
			var tear := minf(LastBossConfig.NOVA_TEAR_TIME, telegraph * 0.9)
			return clampf((_t - (telegraph - tear)) / maxf(tear, 0.01), 0.0, 1.0)
		Step.RISE, Step.HOLD:
			return 1.0
		Step.FADE:
			return maxf(_grow, 0.0)
	return 0.0


## Laporkan sobekan ke efek layar (tiap frame, seperti lensa lubang hitam).
func _push_tear() -> void:
	var o := tear_open()
	if o <= 0.0 or _gone:
		return
	var la := last_arena()
	if la == null:
		return
	if not _tore:
		_tore = true
		la.shake_screen(3.0, LastBossConfig.NOVA_TEAR_TIME)
		var s := sfx()
		if s != null:
			s.tick()
	# Posisi LAYAR lajur ini dihitung dari transform kanvas tiang sendiri
	# (kamera + layer + induk), jadi sobekan pasti tepat di atas tiangnya.
	var xf := get_global_transform_with_canvas()
	var hw := half_width * LastBossConfig.NOVA_TEAR_WIDTH
	var c := xf * Vector2(lane_x, 0.0)
	var e := xf * Vector2(lane_x + hw, 0.0)
	la.tear_screen(c.x, absf(e.x - c.x), o, _seed * 13.0 + 1.0, get_instance_id())


## Perbarui tampilan sinar ber-shader mengikuti tahap & tinggi tiang.
func _update_beam() -> void:
	if _beam == null or not is_instance_valid(_beam):
		return
	var h := ArenaConfig.ARENA_SIZE.y
	if step == Step.TELEGRAPH:
		_beam.visible = false
		return
	_beam.visible = true
	# `beam_length` dipakai shader untuk serat energi; panjang tampaknya diatur
	# lewat skala supaya tiang terlihat tumbuh dari lantai.
	_beam.scale = Vector2(maxf(_grow, 0.001), 1.0)
	LastBossShade.set_param(_beam, "beam_length", h * maxf(_grow, 0.001))
	LastBossShade.set_param(_beam, "charge", 1.0 if step != Step.FADE else maxf(_grow, 0.0))
	LastBossShade.place_laser(_beam, Vector2(lane_x, h))


func _erupt() -> void:
	if _roared:
		return
	_roared = true
	var la := last_arena()
	if la != null:
		la.shake_screen(10.0, 0.6)
		# Aba-aba gelombang TERAKHIR selesai: tiang NAIK -> layar kembali BERWARNA.
		# Gelombang sebelumnya membiarkan layar tetap hitam-putih (hanya lajurnya
		# yang tersobek), supaya tanda & sobekan gelombang berikutnya tetap terlihat.
		if last_wave:
			la.set_gray(0.0, 1.0 / maxf(LastBossConfig.NOVA_GRAY_OUT, 0.05))
	var s := sfx()
	if s != null:
		s.ult()
	# Percikan bintang di sepanjang tiang.
	_sparks.clear()
	var h := ArenaConfig.ARENA_SIZE.y
	for i in 10:
		_sparks.append({
			"y": randf_range(0.0, h),
			"x": randf_range(-half_width, half_width),
			"rot": randf() * TAU,
			"scale": randf_range(0.8, 1.9),
		})
	var layer := fx_layer()
	if layer != null:
		ArenaFx.spawn(layer, ArenaFx.Kind.BOOM, Vector2(lane_x, h), Vector2.UP, 2.2, 0.0,
			Color(1.0, 0.6, 1.0))
		ArenaFx.ring(layer, Vector2(lane_x, h), half_width * 1.6, Color(1.0, 0.7, 1.0), 0.55)


## Satu tiang = satu kali kena. Damage MENEMBUS DASH: celah yang menyelamatkan.
func _try_hit() -> void:
	if _hit_done:
		return
	var pl := player()
	if pl == null:
		return
	if not covers(pl.center(), pl.radius):
		return
	_hit_done = true
	var dir := Vector2.RIGHT if pl.center().x >= lane_x else Vector2.LEFT
	var la := last_arena()
	if la != null:
		la.on_enemy_piercing_hit(boss, LastBossConfig.NOVA_DAMAGE, dir, LastBossConfig.NOVA_KNOCKBACK)
	var layer := fx_layer()
	if layer != null:
		ArenaFx.spawn(layer, ArenaFx.Kind.HURT, pl.center(), dir, 1.6)


# ------------------------------------------------------------------ gambar

func _draw() -> void:
	var size := ArenaConfig.ARENA_SIZE
	match step:
		Step.TELEGRAPH:
			_draw_warning(size)
		Step.RISE, Step.HOLD:
			_draw_foot(size, 1.0)
			_draw_sparks(size, 1.0)
		Step.FADE:
			_draw_foot(size, _grow)
			_draw_sparks(size, _grow)


## TANDA: pita selebar tiang + garis lantai menyala + energi terhisap ke lantai.
## Sengaja selebar lasernya supaya pemain tahu PERSIS di mana celahnya.
func _draw_warning(size: Vector2) -> void:
	var t := clampf(_t / maxf(telegraph, 0.01), 0.0, 1.0)
	var a := 0.1 + 0.25 * t
	if t > 0.65 and int(_t * 26.0) % 2 == 0:
		a = 0.55   # kedip = sebentar lagi meletus
	var x0 := lane_x - half_width
	var x1 := lane_x + half_width
	# Pita setinggi arena (lajur yang akan hangus).
	draw_rect(Rect2(Vector2(x0, 0.0), Vector2(half_width * 2.0, size.y)), Color(COLOR_WARN, a * 0.22))
	# Tepi lajur = batas celah aman, dibuat jelas.
	draw_line(Vector2(x0, 0.0), Vector2(x0, size.y), Color(COLOR_WARN, a + 0.25), 1.5)
	draw_line(Vector2(x1, 0.0), Vector2(x1, size.y), Color(COLOR_WARN, a + 0.25), 1.5)
	# Mulut di lantai: makin terang mendekati letusan.
	var mouth := 5.0 + 12.0 * t
	draw_rect(Rect2(Vector2(x0, size.y - mouth), Vector2(half_width * 2.0, mouth)),
		Color(1.0, 0.75, 1.0, 0.3 + 0.5 * t))
	draw_line(Vector2(x0, size.y), Vector2(x1, size.y), Color(1.0, 0.95, 1.0, 0.8), 2.5)
	# Energi terhisap turun ke lantai.
	for i in 12:
		var f := fposmod(age * 1.5 + float(i) / 12.0, 1.0)
		var px := lane_x + sin(float(i) * 2.3 + age) * half_width * 0.85
		var py := lerpf(0.0, size.y, f)
		var pa := f * 0.8 * (0.4 + 0.6 * t)
		draw_circle(Vector2(px, py), lerpf(1.0, 3.2, f), Color(1.0, 0.7, 1.0, pa))
		draw_line(Vector2(px, py), Vector2(px, py - 14.0 * f), Color(1.0, 0.5, 0.95, pa * 0.5), 1.0)


## Kaki tiang di lantai: ledakan cahaya melebar + bara.
func _draw_foot(size: Vector2, fade: float) -> void:
	var base := Vector2(lane_x, size.y)
	var w := half_width * (1.25 + 0.15 * sin(age * 20.0))
	for i in 3:
		var k := float(i + 1) / 3.0
		draw_circle(base, w * k * fade, Color(1.0, 0.6, 1.0, 0.16 * fade))
	draw_circle(base, half_width * 0.55 * fade, Color(1.0, 0.95, 1.0, 0.5 * fade))
	# Lidah cahaya yang menjalar di lantai ke kiri & kanan.
	for s: float in [-1.0, 1.0]:
		var len_ := half_width * (1.5 + 0.4 * sin(age * 13.0 + s)) * fade
		draw_line(base, base + Vector2(s * len_, -4.0), Color(1.0, 0.7, 1.0, 0.35 * fade), 3.0)


## Percikan bintang (✦) di sepanjang tiang — memperkuat rasa "skill dewa".
func _draw_sparks(size: Vector2, fade: float) -> void:
	for sp in _sparks:
		var at := Vector2(lane_x + float(sp["x"]), float(sp["y"]))
		if at.y > size.y * (1.0 - _grow) - 4.0 or _grow >= 1.0:
			var sc := float(sp["scale"]) * (0.6 + 0.4 * fade)
			var rot := float(sp["rot"]) + age * 1.4
			var r := 9.0 * sc
			var r2 := 2.4 * sc
			var pts := PackedVector2Array()
			for k in 4:
				var ang := rot + TAU * float(k) / 4.0
				pts.append(at + Vector2.from_angle(ang) * r)
				pts.append(at + Vector2.from_angle(ang + PI * 0.25) * r2)
			draw_colored_polygon(pts, Color(1.0, 0.8, 1.0, 0.85 * fade))
			draw_circle(at, r2 * 1.2, Color(1.0, 1.0, 1.0, fade))
