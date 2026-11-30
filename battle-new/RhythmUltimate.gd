class_name RhythmUltimate
extends Minigame
## Minigame drum untuk ULTIMATE (mengikuti kontrak Minigame yang lama:
## start(config) lalu `await finished`).
##
## Cara main: not bulat meluncur dari kanan ke kiri menuju zona pukul. Tekan
## tombol drum KIRI untuk not kiri (ungu, jalur atas) dan drum KANAN untuk not
## kanan (jingga, jalur bawah), tepat saat not sampai di zona.
##   |selisih| <= PERFECT_WINDOW -> PERFECT
##   |selisih| <= GOOD_WINDOW    -> GOOD
##   lewat zona tanpa ditekan / ditekan terlalu cepat -> MISS
##   ditekan saat tidak ada not -> combo putus + penalti kecil (anti asal-pencet)
## Makin banyak PERFECT, makin besar pengali damage ultimate.
##
## Semua tampilan digambar lewat kode (bentuk bawaan Godot) dan bunyinya
## dibangkitkan ArenaSfx — jadi tidak butuh aset sama sekali. Kalau nanti ada
## aset buatan tangan, lihat HANDOFF.md bagian "aset yang bikin drum lebih enak".
##
## Waktu minigame TIDAK memakai Engine.time_scale: slow-mo arena tidak boleh
## membuat tempo lagu melambat. Jadi di sini delta mentah yang dipakai.

signal note_judged(grade: int, lane: int)

enum Lane { LEFT, RIGHT }

## Satu not yang akan datang.
class Note:
	var lane := Lane.LEFT
	var beat := 0.0        ## detik ke berapa not ini harus dipukul
	var judged := false
	var grade := TimingBar.Result.MISS

## Jendela penilaian (detik).
const PERFECT_WINDOW := 0.085
const GOOD_WINDOW := 0.17
## Tekan selama ini SEBELUM jendela GOOD = "terlalu cepat" -> not itu MISS.
const EARLY_WINDOW := 0.34
## Penalti skor per tekanan kosong (dibanding nilai 1 not PERFECT).
const GHOST_PENALTY := 0.25
## Not muncul sejauh ini (detik) sebelum waktunya dipukul.
const LEAD_TIME := 1.25
## Jeda sebelum not pertama, biar pemain siap.
const LEAD_IN := 0.9
## Jeda setelah not terakhir sebelum minigame ditutup.
const TAIL := 0.55

const TRACK_HEIGHT := 18.0
const HIT_X := 44.0
const NOTE_RADIUS := 5.0
## Jalur ditaruh di bagian bawah layar, bukan di tengah: Bara dan musuh di
## sekitarnya harus tetap terlihat selama ancang-ancang ultimate.
const TRACK_Y := 0.74

const COLOR_LEFT := Color(0.78, 0.5, 1.0)
const COLOR_RIGHT := Color(1.0, 0.62, 0.22)
const COLOR_PERFECT := Color(1.0, 0.95, 0.45)
const COLOR_GOOD := Color(0.55, 0.95, 1.0)
const COLOR_MISS := Color(1.0, 0.35, 0.3)

var notes: Array[Note] = []
var elapsed := 0.0
var perfects := 0
var goods := 0
var misses := 0
## Tekanan di waktu kosong (anti asal-pencet).
var ghosts := 0
var combo := 0
var best_combo := 0

## Diisi dari luar supaya penilaian bisa diuji tanpa input nyata.
var auto_play := false

var _bpm := 150.0
var _total := 0
var _rng := RandomNumberGenerator.new()
## Teks penilaian yang sedang tampil: {text, color, time, lane}
var _popups: Array = []
## Kilau zona pukul per jalur (meluruh).
var _glow := [0.0, 0.0]
var _sfx: ArenaSfx = null
var _last_beat_index := -1


