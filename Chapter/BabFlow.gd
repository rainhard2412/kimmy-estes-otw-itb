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
##   bab 2, beat TAMAT                         -> Bab 3 dari awal (tas dibawa)
##   bab 3, beat Bab3 apa pun (selain TAMAT)   -> Bab3.lanjutkan()
##   bab 3, beat TAMAT                         -> Bab 4 dari awal (tas dibawa)
##   bab 4, beat Bab4 apa pun (selain TAMAT)   -> Bab4.lanjutkan()
##   bab 4, beat TAMAT                         -> game tamat, tidak ditawarkan
##
## Jadi menamatkan Bab 1 membuat tombol STORY menawarkan "LANJUT — BAB 2", dan
## itulah pemicu Bab 2 di main menu. Begitu pula Bab 2 tamat -> Bab 3. Tiap
## Bab*.gd tetap mengurus babnya sendiri.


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
	if bab == 2:
		if beat == Bab2.TAMAT:
			return "BAB 3  -  %s" % Bab3.JUDUL_BABAK[Bab3.JUDUL]
		if Bab2.SCENE.has(beat):
			return GameSave.ringkasan(Bab2.JUDUL_BABAK)
		return ""
	if bab == 3:
		if beat == Bab3.TAMAT:
			return "BAB 4  -  %s" % Bab4.JUDUL_BABAK[Bab4.JUDUL]
		if Bab3.SCENE.has(beat):
			return GameSave.ringkasan(Bab3.JUDUL_BABAK)
		return ""
	if bab == 4 and Bab4.SCENE.has(beat):
		return GameSave.ringkasan(Bab4.JUDUL_BABAK)
	return ""


## Scene tempat simpanan akan melanjutkan (untuk layar loading main menu).
static func scene_simpanan() -> String:
	var data := GameSave.muat()
	var bab := int(data.get("bab", 1))
	var beat := String(data.get("beat", ""))
	if bab == 1 and beat == Bab1.TAMAT:
		return Bab2.SCENE[Bab2.JUDUL]
	if bab == 2 and beat == Bab2.TAMAT:
		return Bab3.SCENE[Bab3.JUDUL]
	if bab == 3 and beat == Bab3.TAMAT:
		return Bab4.SCENE[Bab4.JUDUL]
	if bab == 4:
		return Bab4.scene_simpanan(beat)
	if bab == 3:
		return Bab3.scene_simpanan(beat)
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
	if bab == 2 and beat == Bab2.TAMAT:
		_pulihkan_tas(data)
		await Bab3.mulai_baru()
		return
	if bab == 3 and beat == Bab3.TAMAT:
		_pulihkan_tas(data)
		await Bab4.mulai_baru()
		return
	if bab == 4 and Bab4.SCENE.has(beat):
		_pulihkan_tas(data)
		await Bab4.lanjutkan(data)
		return
	if bab == 3 and Bab3.SCENE.has(beat):
		_pulihkan_tas(data)
		await Bab3.lanjutkan(data)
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


## Mulai satu bab dari AWAL (dipakai tombol "Chapter N" di main menu).
## Bab yang belum terbuka diabaikan (jatuh ke bab tertinggi yang terbuka).
static func mulai_bab(bab: int) -> void:
	if not Kemajuan.bab_terbuka(bab):
		bab = Kemajuan.bab_tertinggi()
	match bab:
		2:
			await Bab2.mulai_baru()
		3:
			await Bab3.mulai_baru()
		4:
			await Bab4.mulai_baru()
		_:
			await Bab1.mulai_baru()


## Scene judul satu bab (untuk layar loading main menu saat memilih Chapter N).
static func scene_bab(bab: int) -> String:
	if not Kemajuan.bab_terbuka(bab):
		bab = Kemajuan.bab_tertinggi()
	match bab:
		2:
			return Bab2.SCENE[Bab2.JUDUL]
		3:
			return Bab3.SCENE[Bab3.JUDUL]
		4:
			return Bab4.SCENE[Bab4.JUDUL]
		_:
			return Bab1.SCENE[Bab1.JUDUL]
