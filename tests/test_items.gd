extends Node
## Tes sistem barang: tas, jatuhan musuh, meja rakit, dan simpanan.
##
##   godot --headless --path . res://tests/TestItems.tscn
##
## Yang diperiksa: aturan seperempat + bulat ke bawah, batas tumpukan 30,
## resep (bahan habis, tidak bisa kalau kurang), jatuhan ikut tersimpan ke
## GameSave dan kembali saat dimuat, bos & arena tanpa `collect_drops` tidak
## menjatuhkan apa pun, dan tiap musuh biasa punya tabel jatuhan yang masuk akal.

const ARENA := preload("res://battle-new/BattleArena.tscn")

var gagal := 0
var cek := 0


func periksa(syarat: bool, pesan: String) -> void:
	cek += 1
	if syarat:
		print("  ok   ", pesan)
	else:
		gagal += 1
		printerr("  GAGAL ", pesan)


func _ready() -> void:
	_jalan.call_deferred()


func _jalan() -> void:
	print("\n[tes barang]")
	_tes_tas()
	_tes_seperempat()
	_tes_resep()
	_tes_simpanan()
	_tes_data_musuh()
	await _tes_arena()
	print("\n%d pemeriksaan, %d gagal" % [cek, gagal])
	if gagal > 0:
		printerr("[tes] ADA YANG GAGAL")
	get_tree().quit(1 if gagal > 0 else 0)


func _item(id: String) -> ItemData:
	return Inventory.item(id)


# ------------------------------------------------------------------ tas

func _tes_tas() -> void:
	print("- tas")
	Inventory.clear()
	var serpihan := _item("serpihan_kala")
	periksa(serpihan != null, "data/items/serpihan_kala.tres terbaca")
	periksa(Inventory.all_items().size() >= 6, "semua ItemData terbaca (%d)" % Inventory.all_items().size())

	periksa(Inventory.add(serpihan, 5) == 5, "tambah 5 -> berubah 5")
	periksa(Inventory.count(serpihan) == 5, "isinya 5")
	periksa(Inventory.add(serpihan, -2) == -2, "kurangi 2")
	periksa(Inventory.count(serpihan) == 3, "isinya 3")

	# Batas tumpukan.
	periksa(Inventory.add(serpihan, 100) == Inventory.STACK_MAX - 3, "tambah berlebih hanya sampai batas")
	periksa(Inventory.count(serpihan) == Inventory.STACK_MAX, "tumpukan berhenti di %d" % Inventory.STACK_MAX)
	periksa(Inventory.add(serpihan, 5) == 0, "sudah penuh: tidak berubah")

	# Tidak pernah minus, dan id kosong dibuang dari dictionary.
	periksa(Inventory.add(serpihan, -999) == -Inventory.STACK_MAX, "kurangi berlebih berhenti di 0")
	periksa(Inventory.count(serpihan) == 0, "isinya 0")
	periksa(not Inventory.counts.has("serpihan_kala"), "jumlah 0 tidak disimpan")
	periksa(Inventory.add(null, 3) == 0, "item null diabaikan")


func _tes_seperempat() -> void:
	print("- aturan seperempat (bahan pertarungan)")
	Inventory.clear()
	Inventory.pending.clear()
	var serpihan := _item("serpihan_kala")
	var mata := _item("mata_kapak")

	Inventory.add_pending(serpihan, 7)
	Inventory.add_pending(mata, 3)
	periksa(Inventory.count(serpihan) == 0, "sebelum selesai: belum masuk tas")
	var dapat := Inventory.commit_pending()
	periksa(Inventory.count(serpihan) == 1, "7 bahan -> 1 masuk tas (7/4 bulat bawah)")
	periksa(Inventory.count(mata) == 0, "3 bahan -> 0 (dibulatkan ke bawah)")
	periksa(dapat.get("serpihan_kala", 0) == 1, "hasil berisi yang benar-benar masuk")
	periksa(not dapat.has("mata_kapak"), "yang jadi 0 tidak dilaporkan")
	periksa(Inventory.pending.is_empty(), "pending dikosongkan setelah selesai")

	# Tumpukan penuh saat pertarungan selesai.
	Inventory.clear()
	Inventory.add(serpihan, Inventory.STACK_MAX - 1)
	Inventory.add_pending(serpihan, 40)   # 40/4 = 10, tapi cuma sisa 1
	var dapat2 := Inventory.commit_pending()
	periksa(Inventory.count(serpihan) == Inventory.STACK_MAX, "tas penuh: tetap di batas")
	periksa(dapat2.get("serpihan_kala", 0) == 1, "yang dilaporkan = yang benar-benar masuk")


