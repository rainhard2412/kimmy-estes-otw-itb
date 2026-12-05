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
##     Inventory.equip(weapon) / Inventory.weapon_on("rmb")
##
## Senjata (WeaponData) adalah barang biasa dengan aturan khusus: paling banyak
## punya 1, jatuhan senjata TIDAK dibagi empat, dan bisa dipasang ke tombol.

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
## Senjata terpasang: tombol ("lmb" / "rmb") -> id senjata. Senjata BOTH
## memakai dua-duanya dengan id yang sama.
var equipped: Dictionary[String, String] = {}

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
	var after := clampi(before + amount, 0, cap(it))
	_set_count(it.id, after)
	if after != before:
		changed.emit()
	return after - before


## Batas tumpukan barang ini: senjata cuma bisa dipunya satu.
func cap(it: ItemData) -> int:
	return 1 if it is WeaponData else STACK_MAX


func clear() -> void:
	counts.clear()
	equipped.clear()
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
		# Senjata utuh (tidak dibagi empat); add() tetap membatasinya ke 1.
		var n: int = pending[id] if it is WeaponData else floori(float(pending[id]) / BATTLE_DIVISOR)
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
	# Tumpukan hasil sudah penuh (atau senjatanya sudah punya): jangan makan
	# bahan untuk hasil yang terbuang.
	return count(recipe.output) + recipe.output_amount <= cap(recipe.output)


func craft(recipe: RecipeData) -> bool:
	if not can_craft(recipe):
		return false
	for it: ItemData in recipe.inputs:
		_set_count(it.id, count(it) - recipe.inputs[it])
	_set_count(recipe.output.id, count(recipe.output) + recipe.output_amount)
	changed.emit()
	return true


# ------------------------------------------------------------------ senjata terpasang

## Senjata di tombol "lmb" / "rmb" (null = tombol bawaan: tembak / tendang).
func weapon_on(button: String) -> WeaponData:
	return item(equipped.get(button, "")) as WeaponData


func is_equipped(w: WeaponData) -> bool:
	return w != null and w.id in equipped.values()


## Pasang senjata yang dimiliki. Senjata lain yang memakai tombol yang sama
## otomatis dilepas (senjata BOTH melepas semuanya, dan sebaliknya).
func equip(w: WeaponData) -> bool:
	if w == null or count(w) <= 0:
		return false
	for b in w.buttons():
		var old := weapon_on(b)
		if old != null and old != w:
			_unequip_id(old.id)
	for b in w.buttons():
		equipped[b] = w.id
	changed.emit()
	return true


func unequip(w: WeaponData) -> void:
	if w != null and is_equipped(w):
		_unequip_id(w.id)
		changed.emit()


func _unequip_id(id: String) -> void:
	for b in equipped.keys():
		if equipped[b] == id:
			equipped.erase(b)


# ------------------------------------------------------------------ simpanan

## Untuk GameSave: salinan data mentah.
func to_save() -> Dictionary:
	return counts.duplicate()


## Untuk GameSave: tombol -> id senjata terpasang.
func equipment_to_save() -> Dictionary:
	return equipped.duplicate()


## Dari GameSave. Id yang sudah tidak ada (barang dihapus) dibuang, begitu juga
## senjata terpasang yang tidak dimiliki / bukan senjata lagi.
func load_save(data: Dictionary, equipment: Dictionary = {}) -> void:
	counts.clear()
	equipped.clear()
	for id in data:
		if _items.has(String(id)):
			_set_count(String(id), clampi(int(data[id]), 0, cap(_items[String(id)])))
	for b in ["lmb", "rmb", "ult"]:
		var w := item(String(equipment.get(b, ""))) as WeaponData
		if w != null and count(w) > 0 and b in w.buttons():
			equipped[b] = w.id
	changed.emit()


func _set_count(id: String, n: int) -> void:
	if n > 0:
		counts[id] = n
	else:
		counts.erase(id)
		_unequip_id(id)   # senjata yang hilang dari tas tidak bisa tetap terpasang


## Resource di folder. list_directory juga benar di build ekspor (.remap).
func _load_dir(dir: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with(".tres") or f.ends_with(".res"):
			var res := load(dir + f)
			if res != null:
				out.append(res)
	return out
