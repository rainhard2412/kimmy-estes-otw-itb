class_name Bab1Font
extends RefCounted
## Jembatan lama ke GameFont (lihat Chapter/GameFont.gd).
##
## Dulu kelas ini memuat Poppins untuk Bab 1. Sekarang semua font game diatur
## di GameFont, tapi banyak scene lama memanggil `Bab1Font.font(...)`,
## `Bab1Font.pasang(...)`, dan `Bab1Font.pasang_dialog(...)`. Supaya tidak perlu
## mengubah puluhan file sekaligus, kelas ini diteruskan ke GameFont:
##   - teks biasa (cerita, penutup, minigame) -> Inter Regular
##   - "italic" -> Inter Italic, "bold" -> Aileron SemiBold
## Scene yang ingin font UI/judul tegas sebaiknya memanggil GameFont langsung.


## Font untuk teks cerita. `berat`: "regular" / "medium" / "bold" / "italic".
static func font(berat := "regular") -> Font:
	return GameFont.cerita(berat)


## Pasang font ke sebuah Control (dan anak Control-nya).
static func pasang(control: Control) -> void:
	GameFont.pasang(control)


## Theme ber-font dialog.
static func tema() -> Theme:
	return GameFont.tema_dialog()


## Pasang font ke DialogueBox.
static func pasang_dialog(box: Node) -> void:
	GameFont.pasang_dialog(box)
