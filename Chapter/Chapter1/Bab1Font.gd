class_name Bab1Font
extends RefCounted
## Font Poppins untuk Bab 1 (uji coba — baru dipakai di folder Chapter).
##
## File font ada di asset/Font/Poppins/ (SIL Open Font License, lihat OFL.txt).
## Dipasang lewat kode dengan menaruh Theme ber-default_font Poppins pada
## subtree Control yang kita buat sendiri, jadi TIDAK ada file ui/ atau
## battle-new/ yang diubah. Kalau nanti pemilik suka, tinggal pasang Theme ini
## ke seluruh game lewat Project Settings > gui/theme.
##
## Semua resource di-cache (dibuat sekali, dipakai ulang).

const DIR := "res://asset/Font/Poppins/"

static var _regular: FontFile
static var _medium: FontFile
static var _bold: FontFile
static var _italic: FontFile
static var _tema: Theme


## Font Poppins, berat: "regular" / "medium" / "bold" / "italic".
## null kalau filenya belum ada (game memakai font bawaan, tidak error).
static func font(berat := "regular") -> FontFile:
	match berat:
		"bold":
			if _bold == null:
				_bold = _muat("Poppins-Bold.ttf")
			return _bold
		"medium":
			if _medium == null:
				_medium = _muat("Poppins-Medium.ttf")
			return _medium
		"italic":
			if _italic == null:
				_italic = _muat("Poppins-Italic.ttf")
			return _italic
		_:
			if _regular == null:
				_regular = _muat("Poppins-Regular.ttf")
			return _regular


static func _muat(nama: String) -> FontFile:
	var path := DIR + nama
	if not ResourceLoader.exists(path):
		push_warning("Bab1Font: %s belum ada, pakai font bawaan" % path)
		return null
	return load(path) as FontFile


## Theme dengan Poppins sebagai font bawaan. Ukuran tiap label TIDAK diubah
## (tetap dari override masing-masing), hanya bentuk hurufnya.
static func tema() -> Theme:
	if _tema == null:
		_tema = Theme.new()
		var f := font("regular")
		if f != null:
			_tema.default_font = f
	return _tema


## Pasang Poppins ke sebuah Control (dan semua anak Control-nya).
static func pasang(control: Control) -> void:
	if control != null and font("regular") != null:
		control.theme = tema()


## Pasang Poppins ke DialogueBox: teks biasa lewat theme, dan teks miring
## (suara hati) diganti ke Poppins-Italic supaya ikut berubah juga.
## DialogueBox adalah CanvasLayer, jadi theme dipasang ke anak "Box" (Control).
static func pasang_dialog(box: Node) -> void:
	if box == null or font("regular") == null:
		return
	var kotak := box.get_node_or_null("Box") as Control
	if kotak == null:
		return
	kotak.theme = tema()
	var teks := kotak.get_node_or_null("Text")
	if teks != null:
		var it := font("italic")
		if it != null:
			teks.add_theme_font_override("italics_font", it)
		else:
			# Tanpa file italic: miringkan Poppins biasa dengan skew.
			var fv := FontVariation.new()
			fv.base_font = font("regular")
			fv.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.22, 1), Vector2.ZERO)
			teks.add_theme_font_override("italics_font", fv)
