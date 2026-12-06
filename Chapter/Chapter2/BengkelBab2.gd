extends ShipRoom
## BABAK 4 BAB 2 — BENGKEL: merakit senjata, lalu pengumuman dari pusat.
##
## Peta & perabotnya diwarisi dari DalamKapal/BengkelWahana (tidak diubah).
##
## Jalannya (naskah):
##   1. Bicara ke Felix -> Felix menjelaskan cara merakit senjata & kemampuan
##      WAHANA.
##   2. Meja kerja -> minigame RAKIT SENJATA (cetak biru + urutan + kunci).
##      Salah urutan = Felix menegur lewat dialog kecil, bukan gagal.
##   3. Senjata jadi -> CUTSCENE POV HAIKAL: transmisi dari pusat — team 4
##      butuh bantuan, team 1 & 5 sudah hancur oleh makhluk; makhluknya pergi
##      tapi meninggalkan beberapa potong balok berwarna; team Haikal disuruh
##      memeriksa & melaporkan.
##   4. Semua berkumpul di bengkel, Haikal memberi perintah. "Siap captain!"
##   5. -> BOS.
##
## SENJATA BARU: gambar & datanya sedang dibuat teman pemilik. Sementara itu
## yang diberikan setelah merakit diatur di `SENJATA_HADIAH` (path .tres
## WeaponData). Kalau filenya belum ada, merakit tetap jalan — cuma tidak ada
## barang yang masuk tas. Ganti satu baris itu begitu senjatanya jadi.

## WeaponData yang masuk tas setelah merakit. Kosongkan ("") kalau tidak mau
## memberi apa-apa. Saat ini memakai senjata yang sudah ada di data/items/.
const SENJATA_HADIAH := "res://data/items/cold_line.tres"
## Cetak biru yang dipakai minigame (lihat minigame/RakitSenjata.gd).
const CETAK_BIRU := "wahana_blade"

## Tempat kru berkumpul untuk briefing (sekitar WAHANA).
const POS_BRIEFING := {
	ShipChars.HAIKAL: Vector2(224, 112),
	ShipChars.REYHAN: Vector2(176, 128),
	ShipChars.FELIX: Vector2(272, 128),
}
const POS_BARA_BRIEFING := Vector2(224, 168)

@onready var _felix: Interactable = $Interaksi/Felix
@onready var _meja: Interactable = $Interaksi/MejaKerja
@onready var _pintu_lorong: ExitDoor = $Exits/KeLorong

var _sibuk := false
var _nav: Bab1Navigator
var _polish: RoomPolish


func _ready() -> void:
	super()
	_nav = Bab1Navigator.new()
	add_child(_nav)
	_nav.ikuti(player)
	_polish = RoomPolish.attach(self, RoomPolish.Mode.BENGKEL)
	# WAHANA tidak butuh perbaikan kabel di Bab 2 (percikan tangan/kaki Bab 1 mati).
	_polish.set_tangan_beres()
	_polish.set_kaki_beres()
	Bab1Nav.kunci(_pintu_lorong)
	for jalur in ["Interaksi/PerbaikiTangan", "Interaksi/PerbaikiKaki",
			"Interaksi/KakiCadangan", "Interaksi/TanganCadangan", "Interaksi/Komputer"]:
		var it := get_node_or_null(jalur) as Interactable
		if it != null:
			it.enabled = false
	_felix.interacted.connect(_on_felix)
	_meja.interacted.connect(_on_meja)
	_perbarui()

	if Bab2Story.felix_ajari_rakit:
		Kemajuan.buka_sementara()   # simpanan dimuat sesudah Felix mengajari
	# Simpanan dimuat setelah merakit tapi sebelum pengumuman: langsung putar.
	if Bab2Story.senjata_dirakit and not Bab2Story.perintah_selidiki:
		_pengumuman.call_deferred()


# ------------------------------------------------------------------ Felix