## Bangun minigame (tanpa file .tscn: semua digambar sendiri).
static func create(sfx: ArenaSfx = null) -> RhythmUltimate:
	var mg := RhythmUltimate.new()
	mg._sfx = sfx
	return mg


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## `config` boleh RhythmConfig, atau null untuk pola default.
func start(config: Resource = null) -> void:
	var cfg := config as RhythmConfig
	if cfg == null:
		cfg = RhythmConfig.new()
	for w in cfg.get_warnings():
		push_warning("RhythmUltimate: %s" % w)
	_bpm = cfg.bpm
	if cfg.rng_seed != 0:
		_rng.seed = cfg.rng_seed
	else:
		_rng.randomize()
	notes = _build_pattern(cfg)
	_total = notes.size()
	elapsed = 0.0
	perfects = 0
	goods = 0
	misses = 0
	ghosts = 0
	combo = 0
	best_combo = 0
	_popups.clear()
	_last_beat_index = -1
	set_process(true)
	super.start(config)
	queue_redraw()


## Pola not: selang-seling dengan sedikit variasi acak, dan tidak pernah dua
## not pada detik yang sama (pemain cuma punya dua tangan).
func _build_pattern(cfg: RhythmConfig) -> Array[Note]:
	var out: Array[Note] = []
	var step := 60.0 / maxf(_bpm, 20.0)
	var lane := Lane.LEFT if _rng.randf() < 0.5 else Lane.RIGHT
	var t := LEAD_IN
	for i in cfg.note_count:
		var n := Note.new()
		n.lane = lane
		n.beat = t
		out.append(n)
		# 70% ganti tangan, 30% tangan yang sama (terasa seperti pola drum).
		if _rng.randf() < 0.7:
			lane = Lane.RIGHT if lane == Lane.LEFT else Lane.LEFT
		# Sesekali not rapat (seperdua ketukan) untuk bumbu, tapi tidak dobel.
		t += step * (0.5 if _rng.randf() < cfg.sixteenth_chance else 1.0)
	return out


func _process(delta: float) -> void:
	if not running:
		return
	tick(delta)


## Maju satu langkah. Public supaya tes bisa menjalankan tanpa frame nyata.
func tick(delta: float) -> void:
	if not running:
		return
	elapsed += maxf(delta, 0.0)
	_glow[0] = maxf(_glow[0] - delta * 5.0, 0.0)
	_glow[1] = maxf(_glow[1] - delta * 5.0, 0.0)
	# Bunyi metronom tiap ketukan supaya tempo terdengar.
	var step := 60.0 / maxf(_bpm, 20.0)
	var beat_index := int(floor((elapsed - LEAD_IN) / step))
	if beat_index != _last_beat_index and elapsed >= LEAD_IN - step:
		_last_beat_index = beat_index
		if _sfx != null:
			_sfx.tick()
	# Not yang sudah lewat jendela GOOD dan belum dipukul = MISS.
	for n in notes:
		if not n.judged and elapsed - n.beat > GOOD_WINDOW:
			_judge(n, TimingBar.Result.MISS)
	if auto_play:
		for n in notes:
			if not n.judged and absf(elapsed - n.beat) <= PERFECT_WINDOW * 0.3:
				_judge(n, TimingBar.Result.PERFECT)
	for i in _popups.size():
		_popups[i]["time"] = float(_popups[i]["time"]) + delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return float(p["time"]) < 0.6)
	queue_redraw()
	if _judged_count() >= _total and elapsed >= _last_beat() + TAIL:
		_finish(build_result())


func _input(event: InputEvent) -> void:
	if not running:
		return
	if event.is_action_pressed(ArenaInput.BEAT_LEFT):
		hit(Lane.LEFT)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ArenaInput.BEAT_RIGHT):
		hit(Lane.RIGHT)
		get_viewport().set_input_as_handled()


