class_name PanelCerita
extends Control
## PANEL "MULAI STORY" di main menu — satu layar, tiga pilihan, gaya sama dengan
## kotak LANJUT / MULAI BARU dan kartu PILIH MODE (meminjam StyleBox tombol
## KEMBALI & kartu STORY milik MainMenuAwal, jadi tampilannya senada).
##
## Isi:
##   1. TINGKAT KESULITAN  [ NORMAL MODE ] [ BABY MODE ]
##   2. BAB                [ Lanjut ] [ Chapter 1 ] [ Chapter 2 ] [ 3 ] [ 4 ]
##                         bab yang belum terbuka digembok (lihat Kemajuan)
##   3. [ MULAI ]  [ KEMBALI ]
##
## Hasilnya dikirim lewat sinyal `dipilih(bab, lanjut, difficulty)`:
##   bab        1..4, bab yang dipilih (dimulai dari AWAL bab itu)
##   lanjut     true = lanjutkan dari titik simpan (abaikan `bab`)
##   difficulty GameState.Difficulty
##
## Dibangun lewat kode (MainMenuAwal.tscn tidak perlu diubah).

signal dipilih(bab: int, lanjut: bool, difficulty: int)
signal batal

const LEBAR := 232.0
const WARNA_JUDUL := Color(1.0, 0.85, 0.5)
const WARNA_INFO := Color(0.78, 0.85, 1.0)
const WARNA_KUNCI := Color(0.5, 0.52, 0.6)
const WARNA_PILIH := Color(0.55, 1.0, 0.7)

var _stylebox_panel: StyleBox
var _tombol_styles := {}        # nama gaya -> StyleBox
var _tombol_warna := {}         # nama warna -> Color

var _difficulty := GameState.Difficulty.NORMAL
var _bab := 1
var _lanjut := false
var _ada_simpanan := false

var _btn_diff: Array[Button] = []
var _btn_bab: Dictionary = {}   # 0 = lanjut, 1..4
var _label_diff: Label
var _label_bab: Label
var _label_info: Label
var _btn_mulai: Button
var _btn_batal: Button


## `kartu` = tombol kartu STORY (sumber gaya panel), `tombol` = tombol KEMBALI.
static func buat(kartu: Button, tombol: Button, ringkasan_simpanan: String) -> PanelCerita:
	var p := PanelCerita.new()
	p._stylebox_panel = kartu.get_theme_stylebox("normal")
	for gaya in ["normal", "hover", "pressed", "focus", "disabled"]:
		p._tombol_styles[gaya] = tombol.get_theme_stylebox(gaya if gaya != "disabled" else "normal")
	for w in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		p._tombol_warna[w] = tombol.get_theme_color(w)
	p._ada_simpanan = ringkasan_simpanan != ""
	p._lanjut = p._ada_simpanan
	p._susun(ringkasan_simpanan)
	return p


func _susun(ringkasan: String) -> void:
	name = "PanelCerita"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.01, 0.03, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var isi := Control.new()
	isi.name = "Isi"
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	isi.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(isi)

	var bingkai := PanelContainer.new()
	bingkai.name = "Bingkai"
	bingkai.custom_minimum_size = Vector2(LEBAR, 150)
	bingkai.position = Vector2(-LEBAR * 0.5, -78)
	bingkai.add_theme_stylebox_override("panel", _stylebox_panel)
	isi.add_child(bingkai)

	var baris := VBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 3)
	bingkai.add_child(baris)

	baris.add_child(_teks("MULAI STORY", 9, WARNA_JUDUL, GameFont.judul("bold")))

	# --- 1. kesulitan
	baris.add_child(_teks("TINGKAT KESULITAN", 6, WARNA_INFO, GameFont.ui("semibold")))
	var diff := HBoxContainer.new()
	diff.alignment = BoxContainer.ALIGNMENT_CENTER
	diff.add_theme_constant_override("separation", 6)
	baris.add_child(diff)
	for d in [GameState.Difficulty.NORMAL, GameState.Difficulty.BABY]:
		var b := _tombol(GameState.DIFFICULTY_NAMES[d], Vector2(84, 14), 7)
		b.toggle_mode = true
		b.pressed.connect(_pilih_diff.bind(d))
		diff.add_child(b)
		_btn_diff.append(b)
	_label_diff = _teks("", 5, WARNA_INFO, GameFont.ui("regular"))
	_label_diff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_diff.custom_minimum_size = Vector2(LEBAR - 28, 14)
	baris.add_child(_label_diff)

	# --- 2. bab
	baris.add_child(_teks("MULAI DARI", 6, WARNA_INFO, GameFont.ui("semibold")))
	var bab := HBoxContainer.new()
	bab.alignment = BoxContainer.ALIGNMENT_CENTER
	bab.add_theme_constant_override("separation", 3)
	baris.add_child(bab)
	if _ada_simpanan:
		var l := _tombol("LANJUT", Vector2(40, 14), 6)
		l.toggle_mode = true
		l.pressed.connect(_pilih_bab.bind(0))
		bab.add_child(l)
		_btn_bab[0] = l
	for n in range(1, Kemajuan.BAB_TERAKHIR + 1):
		var b := _tombol("BAB %d" % n, Vector2(30, 14), 6)
		b.toggle_mode = true
		b.pressed.connect(_pilih_bab.bind(n))
		bab.add_child(b)
		_btn_bab[n] = b
	_label_bab = _teks("", 5, WARNA_INFO, GameFont.ui("regular"))
	_label_bab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_bab.custom_minimum_size = Vector2(LEBAR - 28, 14)
	_label_bab.text = ringkasan
	baris.add_child(_label_bab)

	# --- 3. aksi
	var aksi := HBoxContainer.new()
	aksi.alignment = BoxContainer.ALIGNMENT_CENTER
	aksi.add_theme_constant_override("separation", 8)
	baris.add_child(aksi)
	_btn_mulai = _tombol("MULAI", Vector2(60, 15), 8)
	_btn_mulai.pressed.connect(_mulai)
	aksi.add_child(_btn_mulai)
	_btn_batal = _tombol("KEMBALI", Vector2(60, 15), 8)
	_btn_batal.pressed.connect(func() -> void: batal.emit())
	aksi.add_child(_btn_batal)

	_perbarui()


