class_name LastBossPlanet
extends LastBossHazard
## AURA KIAMAT — serangan pamungkas Amora, dipakai SEKALI saat masuk MARAH.
## (Dulu "planet batu jatuh" memakai sprite asteroid; pemilik minta diganti
## AURA YANG MELEDAK. Nama class dipertahankan supaya tes & kode lain tetap
## jalan.)
##
##   AIM    tanda bahaya raksasa MENGIKUTI Bara (titik ledakan belum pasti)
##   LOCK   titik TERKUNCI & berdenyut makin cepat; gelang hitung mundur
##          menyempit ke tepi zona mematikan — ini waktu untuk kabur
##   CHARGE energi berkumpul: cahaya menghisap ke dalam, tanda makin terang
##   BLAST  AURA MELEDAK: inti putih pecah + cincin kejut memuai + plasma
##          berputar. Di dalam KILL_RADIUS = damage mematikan yang MENEMBUS
##          DASH dan GUARD (yang menyelamatkan adalah JARAK); di luar itu
##          sampai BLAST_RADIUS = sakit + terlempar jauh
##   SETTLE bara api sisa memudar
##
## Semua visual dari shader/kode: aura_blast.gdshader (ledakan) dan
## danger_zone.gdshader (tanda). Tidak ada gambar.

enum Step { AIM, LOCK, CHARGE, BLAST, WAVES, SETTLE }

var step := Step.AIM
var target := Vector2.ZERO

var _t := 0.0
var _spin := 0.0
var _hit_done := false
var _rumbled := false
var _seed := 0.0
## GELOMBANG SUSULAN: cincin kejut yang memuai keluar setelah ledakan inti.
## Supaya pemain tidak bisa berhenti tepat di tepi zona lalu santai.
var _wave_index := 0
## Radius cincin yang sedang menyapu (-1 = sedang jeda antar gelombang).
var _wave_r := -1.0
## Gelombang sekarang sudah mengenai Bara?
var _wave_hit := false

## Tanda bahaya (zona mematikan + zona luar) dan cakram ledakan.
var _zone: ColorRect = null
var _zone_outer: ColorRect = null
var _blast: ColorRect = null


static func make(at: Vector2, set_index := 0) -> LastBossPlanet:
	var p := LastBossPlanet.new()
	p.target = at
	p.position = at
	p._seed = float(absi(set_index) % 97) * 0.37
	return p


func _ready() -> void:
	z_index = 40
	# Zona luar (sakit + terlempar) lebih redup, di bawah zona mematikan.
	_zone_outer = LastBossShade.zone_circle(LastBossConfig.PLANET_BLAST_RADIUS,
		Color(1.0, 0.45, 0.25), 0)
	LastBossShade.set_param(_zone_outer, "intensity", 0.55)
	add_child(_zone_outer)
	_zone = LastBossShade.zone_circle(LastBossConfig.PLANET_KILL_RADIUS,
		Color(1.0, 0.2, 0.22), 1)
	LastBossShade.set_param(_zone, "intensity", 1.5)
	add_child(_zone)
	# Cakram ledakan: sebesar zona luar, disembunyikan sampai BLAST.
	_blast = LastBossShade.aura_blast(LastBossConfig.PLANET_BLAST_RADIUS, _seed, 41)
	LastBossShade.set_param(_blast, "kill_ratio",
		LastBossConfig.PLANET_KILL_RADIUS / maxf(LastBossConfig.PLANET_BLAST_RADIUS, 0.001))
	_blast.visible = false
	add_child(_blast)


## Titik ledakan sudah pasti (dipakai HUD/tes).
func is_locked() -> bool:
	return step != Step.AIM


func has_blasted() -> bool:
	return step == Step.BLAST or step == Step.WAVES or step == Step.SETTLE


## Berapa gelombang susulan yang sudah menyapu (tes).
func waves_done() -> int:
	return _wave_index


## Radius cincin susulan yang sedang menyapu (-1 = tidak ada).
func wave_radius() -> float:
	return _wave_r


func _enter(s: Step) -> void:
	step = s
	_t = 0.0


## Lama tahap CHARGE (energi berkumpul tepat sebelum meledak).
func charge_time() -> float:
	return LastBossConfig.PLANET_FALL


