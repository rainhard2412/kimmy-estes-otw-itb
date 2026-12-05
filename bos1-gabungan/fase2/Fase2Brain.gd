class_name GFase2Brain
extends RefCounted
## OTAK Timira (fase 2). Pola sama dengan GBossBrain fase 1: tidak ada urutan
## tetap. Tiap selesai satu skill, otak membaca keadaan, memberi NILAI tiap
## skill, BELAJAR dari yang berhasil, lalu memilih acak-berbobot tanpa mengulang.
##
## Beda dari fase 1: SATU skill pada satu waktu (fase 2 tidak memakai sistem dua
## kreasi sekaligus), dan daftar skill berganti saat bos pindah ke Bentuk B.

class Entry:
	var id: StringName
	var weight := 1.0
	var used := 0
	var hits := 0
	var last_used_at := -999.0

	func _init(skill_id: StringName) -> void:
		id = skill_id


const SKILL_SCRIPTS := {
	&"hantam": "res://bos1-gabungan/fase2/skills/HantamSkill.gd",
	&"hujan": "res://bos1-gabungan/fase2/skills/HujanSkill.gd",
	&"tongkat": "res://bos1-gabungan/fase2/skills/TongkatSkill.gd",
	&"barisan": "res://bos1-gabungan/fase2/skills/BarisanSkill.gd",
	&"summon": "res://bos1-gabungan/fase2/skills/SummonSkill.gd",
	&"kurungan": "res://bos1-gabungan/fase2/skills/KurunganSkill.gd",
	&"spiral": "res://bos1-gabungan/fase2/skills/SpiralSkill.gd",
	&"rudal": "res://bos1-gabungan/fase2/skills/RudalSkill.gd",
}

var boss: GFase2Head = null
var gap := 0.8
var clock := 0.0

var _entries: Array[Entry] = []
var _rng := RandomNumberGenerator.new()

## Statistik perilaku Bara (dibaca penilai skill).
var hit_rate := 0.0
var damage_since_skill := 0


func _init(head: GFase2Head, seed_value := 0) -> void:
	boss = head
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	gap = _rng.randf_range(GFase2Config.THINK_GAP_MIN, GFase2Config.THINK_GAP_MAX)


func _entry(skill_id: StringName) -> Entry:
	for e in _entries:
		if e.id == skill_id:
			return e
	var e := Entry.new(skill_id)
	_entries.append(e)
	return e


# ------------------------------------------------------------------ dipanggil kepala

## Dipanggil tiap frame selama bos belum punya skill aktif.
func think(dt: float) -> void:
	clock += dt
	hit_rate = maxf(hit_rate - dt / GFase2Config.PRESSURE_WINDOW, 0.0)
	if boss == null or not is_instance_valid(boss):
		return
	if boss.skill != null and not boss.skill.finished:
		return
	gap -= dt
	if gap > 0.0:
		return
	_start_best()


## Dipanggil kepala saat skill selesai, untuk mencatat hasil + jeda berikutnya.
func note_skill_finished(skill: GFase2Skill) -> void:
	if skill != null:
		var e := _entry(skill.id)
		if skill.landed:
			e.hits += 1
			e.weight = lerpf(e.weight, 1.9, GFase2Config.LEARN_RATE)
		else:
			e.weight = lerpf(e.weight, 0.6, GFase2Config.LEARN_RATE * 0.8)
		e.weight = clampf(e.weight, 0.4, 2.2)
	damage_since_skill = 0
	var lo := GFase2Config.THINK_GAP_MIN_B if boss != null and boss.is_form_b() else GFase2Config.THINK_GAP_MIN
	var hi := GFase2Config.THINK_GAP_MAX_B if boss != null and boss.is_form_b() else GFase2Config.THINK_GAP_MAX
	if boss != null and boss.is_desperate():
		lo = GFase2Config.THINK_GAP_DESPERATE
		hi = GFase2Config.THINK_GAP_DESPERATE * 2.0
	gap = _rng.randf_range(lo, hi)


func note_player_hit() -> void:
	hit_rate = minf(hit_rate + 0.4, 2.0)


func note_damage(amount: int) -> void:
	damage_since_skill += amount


## Dipanggil saat flip (biar langsung menyerang setelah muncul lagi).
func after_flip() -> void:
	gap = 0.2


func stats() -> Dictionary:
	var out := {}
	for e in _entries:
		out[e.id] = {"weight": snappedf(e.weight, 0.01), "used": e.used, "hits": e.hits}
	return out


# ------------------------------------------------------------------ memilih skill

func _available() -> Array:
	return GFase2Config.SKILLS_B if boss != null and boss.is_form_b() else GFase2Config.SKILLS_A


func _start_best() -> void:
	if boss == null or not is_instance_valid(boss) or not boss.is_alive():
		return
	var choices: Array = []
	var total := 0.0
	for sid: StringName in _available():
		var skill := _make(sid)
		if skill == null:
			continue
		# Stok kotak tidak cukup -> jangan pilih skill ini.
		if skill.cubes_needed() > 0 and boss.cubes != null \
				and boss.cubes.room() < skill.cubes_needed():
			continue
		var e := _entry(sid)
		var score := _score(skill) * e.weight
		# Hukuman kalau baru dipakai: bos tidak mengulang pola yang sama.
		var since := clock - e.last_used_at
		if since < 4.0:
			score *= lerpf(0.25, 1.0, clampf(since / 4.0, 0.0, 1.0))
		if score <= 0.0:
			continue
		choices.append({"id": sid, "skill": skill, "score": score})
		total += score
	if choices.is_empty():
		gap = 0.3
		return
	var roll := _rng.randf() * total
	var chosen: Dictionary = choices[choices.size() - 1]
	for c: Dictionary in choices:
		roll -= float(c["score"])
		if roll <= 0.0:
			chosen = c
			break
	var e := _entry(chosen["id"])
	e.used += 1
	e.last_used_at = clock
	boss.begin_skill(chosen["skill"])


func _make(sid: StringName) -> GFase2Skill:
	var path: String = SKILL_SCRIPTS.get(sid, "")
	if path == "":
		return null
	var scr: Variant = load(path)
	if scr == null:
		push_warning("GFase2Brain: skill '%s' tidak bisa dimuat (%s)" % [sid, path])
		return null
	var skill: GFase2Skill = (scr as Script).new()
	skill.id = sid
	skill.setup(boss)
	return skill


## Nilai kecocokan skill dengan keadaan. Tiap skill boleh punya `score(brain)`.
func _score(skill: GFase2Skill) -> float:
	if skill.has_method("score"):
		return maxf(skill.call("score", self), 0.0)
	return 1.0


# ------------------------------------------------------------------ keadaan untuk penilai

func distance() -> float:
	if boss == null or not is_instance_valid(boss):
		return 999.0
	return boss.global_position.distance_to(boss.player_center())


func player_hit_rate() -> float:
	return clampf(hit_rate, 0.0, 1.0)


func player_close() -> bool:
	return distance() < 60.0


func player_far() -> bool:
	return distance() > 150.0


func cube_room() -> int:
	return boss.cubes.room() if boss != null and boss.cubes != null else 0
