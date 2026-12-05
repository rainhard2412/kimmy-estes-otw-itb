class_name Pelarian3Hud
extends CanvasLayer
## HUD Adegan 3 (pengejaran di sabuk asteroid).
##
## Gaya mengikuti HUD arena yang sudah ada (bos1-fase1/BossHud): bilah &
## panel digambar lewat `_draw`, font Poppins (Bab1Font), tanpa aset gambar
## baru. Yang ditampilkan:
##   - INTEGRITAS LAMBUNG (bilah kiri atas, memerah saat kritis)
##   - hitungan detik sampai sektor berikutnya (kanan atas)
##   - banner tengah ("AWAS — SERUDUKAN!", "LOLOS!")
##   - petunjuk kontrol di bawah
##   - kilatan merah tepi layar saat lambung kena

const WARNA_PANEL := Color(0.07, 0.08, 0.13, 0.82)
const WARNA_TEPI := Color(0.45, 0.55, 0.78)
const WARNA_LAMBUNG := Color(0.45, 0.85, 1.0)
const WARNA_KRITIS := Color(1.0, 0.35, 0.3)
const WARNA_TEKS := Color(0.86, 0.9, 1.0)

var pelarian: Node

var _banner := ""
var _banner_sisa := 0.0
var _petunjuk := ""
var _petunjuk_sisa := 0.0
var _kilat := 0.0
## Peringatan besar pembuka ("BATARA KALA MENGEJAR!").
var _waspada := ""
var _waspada_sisa := 0.0
## Penanda "dikejar" di HUD menyala setelah peringatan pembuka.
var _dikejar := false
var _papan: Control
var _font_tebal: Font
var _font_biasa: Font


func _ready() -> void:
	layer = 20
	_font_tebal = Bab1Font.font("bold")
	_font_biasa = Bab1Font.font("medium")
	_papan = Control.new()
	_papan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_papan)
	_papan.draw.connect(_gambar)


func _process(delta: float) -> void:
	_banner_sisa = maxf(_banner_sisa - delta, 0.0)
	_petunjuk_sisa = maxf(_petunjuk_sisa - delta, 0.0)
	_waspada_sisa = maxf(_waspada_sisa - delta, 0.0)
	_kilat = maxf(_kilat - delta * 2.2, 0.0)
	if is_instance_valid(_papan):
		_papan.queue_redraw()


func banner(teks: String, lama := 1.6) -> void:
	_banner = teks
	_banner_sisa = lama


## Peringatan besar pembuka + menyalakan penanda "DIKEJAR" permanen di HUD.
func waspada(teks: String, lama := 3.0) -> void:
	_waspada = teks
	_waspada_sisa = lama
	_dikejar = true


func petunjuk(teks: String, lama := 5.0) -> void:
	_petunjuk = teks
	_petunjuk_sisa = lama


func kilat_rusak() -> void:
	_kilat = 1.0


