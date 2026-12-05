class_name WeaponData
extends ItemData
## Senjata = barang biasa (masuk tas, bisa dirakit, bisa jatuh dari musuh,
## ikut tersimpan) yang bisa DIPAKAI untuk mengganti tombol LMB / RMB / keduanya.
## Taruh di data/items/*.tres seperti barang lain.
##
## Aturan (lihat Inventory): paling banyak punya 1 per senjata; boleh pasang satu
## senjata LMB + satu RMB, atau satu senjata BOTH sendirian.

## ULT = mengganti ultimate (drum); terpisah dari LMB/RMB.
enum Slot { LMB, RMB, BOTH, ULT }

@export var slot := Slot.RMB
## Apa yang terjadi saat tombolnya ditekan. Semua angka tuning ada di sini.
@export var action: WeaponAction


## Tombol mana saja yang dipakai senjata ini (nama slot di Inventory.equipped).
func buttons() -> Array[String]:
	match slot:
		Slot.LMB:
			return ["lmb"]
		Slot.RMB:
			return ["rmb"]
		Slot.ULT:
			return ["ult"]
	return ["lmb", "rmb"]


func slot_text() -> String:
	return ["LMB", "RMB", "LMB+RMB", "ULT"][slot]
