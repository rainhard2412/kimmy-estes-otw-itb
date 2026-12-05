class_name LastBossHud
extends BossHud
## HUD Bos Terakhir = UI PERTARUNGAN YANG SAMA dengan pertarungan awal (Bab 1).
##
## Turunan `BossHud` (bos1-fase1/), sama seperti `Chapter/ArenaHudBaru.gd` yang
## dipakai pertarungan Bab 1: tabung HP & mana tegak, medali + skor, slot skill
## berbingkai baja, potret Bara bercincin, sorotan besar gaya "SUPER MASSIVE
## ATTACK", petunjuk kecil, panah musuh di luar layar, dan bar HP bos berbentuk
## bilah berduri di atas tengah. HUD lama battle-new/ArenaHud tetap hidup
## (arena menulis banner/petunjuk ke sana) tapi disembunyikan oleh BossHud.
##
## Yang ditambah khusus bos terakhir:
##   - bar HP memakai data Amora (LastBoss), bukan BossHead
##   - skill yang sedang dipakai muncul sebagai CHIP kecil di bawah bar (SOROTAN
##     besar nama skill sudah dimatikan: skill tanpa nama, 5 Des 2026 sesi 4)
##   - chip status pemain: TERSEDOT + hitung mundur, BUTA
##
## `boss` milik BossHud (bertipe BossHead) sengaja dibiarkan null: Amora bukan
## BossHead. Amora disimpan di `last_boss`.
## bos1-fase1/ dan battle-new/ tidak diubah sama sekali.

const SKILL_LABEL := {
	&"eye": "JURUS MATA",
	&"portal": "PORTAL HITAM",
	&"lightning": "JARING PETIR",
	&"sweep": "LASER PAMUNGKAS",
	&"bigeye": "MATA RAKSASA",
	&"blackhole": "LUBANG HITAM",
	&"nova": "LASER SUPER NOVA",
	&"planet": "AURA KIAMAT",
}
const SKILL_COLOR := {
	&"eye": Color(1.0, 0.45, 0.4),
	&"portal": Color(0.78, 0.6, 1.0),
	&"lightning": Color(0.6, 1.0, 1.0),
	&"sweep": Color(0.85, 0.7, 1.0),
	&"bigeye": Color(1.0, 0.5, 0.55),
	&"blackhole": Color(1.0, 0.55, 0.9),
	&"nova": Color(1.0, 0.6, 1.0),
	&"planet": Color(1.0, 0.6, 0.3),
}

var last_boss: LastBoss = null


func _boss_ok() -> bool:
	return last_boss != null and is_instance_valid(last_boss)


func _arena_last() -> LastBossArena:
	return arena as LastBossArena if arena != null and is_instance_valid(arena) else null


func _process(delta: float) -> void:
	super(delta)
	# SKILL TANPA NAMA (5 Des 2026 sesi 4, pemilik: "skill-nya sudah tidak ada
	# namanya"): SOROTAN besar nama skill dimatikan — BossHud menyalakannya tiap
	# kali label skill berubah, jadi di sini dipadamkan lagi setiap frame. Chip
	# kecil di bawah bar HP tetap ada (pilihan pemilik), dan karena sorotan tidak
	# pernah menyala, chip itu langsung tampil.
	_move_call_left = 0.0
	_move_call = ""
	if _boss_ok():
		var r := last_boss.hp_ratio()
		_hp_shown = lerpf(_hp_shown, r, 1.0 - exp(-14.0 * delta))
		_trail = lerpf(_trail, r, 1.0 - exp(-2.2 * delta)) if _trail > r else r


