extends Node
## Main langsung melawan Tiang Dunia (gelombang uji). Buka TiangTest.tscn, tekan F6.
## Kontrol sama seperti arena biasa (lihat battle-new/README.md). Bara tidak
## kebal; kalau kalah, tekan R untuk mengulang.
##
## Kalau mau mencoba gelombang lain, ganti satu baris di bawah.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")


func _ready() -> void:
	var arena: BattleArena = ArenaScene.instantiate()
	arena.waves = ArenaWaves.tiang_test()
	arena.obstacle_count = 4
	add_child(arena)
