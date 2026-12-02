class_name Bab1Tujuan
extends RefCounted
## Kotak TUJUAN di pojok kiri atas untuk ruangan Bab 1.
##
## Tampilannya dipinjam dari ShipCutscene.set_objective (tidak diubah); teksnya
## mengikuti naskah Bab 1. Satu tempat, supaya semua ruangan menunjukkan
## tujuan yang sama untuk kemajuan cerita yang sama.


static func teks() -> String:
	if not ShipStory.intro_kamar_selesai:
		return ""
	if not ShipStory.ventilasi_bersih:
		return "Bersihkan ventilasi kapal"
	if not ShipStory.haikal_sudah_panggil:
		return "Keluar ke lorong"
	if not ShipStory.felix_sudah_bicara:
		return "Temui Felix di bengkel"
	if not ShipStory.tangan_wahana_beres:
		return "Perbaiki listrik tangan WAHANA"
	if not ShipStory.kaki_wahana_beres:
		return "Perbaiki kabel kaki WAHANA"
	return ""


static func perbarui(host: Node) -> void:
	ShipCutscene.set_objective(host, teks())
	# ShipCutscene membuat HUD-nya sendiri; pasang Poppins setelahnya.
	var hud := host.get_node_or_null("ObjectiveHud/Panel")
	if hud != null:
		Bab1Font.pasang(hud)
