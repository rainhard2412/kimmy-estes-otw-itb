extends Node
## Main langsung melawan musuh baru. Buka salah satu scene ini lalu tekan F6:
##   battle-new/HealerTest.tscn   dukun + pengawal (lukai kawannya, lihat dia datang)
##   battle-new/TombakTest.tscn   serudukan prediktif
##   battle-new/MbahTest.tscn     bola api membesar
##   battle-new/TrioTest.tscn     ketiganya sekaligus
##   battle-new/CradleTest.tscn   A Cradle (bos tangan)
##   battle-new/MandateTest.tscn  Mandate of Heaven (bos retakan)
## Kontrol: lihat battle-new/README.md (F1 untuk ganti tombol).
##
## Pilih gelombangnya lewat `which` di Inspector masing-masing scene.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

enum Which { HEALER, TOMBAK, MBAH, TRIO, CRADLE, MANDATE }

@export var which := Which.TOMBAK
@export var obstacle_count := 4
## Bara tidak bisa mati (enak untuk mengamati perilaku musuh).
@export var invincible := false
## Senjata yang dipasang sebelum bertarung (pilih file .tres di data/items/;
## kosong = tidak ada). Tiap kolom harus senjata slot yang cocok: LMB = slot LMB
## atau LMB+RMB, RMB = slot RMB atau LMB+RMB, Ult = slot ULT.
@export_file("*.tres") var lmb_weapon := "res://data/items/a_certain_lance.tres"
@export_file("*.tres") var rmb_weapon := "res://data/items/masamura.tres"
@export_file("*.tres") var ult_weapon := ""

var _counts_before := {}
var _equipped_before := {}


func _ready() -> void:
	_counts_before = Inventory.counts.duplicate()
	_equipped_before = Inventory.equipped.duplicate()
	# Ult dulu, lalu RMB, lalu LMB: senjata slot LMB+RMB yang dipilih belakangan menang.
	_equip(ult_weapon, [WeaponData.Slot.ULT], "Ult")
	_equip(rmb_weapon, [WeaponData.Slot.RMB, WeaponData.Slot.BOTH], "RMB")
	_equip(lmb_weapon, [WeaponData.Slot.LMB, WeaponData.Slot.BOTH], "LMB")

	var arena: BattleArena = ArenaScene.instantiate()
	match which:
		Which.HEALER: arena.waves = ArenaWaves.healer_test()
		Which.TOMBAK: arena.waves = ArenaWaves.tombak_test()
		Which.MBAH: arena.waves = ArenaWaves.mbah_test()
		Which.TRIO: arena.waves = ArenaWaves.trio_test()
		Which.CRADLE: arena.waves = ArenaWaves.cradle_test()
		Which.MANDATE: arena.waves = ArenaWaves.mandate_test()
	arena.obstacle_count = obstacle_count
	arena.invincible = invincible
	add_child(arena)



func _equip(path: String, allowed: Array, label: String) -> void:
	if path == "":
		return
	var w := load(path) as WeaponData
	if w == null:
		push_warning("EnemyTest: %s bukan WeaponData (%s)" % [path, label])
		return
	var owned := Inventory.item(w.id) as WeaponData   # senjata Inventory, supaya equip() mengenalinya
	if owned == null:
		push_warning("EnemyTest: %s tidak ada di data/items/ (%s)" % [w.id, label])
		return
	if not allowed.has(owned.slot):
		push_warning("EnemyTest: %s slotnya %s, tidak cocok untuk kolom %s" % [w.id, owned.slot_text(), label])
		return
	Inventory.add(owned, 1)
	Inventory.equip(owned)


## Tas dikembalikan: scene uji tidak boleh "memberi" senjata gratis.
func _exit_tree() -> void:
	Inventory.counts = _counts_before
	Inventory.equipped = _equipped_before
	Inventory.changed.emit()