func _on_felix(_pemain: Node2D) -> void:
	if _sibuk or Bab2Story.felix_ajari_rakit:
		return
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.FELIX, "Nah, sudah datang. Lambungnya sudah beres?"),
		ShipChars.line(ShipChars.BARA, "Sudah, Lix. Maaf ya soal tadi..."),
		ShipChars.line(ShipChars.FELIX,
			"Sudahlah, yang penting kamu belajar. Tadi kamu kewalahan karena WAHANA cuma bertangan kosong."),
		ShipChars.line(ShipChars.FELIX,
			"WAHANA bisa pakai SENJATA. Senjata dirakit dari bagian-bagian, dan tiap senjata memberi kemampuan baru."),
		ShipChars.line(ShipChars.FELIX,
			"Cetak birunya ada di meja kerja. Pasang bagiannya SESUAI NOMOR, lalu kunci satu per satu. Salah urutan bisa menyetrum, lho."),
		ShipChars.line(ShipChars.FELIX,
			"Kalau sudah jadi, pasang senjatanya lewat TAS (tombol I). Tombol kiri atau kanan, tergantung senjatanya."),
		ShipChars.line(ShipChars.BARA, "Oke, aku coba!"),
	])
	dialog.queue_free()
	Bab2Story.felix_ajari_rakit = true
	Kemajuan.buka_sementara()   # TAS / MERAKIT / senjata terbuka mulai dari sini
	Bab2.simpan(Bab2.BENGKEL)
	bara.can_move = true
	_sibuk = false
	_perbarui()


# ------------------------------------------------------------------ meja kerja

func _on_meja(_pemain: Node2D) -> void:
	if _sibuk or not Bab2Story.felix_ajari_rakit or Bab2Story.senjata_dirakit:
		return
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	if is_instance_valid(_nav):
		_nav.bersihkan()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var mg := RakitSenjata.new()
	mg.senjata = CETAK_BIRU
	mg.font = Bab1Font.font("regular")
	Bab1Font.pasang(mg)
	layer.add_child(mg)
	# Teguran Felix saat salah urut: satu baris kecil di atas minigame.
	var tegur := Bab1Fx.dialog(self)
	tegur.layer = 12
	mg.ditegur.connect(func(teks: String) -> void:
		if not tegur.is_active():
			tegur.play([ShipChars.line(ShipChars.FELIX, teks)]))
	mg.terkunci.connect(func(_i: int, _nama: String) -> void:
		ShipCutscene.shake(self, camera, 1.0, 0.15))
	mg.start()
	await mg.selesai
	await Bab1Fx.wait(self, 0.3)
	if is_instance_valid(tegur):
		tegur.queue_free()
	layer.queue_free()
	if not is_inside_tree():
		return

	_beri_senjata()
	Bab2Story.senjata_dirakit = true
	Bab2.simpan(Bab2.BENGKEL)   # titik simpan: senjata jadi
	Bab1Fx.teks_tengah(self, "Senjata baru siap!", Color(0.6, 1.0, 0.9), 12)
	await Bab1Fx.wait(self, 1.0)

	var dialog := Bab1Fx.dialog(self)
	await dialog.play([
		ShipChars.line(ShipChars.FELIX, "Mantap, Bar! Rapi juga rakitanmu."),
		ShipChars.line(ShipChars.FELIX, "Jangan lupa pasang dari TAS ya, sebelum turun lagi."),
	])
	dialog.queue_free()
	bara.can_move = true
	_sibuk = false
	_perbarui()
	await Bab1Fx.wait(self, 0.8)
	await _pengumuman()


func _beri_senjata() -> void:
	if SENJATA_HADIAH == "" or not ResourceLoader.exists(SENJATA_HADIAH):
		return
	var w := load(SENJATA_HADIAH) as ItemData
	if w == null:
		return
	Inventory.add(w, 1)


# ------------------------------------------------------------------ pengumuman (POV Haikal)

