extends GBossMove
## KREASI: BUMERANG. Bos melempar beberapa balok satu per satu ke arah Bara.
## Tiap balok terbang lurus, lalu BERBALIK pulang ke kepala — jadi bisa kena
## dua kali (berangkat & pulang). Saat marah, balok yang dilempar lebih banyak.
##
## Ini "tekanan" untuk pemain yang menjaga jarak. Solusinya: bergeser ke
## samping (jalur lurus), dan perhatikan jalur pulang. Balok yang sedang
## terbang tetap bisa dipecah — bumerang yang dipecah tidak pulang.

enum Step { AIM, THROW, WAIT, DONE }

var step := Step.AIM
var _step_time := 0.0
var _thrown := 0
var _gap := 0.0
var _count := GBossConfig.THROW_BLOCKS
## Arah lempar per balok (sedikit menyebar).
var _spread := 0.0


func _init() -> void:
	id = &"throw"
	label = "BUMERANG"
	windup = GBossConfig.THROW_WINDUP


func blocks_needed() -> int:
	return 2


func blocks_wanted() -> int:
	return GBossConfig.THROW_BLOCKS_ENRAGED if boss != null and boss.is_enraged() else GBossConfig.THROW_BLOCKS


## Bumerang untuk pemain yang JAUH. Tidak dipakai kalau pemain menempel.
func score(brain: GBossBrain) -> float:
	var d := brain.distance()
	var s := 0.3 + clampf((d - 60.0) / 110.0, 0.0, 1.0) * 1.7
	if brain.player_close():
		s *= 0.3
	if brain.enraged():
		s *= 1.2
	return s


func _on_start() -> void:
	_count = blocks.size()
	_spread = 0.0
	for b in live_blocks():
		b.follow_rate = 12.0


func _on_tick(dt: float) -> void:
	_step_time += dt
	match step:
		Step.AIM:
			_hold_ready()
			if _step_time >= windup:
				_enter(Step.THROW)
				_gap = 0.0
		Step.THROW:
			_hold_ready()
			_gap -= dt
			if _gap <= 0.0:
				_gap = GBossConfig.THROW_GAP
				_throw_next()
				if _thrown >= _count:
					_enter(Step.WAIT)
		Step.WAIT:
			# Tunggu bumerang pulang (atau dipecah). Batas waktu supaya tidak macet.
			var flying := 0
			for b in live_blocks():
				if b.is_flying():
					flying += 1
			if flying == 0 or _step_time >= 3.5:
				_enter(Step.DONE)
		Step.DONE:
			if _step_time >= GBossConfig.THROW_RECOVER:
				finish()


func _enter(s: Step) -> void:
	step = s
	_step_time = 0.0


## Balok yang belum dilempar berbaris di depan kepala, siap dilempar.
func _hold_ready() -> void:
	var head := head_pos()
	var idx := 0
	for b in live_blocks():
		if b.is_flying() or b.get_meta("thrown", false):
			continue
		var side := aim.orthogonal() * (float(idx) - 1.5) * 9.0
		b.target_position = head + aim * 22.0 + side
		b.target_rotation = aim.angle()
		idx += 1


func _throw_next() -> void:
	for b in live_blocks():
		if b.is_flying() or b.get_meta("thrown", false):
			continue
		# Arah: ke Bara (dibaca ulang tiap lemparan — bos "menembak ulang"),
		# sedikit menyebar supaya tidak bisa dihindari dengan diam di satu sisi.
		var dir := (player_pos() - b.global_position).normalized()
		_spread = rng().randf_range(-0.22, 0.22)
		dir = dir.rotated(_spread)
		b.set_meta("thrown", true)
		b.boomerang(dir, GBossConfig.THROW_SPEED, GBossConfig.THROW_MAX_DIST,
			GBossConfig.THROW_DAMAGE, GBossConfig.THROW_KNOCKBACK)
		_thrown += 1
		cue("f1_bumerang_lempar")
		return
	_thrown = _count   # tidak ada balok lagi


## Bumerang yang masih terbang saat kreasi selesai tetap terbang & pulang
## sendiri (GBossBlock memanggil return_blocks saat tertangkap). Tanda "sudah
## dilempar" dihapus supaya balok bisa dipakai kreasi lain.
func _on_end() -> void:
	for b in blocks:
		if is_instance_valid(b) and b.has_meta("thrown"):
			b.remove_meta("thrown")


## Bumerang yang sedang terbang jangan ditarik kembali ke formasi saat kreasi
## selesai — biarkan menyelesaikan jalurnya (tetap menyakiti), baru pulang.
func _release() -> void:
	var keep: Array[GBossBlock] = []
	for b in blocks:
		if is_instance_valid(b) and b.is_alive() and b.is_flying():
			keep.append(b)
	for b in keep:
		blocks.erase(b)
		b.in_formation = false
	super._release()


func _on_draw(c: CanvasItem) -> void:
	if step == Step.AIM:
		var t := windup_ratio()
		GBossFx.line(c, Vector2.ZERO, aim * 120.0, GBossFx.COLOR_RANGED, t, aim_locked)
		GBossFx.bang(c, Vector2(0.0, -boss.radius - 9.0), _step_time, GBossFx.COLOR_RANGED)