## Pukul satu jalur. Public supaya tes/replay bisa memanggilnya.
## Mengembalikan grade, atau -1 kalau tekanan itu "kosong" (tidak ada not dekat).
##
## Anti asal-pencet: kalau cuma dinilai saat kena, pemain bisa memukul A/D
## secepat mungkin dan semua not jadi PERFECT. Jadi:
##   - tekan terlalu cepat (not sudah dekat tapi belum masuk jendela) -> not itu MISS
##   - tekan saat tidak ada not sama sekali -> combo putus + penalti skor kecil
func hit(lane: int) -> int:
	if not running:
		return -1
	_glow[lane] = 1.0
	# Not TERTUA yang belum dinilai di jalur ini (standar game ritme). Kalau
	# memilih yang "terdekat", dua not rapat di jalur sama bisa saling curi:
	# tekanan telat untuk not pertama malah dihitung PERFECT untuk not kedua.
	var target: Note = null
	for n in notes:
		if n.judged or n.lane != lane:
			continue
		if elapsed - n.beat > GOOD_WINDOW:
			continue   # sudah lewat; tick() berikutnya akan menandainya MISS
		target = n
		break
	if target != null:
		var d := absf(elapsed - target.beat)
		if d <= GOOD_WINDOW:
			var grade := TimingBar.Result.PERFECT if d <= PERFECT_WINDOW else TimingBar.Result.GOOD
			_judge(target, grade)
			return grade
		if target.beat - elapsed <= EARLY_WINDOW:
			_judge(target, TimingBar.Result.MISS)   # terlalu cepat
			return TimingBar.Result.MISS
	ghosts += 1
	combo = 0
	if _sfx != null:
		_sfx.drum_miss()
	return -1


func _judge(n: Note, grade: int) -> void:
	if n.judged:
		return
	n.judged = true
	n.grade = grade
	match grade:
		TimingBar.Result.PERFECT:
			perfects += 1
			combo += 1
			if _sfx != null:
				_sfx.drum_perfect()
		TimingBar.Result.GOOD:
			goods += 1
			combo += 1
			if _sfx != null:
				_sfx.drum_good()
		_:
			misses += 1
			combo = 0
	best_combo = maxi(best_combo, combo)
	var text := "PERFECT!" if grade == TimingBar.Result.PERFECT else ("GOOD" if grade == TimingBar.Result.GOOD else "MISS")
	var col := COLOR_PERFECT if grade == TimingBar.Result.PERFECT else (COLOR_GOOD if grade == TimingBar.Result.GOOD else COLOR_MISS)
	_popups.append({"text": text, "color": col, "time": 0.0, "lane": n.lane})
	note_judged.emit(grade, n.lane)


func _judged_count() -> int:
	var c := 0
	for n in notes:
		if n.judged:
			c += 1
	return c


func _last_beat() -> float:
	return notes[-1].beat if not notes.is_empty() else 0.0


# ------------------------------------------------------------------ hasil

## Pengali damage: 1.0 kalau semua MISS, ULT_MAX_MULTIPLIER kalau semua PERFECT.
## GOOD dihitung setengah nilai PERFECT, tekanan kosong mengurangi sedikit,
## dan combo terpanjang memberi bonus kecil supaya main rapi terasa dihargai.
func build_result() -> Dictionary:
	var total := maxi(_total, 1)
	var raw := (perfects + goods * 0.5 - ghosts * GHOST_PENALTY) / float(total)
	var score := clampf(raw, 0.0, 1.0)
	var combo_bonus := 0.12 * (float(best_combo) / float(total))
	var mult := 1.0 + (ArenaConfig.ULT_MAX_MULTIPLIER - 1.0) * clampf(score + combo_bonus, 0.0, 1.0)
	return {
		"success": true,
		"perfects": perfects,
		"goods": goods,
		"misses": misses,
		"ghosts": ghosts,
		"notes": total,
		"best_combo": best_combo,
		"score": score,
		"multiplier": mult,
	}


## Hasil tanpa memainkan apa pun (untuk tes / mode cepat).
static func fake_result(perfect_count: int, note_total: int) -> Dictionary:
	var mg := RhythmUltimate.new()
	mg._total = maxi(note_total, 1)
	mg.perfects = clampi(perfect_count, 0, mg._total)
	mg.misses = mg._total - mg.perfects
	mg.best_combo = mg.perfects
	var r := mg.build_result()
	mg.free()
	return r


func cancel() -> void:
	set_process(false)
	super.cancel()


