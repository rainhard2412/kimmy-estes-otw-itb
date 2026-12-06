class_name GameFont
extends RefCounted
## FONT GAME — satu tempat untuk semua font di game ini.
##
## Semua font SIL Open Font License 1.1 (bebas dipakai, termasuk lomba &
## komersial). Kredit lengkap: `asset/Font/KREDIT_FONT.md`.
##
##   DIALOG   Inter Regular (Inter Project Authors) — teks di kotak dialog
##            karakter; suara hati memakai Inter Italic asli.
##   NAMA     Aileron SemiBold — nama karakter di kotak dialog.
##   CERITA   Inter (isi/miring) + Aileron SemiBold (judul/tebal) — teks cerita
##            di luar kotak dialog: judul bab, penutup, minigame (lewat Bab1Font).
##   CADANGAN Pixelify Sans (Stefie Justprince) — hanya kalau file Inter/Aileron hilang.
##   UI       Rajdhani (Indian Type Foundry) — sci-fi, tegas, hemat tempat.
##   JUDUL    Oxanium (Severin Meyer) — judul bab, nama bos.
##   ANGKA    Orbitron (Matt McInerney) — skor & HUD.
##   TERMINAL VT323 (Peter Hull) — teks layar komputer / log.
##
## Kalau sebuah file font belum ada, fungsi di sini mengembalikan null dan
## pemanggil otomatis memakai font bawaan Godot (tidak error).
##
## Pakai:
##     GameFont.dialog_inter()      # Inter Regular (kotak dialog)
##     GameFont.nama()              # Aileron SemiBold (nama di kotak dialog)
##     GameFont.cerita("bold")      # teks cerita lain (judul bab, penutup, minigame)
##     GameFont.ui("bold")
##     GameFont.pasang(control)      # font UI untuk satu subtree Control
##     GameFont.pasang_dialog(box)   # DialogueBox

const DIR := "res://asset/Font/"

# path file tiap keluarga
const PIXELIFY := DIR + "PixelifySans/PixelifySans[wght].ttf"
const INTER_REGULAR := DIR + "Inter/Inter-Regular.woff2"
const INTER_ITALIC := DIR + "Inter/Inter-Italic.woff2"
const AILERON_SEMIBOLD := DIR + "Aileron/Aileron-SemiBold.woff2"
const RAJDHANI := {
	"regular": DIR + "Rajdhani/Rajdhani-Regular.ttf",
	"medium": DIR + "Rajdhani/Rajdhani-Medium.ttf",
	"bold": DIR + "Rajdhani/Rajdhani-Bold.ttf",
	"semibold": DIR + "Rajdhani/Rajdhani-SemiBold.ttf",
}
const OXANIUM := DIR + "Oxanium/Oxanium[wght].ttf"
const ORBITRON := DIR + "Orbitron/Orbitron[wght].ttf"
const VT323 := DIR + "VT323/VT323-Regular.ttf"
const JERSEY10 := DIR + "Jersey10/Jersey10-Regular.ttf"

static var _cache := {}
static var _tema_ui: Theme
static var _tema_dialog: Theme


static func _muat(path: String) -> FontFile:
	if _cache.has(path):
		return _cache[path]
	var f: FontFile = null
	if ResourceLoader.exists(path):
		f = load(path) as FontFile
	else:
		push_warning("GameFont: %s belum ada, pakai font bawaan" % path)
	_cache[path] = f
	return f


## Font variable dengan bobot tertentu (variable font pakai axis "wght").
static func _bobot(path: String, wght: float) -> Font:
	var dasar := _muat(path)
	if dasar == null:
		return null
	var key := "%s@%d" % [path, int(wght)]
	if _cache.has(key):
		return _cache[key]
	var fv := FontVariation.new()
	fv.base_font = dasar
	fv.variation_opentype = {"wght": wght}
	_cache[key] = fv
	return fv


# ------------------------------------------------------------------ keluarga

## Font cadangan Pixelify Sans. Dipakai cerita() hanya kalau Inter/Aileron
## hilang; untuk teks cerita pakai cerita(), untuk kotak dialog dialog_inter().
## `berat`: "regular" / "medium" / "bold".
static func dialog(berat := "regular") -> Font:
	var wght := 400.0
	if berat == "bold":
		wght = 700.0
	elif berat == "medium":
		wght = 500.0
	return _bobot(PIXELIFY, wght)


## Pixelify Sans miring (skew), untuk teks cerita umum.
static func dialog_italic() -> Font:
	if _cache.has("dialog_italic"):
		return _cache["dialog_italic"]
	var dasar := _muat(PIXELIFY)
	if dasar == null:
		return null
	var fv := FontVariation.new()
	fv.base_font = dasar
	fv.variation_opentype = {"wght": 400.0}
	fv.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	_cache["dialog_italic"] = fv
	return fv