# ------------------------------------------------------------------ meja rakit

func _tes_resep() -> void:
	print("- meja rakit")
	Inventory.clear()
	var resep := Inventory.all_recipes()
	periksa(resep.size() >= 1, "resep contoh terbaca (%d)" % resep.size())
	if resep.is_empty():
		return
	var r := resep[0]
	periksa(not Inventory.can_craft(r), "tas kosong: belum bisa merakit")
	periksa(not Inventory.craft(r), "merakit tanpa bahan ditolak")

	for it: ItemData in r.inputs:
		Inventory.add(it, r.inputs[it])
	periksa(Inventory.can_craft(r), "bahan pas: bisa merakit")
	periksa(Inventory.craft(r), "merakit berhasil")
	periksa(Inventory.count(r.output) == r.output_amount, "hasil masuk tas")
	var habis := true
	for it: ItemData in r.inputs:
		if Inventory.count(it) != 0:
			habis = false
	periksa(habis, "bahan dipakai habis")
	periksa(not Inventory.can_craft(r), "bahan sudah habis: tidak bisa lagi")

	# Hasil penuh: bahan tidak boleh ikut hilang.
	Inventory.clear()
	for it: ItemData in r.inputs:
		Inventory.add(it, r.inputs[it])
	Inventory.add(r.output, Inventory.STACK_MAX)
	periksa(not Inventory.can_craft(r), "tumpukan hasil penuh: merakit ditolak")
	var masih := true
	for it: ItemData in r.inputs:
		if Inventory.count(it) != r.inputs[it]:
			masih = false
	periksa(masih, "bahan tidak hilang saat ditolak")


# ------------------------------------------------------------------ simpanan

func _tes_simpanan() -> void:
	print("- simpanan")
	GameSave.hapus()
	Inventory.clear()
	var serpihan := _item("serpihan_kala")
	var mata := _item("mata_kapak")
	Inventory.add(serpihan, 12)
	Inventory.add(mata, 2)
	GameSave.simpan(1, "perang", {"bab1_selesai": true})

	Inventory.clear()
	periksa(Inventory.count(serpihan) == 0, "tas dikosongkan sebelum dimuat")
	var data := GameSave.muat()
	periksa(data.has("inventory"), "simpanan punya bagian inventory")
	Inventory.load_save(data.get("inventory", {}) as Dictionary)
	periksa(Inventory.count(serpihan) == 12, "12 serpihan kembali")
	periksa(Inventory.count(mata) == 2, "2 mata kapak kembali")

	# Simpanan lama (tanpa bagian inventory) & id yang sudah tidak ada.
	Inventory.load_save({})
	periksa(Inventory.counts.is_empty(), "simpanan tanpa inventory = tas kosong")
	Inventory.load_save({"barang_hantu": 5, "serpihan_kala": 99})
	periksa(not Inventory.counts.has("barang_hantu"), "id tak dikenal dibuang")
	periksa(Inventory.count(serpihan) == Inventory.STACK_MAX, "jumlah di simpanan dijepit ke batas")
	GameSave.hapus()
	Inventory.clear()


# ------------------------------------------------------------------ data musuh

