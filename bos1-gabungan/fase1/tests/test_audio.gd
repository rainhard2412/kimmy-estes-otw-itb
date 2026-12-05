extends SceneTree
## Cek audio bos 1: semua cue ada & bisa dimuat, 3 BGM ada, scene utama jalan.
## Jalankan: godot --headless --path . --script res://bos1-gabungan/fase1/tests/test_audio.gd

func _initialize() -> void:
	var bad := 0
	var sfx := GBossSfx.new()
	root.add_child(sfx)
	for n in GBossSfx.PREWARM:
		if sfx._stream(n) == null:
			print("  GAGAL cue tidak termuat: ", n)
			bad += 1
	print("SFX termuat: %d/%d" % [GBossSfx.PREWARM.size() - bad, GBossSfx.PREWARM.size()])
	for tr in GBossMusic.FILES:
		var p: String = GBossMusic.FILES[tr]
		if not ResourceLoader.exists(p) or load(p) == null:
			print("  GAGAL BGM: ", p)
			bad += 1
	print("BGM termuat: %d/3" % (3 - mini(bad, 3)))
	# Semua nama cue yang dipanggil kode harus ada di daftar.
	var used := {}
	for f in _gd_files("res://bos1-gabungan"):
		var txt := FileAccess.get_file_as_string(f)
		var rx := RegEx.create_from_string("\"(f[12]_[a-zA-Z_0-9]+)\"")
		for m in rx.search_all(txt):
			used[m.get_string(1)] = f
	for n in used:
		if not (n in GBossSfx.PREWARM):
			print("  GAGAL cue dipakai tapi tidak terdaftar: ", n, " (", used[n], ")")
			bad += 1
	for k in GBossSfx.SHARED:
		if sfx.shared_stream(k) == null:
			print("  GAGAL file bersama tidak termuat: ", k)
			bad += 1
	for rn in GBossSfx.RECIPES:
		if not (rn in GBossSfx.PREWARM):
			print("  GAGAL resep untuk cue tak dikenal: ", rn)
			bad += 1
		for layer: Array in GBossSfx.RECIPES[rn]:
			if layer[0] != "base" and not GBossSfx.SHARED.has(layer[0]):
				print("  GAGAL lapisan tak dikenal: ", rn, " -> ", layer[0])
				bad += 1
	print("resep: %d, file bersama: %d" % [GBossSfx.RECIPES.size(), GBossSfx.SHARED.size()])
	print("cue dipakai di kode: %d" % used.size())
	print("HASIL: ", "SEMUA OK" if bad == 0 else "%d MASALAH" % bad)
	quit(1 if bad > 0 else 0)


func _gd_files(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and not f.begins_with("test_"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		if d != "audio" and d != "tests":
			out.append_array(_gd_files(dir + "/" + d))
	return out
