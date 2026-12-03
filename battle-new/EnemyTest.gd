extends Node
## Main langsung melawan musuh baru. Buka salah satu scene ini lalu tekan F6:
##   battle-new/HealerTest.tscn   dukun + pengawal (lukai kawannya, lihat dia datang)
##   battle-new/TombakTest.tscn   serudukan prediktif
##   battle-new/MbahTest.tscn     bola api membesar
##   battle-new/TrioTest.tscn     ketiganya sekaligus
##   battle-new/CradleTest.tscn   A Cradle (bos tangan)
## Kontrol: lihat battle-new/README.md (F1 untuk ganti tombol).
##
## Pilih gelombangnya lewat `which` di Inspector masing-masing scene.

const ArenaScene := preload("res://battle-new/BattleArena.tscn")

enum Which { HEALER, TOMBAK, MBAH, TRIO, CRADLE }

@export var which := Which.TOMBAK
@export var obstacle_count := 4
## Bara tidak bisa mati (enak untuk mengamati perilaku musuh).
@export var invincible := false


func _ready() -> void:
	var arena: BattleArena = ArenaScene.instantiate()
	match which:
		Which.HEALER: arena.waves = ArenaWaves.healer_test()
		Which.TOMBAK: arena.waves = ArenaWaves.tombak_test()
		Which.MBAH: arena.waves = ArenaWaves.mbah_test()
		Which.TRIO: arena.waves = ArenaWaves.trio_test()
		Which.CRADLE: arena.waves = ArenaWaves.cradle_test()
	arena.obstacle_count = obstacle_count
	arena.invincible = invincible
	add_child(arena)
