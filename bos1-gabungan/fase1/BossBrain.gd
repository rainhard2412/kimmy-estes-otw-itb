class_name GBossBrain
extends RefCounted
## OTAK GOOD BOY — "bot" yang memilih sendiri apa yang dilakukan bos.
##
## Permintaan desain: polanya harus terasa seperti KREASI BOS SENDIRI, bukan
## daftar serangan yang diputar berurutan. Jadi otak ini TIDAK memakai urutan
## tetap. Tiap kali bos selesai satu kreasi, otak:
##
##   1. membaca keadaan  -> jarak Bara, HP bos, berapa balok tersisa, seberapa
##                          sering Bara memecah balok, Bara agresif atau kabur
##   2. memberi NILAI    -> tiap kreasi punya fungsi penilai sendiri (score()),
##                          nilai tinggi = cocok untuk keadaan sekarang
##   3. BELAJAR          -> kreasi yang berhasil mengenai Bara naik bobotnya,
##                          yang selalu gagal turun (GBossConfig.LEARN_RATE)
##   4. memilih acak-berbobot, bukan yang tertinggi mutlak, supaya bos tidak
##      pernah bisa ditebak 100% walau keadaannya sama
##   5. tidak mengulang  -> kreasi yang baru dipakai dihukum sementara
##
## Hasilnya: bos yang menyerang saat pemain terbuka, memasang tameng saat
## ditekan, mengurung pemain yang suka jaga jarak, dan melempar saat pemain
## jauh — semua dari keadaan, bukan dari skrip.

## Satu catatan per kreasi: bobot hasil belajar + kapan terakhir dipakai.
class Entry:
	var id: StringName
	var script_path: String
	var weight := 1.0
	var used := 0
	var hits := 0
	var last_used_at := -999.0

	func _init(move_id: StringName, path: String) -> void:
		id = move_id
		script_path = path


const MOVE_SCRIPTS := {
	&"sword": "res://bos1-gabungan/fase1/moves/SwordMove.gd",
	&"axe": "res://bos1-gabungan/fase1/moves/AxeMove.gd",
	&"shield": "res://bos1-gabungan/fase1/moves/ShieldMove.gd",
	&"cage": "res://bos1-gabungan/fase1/moves/CageMove.gd",
	&"throw": "res://bos1-gabungan/fase1/moves/ThrowMove.gd",
	&"saw": "res://bos1-gabungan/fase1/moves/SawMove.gd",
}

var boss: GBossHead = null
## Jeda berpikir yang tersisa.
var gap := 0.6
## Waktu hidup otak (detik), untuk mencatat "kapan terakhir dipakai".
var clock := 0.0

var _entries: Array[Entry] = []
var _rng := RandomNumberGenerator.new()
## Kreasi yang sedang jalan: GBossMove -> Entry (bisa lebih dari satu).
var _running := {}
## Jeda sebelum mencoba memulai kreasi KEDUA.
var second_gap := 0.0

## Statistik perilaku PEMAIN (dipakai penilai kreasi).
## Berapa balok yang dipecah pemain belakangan (meluruh sendiri).
var block_pressure := 0.0
## Seberapa sering pemain terkena belakangan (meluruh sendiri).
var hit_rate := 0.0
## Berapa kali bos sudah lumpuh.
var paralyze_count := 0
## Berapa damage yang diterima bos sejak kreasi terakhir dimulai.
var damage_since_move := 0


func _init(head: GBossHead, seed_value := 0) -> void:
	boss = head
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	for id: StringName in MOVE_SCRIPTS:
		_entries.append(Entry.new(id, String(MOVE_SCRIPTS[id])))
	gap = _rng.randf_range(GBossConfig.THINK_GAP_MIN, GBossConfig.THINK_GAP_MAX)


# ------------------------------------------------------------------ dipanggil kepala

