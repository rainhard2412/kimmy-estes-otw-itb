extends Control
## LAYAR PENUTUP BAB 4 — bingkai ilustrasi KOSONG + kutipan.
##
## SENGAJA TIDAK ADA GAMBAR (aturan lomba: tanpa aset AI, dan ilustrasinya akan
## digambar manual oleh rekan tim). Yang disediakan: bingkai rapi + kotak
## placeholder bertulisan "[Area Ilustrasi Ending: Bara Menjaga Benih
## Loraspirant]".
##
## CARA MEMASUKKAN GAMBAR NANTI:
##   1. Taruh file gambarnya di folder ini (mis. ending_bara.png).
##   2. Buka PenutupBab4.tscn -> pilih node  Bingkai/Isi/Ilustrasi  (TextureRect)
##      -> isi properti `Texture`. Placeholder otomatis disembunyikan.
##   (Atau isi `ILUSTRASI_PATH` di bawah, lalu gambar dimuat otomatis.)
##
## Teks bawah:
##   "Even when a world turns to dust, a single seed remembers how to bloom."
##   "Chapter 4 — End of Wijayakusuma."

## Isi dengan path gambar (mis. "res://kimmy-estes-otw-itb chapter 4/ending_bara.png").
const ILUSTRASI_PATH := ""
const KUTIPAN := "\"Even when a world turns to dust, a single seed remembers how to bloom.\""
const PENUTUP := "Chapter 4 — End of Wijayakusuma."
const PLACEHOLDER := "[Area Ilustrasi Ending: Bara Menjaga Benih Loraspirant]"

@onready var _bingkai: PanelContainer = $Bingkai
@onready var _ilustrasi: TextureRect = $Bingkai/Isi/Ilustrasi
@onready var _placeholder: Label = $Bingkai/Isi/Placeholder
@onready var _kutipan: Label = $Teks/Kutipan
@onready var _penutup: Label = $Teks/Penutup
@onready var _petunjuk: Label = $Petunjuk
@onready var _gelap: ColorRect = $Gelap

var _bisa_lanjut := false
var _sudah := false


func _ready() -> void:
	var f_reg := Bab1Font.font("italic")
	var f_med := Bab1Font.font("medium")
	if f_reg != null:
		_kutipan.add_theme_font_override("font", f_reg)
	if f_med != null:
		_penutup.add_theme_font_override("font", f_med)
		_placeholder.add_theme_font_override("font", f_med)
	var f_r := Bab1Font.font("regular")
	if f_r != null:
		_petunjuk.add_theme_font_override("font", f_r)
	_kutipan.text = KUTIPAN
	_penutup.text = PENUTUP
	_placeholder.text = PLACEHOLDER

	# Ilustrasi: dari path (kalau diisi) atau dari properti Texture di editor.
	if ILUSTRASI_PATH != "" and ResourceLoader.exists(ILUSTRASI_PATH):
		_ilustrasi.texture = load(ILUSTRASI_PATH) as Texture2D
	_placeholder.visible = _ilustrasi.texture == null

	_bingkai.modulate.a = 0.0
	_kutipan.modulate.a = 0.0
	_penutup.modulate.a = 0.0
	_petunjuk.modulate.a = 0.0
	_gelap.color.a = 1.0
	Bab4Bgm.putar(self, Bab4Bgm.EPILOG, -14.0)
	_main.call_deferred()


func _main() -> void:
	await _wait(0.8)
	# Bingkai muncul dari gelap.
	var t := create_tween().set_parallel(true)
	t.tween_property(_gelap, "color:a", 0.0, 1.6)
	t.tween_property(_bingkai, "modulate:a", 1.0, 1.6)
	await t.finished
	await _wait(1.2)
	create_tween().tween_property(_kutipan, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	await _wait(2.8)
	await create_tween().tween_property(_penutup, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE).finished
	await _wait(1.6)
	_bisa_lanjut = true
	create_tween().tween_property(_petunjuk, "modulate:a", 0.75, 0.8)


func _unhandled_input(event: InputEvent) -> void:
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	var klik: bool = event is InputEventMouseButton and event.pressed
	if _bisa_lanjut and (tekan or klik):
		get_viewport().set_input_as_handled()
		_selesai()


func _selesai() -> void:
	if _sudah:
		return
	_sudah = true
	var t := create_tween()
	t.tween_property(_gelap, "color:a", 1.0, 1.2)
	await t.finished
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.TAMAT)


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