func _finish(result: Dictionary) -> void:
	set_process(false)
	super._finish(result)


# ------------------------------------------------------------------ tampilan

func _draw() -> void:
	var w := size.x
	var mid := size.y * TRACK_Y
	var lanes := [mid - TRACK_HEIGHT * 0.5, mid + TRACK_HEIGHT * 0.5]

	# Latar gelap transparan supaya overlay terbaca di atas arena.
	draw_rect(Rect2(Vector2(0.0, mid - TRACK_HEIGHT - 8.0), Vector2(w, TRACK_HEIGHT * 2.0 + 16.0)),
		Color(0.04, 0.02, 0.08, 0.66))

	for i in 2:
		var y: float = lanes[i]
		var col: Color = COLOR_LEFT if i == Lane.LEFT else COLOR_RIGHT
		# Jalur
		draw_line(Vector2(0.0, y), Vector2(w, y), Color(col.r, col.g, col.b, 0.22), 1.0)
		# Zona pukul: lingkaran + kilau saat ditekan
		var glow: float = _glow[i]
		draw_arc(Vector2(HIT_X, y), NOTE_RADIUS + 2.0, 0.0, TAU, 20,
			Color(col.r, col.g, col.b, 0.5 + 0.5 * glow), 1.0 + glow * 1.5)
		if glow > 0.0:
			draw_circle(Vector2(HIT_X, y), (NOTE_RADIUS + 2.0) * (1.0 + glow * 0.4),
				Color(col.r, col.g, col.b, 0.22 * glow))
		# Nama tombolnya, biar pemain tahu harus pencet apa
		var key := ArenaInput.slot_text(ArenaInput.BEAT_LEFT if i == Lane.LEFT else ArenaInput.BEAT_RIGHT, 0)
		_text(Vector2(HIT_X - 13.0, y - 4.0), key, Color(col.r, col.g, col.b, 0.9), 7)

	# Not yang sedang meluncur
	for n in notes:
		if n.judged:
			continue
		var left := n.beat - elapsed
		if left > LEAD_TIME or left < -GOOD_WINDOW:
			continue
		var x := HIT_X + (w - HIT_X - 8.0) * (left / LEAD_TIME)
		var y: float = lanes[n.lane]
		var col: Color = COLOR_LEFT if n.lane == Lane.LEFT else COLOR_RIGHT
		# Cincin pendekat mengecil: tanda visual "hampir waktunya".
		var approach := clampf(left / LEAD_TIME, 0.0, 1.0)
		draw_arc(Vector2(x, y), NOTE_RADIUS + 7.0 * approach, 0.0, TAU, 16,
			Color(col.r, col.g, col.b, 0.35), 1.0)
		draw_circle(Vector2(x, y), NOTE_RADIUS, Color(col.r, col.g, col.b, 0.9))
		draw_circle(Vector2(x, y), NOTE_RADIUS * 0.45, Color(1, 1, 1, 0.85))

	# Teks penilaian
	for p in _popups:
		var t := float(p["time"])
		var a := 1.0 - t / 0.6
		var y: float = lanes[int(p["lane"])] - 13.0 - t * 10.0
		var c: Color = p["color"]
		_text(Vector2(HIT_X - 16.0, y), String(p["text"]), Color(c.r, c.g, c.b, a), 8)

	# Panel info: sisa not, combo, pengali saat ini
	var mult := float(build_result()["multiplier"])
	var info_y := mid - TRACK_HEIGHT - 19.0
	_text(Vector2(6.0, info_y), "ULTIMATE  x%.2f" % mult, COLOR_PERFECT, 9)
	_text(Vector2(w - 86.0, info_y),
		"P%d G%d M%d  combo %d" % [perfects, goods, misses, combo], Color(0.85, 0.9, 1.0), 7)


## Tulis teks tanpa Label (overlay ini digambar manual).
func _text(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return
	# Garis luar hitam tipis supaya terbaca di atas latar apa pun.
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(font, at + d + Vector2(0.0, font_size), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.03, 0.01, 0.04, color.a))
	draw_string(font, at + Vector2(0.0, font_size), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