## Font TEKS CERITA di luar kotak dialog: penutup bab, layar judul bab, minigame,
## HUD cerita. Dipakai lewat Bab1Font.font(). Regular/medium -> Inter Regular,
## italic -> Inter Italic, bold (judul, penekanan) -> Aileron SemiBold.
## Kalau file Inter/Aileron hilang, jatuh ke Pixelify Sans seperti dulu.
static func cerita(berat := "regular") -> Font:
	var f: Font = null
	match berat:
		"italic":
			f = dialog_inter_italic()
		"bold":
			f = nama()
			if f == ui("bold"):
				f = null
		_:
			f = dialog_inter("regular")
	if f != null:
		return f
	return dialog_italic() if berat == "italic" else dialog(berat)


## Font DIALOG KARAKTER di kotak dialog: Inter Regular. Inter hanya ada satu
## bobot di game ini; `berat` "bold" (teks [b]) ditebalkan sintetis supaya tetap
## beda dari teks biasa. Null kalau file Inter belum ada.
static func dialog_inter(berat := "regular") -> Font:
	var dasar := _muat(INTER_REGULAR)
	if dasar == null:
		return null
	if berat != "bold":
		return dasar
	if _cache.has("dialog_inter_bold"):
		return _cache["dialog_inter_bold"]
	var fv := FontVariation.new()
	fv.base_font = dasar
	fv.variation_embolden = 0.6
	_cache["dialog_inter_bold"] = fv
	return fv


## Inter Italic asli untuk suara hati. Cadangan: Inter Regular dimiringkan.
static func dialog_inter_italic() -> Font:
	var it := _muat(INTER_ITALIC)
	if it != null:
		return it
	var dasar := _muat(INTER_REGULAR)
	if dasar == null:
		return null
	if _cache.has("dialog_inter_skew"):
		return _cache["dialog_inter_skew"]
	var fv := FontVariation.new()
	fv.base_font = dasar
	fv.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	_cache["dialog_inter_skew"] = fv
	return fv


## Font NAMA karakter di kotak dialog: Aileron SemiBold. Kalau file hilang,
## jatuh ke Rajdhani Bold seperti sebelumnya.
static func nama() -> Font:
	var f := _muat(AILERON_SEMIBOLD)
	return f if f != null else ui("bold")


## Font UI / nama karakter / tombol (Rajdhani).
## `berat`: "regular" / "medium" / "semibold" / "bold".
static func ui(berat := "medium") -> Font:
	var path: String = RAJDHANI.get(berat, RAJDHANI["medium"])
	return _muat(path)


## Font JUDUL (Oxanium). `berat`: "medium" / "bold" / "extra".
static func judul(berat := "bold") -> Font:
	var wght := 700.0
	if berat == "medium":
		wght = 500.0
	elif berat == "extra":
		wght = 800.0
	return _bobot(OXANIUM, wght)


## Font ANGKA / HUD (Orbitron).
static func angka(berat := "bold") -> Font:
	return _bobot(ORBITRON, 700.0 if berat == "bold" else 500.0)


## Font TERMINAL / layar komputer (VT323).
static func terminal() -> Font:
	return _muat(VT323)


# ------------------------------------------------------------------ theme

## Theme ber-font UI (Rajdhani) — untuk HUD, panel, tombol.
static func tema_ui() -> Theme:
	if _tema_ui == null:
		_tema_ui = Theme.new()
		var f := ui("medium")
		if f != null:
			_tema_ui.default_font = f
	return _tema_ui


## Theme ber-font DIALOG (Inter Regular) — untuk kotak dialog.
static func tema_dialog() -> Theme:
	if _tema_dialog == null:
		_tema_dialog = Theme.new()
		var f := dialog_inter("regular")
		if f == null:
			f = dialog("regular")
		if f != null:
			_tema_dialog.default_font = f
	return _tema_dialog


## Pasang font UI ke sebuah Control (dan semua anak Control-nya).
static func pasang(control: Control) -> void:
	if control != null and ui("medium") != null:
		control.theme = tema_ui()


## Pasang font ke DialogueBox: teks pakai Inter, nama pakai Aileron SemiBold.
## DialogueBox adalah CanvasLayer, jadi theme dipasang ke anak "Box".
static func pasang_dialog(box: Node) -> void:
	if box == null or tema_dialog().default_font == null:
		return
	var kotak := box.get_node_or_null("Box") as Control
	if kotak == null:
		return
	kotak.theme = tema_dialog()
	var teks := kotak.get_node_or_null("Text") as RichTextLabel
	if teks != null:
		var ukuran := teks.get_theme_font_size("normal_font_size")
		var it := dialog_inter_italic()
		if it != null:
			teks.add_theme_font_override("italics_font", it)
			# [b] di dalam suara hati ([i]) memakai slot bold_italics.
			teks.add_theme_font_override("bold_italics_font", it)
			teks.add_theme_font_size_override("bold_italics_font_size", ukuran)
		var tebal := dialog_inter("bold")
		if tebal != null:
			teks.add_theme_font_override("bold_font", tebal)
			# Tanpa ini teks [b] memakai ukuran bawaan Godot (16) dan jadi raksasa.
			teks.add_theme_font_size_override("bold_font_size", ukuran)
	# Nama karakter: Aileron SemiBold.
	var label_nama := kotak.get_node_or_null("NameTag/Name") as Control
	if label_nama != null:
		var f := nama()
		if f != null:
			label_nama.add_theme_font_override("font", f)