## Transmisi dari pusat, dilihat dari sisi Haikal, lalu briefing di bengkel.
func _pengumuman() -> void:
	if Bab2Story.perintah_selidiki:
		return
	Bab2Story.perintah_selidiki = true
	_sibuk = true
	var bara: ShipPlayer = player
	bara.can_move = false
	bara.velocity = Vector2.ZERO
	ShipCutscene.set_objective(self, "")
	if is_instance_valid(_nav):
		_nav.bersihkan()

	# POV Haikal: layar menggelap, label kecil "— HAIKAL —", bunyi alarm pelan.
	var gelap := Bab1Fx.tirai(self, Color(0, 0, 0, 0), 45)
	await Bab1Fx.tween(self, gelap, "color:a", 0.85, 0.6).finished
	Bab1Fx.teks_tengah(self, "— POV HAIKAL —", Color(1.0, 0.85, 0.45), 9,
		Vector2(0.5, 0.16), 1.4)
	var sirine := Bab1Fx.putar(self, Bab2Fx.BUNYI_ALARM, -16.0, true)
	await Bab1Fx.wait(self, 0.6)
	await Bab2Fx.pengumuman(self, [
		"PERHATIAN, Tim Wijayakusuma. Pusat membutuhkan bantuan kalian.",
		"Tim 1 (Cakra Baskara) dan Tim 5 (Padma Bumi) telah dihancurkan oleh makhluk tak dikenal.",
		"Makhluk itu sudah pergi, tetapi meninggalkan beberapa BALOK BERWARNA di lokasi.",
		"Segera periksa area itu dan laporkan keadaannya!",
	])
	await Bab1Fx.redam(self, sirine, 0.6)

	# Semua berkumpul di area bengkel.
	var kru := {}
	for who in POS_BRIEFING:
		kru[who] = ShipCutscene.make_char(self, who, POS_BRIEFING[who])
		ShipCutscene.appear(self, kru[who], 0.01)
	# Felix sudah berdiri di bengkel (Actors/Felix): pakai yang itu saja.
	if kru.has(ShipChars.FELIX):
		kru[ShipChars.FELIX].queue_free()
		kru.erase(ShipChars.FELIX)
	var felix_asli := get_node_or_null("Actors/Felix") as Node2D
	if felix_asli != null:
		felix_asli.global_position = POS_BRIEFING[ShipChars.FELIX]
	bara.global_position = POS_BARA_BRIEFING
	await Bab1Fx.tween(self, gelap, "color:a", 0.0, 0.6).finished
	gelap.get_parent().queue_free()
	ShipCutscene.mark(self, kru[ShipChars.HAIKAL], "!", 0.7)
	await Bab1Fx.wait(self, 0.4)

	var dialog := Bab1Fx.dialog(self)
	dialog.line_started.connect(func(_i: int, baris: Dictionary) -> void:
		if baris.get("action") == "siap":
			for who in kru:
				ShipCutscene.hop(self, kru[who].get_node("Sprite"), 3.0)
			if felix_asli != null:
				ShipCutscene.hop(self, felix_asli.get_node("Sprite"), 3.0)
			ShipCutscene.hop(self, bara.get_node("Sprite"), 3.0))
	await dialog.play([
		ShipChars.line(ShipChars.HAIKAL,
			"Semuanya! Kita diperintahkan menyelidiki area tempat Cakra Baskara dan Padma Bumi dihancurkan."),
		ShipChars.line(ShipChars.HAIKAL,
			"Kalau ada yang berbahaya, kita harus kembali. Ini perintah. Pulanglah dengan selamat."),
		{"name": "SEMUA", "color": Color(1.0, 0.85, 0.45), "text": "Siap captain!", "action": "siap"},
	])
	dialog.queue_free()
	await Bab1Fx.wait(self, 0.5)
	await Bab2.lanjut(Bab2.BOS)


# ------------------------------------------------------------------ tampilan

func _perbarui() -> void:
	_felix.enabled = not Bab2Story.felix_ajari_rakit
	_meja.enabled = Bab2Story.felix_ajari_rakit and not Bab2Story.senjata_dirakit
	_perbarui_navigasi()
	ShipCutscene.set_objective(self, _tujuan())
	var hud := get_node_or_null("ObjectiveHud/Panel")
	if hud != null:
		Bab1Font.pasang(hud)


func _tujuan() -> String:
	if not Bab2Story.felix_ajari_rakit:
		return "Temui Felix di bengkel"
	if not Bab2Story.senjata_dirakit:
		return "Rakit senjata di meja kerja"
	return ""


func _perbarui_navigasi() -> void:
	if not is_instance_valid(_nav):
		return
	_nav.bersihkan()
	if not Bab2Story.felix_ajari_rakit:
		_nav.tandai(_felix.global_position)
		_nav.jejak_ke(_felix.global_position)
	elif not Bab2Story.senjata_dirakit:
		_nav.tandai(_meja.global_position)
		_nav.jejak_ke(_meja.global_position)