func _tes_data_musuh() -> void:
	print("- tabel jatuhan di data/enemies")
	var biasa := ["kapak", "panah", "tombak", "healer", "mbah_bagas"]
	for nama in biasa:
		var d := load("res://data/enemies/%s.tres" % nama) as EnemyData
		periksa(d != null and not d.drops.is_empty(), "%s punya tabel jatuhan" % nama)
		if d == null:
			continue
		for e: DropEntry in d.drops:
			periksa(e != null and e.item != null, "%s: tiap baris punya item" % nama)
			# Dibagi 4: paling tinggi harus >= 4, kalau tidak hasilnya selalu 0.
			periksa(e != null and maxi(e.min_amount, e.max_amount) >= Inventory.BATTLE_DIVISOR,
				"%s: %s cukup banyak untuk tidak selalu jadi 0" % [nama, e.item.id])

	for nama in ["a_cradle", "tiang_dunia"]:
		var d := load("res://data/enemies/%s.tres" % nama) as EnemyData
		periksa(d != null and d.drops.is_empty(), "bos %s tidak menjatuhkan bahan" % nama)

	# Jatuhan ikut saat data disalin ke versi arena (kalau tidak, hilang diam-diam).
	var asli := load("res://data/enemies/kapak.tres") as EnemyData
	periksa(ArenaWaves.brute().drops.size() == asli.drops.size(), "ArenaWaves menyalin drops")
	periksa(Bab1Waves.kapak().drops.size() == asli.drops.size(), "Bab1Waves menyalin drops")


# ------------------------------------------------------------------ arena

## Satu gelombang berisi satu musuh yang PASTI menjatuhkan 8 bahan, dibunuh
## lewat kode. Dijalankan dua kali: dengan dan tanpa `collect_drops`.
func _tes_arena() -> void:
	print("- arena")
	periksa(not ARENA.instantiate().collect_drops, "arena biasa (F6 / Endless): drops mati")

	var hasil := await _pertarungan(true, false)
	periksa(hasil.get("masuk", -1) == 2, "collect_drops: 8 jatuh -> 2 masuk tas (%s)" % hasil)
	periksa(int(hasil.get("loot", {}).get("serpihan_kala", 0)) == 2, "hasil pertarungan melaporkan loot")

	var mati := await _pertarungan(false, false)
	periksa(mati.get("masuk", -1) == 0, "tanpa collect_drops: tidak ada yang masuk tas")
	periksa(mati.get("loot", {}).is_empty(), "tanpa collect_drops: loot kosong")

	var bos := await _pertarungan(true, true)
	periksa(bos.get("masuk", -1) == 0, "bos tidak menjatuhkan bahan")


func _pertarungan(collect: bool, as_boss: bool) -> Dictionary:
	Inventory.clear()
	Inventory.pending.clear()
	var arena: BattleArena = ARENA.instantiate()
	arena.collect_drops = collect
	arena.pace = 0.01
	arena.rng_seed = 7
	arena.obstacle_count = 0
	arena.invincible = true
	arena.waves = [_gelombang(as_boss)]
	add_child(arena)
	# Bunuh musuh lewat kode (jalur `died` yang sama dengan pukulan pemain),
	# diulang sampai kena: saat baru muncul musuh masih kebal sebentar.
	var selesai := {}
	arena.battle_finished.connect(func(r: Dictionary) -> void: selesai.merge(r), CONNECT_ONE_SHOT)
	var batas := 0
	while selesai.is_empty() and batas < 2000:
		batas += 1
		for e in arena.living_enemies():
			e.hurt(9999, Vector2.ZERO, 0.0)
		await get_tree().process_frame
	periksa(not selesai.is_empty(), "pertarungan tes selesai")
	var hasil: Dictionary = selesai
	var masuk := Inventory.count(_item("serpihan_kala"))
	arena.queue_free()
	await get_tree().process_frame
	return {"masuk": masuk, "loot": hasil.get("loot", {})}


func _gelombang(as_boss: bool) -> WaveData:
	var drop := DropEntry.new()
	drop.item = _item("serpihan_kala")
	drop.chance = 1.0
	drop.min_amount = 8
	drop.max_amount = 8
	var d := ArenaEnemyData.new()
	d.display_name = "Tes"
	d.short_name = "Tes"
	d.max_hp = 1
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.is_boss = as_boss
	d.drops = [drop]
	var w := WaveData.new()
	var musuh: Array[EnemyData] = [d]
	w.enemies = musuh
	return w
