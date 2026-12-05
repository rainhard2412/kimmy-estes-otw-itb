extends Node
## Main langsung dengan satu senjata terpasang, untuk mengecek rasa & VFX-nya.
## Buka scene-nya lalu tekan F6:
##   battle-new/MasamuraTest.tscn   Masamura (pedang darah, RMB)
##   battle-new/LanceTest.tscn      A Certain Lance (tombak, LMB)
##
## Senjatanya dimasukkan ke tas & dipasang SEBELUM arena dibuat (ArenaPlayer
## membaca Inventory sekali saat lahir), jadi F6 langsung bisa dipakai tanpa
## lewat meja rakit. Tas aslinya tidak diubah permanen: isinya dikembalikan
## saat scene ditutup.
##
## Angka senjata ada di .tres-nya (mis. data/items/masamura.tres). Dua @export
## di bawah cuma untuk coba-coba cepat: ubah, F6, lihat hasilnya; kalau sudah
## pas, pindahkan angkanya ke .tres supaya berlaku di permainan sungguhan.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

enum Lawan { KAPAK, TRIO, CRADLE, TRIO_TRIPLE, AMORA, KOSONG }

@export_file("*.tres") var weapon_path := "res://data/items/masamura.tres"
@export var lawan := Lawan.KAPAK
## > 0 = timpa `fx_scale` senjata (besar gambar tebasan). 0 = pakai angka .tres.
@export var fx_scale_override := 0.0
## > 0 = timpa `reach` senjata (jangkauan busur, pixel). 0 = pakai angka .tres.
@export var reach_override := 0.0
## true = tampilkan hitbox senjata walau `show_hitbox` di .tres mati.
## false = ikut `show_hitbox` di .tres.
@export var force_show_hitbox := false
@export var obstacle_count := 3
## Bara tidak bisa mati: enak untuk mengamati tebasan berkali-kali.
@export var invincible := false

var _counts_before := {}
var _equipped_before := {}

func _ready() -> void:
	_counts_before = Inventory.counts.duplicate()
	_equipped_before = Inventory.equipped.duplicate()
	var w := load(weapon_path) as WeaponData
	if w == null:
		push_error("WeaponTest: %s bukan WeaponData" % weapon_path)
		return
	# Senjata dari Inventory (bukan salinan), supaya equip() mengenalinya.
	var owned := Inventory.item(w.id) as WeaponData
	if owned == null:
		push_error("WeaponTest: %s tidak ada di data/items/" % w.id)
		return
	_apply_overrides(owned.action)
	Inventory.add(owned, 1)
	Inventory.equip(owned)
	
	var q := Inventory.item("masamura") as WeaponData
	Inventory.add(q, 1)
	Inventory.equip(q)

	var arena: BattleArena = ArenaScene.instantiate()
	match lawan:
		Lawan.KAPAK: arena.waves = _kapak_wave()
		Lawan.TRIO: arena.waves = ArenaWaves.trio_test()
		Lawan.CRADLE: arena.waves = ArenaWaves.cradle_test()
		Lawan.TRIO_TRIPLE: arena.waves = ArenaWaves.trio_triple()
		Lawan.KOSONG: arena.waves = _kapak_wave()   # gelombang kosong = langsung menang
	arena.obstacle_count = obstacle_count
	arena.invincible = invincible
	add_child(arena)

## Timpa angka tampilan/jangkauan untuk coba-coba. Hanya field yang memang ada.
func _apply_overrides(act: WeaponAction) -> void:
	if act == null:
		return
	if fx_scale_override > 0.0 and "fx_scale" in act:
		act.set("fx_scale", fx_scale_override)
	if reach_override > 0.0 and "reach" in act:
		act.set("reach", reach_override)
	if force_show_hitbox and "show_hitbox" in act:
		act.set("show_hitbox", true)


## Beberapa Kapak berturut-turut: sasaran yang mendekat terus, enak untuk
## mengukur jangkauan & lifesteal.
func _kapak_wave() -> Array[WaveData]:
	var kapak: EnemyData = load("res://data/enemies/kapak.tres")
	var w := WaveData.new()
	var list: Array[EnemyData] = []
	if lawan != Lawan.KOSONG:
		for i in 4:
			list.append(kapak)
	w.enemies = list
	w.hint_text = "%s terpasang - tekan tombolnya untuk menyerang" % weapon_path.get_file().get_basename()
	var out: Array[WaveData] = [w]
	return out

func _cradle_wave() -> Array[WaveData]:
	var cradle: EnemyData = load("res://data/enemies/a_cradle.tres")
	var w := WaveData.new()
	var list: Array[EnemyData] = []
	if lawan != Lawan.KOSONG:
		for i in 4:
			list.append(cradle)
	w.enemies = list
	w.hint_text = "%s terpasang - tekan tombolnya untuk menyerang" % weapon_path.get_file().get_basename()
	var out: Array[WaveData] = [w]
	return out

## Tas pemain dikembalikan: scene uji tidak boleh "memberi" senjata gratis.
func _exit_tree() -> void:
	Inventory.counts = _counts_before
	Inventory.equipped = _equipped_before
	Inventory.changed.emit()