## Dipanggil menu tiap panel dibuka: kunci/buka bab sesuai Kemajuan.
func segarkan(ringkasan_simpanan: String) -> void:
	_ada_simpanan = ringkasan_simpanan != ""
	if _label_bab != null and _ada_simpanan:
		_label_bab.text = ringkasan_simpanan
	if not _ada_simpanan and _lanjut:
		_lanjut = false
		_bab = 1
	_perbarui()


func fokus() -> void:
	_btn_mulai.grab_focus()


# ------------------------------------------------------------------ logika

func _pilih_diff(d: int) -> void:
	_difficulty = d
	_perbarui()


func _pilih_bab(n: int) -> void:
	if n == 0:
		_lanjut = true
		return _perbarui()
	if not Kemajuan.bab_terbuka(n):
		return _perbarui()   # digembok: abaikan
	_lanjut = false
	_bab = n
	_perbarui()


func _mulai() -> void:
	var bab := _bab
	if _lanjut and not _ada_simpanan:
		_lanjut = false
	dipilih.emit(bab, _lanjut, _difficulty)


func _perbarui() -> void:
	for i in _btn_diff.size():
		_beri_gaya(_btn_diff[i], i == _difficulty, false)
	_label_diff.text = String(GameState.DIFFICULTY_DESC.get(_difficulty, ""))
	for n: int in _btn_bab:
		var b: Button = _btn_bab[n]
		if n == 0:
			_beri_gaya(b, _lanjut, false)
			continue
		var buka := Kemajuan.bab_terbuka(n)
		b.text = ("BAB %d" % n) if buka else "BAB %d x" % n
		_beri_gaya(b, (not _lanjut) and _bab == n, not buka)
	if _lanjut:
		return
	var t := ""
	if not Kemajuan.bab_terbuka(_bab):
		t = Kemajuan.syarat_bab(_bab).replace("\n", " ")
	_label_bab.text = t if t != "" else "Chapter %d dimulai dari awal." % _bab


func _beri_gaya(b: Button, terpilih: bool, terkunci: bool) -> void:
	b.button_pressed = terpilih
	b.modulate = Color(WARNA_PILIH) if terpilih else (Color(WARNA_KUNCI) if terkunci else Color.WHITE)


# ------------------------------------------------------------------ pembuat

func _teks(t: String, ukuran: int, warna: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


func _tombol(t: String, ukuran: Vector2, fs: int) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = ukuran
	b.add_theme_font_size_override("font_size", fs)
	var f := GameFont.ui("bold")
	if f != null:
		b.add_theme_font_override("font", f)
	for gaya in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(gaya, _tombol_styles[gaya])
	b.add_theme_stylebox_override("hover_pressed", _tombol_styles["pressed"])
	for w in _tombol_warna:
		b.add_theme_color_override(w, _tombol_warna[w])
	b.mouse_entered.connect(b.grab_focus)
	return b