func _tick(dt: float) -> void:
	_t += dt
	_spin += dt * 1.6
	match step:
		Step.AIM:
			# Titik ledakan masih mengikuti Bara: berdiri diam = dibidik tepat.
			var pl := player()
			if pl != null:
				target = target.lerp(pl.center(), clampf(6.0 * dt, 0.0, 1.0))
			position = target
			_set_charge(0.0)
			if _t >= LastBossConfig.PLANET_AIM:
				_enter(Step.LOCK)
				var s := sfx()
				if s != null:
					s.tick()
		Step.LOCK:
			# Tanda berdenyut makin cepat; gelang hitung mundur menyempit.
			_set_charge(clampf(_t / maxf(LastBossConfig.PLANET_LOCK, 0.01), 0.0, 1.0) * 0.75)
			if _t >= LastBossConfig.PLANET_LOCK:
				_enter(Step.CHARGE)
				var s2 := sfx()
				if s2 != null:
					s2.ult()
		Step.CHARGE:
			var k := clampf(_t / maxf(charge_time(), 0.01), 0.0, 1.0)
			_set_charge(0.75 + 0.25 * k)
			if not _rumbled and k > 0.45:
				_rumbled = true
				var la := last_arena()
				if la != null:
					la.shake_screen(5.0, 0.35)
			if _t >= charge_time():
				_enter(Step.BLAST)
				_explode()
		Step.BLAST:
			var kb := clampf(_t / 0.55, 0.0, 1.0)
			LastBossShade.set_param(_blast, "progress", kb)
			if _t >= 0.55:
				if _blast != null:
					_blast.visible = false
				if LastBossConfig.PLANET_WAVES > 0:
					_enter(Step.WAVES)
					_wave_r = -1.0
				else:
					_enter(Step.SETTLE)
		Step.WAVES:
			_tick_waves()
		Step.SETTLE:
			if _t >= LastBossConfig.PLANET_AFTER:
				fizzle(0.3)


## Perbarui kekuatan tanda bahaya (0 = baru muncul, 1 = tepat sebelum meledak).
func _set_charge(c: float) -> void:
	LastBossShade.set_param(_zone, "charge", c)
	LastBossShade.set_param(_zone_outer, "charge", c * 0.8)


## GELOMBANG SUSULAN: tiap gelombang menunggu PLANET_WAVE_GAP, lalu satu cincin
## menyapu dari zona mati ke tepi zona luar selama PLANET_WAVE_SWEEP. Cincin
## TIDAK mematikan (damage tepi) dan bisa dilewati dengan dash — tujuannya
## memaksa pemain TERUS menjauh, bukan membunuh yang sudah selamat.
func _tick_waves() -> void:
	var gap := LastBossConfig.PLANET_WAVE_GAP
	var sweep := LastBossConfig.PLANET_WAVE_SWEEP
	var cycle := gap + sweep
	var local := _t - float(_wave_index) * cycle
	if local < gap:
		_wave_r = -1.0
		_wave_hit = false
		return
	var k := clampf((local - gap) / maxf(sweep, 0.01), 0.0, 1.0)
	_wave_r = lerpf(LastBossConfig.PLANET_KILL_RADIUS * 0.4,
		LastBossConfig.PLANET_BLAST_RADIUS, k)
	if not _wave_hit:
		var pl := hittable_player()
		if pl != null:
			var d := pl.center().distance_to(global_position)
			if absf(d - _wave_r) <= LastBossConfig.PLANET_WAVE_THICK + pl.radius:
				_wave_hit = true
				var dir := (pl.center() - global_position).normalized()
				if dir == Vector2.ZERO:
					dir = Vector2.UP
				hit_player(LastBossConfig.PLANET_WAVE_DAMAGE, dir,
					LastBossConfig.PLANET_KNOCKBACK * 0.5)
	if k >= 1.0:
		_wave_index += 1
		_wave_r = -1.0
		_wave_hit = false
		var la := last_arena()
		if la != null:
			la.shake_screen(4.0, 0.2)
		if _wave_index >= LastBossConfig.PLANET_WAVES:
			_enter(Step.SETTLE)


