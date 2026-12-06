class_name TutorialArena
extends Node
## TUTORIAL PERTARUNGAN PERTAMA (mimpi pembuka Bab 1).
##
## Dipasang sebagai anak arena (BattleArena). Memandu pemain langkah demi langkah
## dengan panel petunjuk di atas layar. Langkah yang butuh perhatian penuh
## MEMBEKUKAN dunia (`arena.paused = true`) sampai pemain melakukannya — jadi
## musuh "membeku" di tengah serangan dan pemain disuruh menekan tombolnya.
##
## Urutan (permintaan pemilik 6 Des 2026):
##   0 BIDIK     pilih Auto-aim NYALA / MATI (tombol di panel; bisa diubah lagi
##               nanti lewat F1 / panel kontrol)
##   1 SERANG    "Tekan [Z] untuk menyerang" — musuh lemah, mati dalam beberapa pukulan
##   2 TAHAN     musuh mulai menyerang -> WAKTU DIBEKUKAN di tengah ancang-ancang ->
##               "Tahan [Shift] untuk menyalakan perisai" -> pemain menahan -> lanjut
##   3 DASH      "Tekan [Spasi / X] untuk menghindar (kebal sesaat)"
##   4 SPRINT    "Tahan [Shift]..." gerak + sprint: "Tahan [Ctrl?]" (lihat ArenaInput.SPRINT)
##   5 SELESAI   panel hilang, pertarungan biasa dilanjutkan
##
## Tombol ditampilkan sesuai pengaturan pemain (ArenaInput.binding_text), jadi kalau
## pemain mengubah tombol, petunjuk ikut benar.
##
## Tidak mengubah battle-new/: hanya membaca state arena/pemain/musuh, mengatur
## `arena.paused`, dan menulis ke HUD lewat `arena._hud` (sudah dipakai Bab 1).

signal selesai
signal langkah_berubah(nomor: int)

enum Langkah { BIDIK, SERANG, TAHAN, DASH, SPRINT, SELESAI }

const WARNA_JUDUL := Color(1.0, 0.85, 0.5)
const WARNA_TEKS := Color(0.93, 0.96, 1.0)
const WARNA_KUNCI := Color(0.55, 1.0, 0.7)
const WARNA_BAHAYA := Color(1.0, 0.45, 0.4)

## Berapa kali pemain harus memukul di langkah SERANG.
const PUKUL_TARGET := 3
## Lama menahan guard di langkah TAHAN (detik).
const TAHAN_TARGET := 0.6
## Jarak gerak yang dihitung "sprint" (px) di langkah SPRINT.
const SPRINT_JARAK := 90.0

var arena: BattleArena = null
var langkah := Langkah.BIDIK
var aktif := false

var _layer: CanvasLayer
var _panel: PanelContainer
var _judul: Label
var _teks: Label
var _kunci: Label
var _tombol_aim: Button
var _tombol_lanjut: Button

var _pukul := 0
var _tahan_t := 0.0
var _sprint_jarak := 0.0
var _posisi_lalu := Vector2.ZERO
var _musuh_beku: ArenaEnemy = null
var _sudah_dash := false
var _dibekukan := false
## > 0 = sedang menahan transisi antar langkah (detik); langkah tidak mengecek apa-apa.
var _jeda := 0.0
## Sudah pernah ada musuh hidup di langkah SERANG (supaya "musuh habis" sah).
var _pernah_ada_musuh := false


static func pasang(untuk: BattleArena) -> TutorialArena:
	var t := TutorialArena.new()
	t.arena = untuk
	t.name = "TutorialArena"
	untuk.add_child(t)
	return t


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # tetap jalan saat arena dibekukan
	# Pastikan tombol sudah dimuat sebelum menampilkan / mengubah apa pun: tanpa ini
	# ArenaInput.save() bisa menulis slot kosong ke file pengaturan pemain.
	ArenaInput.ensure_loaded()
	_bangun_panel()
	await get_tree().process_frame
	if not is_instance_valid(arena):
		return
	_mulai()


