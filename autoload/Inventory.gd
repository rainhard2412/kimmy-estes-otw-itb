extends Node
## Tas Bara: id barang -> jumlah. Autoload `Inventory`.
##
## Bahan dari pertarungan TIDAK langsung masuk: arena mencatatnya di `pending`
## (lewat add_pending), lalu saat pertarungan selesai `commit_pending()` hanya
## memasukkan SEPEREMPATNYA (dibulatkan ke bawah). Tiap tumpukan maks STACK_MAX.
##
## Ikut tersimpan di GameSave (bagian [inventory]) setiap titik simpan.
##
## Pakai:
##     Inventory.add(item, 3)          # dibatasi STACK_MAX
##     Inventory.count(item)
##     Inventory.can_craft(recipe) / Inventory.craft(recipe)
##     Inventory.changed.connect(...)

signal changed

const STACK_MAX := 30
## Bahan pertarungan dibagi angka ini saat masuk tas (dibulatkan ke bawah).
const BATTLE_DIVISOR := 4
const ITEM_DIR := "res://data/items/"
const RECIPE_DIR := "res://data/recipes/"

## id -> jumlah (hanya yang > 0).
var counts: Dictionary[String, int] = {}
## Hasil pertarungan yang sedang berjalan, belum dibagi: id -> jumlah mentah.
var pending: Dictionary[String, int] = {}

var _items: Dictionary[String, ItemData] = {}
var _recipes: Array[RecipeData] = []


func _ready() -> void:
	for res in _load_dir(ITEM_DIR):
		var item := res as ItemData
		if item == null or item.id == "":
			continue
		if _items.has(item.id):
			push_warning("Inventory: id '%s' dipakai dua kali" % item.id)
		_items[item.id] = item
	for res in _load_dir(RECIPE_DIR):
		if res is RecipeData:
			_recipes.append(res)


## Semua ItemData yang dikenal, urut nama (untuk menu debug & tampilan tas).
func all_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	out.assign(_items.values())
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.label() < b.label())
	return out


func all_recipes() -> Array[RecipeData]:
	return _recipes


func item(id: String) -> ItemData:
	return _items.get(id)


func count(it: ItemData) -> int:
	return counts.get(it.id, 0) if it != null else 0


## Menambah (atau mengurangi kalau `amount` negatif), dijepit ke 0..STACK_MAX.
## Mengembalikan berapa yang benar-benar berubah.
func add(it: ItemData, amount: int) -> int:
	if it == null or it.id == "" or amount == 0:
		return 0
	var before := count(it)
	var after := clampi(before + amount, 0, STACK_MAX)
	_set_count(it.id, after)
	if after != before:
		changed.emit()
	return after - before


func clear() -> void:
	counts.clear()
	changed.emit()


# ------------------------------------------------------------------ jatuhan pertarungan

func add_pending(it: ItemData, amount: int) -> void:
	if it == null or it.id == "" or amount <= 0:
		return
	pending[it.id] = pending.get(it.id, 0) + amount


## Pertarungan selesai: masukkan seperempat (bulat ke bawah) ke tas, kosongkan
## `pending`. Mengembalikan id -> jumlah yang masuk (untuk ditampilkan).
func commit_pending() -> Dictionary[String, int]:
	var gained: Dictionary[String, int] = {}
	for id: String in pending:
		var it := item(id)
		var n := floori(float(pending[id]) / BATTLE_DIVISOR)
		if it == null or n <= 0:
			continue
		var added := add(it, n)
		if added > 0:
			gained[id] = added
	pending.clear()
	return gained


# ------------------------------------------------------------------ meja rakit

func can_craft(recipe: RecipeData) -> bool:
	if recipe == null or recipe.output == null:
		return false
	for it: ItemData in recipe.inputs:
		if count(it) < recipe.inputs[it]:
			return false
	# Tumpukan hasil sudah penuh: jangan makan bahan untuk hasil yang terbuang.
	return count(recipe.output) + recipe.output_amount <= STACK_MAX


func craft(recipe: RecipeData) -> bool:
	if not can_craft(recipe):
		return false
	for it: ItemData in recipe.inputs:
		_set_count(it.id, count(it) - recipe.inputs[it])
	_set_count(recipe.output.id, count(recipe.output) + recipe.output_amount)
	changed.emit()
	return true


# ------------------------------------------------------------------ simpanan

## Untuk GameSave: salinan data mentah.
func to_save() -> Dictionary:
	return counts.duplicate()


## Dari GameSave. Id yang sudah tidak ada (barang dihapus) dibuang.
func load_save(data: Dictionary) -> void:
	counts.clear()
	for id in data:
		if _items.has(String(id)):
			_set_count(String(id), clampi(int(data[id]), 0, STACK_MAX))
	changed.emit()


func _set_count(id: String, n: int) -> void:
	if n > 0:
		counts[id] = n
	else:
		counts.erase(id)


## Resource di folder. list_directory juga benar di build ekspor (.remap).
func _load_dir(dir: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with(".tres") or f.ends_with(".res"):
			var res := load(dir + f)
			if res != null:
				out.append(res)
	return out