func _explode() -> void:
	if _hit_done:
		return
	_hit_done = true
	# Tanda hilang, ledakan muncul.
	if _zone != null:
		_zone.visible = false
	if _zone_outer != null:
		_zone_outer.visible = false
	if _blast != null:
		_blast.visible = true
		LastBossShade.set_param(_blast, "progress", 0.0)
	var la := last_arena()
	if la != null:
		la.shake_screen(12.0, 0.9)
	var s := sfx()
	if s != null:
		s.ult()

	var pl := player()
	if pl == null:
		return
	var d := pl.center().distance_to(global_position)
	var dir := (pl.center() - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	if d <= LastBossConfig.PLANET_KILL_RADIUS:
		# Zona mematikan: MENEMBUS dash. Yang menyelamatkan adalah JARAK — kalau
		# dash bisa menyelamatkan di pusat ledakan, serangan ini jadi sekadar
		# "tekan dash", bukan "menjauh sejauh mungkin".
		if la != null:
			la.on_enemy_piercing_hit(boss, LastBossConfig.PLANET_KILL_DAMAGE, dir,
				LastBossConfig.PLANET_KNOCKBACK)
	elif d <= LastBossConfig.PLANET_BLAST_RADIUS:
		# Zona luar: sakit + terlempar, tapi dash masih menyelamatkan.
		var target_pl := hittable_player()
		if target_pl != null:
			hit_player(LastBossConfig.PLANET_EDGE_DAMAGE, dir, LastBossConfig.PLANET_KNOCKBACK * 0.7)


# ------------------------------------------------------------------ gambar tambahan

## Shader mengurus zona & ledakan; _draw hanya menambah partikel energi yang
## terhisap ke dalam saat CHARGE, dan bara api sisa saat SETTLE.
func _draw() -> void:
	match step:
		Step.LOCK:
			_draw_inflow(0.5)
		Step.CHARGE:
			_draw_inflow(1.0)
		Step.WAVES:
			_draw_wave()
			_draw_embers()
		Step.SETTLE:
			_draw_embers()


## Cincin kejut susulan: pita terang bergerigi yang memuai keluar.
func _draw_wave() -> void:
	if _wave_r < 0.0:
		return
	var thick := LastBossConfig.PLANET_WAVE_THICK
	var fade := 0.85
	# Pita berbahaya (dalam & luar), dengan tepi bergerigi.
	draw_arc(Vector2.ZERO, _wave_r, 0.0, TAU, 64, Color(1.0, 0.75, 0.45, 0.75 * fade), thick * 0.55)
	draw_arc(Vector2.ZERO, _wave_r, 0.0, TAU, 64, Color(1.0, 0.98, 0.9, 0.9 * fade), thick * 0.2)
	for i in 28:
		var ang := TAU * float(i) / 28.0 + _spin
		var jag := _wave_r + sin(float(i) * 3.1 + age * 18.0) * thick * 0.45
		var p := Vector2.from_angle(ang) * jag
		draw_circle(p, 2.4, Color(1.0, 0.6, 0.3, 0.6 * fade))


## Partikel cahaya terhisap dari tepi zona ke pusat: aba-aba "energi berkumpul".
func _draw_inflow(strength: float) -> void:
	var kill := LastBossConfig.PLANET_KILL_RADIUS
	var outer := LastBossConfig.PLANET_BLAST_RADIUS
	for i in 18:
		var f := fposmod(age * 1.1 + float(i) / 18.0, 1.0)
		var ang := TAU * float(i) / 18.0 + _spin * 0.5
		# f = 1 di tepi luar, 0 di pusat (bergerak ke dalam).
		var r := lerpf(kill * 0.1, outer * 0.95, f)
		var a := (1.0 - f) * 0.8 * strength
		var p := Vector2.from_angle(ang) * r
		draw_circle(p, lerpf(2.6, 0.8, f), Color(1.0, 0.8, 0.55, a))
		# Ekor tipis mengarah ke pusat.
		draw_line(p, p * 0.86, Color(1.0, 0.65, 0.4, a * 0.5), 1.0)


## Bara api sisa yang mengendap & memudar.
func _draw_embers() -> void:
	var fade := 1.0 - clampf(_t / LastBossConfig.PLANET_AFTER, 0.0, 1.0)
	var kill := LastBossConfig.PLANET_KILL_RADIUS
	for i in 14:
		var ang := TAU * float(i) / 14.0 + _spin * 0.25
		var r := kill * (0.35 + 0.6 * fposmod(float(i) * 0.37 + age * 0.1, 1.0))
		var p := Vector2.from_angle(ang) * r
		var tw := 0.5 + 0.5 * sin(age * 7.0 + float(i) * 1.7)
		draw_circle(p, 2.2 * fade, Color(1.0, 0.55, 0.25, 0.5 * fade * tw))
	# Jejak gelap bekas ledakan.
	draw_circle(Vector2.ZERO, kill * 0.85, Color(0.08, 0.04, 0.06, 0.4 * fade))
