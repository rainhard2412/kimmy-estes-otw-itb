extends Node
## Memastikan SEMUA konstanta bunyi/lagu Chapter 4 menemukan file (bukan cadangan), dan
## panjangnya masuk akal. Jalankan: godot --headless --path . "res://kimmy-estes-otw-itb chapter 4/tests/TesSfxBgm.tscn"
func _ready() -> void:
	var gagal := 0
	var daftar: Dictionary = {}
	var peta: Dictionary = (load("res://kimmy-estes-otw-itb chapter 4/Bab4Sfx.gd") as GDScript).get_script_constant_map()
	for c in peta:
		var v: Variant = peta[c]
		if v is String and (v as String).begins_with(Bab4Sfx.DIR) and (v as String) != Bab4Sfx.DIR:
			daftar[c] = v
	print("jumlah bunyi bab4 terdaftar: ", daftar.size())
	for nama in daftar:
		var path: String = daftar[nama]
		var asli := Bab4Sfx._cari(path)
		var st := Bab4Sfx.stream(path)
		var ok := asli != "" and st != null and st.get_length() > 0.05
		if not ok:
			gagal += 1
		print("  %s %-18s %-30s %s" % ["ok  " if ok else "GAGAL", nama, asli.get_file() if asli != "" else "(pakai pengganti)", "%.1f dtk" % st.get_length() if st else "-"])
	print("\nHASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
