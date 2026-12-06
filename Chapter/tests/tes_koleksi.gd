extends SceneTree
## Tes Koleksi (cutscene tonton ulang). Jalankan:
##   godot --headless --path . -s res://Chapter/tests/tes_koleksi.gd

var _gagal := 0


func periksa(ok: bool, nama: String) -> void:
	print("  %s %s" % ["ok  " if ok else "GAGAL", nama])
	if not ok:
		_gagal += 1


func _init() -> void:
	Koleksi.mode_uji()
	# Katalog: semua scene ada & kode babak dikenal oleh Bab*.SCENE.
	var babs := {1: Bab1.SCENE, 2: Bab2.SCENE, 3: Bab3.SCENE, 4: Bab4.SCENE}
	for c: Dictionary in Koleksi.KATALOG:
		periksa(ResourceLoader.exists(String(c["scene"])), "scene ada: %s" % c["scene"])
		periksa((babs[int(c["bab"])] as Dictionary).has(String(c["babak"])),
			"babak dikenal: bab %d %s" % [c["bab"], c["babak"]])
		periksa(String((babs[int(c["bab"])] as Dictionary)[c["babak"]]) == String(c["scene"]),
			"scene katalog = scene Bab: %s" % c["judul"])
	# Awalnya terkunci.
	periksa(not Koleksi.terbuka(3, "pengorbanan"), "awalnya terkunci")
	# Dicatat saat dimulai; babak di luar katalog diabaikan.
	Koleksi.catat(3, "bos")
	periksa(not Koleksi.terbuka(3, "bos"), "babak non-cutscene tidak dicatat")
	Koleksi.catat(3, "pengorbanan")
	periksa(Koleksi.terbuka(3, "pengorbanan"), "cutscene terbuka setelah dilewati")
	periksa(not Koleksi.terbuka(4, "portal"), "cutscene lain tetap terkunci")
	# Tahan di file: muat ulang.
	Koleksi._sudah_muat = false
	Koleksi._terbuka.clear()
	periksa(Koleksi.terbuka(3, "pengorbanan"), "tersimpan di file")
	# Daftar per bab.
	periksa(Koleksi.daftar(4).size() == 3, "Bab 4 punya 3 cutscene")
	periksa(Koleksi.daftar(2).size() == 1, "Bab 2 punya 1 cutscene")
	# Tonton ulang tidak mencatat & tidak menyimpan; selesai_tonton mereset penanda.
	Koleksi.tonton_ulang = true
	Koleksi.catat(4, "portal")
	periksa(not Koleksi.terbuka(4, "portal"), "saat tonton ulang tidak mencatat")
	periksa(Koleksi.selesai_tonton(), "selesai_tonton: true saat tonton ulang")
	periksa(not Koleksi.tonton_ulang, "penanda direset")
	periksa(not Koleksi.selesai_tonton(), "selesai_tonton: false pada permainan biasa")
	Koleksi.mode_uji()
	print("HASIL: %s" % ("LULUS" if _gagal == 0 else "GAGAL (%d)" % _gagal))
	quit(1 if _gagal > 0 else 0)