## Bar HP bos gaya BossHud (bilah berduri merah), dengan nama & ambang marah Amora.
func _draw_boss_bar(vs: Vector2) -> void:
	if not _boss_ok():
		return
	# Bos "mati" = fase 3 (bukan lawan lagi): bar disembunyikan.
	if last_boss.dead:
		return
	var cx := vs.x * 0.5
	var enraged := last_boss.is_enraged()
	var title := LastBossConfig.BOSS_NAME
	if enraged:
		title += "  (MARAH)"
	_draw_text_fx(_font_title, Vector2(cx, BOSS_NAME_Y), title,
		12, _slant_title, COLOR_BOSS_NAME_ENRAGED if enraged else COLOR_BOSS_NAME, 2)

	var w := 110.0
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var y0 := BAR_Y0
	for f: float in [0.05, 0.15]:
		var lx := x0 + w * f
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 1.0, y0 - 0.5), Vector2(lx - 4.0, y0 - 3.5), Vector2(lx + 2.5, y0 - 0.5)]), BOSS_EDGE)
		var rx := x1 - w * f
		draw_colored_polygon(PackedVector2Array([Vector2(rx + 1.0, y0 - 0.5), Vector2(rx + 4.0, y0 - 3.5), Vector2(rx - 2.5, y0 - 0.5)]), BOSS_FRAME.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 19.0, y0 - 0.5), Vector2(cx - 15.0, y0 - 3.5),
		Vector2(cx + 15.0, y0 - 3.5), Vector2(cx + 19.0, y0 - 0.5)]), Color(0.2, 0.06, 0.05))
	draw_line(Vector2(cx - 15.0, y0 - 3.5), Vector2(cx + 15.0, y0 - 3.5), BOSS_EDGE, 1.0)
	for f: float in [0.12, 0.29, 0.5, 0.71, 0.88]:
		var tx := x0 + w * f
		var big := 1.5 if f == 0.5 else 1.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx - 3.0 * big, y0 + 5.0), Vector2(tx + 3.0 * big, y0 + 5.0),
			Vector2(tx, y0 + 5.0 + 3.5 * big)]), BOSS_FRAME)
		draw_line(Vector2(tx - 2.0 * big, y0 + 5.5), Vector2(tx, y0 + 5.0 + 3.0 * big), BOSS_EDGE, 1.0)
	var blade := PackedVector2Array([
		Vector2(x0 - 6.0, y0 - 2.0), Vector2(x0 + 3.0, y0 - 1.0),
		Vector2(x1 - 3.0, y0 - 1.0), Vector2(x1 + 6.0, y0 - 2.0),
		Vector2(x1 - 1.0, y0 + 6.0), Vector2(x0 + 1.0, y0 + 6.0)])
	draw_colored_polygon(blade, BOSS_FRAME)
	var edge := blade.duplicate()
	edge.append(blade[0])
	draw_polyline(edge, BOSS_EDGE, 1.0)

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
	var ex := inner.position.x + inner.size.x * LastBossConfig.ENRAGE_HP_RATIO
	draw_line(Vector2(ex, y0), Vector2(ex, y0 + 5.0), Color(1, 1, 1, 0.45), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, y0 - 1.5), Vector2(cx + 1.5, y0 + 0.5), Vector2(cx, y0 + 2.0), Vector2(cx - 1.5, y0 + 0.5)]),
		Color(0.55, 0.2, 0.15))


## Skill Amora yang sedang dipakai -> SOROTAN besar sekali, lalu chip menetap.
## Kalau ada KOMBO, keduanya disebut ("JURUS MATA + JARING PETIR").
func _move_labels() -> PackedStringArray:
	var out: PackedStringArray = []
	if not _boss_ok() or not last_boss.is_alive():
		return out
	if last_boss.is_casting() and last_boss.current_skill != &"":
		var label := String(SKILL_LABEL.get(last_boss.current_skill, ""))
		if label != "":
			out.append(label)
	if last_boss.combo_skill != &"":
		var combo := String(SKILL_LABEL.get(last_boss.combo_skill, ""))
		if combo != "":
			out.append(combo)
	return out


## Chip di bawah bar: keadaan Bara (TERSEDOT / BUTA) didahulukan, lalu skill
## Amora, lalu MARAH.
func _draw_status(vs: Vector2) -> void:
	if not _boss_ok() or last_boss.dead:
		return
	var cx := vs.x * 0.5
	var fs := STATUS_SIZE
	var a := _arena_last()
	if a != null:
		if a.is_player_rooted():
			_draw_chip(Vector2(cx, STATUS_Y), "TERSEDOT %.1f" % a.root_left(), fs,
				Color(0.78, 0.6, 1.0), "TERSEDOT 0.0")
			return
		if a.is_player_blinded():
			var txt := "BUTA + LAMBAT" if a.is_player_slowed() else "BUTA"
			_draw_chip(Vector2(cx, STATUS_Y), txt, fs, Color(1.0, 0.45, 0.5), "BUTA + LAMBAT")
			return
	var labels := _move_labels()
	if not labels.is_empty():
		if _move_call_left > 0.0:
			return   # sorotan sedang menyebut skill yang sama: jangan dobel
		# Kombo (dua skill sekaligus) diberi warna khas supaya terasa berbeda.
		var col: Color = SKILL_COLOR.get(last_boss.current_skill, COLOR_TEXT)
		if labels.size() > 1:
			col = Color(1.0, 0.72, 0.45)
		_draw_chip(Vector2(cx, STATUS_Y), " + ".join(labels), fs, col, "")
	elif last_boss.is_enraged():
		_draw_chip(Vector2(cx, STATUS_Y), "MARAH", fs, COLOR_BOSS_NAME_ENRAGED, "")
