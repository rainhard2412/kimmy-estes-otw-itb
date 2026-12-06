class_name BabyMode
extends RefCounted
## Terapkan tingkat kesulitan (GameState) ke sebuah arena cerita.
##
## Dipanggil tiap arena cerita SETELAH super()._ready(): menebalkan HP Bara di
## Baby Mode. Pengurangan damage diurus tiap arena di `_hurt_player` lewat
## `GameState.player_damage()`. battle-new/ tidak diubah.

## Mode NORMAL (Story): Bara mati = KALAH, pertarungan dimuat ulang dari awal
## (tanpa bangkit). Mode BABY tidak lewat sini: ia bangkit di tempat lewat
## BattleArena._revive(). Mengembalikan true kalau kematian sudah ditangani.
static func ulang_gelombang(arena: BattleArena) -> bool:
	if arena == null or arena._over or not GameState.story_mode or GameState.is_baby():
		return false
	_ulang_pertarungan_async(arena)
	return true


static func _ulang_pertarungan_async(arena: BattleArena) -> void:
	arena._over = true
	arena.state = BattleArena.State.LOSE
	arena._sfx.lose()
	arena._flash_screen(0.6)
	arena._hud.show_banner("KALAH...", 1.8)
	arena._hud.show_hint("")
	await arena.get_tree().create_timer(1.8).timeout
	if arena.is_inside_tree():
		arena.get_tree().reload_current_scene()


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
