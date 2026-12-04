extends Node
## Penyambung antar-bagian cerita: dari ruangan kapal ke pertarungan, lalu ke
## cutscene penutup. Autoload, jadi bisa dipanggil dari ruangan mana pun, dan
## tetap hidup saat ruangan yang memanggilnya sudah dibebaskan.
##
## Dipakai:
##     ChapterFlow.mulai_perang_bab1()    # dari BengkelWahana setelah alarm
##
## Pertarungan dan cutscene penutup menggantikan ruangan kapal (lewat
## SceneManager), bukan ditumpuk di atasnya, jadi tidak ada dua dunia yang
## hidup bersamaan.

const ARENA_SCENE := preload("res://battle-new/BattleArena.tscn")
const PENUTUP_SCENE := "res://Scene/Chapter1/PenutupBab1.tscn"
const LORONG_SCENE := "res://DalamKapal/LorongKapal/LorongKapal.tscn"

## Dipasang selama pertarungan Bab 1 berjalan (tes membaca arena dari sini).
var arena: BattleArena = null


## Pertarungan terakhir Bab 1: Bara membersihkan Batara Kala di sekitar kapal.
## Di Story Mode Bara tidak bisa game over (Reyhan menolong), jadi setelah
## pertarungan selalu lanjut ke cutscene penutup.
func mulai_perang_bab1() -> void:
	GameState.story_mode = true
	var a: BattleArena = ARENA_SCENE.instantiate()
	# Harus sebelum _ready arena, karena di sanalah gelombang dibaca.
	a.waves = ArenaWaves.ch1_final()
	a.collect_drops = true
	arena = a
	await SceneManager.change_to_node(a)
	var result: Dictionary = await a.battle_finished
	arena = null
	# Biarkan layar MENANG terlihat sebentar sebelum pindah.
	await get_tree().create_timer(1.6).timeout
	if not bool(result.get("won", false)):
		# Di luar Story Mode Bara bisa kalah: kembali ke lorong kapal.
		await SceneManager.change_scene(LORONG_SCENE)
		return
	ShipStory.bab1_selesai = true
	await SceneManager.change_scene(PENUTUP_SCENE)