func _gambar() -> void:
	if pelarian == null or not is_instance_valid(pelarian):
		return
	var vs: Vector2 = _papan.size
	var lambung: float = pelarian.lambung()
	var sisa: float = pelarian.sisa_waktu()

	# Kilatan merah di tepi layar saat lambung kena.
	if _kilat > 0.0:
		var a := _kilat * 0.35
		var tebal := 10.0
		_papan.draw_rect(Rect2(Vector2.ZERO, Vector2(vs.x, tebal)), Color(1, 0.2, 0.15, a))
		_papan.draw_rect(Rect2(Vector2(0, vs.y - tebal), Vector2(vs.x, tebal)), Color(1, 0.2, 0.15, a))
		_papan.draw_rect(Rect2(Vector2.ZERO, Vector2(tebal, vs.y)), Color(1, 0.2, 0.15, a))
		_papan.draw_rect(Rect2(Vector2(vs.x - tebal, 0), Vector2(tebal, vs.y)), Color(1, 0.2, 0.15, a))

	# --- Bilah integritas lambung (kiri atas).
	var kotak := Rect2(8.0, 8.0, 80.0, 9.0)
	_papan.draw_rect(kotak.grow(1.5), WARNA_PANEL)
	_papan.draw_rect(kotak.grow(1.5), WARNA_TEPI, false, 1.0)
	var isi := kotak
	isi.size.x = kotak.size.x * clampf(lambung / 100.0, 0.0, 1.0)
	var kritis := lambung <= 30.0
	var warna := WARNA_KRITIS if kritis else WARNA_LAMBUNG
	if kritis:
		# Berdenyut saat kritis.
		warna.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() / 180.0))
	_papan.draw_rect(isi, warna)
	_teks("LAMBUNG %d%%" % int(round(lambung)), Vector2(10.0, 26.0), 7, WARNA_TEKS, _font_biasa)

	# --- Penanda "DIKEJAR BATARA KALA" + meter JARAK (tengah atas).
	if _dikejar:
		var p := Vector2(vs.x * 0.5, 10.0)
		var denyut := 0.65 + 0.35 * absf(sin(Time.get_ticks_msec() / 260.0))
		_teks_tengah("◤ BATARA KALA MENGEJAR ◥", p, 6,
			Color(1.0, 0.4, 0.35, denyut), _font_biasa)
		var jarak: float = pelarian.jarak_bos() if pelarian.has_method("jarak_bos") else 1.0
		# Meter: kiri = bos, kanan = kapal. Isinya = jarak yang tersisa.
		var meter := Rect2(vs.x * 0.5 - 32.0, 16.0, 64.0, 4.0)
		_papan.draw_rect(meter.grow(1.0), WARNA_PANEL)
		var isi_m := meter
		isi_m.size.x = meter.size.x * jarak
		var dekat := jarak < 0.35
		var wm := WARNA_KRITIS if dekat else Color(1.0, 0.75, 0.4)
		if dekat:
			wm.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 120.0))
		_papan.draw_rect(isi_m, wm)
		_teks("BOS", Vector2(meter.position.x - 17.0, 19.5), 5, Color(1.0, 0.45, 0.4), _font_biasa)
		_teks("KITA", Vector2(meter.end.x + 3.0, 19.5), 5, WARNA_TEKS, _font_biasa)
		if dekat:
			_teks_tengah("DIA MENYUSUL! GAS KE KANAN!", Vector2(vs.x * 0.5, 31.0), 6,
				Color(1.0, 0.35, 0.3, wm.a), _font_tebal)

	# --- Hitungan detik ke sektor berikutnya (kanan atas).
	var detik := "%02d" % int(ceil(sisa))
	_teks("SEKTOR BERIKUTNYA", Vector2(vs.x - 104.0, 16.0), 6, Color(0.6, 0.66, 0.85), _font_biasa)
	_teks("%s detik" % detik, Vector2(vs.x - 104.0, 28.0), 9,
		WARNA_KRITIS if sisa <= 10.0 else WARNA_TEKS, _font_tebal)

	# --- Banner tengah.
	if _banner_sisa > 0.0 and _banner != "":
		var p := Vector2(vs.x * 0.5, vs.y * 0.3)
		_teks_tengah(_banner, p, 13, Color(1.0, 0.86, 0.5), _font_tebal)

	# --- Peringatan besar pembuka ("BATARA KALA MENGEJAR!").
	if _waspada_sisa > 0.0 and _waspada != "":
		var pw := Vector2(vs.x * 0.5, vs.y * 0.42)
		var denyut := 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() / 150.0))
		_teks_tengah(_waspada, pw, 15, Color(1.0, 0.3, 0.26, denyut), _font_tebal)

	# --- Petunjuk bawah.
	if _petunjuk_sisa > 0.0 and _petunjuk != "":
		_teks_tengah(_petunjuk, Vector2(vs.x * 0.5, vs.y - 14.0), 7,
			Color(0.7, 0.76, 0.9), _font_biasa)


func _teks(s: String, di: Vector2, ukuran: int, warna: Color, font: Font) -> void:
	var f: Font = font if font != null else ThemeDB.fallback_font
	# Garis luar tipis supaya terbaca di atas bintang & asteroid.
	_papan.draw_string_outline(f, di, s, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 3,
		Color(0.03, 0.04, 0.08, 0.9))
	_papan.draw_string(f, di, s, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)


func _teks_tengah(s: String, pusat: Vector2, ukuran: int, warna: Color, font: Font) -> void:
	var f: Font = font if font != null else ThemeDB.fallback_font
	var lebar := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	_teks(s, pusat - Vector2(lebar * 0.5, 0.0), ukuran, warna, font)