## Dipanggil tiap frame selama bos masih punya slot kreasi kosong.
func think(dt: float) -> void:
	clock += dt
	block_pressure = maxf(block_pressure - dt / GBossConfig.PRESSURE_WINDOW, 0.0)
	hit_rate = maxf(hit_rate - dt / GBossConfig.PRESSURE_WINDOW, 0.0)
	if boss != null and is_instance_valid(boss) and not boss.moves.is_empty():
		_think_second(dt)
		return
	gap -= dt
	if gap > 0.0:
		return
	_start_best_move()


## KREASI KEDUA. Bos sudah memakai satu kreasi; apakah layak menambah satu lagi?
## Syaratnya ketat (semua dari GBossConfig), supaya dua serangan terasa seperti
## kombinasi yang dipikirkan, bukan spam:
##   - kreasi pertama sudah jalan >= SECOND_MOVE_DELAY detik
##   - balok hidup cukup banyak, dan cadangan tetap tersisa setelah dipinjam
##   - pasangan tidak bertabrakan (MOVE_CONFLICTS)
func _think_second(dt: float) -> void:
	second_gap -= dt
	if second_gap > 0.0:
		return
	var first: GBossMove = boss.moves[0]
	if first.time < GBossConfig.SECOND_MOVE_DELAY:
		return
	if block_ratio() < GBossConfig.SECOND_MOVE_BLOCK_RATIO:
		second_gap = 0.5
		return
	_start_best_move(true)
	# Kalau tidak ada pasangan yang cocok, tunggu sebentar sebelum coba lagi.
	second_gap = _rng.randf_range(0.35, 0.7)


## Dipanggil kepala saat kreasi selesai, untuk mencatat hasilnya.
func note_move_finished(move: GBossMove) -> void:
	var entry: Entry = _running.get(move, null)
	_running.erase(move)
	if entry == null:
		return
	if move != null and move.landed:
		entry.hits += 1
		# Berhasil: naikkan bobotnya.
		entry.weight = lerpf(entry.weight, 1.9, GBossConfig.LEARN_RATE)
	else:
		# Gagal total: turunkan, tapi jangan sampai mati (biar tetap variatif).
		entry.weight = lerpf(entry.weight, 0.55, GBossConfig.LEARN_RATE * 0.8)
	entry.weight = clampf(entry.weight, 0.35, 2.2)
	# Jeda berpikir hanya dihitung saat SEMUA kreasi sudah selesai.
	if not _running.is_empty():
		return
	damage_since_move = 0
	var g := _rng.randf_range(GBossConfig.THINK_GAP_MIN, GBossConfig.THINK_GAP_MAX)
	if boss != null and boss.is_enraged():
		g *= GBossConfig.ENRAGE_GAP_MULT
		# Saat marah, kadang langsung menyambung tanpa jeda sama sekali.
		if _rng.randf() < GBossConfig.ENRAGE_CHAIN_CHANCE:
			g = 0.0
	gap = g


func note_block_lost() -> void:
	block_pressure = minf(block_pressure + 0.34, 2.0)


func note_player_hit() -> void:
	hit_rate = minf(hit_rate + 0.4, 2.0)


func note_damage(amount: int) -> void:
	damage_since_move += amount


func note_paralyzed() -> void:
	paralyze_count += 1
	# Setelah lumpuh, bos jadi lebih hati-hati: tameng & kurungan naik sedikit.
	for e in _entries:
		if e.id == &"shield" or e.id == &"cage":
			e.weight = clampf(e.weight * 1.12, 0.35, 2.2)
	_running.clear()
	gap = 0.2
	second_gap = 0.0


## Statistik untuk HUD debug / tes.
func stats() -> Dictionary:
	var out := {}
	for e in _entries:
		out[e.id] = {"weight": snappedf(e.weight, 0.01), "used": e.used, "hits": e.hits}
	return out


# ------------------------------------------------------------------ memilih kreasi

