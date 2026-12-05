extends Control
## Layar pembuka Bab 2: layar hitam, "CHAPTER 2" lalu "APA MEMANG HARUS SEPERTI
## INI" muncul perlahan, kemudian LANGSUNG masuk ke pertarungan (Bara kewalahan).
##
## Sama seperti JudulBab1: semua digambar lewat Label + font Poppins, boleh
## dilewati dengan tombol apa pun setelah judul muncul.

const MUSIK := preload("res://asset/Backsound/deep space flight.ogg")

var _bisa_lanjut := false
var _sudah_lanjut := false

@onready var _bab: Label = $Tengah/Bab
@onready var _sub: Label = $Tengah/Sub
@onready var _petunjuk: Label = $Petunjuk


func _ready() -> void:
	var tebal := Bab1Font.font("bold")
	if tebal != null:
		_bab.add_theme_font_override("font", tebal)
		_sub.add_theme_font_override("font", Bab1Font.font("medium"))
		_petunjuk.add_theme_font_override("font", Bab1Font.font("regular"))
	_bab.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_petunjuk.modulate.a = 0.0
	Bab1Fx.putar(self, MUSIK, -8.0)
	_main.call_deferred()


func _main() -> void:
	await _wait(0.8)
	_bab.position.y += 6.0
	var t := create_tween().set_parallel(true)
	t.tween_property(_bab, "modulate:a", 1.0, 1.1)
	t.tween_property(_bab, "position:y", _bab.position.y - 6.0, 1.1) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished
	await _wait(0.6)

	# Judul bab ini sebuah pertanyaan: munculnya lebih pelan, seperti ragu.
	var t2 := create_tween()
	t2.tween_property(_sub, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	await t2.finished

	_bisa_lanjut = true
	create_tween().tween_property(_petunjuk, "modulate:a", 0.8, 0.6)
	await _wait(2.4)
	_lanjut()


func _unhandled_input(event: InputEvent) -> void:
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	var klik: bool = event is InputEventMouseButton and event.pressed
	if _bisa_lanjut and (tekan or klik):
		get_viewport().set_input_as_handled()
		_lanjut()


func _lanjut() -> void:
	if _sudah_lanjut:
		return
	_sudah_lanjut = true
	await Bab2.lanjut(Bab2.KEWALAHAN)


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
