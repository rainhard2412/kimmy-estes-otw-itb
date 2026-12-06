class_name GameFont
extends RefCounted
## FONT GAME — satu tempat untuk semua font di game ini.
##
## Semua font SIL Open Font License 1.1 (bebas dipakai, termasuk lomba &
## komersial). Kredit lengkap: `asset/Font/KREDIT_FONT.md`.
##
##   DIALOG   Pixelify Sans (Stefie Justprince) — pixel-art tapi tetap terbaca
##            untuk kalimat Indonesia panjang.
##   UI/NAMA  Rajdhani (Indian Type Foundry) — sci-fi, tegas, hemat tempat.
##   JUDUL    Oxanium (Severin Meyer) — judul bab, nama bos.
##   ANGKA    Orbitron (Matt McInerney) — skor & HUD.
##   TERMINAL VT323 (Peter Hull) — teks layar komputer / log.
##
## Kalau sebuah file font belum ada, fungsi di sini mengembalikan null dan
## pemanggil otomatis memakai font bawaan Godot (tidak error).
##
## Pakai:
##     GameFont.dialog()            # FontFile / FontVariation
##     GameFont.ui("bold")
##     GameFont.pasang(control)      # font UI untuk satu subtree Control
##     GameFont.pasang_dialog(box)   # DialogueBox

const DIR := "res://asset/Font/"

# path file tiap keluarga
const PIXELIFY := DIR + "PixelifySans/PixelifySans[wght].ttf"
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

## Font DIALOG (Pixelify Sans). `berat`: "regular" / "medium" / "bold".
static func dialog(berat := "regular") -> Font:
	var wght := 400.0
	if berat == "bold":
		wght = 700.0
	elif berat == "medium":
		wght = 500.0
	return _bobot(PIXELIFY, wght)


## Font DIALOG miring (suara hati): Pixelify Sans dimiringkan lewat skew.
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


## Theme ber-font DIALOG (Pixelify Sans) — untuk kotak dialog.
static func tema_dialog() -> Theme:
	if _tema_dialog == null:
		_tema_dialog = Theme.new()
		var f := dialog("regular")
		if f != null:
			_tema_dialog.default_font = f
	return _tema_dialog


## Pasang font UI ke sebuah Control (dan semua anak Control-nya).
static func pasang(control: Control) -> void:
	if control != null and ui("medium") != null:
		control.theme = tema_ui()


## Pasang font ke DialogueBox: teks pakai font dialog, nama pakai font UI.
## DialogueBox adalah CanvasLayer, jadi theme dipasang ke anak "Box".
static func pasang_dialog(box: Node) -> void:
	if box == null or dialog("regular") == null:
		return
	var kotak := box.get_node_or_null("Box") as Control
	if kotak == null:
		return
	kotak.theme = tema_dialog()
	var teks := kotak.get_node_or_null("Text")
	if teks != null:
		var it := dialog_italic()
		if it != null:
			teks.add_theme_font_override("italics_font", it)
		var tebal := dialog("bold")
		if tebal != null:
			teks.add_theme_font_override("bold_font", tebal)
	# Nama karakter: font UI yang tegas, bukan font pixel.
	var nama := kotak.get_node_or_null("NameTag/Name") as Control
	if nama != null:
		var f := ui("bold")
		if f != null:
			nama.add_theme_font_override("font", f)
