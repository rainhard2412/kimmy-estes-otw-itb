extends SceneTree
## Putar SEMUA resep bunyi bos di pohon scene sungguhan, lalu cek lapisannya habis.
## godot --headless --path . --script res://bos1-gabungan/fase1/tests/test_audio_runtime.gd

func _initialize() -> void:
	var sfx := GBossSfx.new()
	root.add_child(sfx)
	await process_frame   # node baru baru 'hidup' setelah satu frame
	if not sfx.is_inside_tree() or sfx._voices.is_empty():
		print("HASIL: GAGAL (pemutar tidak siap, tes tidak valid)")
		quit(1)
		return
	for n in GBossSfx.RECIPES:
		sfx.play_cue(n)
	for n in GBossSfx.PREWARM:
		sfx.play_cue(n)
	var peak := sfx._layers
	print("lapisan hidup tepat setelah main: ", peak)
	if peak <= 0:
		print("HASIL: GAGAL (tidak ada lapisan yang berbunyi, tes kosong)")
		quit(1)
		return
	await create_timer(5.5).timeout
	var left := sfx._layers
	var kids := 0
	for c in sfx.get_children():
		if c is AudioStreamPlayer and c.playing:
			kids += 1
	print("setelah 5.5 dtk -> lapisan: %d, pemutar masih bunyi: %d" % [left, kids])
	var ok := left == 0
	print("HASIL: ", "OK" if ok else "LAPISAN BOCOR")
	quit(0 if ok else 1)
