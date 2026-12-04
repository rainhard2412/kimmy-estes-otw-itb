class_name RecipeData
extends Resource
## Satu resep meja rakit: bahan (ItemData -> jumlah) jadi satu hasil.
## Buat di Inspector: New Resource -> RecipeData, taruh di data/recipes/*.tres.

@export var display_name := ""
## Bahan yang dipakai habis: { ItemData: jumlah }.
@export var inputs: Dictionary[ItemData, int] = {}
@export var output: ItemData
@export_range(1, 30, 1) var output_amount := 1


func label() -> String:
	if display_name != "":
		return display_name
	return output.label() if output != null else "(resep kosong)"
