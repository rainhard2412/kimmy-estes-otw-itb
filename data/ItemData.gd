class_name ItemData
extends Resource
## Satu jenis barang: bahan mentah (drop musuh) atau barang jadi (hasil rakit).
## Buat di Inspector: New Resource -> ItemData, taruh di data/items/*.tres.
## Tanpa aset gambar (aturan lomba): tampilannya kotak berwarna `color`.

enum Kind { MATERIAL, ITEM }

## Kunci unik & stabil untuk simpanan (mis. "serpihan_kala"). JANGAN diubah
## setelah ada simpanan lama, kalau tidak hitungannya hilang.
@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var kind := Kind.MATERIAL
## Warna kotak placeholder (sampai tim bikin ikon).
@export var color := Color(0.7, 0.7, 0.75)


func label() -> String:
	return display_name if display_name != "" else id