func _exit_tree() -> void:
	if is_instance_valid(arena) and _dibekukan:
		arena.paused = false


# ------------------------------------------------------------------ panel

func _bangun_panel() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 14
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameFont.pasang(root)
	_layer.add_child(root)

	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.custom_minimum_size = Vector2(226, 0)
	_panel.position = Vector2(-113, 24)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.11, 0.93)
	sb.border_color = Color(0.45, 0.85, 1.0, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(5)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 4
	_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_panel.add_child(v)
	_judul = _label("", 8, WARNA_JUDUL, GameFont.judul("bold"))
	v.add_child(_judul)
	_teks = _label("", 7, WARNA_TEKS, GameFont.ui("medium"))
	_teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_teks.custom_minimum_size = Vector2(214, 0)
	v.add_child(_teks)
	_kunci = _label("", 9, WARNA_KUNCI, GameFont.ui("bold"))
	_kunci.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_kunci)

	var baris := HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 4)
	v.add_child(baris)
	_tombol_aim = _tombol("")
	_tombol_aim.pressed.connect(_ganti_aim)
	baris.add_child(_tombol_aim)
	_tombol_lanjut = _tombol("LANJUT")
	_tombol_lanjut.pressed.connect(_lanjut_dari_bidik)
	baris.add_child(_tombol_lanjut)
	_panel.hide()


