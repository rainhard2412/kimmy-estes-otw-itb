extends Node
## Runs the whole of Chapter 1 from the dream to the closing photo and saves a
## screenshot at every story beat. Dialogue is advanced automatically, minigames
## are skipped by setting their story flags, and the battle is made invincible.
##
##   godot --resolution 1280x720 res://tests/_Bab1Flow.tscn

const SHOT_DIR := "res://tests/_bab1_"

var _n := 0
var _log: PackedStringArray = []


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	_n += 1
	get_viewport().get_texture().get_image().save_png("%s%02d_%s.png" % [SHOT_DIR, _n, name])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _note(t: String) -> void:
	_log.append(t)
	print("[bab1] ", t)


## The DialogueBox currently on screen (any scene), or null.
func _box() -> DialogueBox:
	for n in get_tree().root.find_children("*", "DialogueBox", true, false):
		if (n as DialogueBox).is_active():
			return n
	return null


## Waits until a dialogue is open, screenshots each line, and advances it.
## Returns the speaker/text of every line seen.
func _read_dialogue(tag: String, timeout := 15.0) -> Array:
	var seen: Array = []
	var t := 0.0
	while _box() == null and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	var box := _box()
	if box == null:
		_note("TIDAK ADA DIALOG: " + tag)
		return seen
	var last := -1
	while box != null and is_instance_valid(box) and box.is_active():
		if box._index != last:
			last = box._index
			var line: Dictionary = box._lines[last]
			seen.append("%s: %s" % [line.get("name", ""), line.get("text", "")])
			await _wait(0.45)
			await _shot("%s_%d" % [tag, last])
			box._advance()          # finish typing
			await _wait(0.05)
			box._advance()          # next line
		await get_tree().process_frame
	for s in seen:
		_note("  " + s)
	return seen


func _ready() -> void:
	# Never hang: quit after a hard limit whatever happens.
	get_tree().create_timer(170.0).timeout.connect(func() -> void:
		print("[bab1] BATAS WAKTU")
		get_tree().quit())
	_run.call_deferred()


## Switches scenes safely: change_scene_to_file cannot run while the tree is
## busy adding or removing children.
func _goto(path: String) -> void:
	get_tree().change_scene_to_file.call_deferred(path)
	await get_tree().process_frame
	await get_tree().process_frame


func _run() -> void:
	# This runner must survive scene changes: hand the "current scene" slot to a
	# throwaway node, so changing scenes frees that instead of this script.
	var dummy := Node.new()
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy

	ShipStory.reset()
	GameState.story_mode = true

	# 1. KamarKru: dream line, Reyhan wakes Bara.
	await _goto("res://DalamKapal/KamarKru/KamarKru.tscn")
	await _wait(0.3)
	_note("KamarKru")
	await _read_dialogue("kamar_mimpi")
	await _read_dialogue("kamar_reyhan")
	await _wait(0.6)
	await _shot("kamar_bebas")
	_note("intro_kamar_selesai=%s" % ShipStory.intro_kamar_selesai)

	# 2. Lorong after the vents: Haikal calls Bara to the workshop.
	ShipStory.ventilasi_bersih = true
	await _goto("res://DalamKapal/LorongKapal/LorongKapal.tscn")
	await _wait(0.4)
	var lorong := get_tree().current_scene
	_note("Lorong")
	lorong._on_haikal_panggil(lorong.player)
	await _read_dialogue("lorong_haikal")
	await _wait(0.5)
	await _shot("lorong_sesudah")
	_note("haikal_sudah_panggil=%s" % ShipStory.haikal_sudah_panggil)

	# 3. Bengkel: Felix's job, the repairs, then the alarm.
	await _goto("res://DalamKapal/BengkelWahana/BengkelWahana.tscn")
	await _wait(0.4)
	var bengkel := get_tree().current_scene
	_note("Bengkel")
	await _shot("bengkel_masuk")
	bengkel._on_felix(bengkel.player)
	await _read_dialogue("bengkel_felix")
	# The box needs a moment to close before the room hands control back.
	await _wait(0.6)
	_note("felix_sudah_bicara=%s" % ShipStory.felix_sudah_bicara)
	await _shot("bengkel_tugas")
	bengkel._on_tangan(bengkel.player)
	bengkel._on_kaki(bengkel.player)
	await _wait(1.0)
	await _shot("bengkel_alarm")
	await _read_dialogue("bengkel_reyhan")
	await _read_dialogue("bengkel_haikal")

	# 4. Battle: wait for the arena, make it fast and safe, watch the cannon.
	var arena: BattleArena = null
	for _i in 200:
		arena = ChapterFlow.arena
		if arena != null and arena.is_inside_tree():
			break
		await get_tree().process_frame
	if arena == null:
		_note("ARENA TIDAK MUNCUL")
		_finish()
		return
	_note("Arena: %d gelombang, meriam di gelombang 3 = %s" % [
		arena.waves.size(), arena.waves[2].cannon_help])
	arena.invincible = true
	await _wait(1.5)
	await _shot("arena_mulai")

	# Clear waves 1-2 quickly, then let wave 3 run so the cannon fires.
	var cannon_seen := false
	var banner_seen := ""
	var t := 0.0
	while t < 60.0 and not arena._over:
		var idx: int = arena._spawner.current
		if idx < 2 or arena.cannon_fired and t > 0.0 and idx == 2 and banner_seen != "":
			for e in arena.living_enemies():
				e.hurt(9999, Vector2.RIGHT, 0.0)
		elif idx > 2:
			for e in arena.living_enemies():
				e.hurt(9999, Vector2.RIGHT, 0.0)
		if arena._hud.banner.begins_with("REYHAN") and banner_seen == "":
			banner_seen = arena._hud.banner
			_note("Banner meriam: " + banner_seen)
			await _shot("arena_meriam")
		await _wait(0.1)
		t += 0.1
	cannon_seen = arena.cannon_fired
	_note("cannon_fired=%s, arena selesai=%s" % [cannon_seen, arena._over])

	# 5. Closing cutscene.
	for _i in 200:
		var cur := get_tree().current_scene
		if cur != null and cur.name == "PenutupBab1":
			break
		await _wait(0.05)
	await _wait(2.2)
	await _shot("penutup_foto")
	await _read_dialogue("penutup")
	_note("bab1_selesai=%s" % ShipStory.bab1_selesai)
	await _wait(2.5)
	var cur := get_tree().current_scene
	_note("scene akhir=%s" % (cur.scene_file_path if cur else "null"))
	_finish()


func _finish() -> void:
	print("[bab1] SELESAI")
	get_tree().quit()
