class_name BabFlow
extends RefCounted
## Penyambung antar-BAB untuk main menu (Story Mode).
##
## Satu simpanan (GameSave) mencatat `bab` + `beat`. File ini yang membaca
## simpanan lalu menyerahkan ke bab yang benar:
##
##   bab 1, beat Bab1 apa pun (selain TAMAT)  -> Bab1.lanjutkan()
##   bab 1, beat TAMAT                         -> Bab 2 dari awal (tas dibawa)
##   bab 2, beat Bab2 apa pun (selain TAMAT)   -> Bab2.lanjutkan()
##   bab 2, beat TAMAT                         -> Bab 2 sudah tamat (Bab 3 belum
##                                                 ada), tidak ditawarkan
##
## Jadi menamatkan Bab 1 membuat tombol STORY menawarkan "LANJUT — BAB 2", dan
## itulah pemicu Bab 2 di main menu. Bab1.gd tetap mengurus Bab 1 sendiri.


## Ringkasan simpanan untuk kotak LANJUT, atau "" kalau tidak ada yang bisa
## dilanjutkan (START langsung memulai Bab 1).
static func ringkasan_simpanan() -> String:
	var data := GameSave.muat()
	if data.is_empty():
		return ""
	var bab := int(data.get("bab", 1))
	var beat := String(data.get("beat", ""))
	if bab == 1:
		if beat == Bab1.TAMAT:
			return "BAB 2  -  %s" % Bab2.JUDUL_BABAK[Bab2.JUDUL]
		return Bab1.ringkasan_simpanan()
	if bab == 2 and Bab2.SCENE.has(beat):
		return GameSave.ringkasan(Bab2.JUDUL_BABAK)
	return ""


## Scene tempat simpanan akan melanjutkan (untuk layar loading main menu).
static func scene_simpanan() -> String:
	var data := GameSave.muat()
	var bab := int(data.get("bab", 1))
	var beat := String(data.get("beat", ""))
	if bab == 1 and beat == Bab1.TAMAT:
		return Bab2.SCENE[Bab2.JUDUL]
	if bab == 2:
		return Bab2.scene_simpanan(beat)
	return Bab1.scene_simpanan()


## Lanjutkan dari simpanan, ke bab mana pun.
static func lanjutkan() -> void:
	var data := GameSave.muat()
	var bab := int(data.get("bab", 1))
	var beat := String(data.get("beat", ""))
	if bab == 1 and beat == Bab1.TAMAT:
		_pulihkan_tas(data)
		await Bab2.mulai_baru()
		return
	if bab == 2 and Bab2.SCENE.has(beat):
		_pulihkan_tas(data)
		await Bab2.lanjutkan(data)
		return
	await Bab1.lanjutkan()


## Tas & senjata terpasang dibawa dari simpanan (dari Bab 1 ke Bab 2, dsb.).
static func _pulihkan_tas(data: Dictionary) -> void:
	Inventory.load_save(data.get("inventory", {}) as Dictionary,
		data.get("equipment", {}) as Dictionary)