func _label(t: String, ukuran: int, warna: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	if font != null:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _tombol(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(70, 12)
	b.add_theme_font_size_override("font_size", 7)
	var f := GameFont.ui("bold")
	if f != null:
		b.add_theme_font_override("font", f)
	return b


func _tampil(judul: String, teks: String, kunci := "") -> void:
	_judul.text = judul
	_teks.text = teks
	_kunci.text = kunci
	_kunci.visible = kunci != ""
	_panel.show()
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.2)


## Nama tombol sesuai pengaturan pemain. Di cerita Z = serang & X = dash juga
## aktif (lihat Bab1Arena.TOMBOL_CERITA), jadi ikut disebut.
func _tombol_teks(aksi: StringName) -> String:
	var t := ArenaInput.binding_text(aksi)
	if aksi == ArenaInput.ATTACK:
		t = "Z / " + t
	elif aksi == ArenaInput.DASH:
		t = "X / " + t
	return "[%s]" % t


# ------------------------------------------------------------------ alur

func _mulai() -> void:
	aktif = true
	arena._player.attacked.connect(_on_pemain_menyerang)
	_posisi_lalu = arena._player.global_position
	_masuk(Langkah.BIDIK)


func _masuk(l: int) -> void:
	langkah = l
	_jeda = 0.0
	langkah_berubah.emit(l)
	_tombol_aim.visible = l == Langkah.BIDIK
	_tombol_lanjut.visible = l == Langkah.BIDIK
	match l:
		Langkah.BIDIK:
			# Dunia dibekukan sampai pemain memilih cara membidik.
			_bekukan(true)
			_tampil("TUTORIAL  1/5  -  MEMBIDIK",
				"Serangan dasar bisa membidik OTOMATIS ke musuh terdekat. Matikan kalau kamu mau membidik sendiri dengan mouse. Bisa diubah lagi kapan saja lewat %s." % _tombol_teks(ArenaInput.CONTROLS))
			_segarkan_aim()
		Langkah.SERANG:
			_bekukan(false)
			_pukul = 0
			_pernah_ada_musuh = false
			_tampil("TUTORIAL  2/5  -  SERANG",
				"Pukul musuh sampai habis.",
				"Tekan %s  (%d/%d)" % [_tombol_teks(ArenaInput.ATTACK), _pukul, PUKUL_TARGET])
			arena._hud.show_hint("")
		Langkah.TAHAN:
			_tahan_t = 0.0
			_musuh_beku = null
			_tampil("TUTORIAL  3/5  -  PERISAI",
				"Musuh akan menyerang. Saat waktu berhenti, nyalakan perisai!",
				"")
			# Musuh baru yang akan menyerang (pemain harus melihatnya dulu).
			_munculkan_musuh_penyerang()
		Langkah.DASH:
			_bekukan(false)
			_sudah_dash = false
			_tampil("TUTORIAL  4/5  -  DASH",
				"Dash membuatmu kebal sesaat. Pakai untuk menembus serangan.",
				"Tekan %s" % _tombol_teks(ArenaInput.DASH))
		Langkah.SPRINT:
			_sprint_jarak = 0.0
			_posisi_lalu = arena._player.global_position
			_tampil("TUTORIAL  5/5  -  LARI CEPAT",
				"Tahan tombol sprint sambil bergerak. Sprint menguras mana, jadi pakai seperlunya.",
				"Tahan %s + gerak" % _tombol_teks(ArenaInput.SPRINT))
		Langkah.SELESAI:
			_bekukan(false)
			_tampil("TUTORIAL SELESAI", "Bagus! Sekarang habisi sisa musuhnya.", "")
			get_tree().create_timer(2.2).timeout.connect(_tutup)


func _tutup() -> void:
	aktif = false
	if is_instance_valid(_panel):
		var t := create_tween()
		t.tween_property(_panel, "modulate:a", 0.0, 0.3)
		t.tween_callback(_panel.hide)
	selesai.emit()


func _bekukan(on: bool) -> void:
	if not is_instance_valid(arena):
		return
	if on and not _dibekukan:
		_dibekukan = true
		arena.paused = true
	elif not on and _dibekukan:
		_dibekukan = false
		arena.paused = false


# ------------------------------------------------------------------ langkah 1: bidik

func _segarkan_aim() -> void:
	_tombol_aim.text = "AUTO-AIM: %s" % ("NYALA" if ArenaInput.auto_aim else "MATI")


func _ganti_aim() -> void:
	ArenaInput.set_auto_aim(not ArenaInput.auto_aim)
	_segarkan_aim()


func _lanjut_dari_bidik() -> void:
	if langkah == Langkah.BIDIK:
		_masuk(Langkah.SERANG)


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	if not aktif or not is_instance_valid(arena) or arena._over:
		return
	if _jeda > 0.0:
		_jeda -= delta
		if _jeda <= 0.0:
			_jeda = 0.0
			_setelah_jeda()
		return
	match langkah:
		Langkah.SERANG:
			_cek_serang()
		Langkah.TAHAN:
			_cek_tahan(delta)
		Langkah.DASH:
			_cek_dash()
		Langkah.SPRINT:
			_cek_sprint()


func _input(event: InputEvent) -> void:
	if not aktif:
		return
	if langkah == Langkah.DASH and event.is_action_pressed(ArenaInput.DASH):
		if not arena.paused and arena._player.state == ArenaPlayer.State.DASH:
			_sudah_dash = true


## Pukulan dihitung dari serangan yang BENAR-BENAR terjadi (sinyal pemain), bukan
## dari tombol yang ditekan: di detik intro arena tombol belum berfungsi.
func _on_pemain_menyerang(_arah: Vector2) -> void:
	if aktif and langkah == Langkah.SERANG:
		_pukul += 1


func _cek_serang() -> void:
	_kunci.text = "Tekan %s  (%d/%d)" % [_tombol_teks(ArenaInput.ATTACK), mini(_pukul, PUKUL_TARGET), PUKUL_TARGET]
	# Musuh baru dianggap "habis" kalau SEBELUMNYA pernah ada (di detik pertama
	# gelombang belum muncul, dan itu tidak boleh melompati langkah ini).
	var ada := not arena.living_enemies().is_empty()
	if ada:
		_pernah_ada_musuh = true
	if _pukul >= PUKUL_TARGET or (_pernah_ada_musuh and not ada):
		_masuk(Langkah.TAHAN)


# ------------------------------------------------------------------ langkah 3: tahan (waktu dibekukan)

func _munculkan_musuh_penyerang() -> void:
	# Pakai musuh yang sudah ada kalau masih hidup; kalau tidak, minta arena memunculkan satu.
	var hidup := arena.living_enemies()
	if not hidup.is_empty():
		_musuh_beku = hidup[0]
	_menunggu_ancang()


## Tunggu sampai musuh masuk ancang-ancang (WINDUP), lalu bekukan dunia.
func _menunggu_ancang() -> void:
	var batas := 12.0
	while is_inside_tree() and aktif and langkah == Langkah.TAHAN and batas > 0.0:
		if _musuh_beku == null or not is_instance_valid(_musuh_beku) or not _musuh_beku.is_alive():
			var hidup := arena.living_enemies()
			_musuh_beku = hidup[0] if not hidup.is_empty() else null
		if _musuh_beku != null and _musuh_beku.state == ArenaEnemy.State.WINDUP:
			break
		await get_tree().process_frame
		batas -= get_process_delta_time()
	if not is_inside_tree() or not aktif or langkah != Langkah.TAHAN:
		return
	# Tidak ada musuh yang menyerang dalam batas waktu: bekukan saja, supaya pemain tetap belajar.
	_bekukan(true)
	_kunci.visible = true
	_judul.text = "TUTORIAL  3/5  -  PERISAI"
	_teks.text = "WAKTU BERHENTI! Musuh akan menyerang. Tahan tombol perisai untuk menahan serangannya."
	_kunci.text = "Tahan %s" % _tombol_teks(ArenaInput.GUARD)
	_kunci.add_theme_color_override("font_color", WARNA_BAHAYA)
	if _musuh_beku != null and is_instance_valid(_musuh_beku):
		ArenaFx.ring(arena.fx_layer(), _musuh_beku.center(), 26.0, Color(1.0, 0.4, 0.3), 0.6)


func _cek_tahan(delta: float) -> void:
	if not _dibekukan:
		return
	if Input.is_action_pressed(ArenaInput.GUARD):
		_tahan_t += delta
		_kunci.text = "Tahan %s  ...  %d%%" % [_tombol_teks(ArenaInput.GUARD),
			int(clampf(_tahan_t / TAHAN_TARGET, 0.0, 1.0) * 100.0)]
		if _tahan_t >= TAHAN_TARGET:
			# Perisai nyala: waktu jalan lagi, musuh menyerang & serangannya tertahan.
			arena._player.set_guarding(true)
			_kunci.add_theme_color_override("font_color", WARNA_KUNCI)
			_kunci.text = "Perisai menyala!"
			_bekukan(false)
			arena._hud.show_banner("PERISAI NYALA!", 1.0)
			_jeda = 1.8   # beri waktu melihat serangannya tertahan, lalu ke DASH
	else:
		_tahan_t = maxf(_tahan_t - delta * 2.0, 0.0)


## Jeda transisi habis: pindah ke langkah berikutnya sesuai langkah sekarang.
func _setelah_jeda() -> void:
	match langkah:
		Langkah.TAHAN:
			_masuk(Langkah.DASH)
		Langkah.DASH:
			_masuk(Langkah.SPRINT)


# ------------------------------------------------------------------ langkah 4 & 5

func _cek_dash() -> void:
	if _sudah_dash or arena._player.state == ArenaPlayer.State.DASH:
		_sudah_dash = true
		_kunci.text = "Mantap!"
		_jeda = 0.9


func _cek_sprint() -> void:
	var p := arena._player
	var gerak := p.global_position.distance_to(_posisi_lalu)
	_posisi_lalu = p.global_position
	if p.sprinting and gerak > 0.2 and p.velocity.length() > 5.0:
		_sprint_jarak += gerak
	_kunci.text = "Tahan %s + gerak  (%d%%)" % [_tombol_teks(ArenaInput.SPRINT),
		int(clampf(_sprint_jarak / SPRINT_JARAK, 0.0, 1.0) * 100.0)]
	if _sprint_jarak >= SPRINT_JARAK:
		_masuk(Langkah.SELESAI)