## `second` = true: memilih kreasi KEDUA yang jalan bersama kreasi pertama.
func _start_best_move(second := false) -> void:
	if boss == null or not is_instance_valid(boss) or not boss.is_alive():
		return
	var spare := boss.spare_blocks().size()
	if second:
		# Kreasi kedua harus menyisakan cadangan (lihat SECOND_MOVE_SPARE).
		spare -= GBossConfig.SECOND_MOVE_SPARE
	var choices: Array = []
	var total := 0.0
	for e in _entries:
		var move := _make_move(e)
		if move == null:
			continue
		if move.blocks_needed() > spare:
			continue
		if second and not boss.can_run_with_current(e.id):
			continue
		var score := _score_move(move) * e.weight
		if second:
			score *= GBossConfig.SECOND_MOVE_SCORE_MULT
		# Hukuman kalau baru dipakai: bos tidak mengulang pola yang sama.
		var since := clock - e.last_used_at
		if since < 4.0:
			score *= lerpf(0.25, 1.0, clampf(since / 4.0, 0.0, 1.0))
		if score <= 0.0:
			continue
		choices.append({"entry": e, "move": move, "score": score})
		total += score
	if choices.is_empty():
		# Tidak ada kreasi yang mungkin (balok habis): biar kepala yang
		# menentukan (biasanya berarti lumpuh sebentar lagi).
		if not second:
			gap = 0.3
		return
	# Kreasi kedua tidak WAJIB: kadang bos memilih fokus pada satu kreasi.
	# Peluang menambah naik saat marah dan saat pemain lincah (jarang kena).
	if second:
		var chance := 0.45 + 0.25 * (1.0 - player_hit_rate())
		if enraged():
			chance += 0.2
		if _rng.randf() > chance:
			return
	# Acak berbobot: keadaan yang sama tidak selalu menghasilkan kreasi sama.
	var roll := _rng.randf() * total
	var chosen: Dictionary = choices[choices.size() - 1]
	for c: Dictionary in choices:
		roll -= float(c["score"])
		if roll <= 0.0:
			chosen = c
			break
	var entry: Entry = chosen["entry"]
	var move: GBossMove = chosen["move"]
	entry.used += 1
	entry.last_used_at = clock
	_running[move] = entry
	boss.begin_move(move)


func _make_move(e: Entry) -> GBossMove:
	var scr: Variant = load(e.script_path)
	if scr == null:
		push_warning("GBossBrain: kreasi '%s' tidak bisa dimuat (%s)" % [e.id, e.script_path])
		return null
	var move: GBossMove = (scr as Script).new()
	move.setup(boss)
	move.id = e.id
	return move


## Nilai kecocokan kreasi dengan keadaan sekarang. Tiap kreasi punya
## `score(brain)` sendiri; kalau tidak ada, dinilai netral.
func _score_move(move: GBossMove) -> float:
	if move.has_method("score"):
		return maxf(move.call("score", self), 0.0)
	return 1.0


# ------------------------------------------------------------------ keadaan yang dibaca penilai

## Jarak Bara ke kepala.
func distance() -> float:
	if boss == null or not is_instance_valid(boss):
		return 999.0
	return boss.global_position.distance_to(boss.player_center())


## Rasio balok yang masih hidup 0..1.
func block_ratio() -> float:
	if boss == null or not is_instance_valid(boss):
		return 0.0
	return float(boss.living_blocks().size()) / float(maxi(GBossConfig.BLOCK_COUNT, 1))


## Seberapa tertekan bos (0..1): dari damage yang masuk belakangan.
func pressure() -> float:
	if boss == null or not is_instance_valid(boss):
		return 0.0
	return boss.pressure()


## Seberapa sering pemain memecah balok belakangan (0..1).
func block_attack_rate() -> float:
	return clampf(block_pressure, 0.0, 1.0)


## Seberapa sering pemain kena belakangan (0..1). Rendah = pemain lincah.
func player_hit_rate() -> float:
	return clampf(hit_rate, 0.0, 1.0)


func enraged() -> bool:
	return boss != null and is_instance_valid(boss) and boss.is_enraged()


func hp_ratio() -> float:
	return boss.hp_ratio() if boss != null and is_instance_valid(boss) else 1.0


## Bara sedang menempel (dekat sekali)?
func player_close() -> bool:
	return distance() < 60.0


## Bara sedang jaga jarak jauh?
func player_far() -> bool:
	return distance() > 150.0
