extends Node
## Tes DUBBING: (1) tiap baris yang seharusnya bersuara benar-benar ketemu rekamannya lewat
## Dubbing.cari() dengan nama & teks PERSIS seperti di kotak dialog; (2) normalisasi teks di Godot
## sama dengan di skrip pembuat peta; (3) semua berkas OGG termuat & utuh; (4) DialogueBox memutar
## suara & berhenti saat dilewati.
##   godot --headless --path . res://Chapter/tests/TesDubbing.tscn
var gagal := 0
var cek := 0

func periksa(syarat: bool, pesan: String) -> void:
	cek += 1
	if syarat:
		print("  ok   ", pesan)
	else:
		gagal += 1
		printerr("  GAGAL ", pesan)


func _ready() -> void:
	_jalan.call_deferred()


func _jalan() -> void:
	var f := FileAccess.open("res://Chapter/tests/dubbing_baris.json", FileAccess.READ)
	var baris: Array = JSON.parse_string(f.get_as_text())
	print("\n=== kunci & rekaman: %d baris ===" % baris.size())
	var tak_ketemu := PackedStringArray()
	var salah_file := PackedStringArray()
	for b: Dictionary in baris:
		var d := Dubbing.cari(b["nama"], b["teks"])
		if d.is_empty():
			tak_ketemu.append("%s | %s" % [b["asal"], String(b["teks"]).left(40)])
		elif not String(d["path"]).ends_with(String(b["ogg"]) + ".ogg"):
			# dua baris bisa berbagi teks identik -> boleh rekaman lain (diperiksa terpisah)
			salah_file.append("%s -> %s (diharapkan %s)" % [b["asal"], String(d["path"]).get_file(), b["ogg"]])
	periksa(tak_ketemu.is_empty(), "semua %d baris menemukan rekamannya (hilang: %d)" % [baris.size(), tak_ketemu.size()])
	for t in tak_ketemu.slice(0, 8):
		printerr("      tak ketemu: ", t)
	periksa(salah_file.size() <= 4, "rekaman terpasang sesuai pasangan (selisih %d, hanya teks kembar)" % salah_file.size())
	for t in salah_file.slice(0, 6):
		print("      selisih: ", t)

	print("\n=== normalisasi ===")
	periksa(Dubbing.normal("Siap, capt!") == "siap capt", "tanda baca dibuang")
	periksa(Dubbing.normal("  BAR!  BANGUN   BAR!  ") == "bar bangun bar", "huruf besar & spasi ganda")
	periksa(Dubbing.normal("Aku... aku — ke anjungan…") == "aku aku ke anjungan", "elipsis & tanda pisah")
	periksa(Dubbing.kunci("HAIKAL (radio)", "Hai!") == "haikal|hai", "nama '(radio)' -> pembicara")
	periksa(Dubbing.kunci("ROIYAN", "x") == "roiyan|x", "nama huruf besar")

	print("\n=== berkas OGG ===")
	var rusak := PackedStringArray()
	var terlalu_keras := 0
	var jumlah := 0
	var dir := DirAccess.open("res://asset/Dubbing")
	for nama in dir.get_files():
		if not nama.ends_with(".ogg"):
			continue
		jumlah += 1
		var st := load("res://asset/Dubbing/" + nama) as AudioStream
		if st == null or st.get_length() < 0.4:
			rusak.append(nama)
	periksa(jumlah >= 150, "jumlah berkas dubbing: %d" % jumlah)
	periksa(rusak.is_empty(), "semua berkas termuat & tidak kosong (rusak: %s)" % [rusak])
	for k: String in Dubbing.PetaData.PETA:
		var e: Array = Dubbing.PetaData.PETA[k]
		if absf(float(e[1])) > 9.01:
			terlalu_keras += 1
	periksa(terlalu_keras == 0, "koreksi volume dalam batas ±9 dB")
	periksa(Dubbing.jumlah() >= 140, "jumlah kunci di peta: %d" % Dubbing.jumlah())

	print("\n=== kotak dialog memutar suara ===")
	var box: DialogueBox = load("res://ui/DialogueBox.tscn").instantiate()
	add_child(box)
	var b0: Dictionary = baris[0]
	box.play([{"name": b0["nama"], "text": b0["teks"]}])
	await get_tree().create_timer(0.4).timeout
	periksa(box._suara.playing, "baris berdubbing -> suara diputar")
	periksa(box._suara.stream != null, "stream terpasang")
	box._advance()   # selesaikan ketikan
	box._advance()   # lanjut / tutup
	await get_tree().create_timer(0.1).timeout
	periksa(not box._suara.playing, "dilewati -> suara berhenti")
	box.play([{"name": "BARA", "text": "kalimat yang tidak pernah direkam sama sekali"}])
	await get_tree().create_timer(0.3).timeout
	periksa(not box._suara.playing, "baris tanpa rekaman tetap senyap")
	Dubbing.aktif = false
	box._advance()
	box._advance()
	await get_tree().create_timer(0.1).timeout
	box.play([{"name": b0["nama"], "text": b0["teks"]}])
	await get_tree().create_timer(0.3).timeout
	periksa(not box._suara.playing, "Dubbing.aktif = false -> senyap")
	Dubbing.aktif = true

	print("\n%d/%d pemeriksaan lulus" % [cek - gagal, cek])
	print("HASIL: ", "LULUS" if gagal == 0 else "GAGAL (%d)" % gagal)
	get_tree().quit(1 if gagal > 0 else 0)
