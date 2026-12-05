class_name Pengorbanan3Hud
extends CanvasLayer
## Teks layar untuk Adegan 5 (pengorbanan Reyhan).
##
## Tiga baris saja, semuanya Label + font Poppins (Bab1Font), tanpa aset baru:
##   pesan     : teks besar di tengah ("— POV BARA —", "DUARRR!")
##   radar     : baris peringatan radar di atas (gaya layar kokpit)
##   petunjuk  : "Tekan tombol apa pun" di bawah
##
## Dipakai juga oleh Adegan 6 lewat EpilogBab3 (teks penutup punya sendiri).

var _pesan: Label
var _radar: Label
var _petunjuk: Label
var _radar_sisa := 0.0


func _ready() -> void:
	layer = 25
	_pesan = _buat(14, Color(1.0, 0.92, 0.8), Vector2(0.5, 0.26), "bold")
	_radar = _buat(7, Color(1.0, 0.45, 0.4), Vector2(0.5, 0.1), "medium")
	_petunjuk = _buat(6, Color(0.65, 0.7, 0.85), Vector2(0.5, 0.9), "regular")


func _process(delta: float) -> void:
	if _radar_sisa <= 0.0:
		return
	_radar_sisa -= delta
	if _radar_sisa <= 0.0:
		_radar.text = ""
		return
	# Berkedip seperti peringatan di layar radar.
	_radar.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() / 150.0))


func pesan(teks: String) -> void:
	_pesan.text = teks
	_pesan.modulate.a = 0.0
	if teks == "":
		return
	create_tween().tween_property(_pesan, "modulate:a", 1.0, 0.4)


func radar(teks: String, lama := 3.0) -> void:
	_radar.text = "[ %s ]" % teks
	_radar_sisa = lama
	_radar.modulate.a = 1.0


func petunjuk(teks: String) -> void:
	_petunjuk.text = teks
	_petunjuk.modulate.a = 0.0
	if teks == "":
		return
	create_tween().tween_property(_petunjuk, "modulate:a", 0.85, 0.8)


func _buat(ukuran: int, warna: Color, jangkar: Vector2, berat: String) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", 4)
	var f := Bab1Font.font(berat)
	if f != null:
		l.add_theme_font_override("font", f)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.anchor_top = jangkar.y
	l.anchor_bottom = jangkar.y
	l.offset_top = -10.0
	l.offset_bottom = 10.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	add_child(l)
	return l
