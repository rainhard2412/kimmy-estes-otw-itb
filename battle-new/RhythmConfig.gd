class_name RhythmConfig
extends Resource
## Pengaturan minigame drum (ultimate). Bikin beberapa .tres untuk tingkat
## kesulitan berbeda, atau biarkan kosong untuk nilai default di bawah.
##
## Catatan desain: jumlah not x tempo menentukan lama slow-mo. Jangan terlalu
## panjang — pemain sedang dikepung musuh, overlay yang kelamaan bikin bosan.
## 8 not pada 150 BPM = sekitar 4 detik, itu sudah terasa pas.

## Ketukan per menit. Lebih tinggi = not datang lebih cepat.
@export_range(60.0, 240.0, 1.0) var bpm := 150.0
## Banyak not dalam satu ultimate.
@export_range(3, 24, 1) var note_count := 8
## Peluang not berikutnya datang setengah ketukan (pola rapat).
@export_range(0.0, 0.8, 0.05) var sixteenth_chance := 0.25
## 0 = acak tiap kali. Angka lain = pola selalu sama (enak untuk tes).
@export var rng_seed := 0


func get_warnings() -> PackedStringArray:
	var w: PackedStringArray = []
	if note_count < 3:
		w.append("note_count %d terlalu sedikit, minigame selesai sebelum terasa" % note_count)
	if bpm > 200.0 and sixteenth_chance > 0.4:
		w.append("bpm %.0f + sixteenth_chance %.2f: not bisa lebih rapat dari jendela penilaian" % [bpm, sixteenth_chance])
	return w
