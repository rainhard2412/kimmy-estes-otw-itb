class_name ArenaHudBaru
extends BossHud
## UI pertarungan versi BOS dipakai untuk arena BIASA (bergelombang).
##
## `BossHud` (bos1-fase1/) sudah berisi seluruh tampilan yang diminta pemilik:
## tabung HP & mana tegak, ikon medali + skor, slot skill berbingkai baja,
## potret Bara dalam cincin bergemata, sorotan gaya "SUPER MASSIVE ATTACK",
## petunjuk kecil, dan panah penunjuk musuh di luar layar. Semuanya digambar
## lewat kode, tanpa aset baru.
##
## Yang kurang untuk pertarungan bergelombang: bar HP bos di atas layar hanya
## muncul kalau ada bos, jadi area atas kosong dan info "gelombang ke berapa /
## sisa musuh" hilang. Turunan ini mengisi kekosongan itu dengan panel tipis
## bergaya sama, dan di gelombang yang memang ada bosnya, bar bos tetap dipakai.
##
## `bos1-fase1/` dan `battle-new/` tidak diubah sama sekali.
##
## Pakai (menggantikan ArenaHud bawaan arena):
##     var hud := ArenaHudBaru.new()
##     hud.arena = self
##     _ui.add_child(hud)
## HUD lama tetap hidup (arena menulis banner/petunjuk/kilau slot ke sana) tapi
## disembunyikan oleh BossHud, dan HUD ini yang menggambar datanya.

## Warna panel gelombang (senada tabung & slot: baja kebiruan).
const WAVE_FRAME := Color(0.4, 0.43, 0.6)
const WAVE_BG := Color(0.05, 0.06, 0.14, 0.72)
const WAVE_TEXT := Color(0.9, 0.92, 1.0)
const WAVE_PIP_ON := Color(1.0, 0.85, 0.35)
const WAVE_PIP_NOW := Color(1.0, 0.55, 0.2)
const WAVE_PIP_OFF := Color(0.26, 0.28, 0.4)
const ENEMY_TEXT := Color(1.0, 0.55, 0.45)

## Titik tengah panel gelombang (sejajar tempat nama bos berada).
const WAVE_Y := 11.0

## true = pertarungan tanpa akhir: panel menulis "Gelombang 7" (tanpa total),
## karena daftar gelombangnya terus disambung. Diisi arena Endless.
var endless := false


func _draw() -> void:
	super()
	# Bar bos memakai bagian atas layar; kalau ada bos, jangan ditimpa.
	if boss != null and is_instance_valid(boss) and not boss.dead:
		return
	_draw_wave_panel(_vs())


## Panel tipis di atas-tengah: titik per gelombang + "Gelombang 2/3" +
## sisa musuh. Hanya digambar kalau arenanya memang bergelombang.
func _draw_wave_panel(vs: Vector2) -> void:
	if arena == null or not is_instance_valid(arena):
		return
	var total := arena.waves.size()
	if total <= 0:
		return
	var sekarang := clampi(_wave_index() + 1, 1, total)
	var sisa := arena.enemies_remaining()

	# Endless: daftar gelombang disambung terus, jadi "x/total" menyesatkan —
	# nomornya saja yang ditampilkan, dan titiknya hanya beberapa terakhir.
	var teks := "Gelombang %d" % sekarang if endless else "Gelombang %d/%d" % [sekarang, total]
	var fs := 8
	var w := _width(_font_status, teks, fs, _slant_status)
	# Titik gelombang di kiri teks, jumlah musuh di kanan.
	var pip_r := 1.8
	var pip_gap := 5.0
	# Jumlah titik: semua gelombang (biasa), atau 5 terakhir saja (endless).
	var pips := total if not endless else mini(sekarang, 5)
	var pips_w := pips * pip_gap
	var sisa_teks := "x%d" % sisa if sisa > 0 else ""
	var sisa_w := 0.0 if sisa_teks == "" else _width(_font_status, sisa_teks, 7, _slant_status) + 6.0
	var isi_w := pips_w + 5.0 + w + sisa_w
	var cx := vs.x * 0.5
	var x := cx - isi_w * 0.5

	# Latar miring senada chip status BossHud.
	var hgt := fs + 5.0
	var r := Rect2(Vector2(x - 6.0, WAVE_Y - hgt * 0.5), Vector2(isi_w + 12.0, hgt))
	var sk := 2.5
	var poly := PackedVector2Array([
		Vector2(r.position.x + sk, r.position.y), Vector2(r.end.x + sk, r.position.y),
		Vector2(r.end.x - sk, r.end.y), Vector2(r.position.x - sk, r.end.y)])
	draw_colored_polygon(poly, WAVE_BG)
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, Color(WAVE_FRAME, 0.7), 1.0)

	# Titik: gelombang yang sudah lewat menyala, yang sedang jalan berdenyut.
	# Di endless, titik terakhir selalu gelombang sekarang.
	var pip_offset := 0 if not endless else sekarang - pips
	for i in pips:
		var nomor := pip_offset + i + 1
		var pc := Vector2(x + pip_r + i * pip_gap, WAVE_Y)
		var col := WAVE_PIP_OFF
		if nomor < sekarang:
			col = WAVE_PIP_ON
		elif nomor == sekarang:
			var denyut := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 220.0)
			col = WAVE_PIP_NOW.lerp(Color(1.0, 0.95, 0.7), denyut)
		draw_circle(pc, pip_r, col)
		if nomor == sekarang:
			draw_arc(pc, pip_r + 1.6, 0.0, TAU, 12, Color(col, 0.6), 1.0)

	_draw_text_fx(_font_status, Vector2(x + pips_w + 5.0 + w * 0.5, WAVE_Y), teks,
		fs, _slant_status, WAVE_TEXT, 1)
	if sisa_teks != "":
		_draw_text_fx(_font_status, Vector2(x + isi_w - sisa_w * 0.5 + 1.0, WAVE_Y), sisa_teks,
			7, _slant_status, ENEMY_TEXT, 1)


## Gelombang yang sedang dimainkan (indeks 0). Dibaca dari spawner arena;
## -1 kalau belum mulai.
func _wave_index() -> int:
	var sp: Variant = arena.get("_spawner")
	if sp is WaveSpawner:
		return (sp as WaveSpawner).current
	return 0
