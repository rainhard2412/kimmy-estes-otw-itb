extends Control
## Layar pembuka Bab 1: layar hitam, lalu dua baris judul muncul perlahan —
## "CHAPTER 1" lalu "MULAI DARI DASAR" — kemudian LANGSUNG masuk ke mimpi
## pertarungan (naskah: "abis itu LANGSUNG gelut").
##
## Semua digambar lewat kode & font sistem (tidak ada aset baru). Boleh dilewati
## dengan menekan tombol apa pun / klik setelah judul muncul, supaya juri yang
## sudah pernah lihat tidak perlu menunggu.

const MUSIK := preload("res://asset/Backsound/a new beginning.ogg")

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
	var musik := AudioStreamPlayer.new()
	musik.stream = MUSIK
	musik.volume_db = -6.0
	add_child(musik)
	musik.play()
	_main.call_deferred()


func _main() -> void:
	await _wait(0.8)
	# "CHAPTER 1" naik perlahan dari gelap.
	_bab.position.y += 6.0
	var t := create_tween().set_parallel(true)
	t.tween_property(_bab, "modulate:a", 1.0, 1.1)
	t.tween_property(_bab, "position:y", _bab.position.y - 6.0, 1.1) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished
	await _wait(0.5)

	# "MULAI DARI DASAR" muncul di bawahnya.
	var t2 := create_tween()
	t2.tween_property(_sub, "modulate:a", 1.0, 1.0)
	await t2.finished

	_bisa_lanjut = true
	var t3 := create_tween()
	t3.tween_property(_petunjuk, "modulate:a", 0.8, 0.6)

	await _wait(2.2)
	_lanjut()


func _unhandled_input(event: InputEvent) -> void:
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	var klik: bool = event is InputEventMouseButton and event.pressed
	if _bisa_lanjut and (tekan or klik):
		get_viewport().set_input_as_handled()
		_lanjut()


## Masuk ke mimpi pertarungan. Dikunci supaya tidak terpanggil dua kali
## (timer dan tombol bisa berbarengan).
func _lanjut() -> void:
	if _sudah_lanjut:
		return
	_sudah_lanjut = true
	await Bab1.lanjut(Bab1.MIMPI)


func _wait(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
