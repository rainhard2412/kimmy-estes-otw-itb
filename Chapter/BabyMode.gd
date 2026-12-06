class_name BabyMode
extends RefCounted
## Terapkan tingkat kesulitan (GameState) ke sebuah arena cerita.
##
## Dipanggil tiap arena cerita SETELAH super()._ready(): menebalkan HP Bara di
## Baby Mode. Pengurangan damage diurus tiap arena di `_hurt_player` lewat
## `GameState.player_damage()`. battle-new/ tidak diubah.

## Tebalkan HP maksimum Bara kalau Baby Mode (sekali saja per arena).
static func terapkan_hp(player: ArenaActor) -> void:
	if player == null or not is_instance_valid(player) or not GameState.is_baby():
		return
	var baru := int(round(float(player.max_hp) * GameState.BABY_HP_MULT))
	player.max_hp = baru
	player.hp = baru
	if player.has_signal("hp_changed"):
		player.hp_changed.emit(player.hp, player.max_hp)


## Lemahkan HP sebuah musuh kalau Baby Mode (dipanggil saat musuh muncul).
static func terapkan_musuh(e: ArenaActor) -> void:
	if e == null or not is_instance_valid(e) or not GameState.is_baby():
		return
	var baru := maxi(int(round(float(e.max_hp) * GameState.BABY_ENEMY_HP_MULT)), 1)
	e.max_hp = baru
	e.hp = mini(e.hp, baru)
