extends GBossMove
## KREASI: KURUNGAN. Balok terbang mengelilingi BARA (bukan bos), lalu
## lingkarannya menyempit sambil berputar. Ini "spam ngelilingi lawan" yang
## diminta: paling bikin repot, karena ruang gerak pemain habis.
##
## Solusinya ADA dan diajarkan lewat tandanya:
##   - pusat kurungan menyusul Bara pelan saja -> lari lurus bisa lolos
##   - dash kebal -> boleh menembus jeruji
##   - atau pecahkan baloknya dari dalam (paling untung: semua balok dekat)
##
## Kalau pemain memilih memecah dari dalam, formasi ini jadi kesempatan emas
## untuk membuat bos lumpuh.

enum Step { GATHER, CLOSE, DONE }

var step := Step.GATHER
var _step_time := 0.0
## Pusat kurungan (menyusul Bara pelan).
var _center := Vector2.ZERO
var _spin := 0.0
var _radius := GBossConfig.CAGE_RADIUS_START


func _init() -> void:
	id = &"cage"
	label = "KURUNGAN"
	windup = GBossConfig.CAGE_GATHER


func blocks_needed() -> int:
	return GBossConfig.CAGE_MIN_BLOCKS


## Makin banyak balok, makin rapat kurungannya.
func blocks_wanted() -> int:
	return GBossConfig.CAGE_BLOCKS


## Kurungan paling berguna kalau pemain suka JAGA JARAK (jarang kena serangan
## jarak dekat) dan bos punya banyak balok. Buruk kalau baloknya tinggal sedikit
## (lingkaran bolong = pemain tinggal jalan keluar).
func score(brain: GBossBrain) -> float:
	var ratio := brain.block_ratio()
	if ratio < 0.45:
		return 0.25
	var s := 0.5 + 1.5 * ratio
	# Pemain lincah yang jarang kena: kurungan membatasi ruangnya.
	s *= 1.0 + 0.5 * (1.0 - brain.player_hit_rate())
	# Pemain yang menjauh paling repot kalau dikurung.
	if brain.player_far():
		s *= 1.4
	if brain.player_close():
		s *= 0.7
	if brain.enraged():
		s *= 1.15
	return s


func _on_start() -> void:
	_center = player_pos()
	_radius = GBossConfig.CAGE_RADIUS_START
	for b in live_blocks():
		b.follow_rate = 7.5
		b.max_speed = 320.0
	cue("f1_kurungan_naik")


func _on_tick(dt: float) -> void:
	_step_time += dt
	# Pusat menyusul Bara dengan SANGAT pelan: inilah celah untuk kabur.
	_center = _center.lerp(player_pos(), 1.0 - exp(-GBossConfig.CAGE_FOLLOW * dt))
	_spin += GBossConfig.CAGE_SPIN * dt

	match step:
		Step.GATHER:
			# Balok terbang ke posisi melingkar, belum menyakiti.
			_radius = GBossConfig.CAGE_RADIUS_START
			_place_ring()
			set_hostile(false)
			if _step_time >= GBossConfig.CAGE_GATHER:
				_enter(Step.CLOSE)
				set_hostile(true, GBossConfig.CAGE_DAMAGE, GBossConfig.CAGE_KNOCKBACK,
					GBossConfig.CAGE_TOUCH_COOLDOWN)
				cue("f1_kurungan_tutup")
		Step.CLOSE:
			var t := clampf(_step_time / maxf(GBossConfig.CAGE_TIME, 0.01), 0.0, 1.0)
			# Menyempit, tapi berhenti sebelum benar-benar menutup: pemain yang
			# tetap di tengah terus terkena, bukan langsung mati.
			_radius = lerpf(GBossConfig.CAGE_RADIUS_START, GBossConfig.CAGE_RADIUS_END, ease(t, 0.7))
			_place_ring()
			if t >= 1.0:
				_enter(Step.DONE)
		Step.DONE:
			# Melebar lagi lalu bubar (balok kembali ke kepala).
			_radius = lerpf(GBossConfig.CAGE_RADIUS_END, GBossConfig.CAGE_RADIUS_START, clampf(_step_time / 0.4, 0.0, 1.0))
			_place_ring()
			set_hostile(false)
			if _step_time >= 0.4:
				finish()


func _enter(s: Step) -> void:
	step = s
	_step_time = 0.0


## Sebar balok rata di lingkaran, masing-masing menghadap ke luar.
func _place_ring() -> void:
	var list := live_blocks()
	var n := list.size()
	for i in n:
		var b: GBossBlock = list[i]
		var ang := _spin + TAU * float(i) / float(maxi(n, 1))
		b.target_position = _center + Vector2.from_angle(ang) * _radius
		# Balok dipasang menyinggung lingkaran (seperti jeruji), bukan menghadap keluar.
		b.target_rotation = ang + (0.0 if GBossArt.block_upright(b.block_shape) else PI * 0.5)


func _on_draw(c: CanvasItem) -> void:
	var local := _center - head_pos()
	match step:
		Step.GATHER:
			GBossFx.circle(c, local, GBossConfig.CAGE_RADIUS_START, GBossFx.COLOR_AREA, windup_ratio())
			GBossFx.circle(c, local, GBossConfig.CAGE_RADIUS_END, GBossFx.COLOR_MELEE, windup_ratio() * 0.6)
		Step.CLOSE:
			GBossFx.circle(c, local, _radius, GBossFx.COLOR_AREA, 1.0)
