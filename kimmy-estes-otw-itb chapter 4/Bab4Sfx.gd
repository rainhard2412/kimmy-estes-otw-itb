class_name Bab4Sfx
extends RefCounted
## Semua bunyi Bab 4 di satu tempat (pola sama dengan Bab3Sfx).
##
## File di `asset/SFX/bab4/` DIUNDUH (CC0), bukan dibuat lewat kode atau AI.
## Sumber & lisensi: catatan aset tim: assetFelix.md dan
## ASET_AUDIO_CHAPTER4.md di folder ini.
##
## Kalau sebuah file bab4 belum ada, dipakai PENGGANTI dari Bab3Sfx (lihat
## PENGGANTI) supaya adegan tetap ada bunyinya. Ganti bunyi? Ubah path di sini.
##
## Pakai:
##     Bab4Sfx.main(self, Bab4Sfx.TEBASAN)                 # sekali
##     var p := Bab4Sfx.ulang(self, Bab4Sfx.ALARM_CEPAT)   # loop sampai di-redam
##     Bab4Sfx.potong(self, Bab4Sfx.RADIO, 0.8)            # potongan pendek

const DIR := "res://asset/SFX/bab4/"

# Adegan 1
const DATA_KIRIM := DIR + "data_kirim.ogg"
const SENJATA_RUSAK := DIR + "senjata_rusak.ogg"
# Adegan 2
const ALARM_CEPAT := DIR + "alarm_cepat_loop.ogg"
const PALKA := DIR + "palka_hanggar_buka.ogg"
const THRUSTER := DIR + "thruster_boost.ogg"
const TEBASAN := DIR + "tebasan_energi.ogg"
const BERADU := DIR + "logam_beradu.ogg"
const LENGAN_LEDAK := DIR + "lengan_meledak.ogg"
const MERIAM_ISI := DIR + "meriam_isi.ogg"
const MERIAM_TEMBAK := DIR + "meriam_tembak_besar.ogg"
const GUNDAM_LEDAK := DIR + "ledakan_gundam.ogg"
# Duel epik (Adegan 2) — file baru; kalau belum ada dipakai PENGGANTI
const LEDAKAN_EPIK := DIR + "ledakan_epik.ogg"
const MECHA_HANTAM := DIR + "mecha_hantam.ogg"
const BEAM_TEMBAK := DIR + "beam_tembak.ogg"
const BEAM_ADU := DIR + "beam_adu.ogg"
const SUPERNOVA_ISI := DIR + "supernova_isi.ogg"
const SUPERNOVA_LEDAK := DIR + "supernova_ledak.ogg"
const WARP_MASUK := DIR + "warp_masuk.ogg"
const LOGAM_PATAH := DIR + "logam_patah.ogg"
const DENTUM := DIR + "dentum_sinematik.ogg"
const RISER := DIR + "riser_tegang.ogg"
const THRUSTER_BERAT := DIR + "thruster_berat.ogg"
# Adegan 3
const PINTU_SEKAT := DIR + "pintu_sekat_geser.ogg"
const HOLOGRAM := DIR + "hologram_nyala.ogg"
const PLANET_HANCUR := DIR + "planet_hancur.ogg"
const RADAR_PING := DIR + "radar_ping_keras.ogg"
# Adegan 5
const WARP_DENGUNG := DIR + "warp_dengung_loop.ogg"
const PORTAL_BUKA := DIR + "portal_buka.ogg"
const PORTAL_TUTUP := DIR + "portal_tutup.ogg"
# Adegan 6
const DENYUT_HIJAU := DIR + "denyut_hijau_loop.ogg"

# Dipakai ulang dari Bab 3 (tidak perlu file baru)
const BIP := Bab3Sfx.BIP
const MESIN := Bab3Sfx.MESIN
const PERCIK := Bab3Sfx.PERCIK
const LEDAKAN := Bab3Sfx.LEDAKAN
const GELOMBANG := Bab3Sfx.GELOMBANG
const RADIO := Bab3Sfx.RADIO
const REAKTOR := Bab3Sfx.REAKTOR
const GEMERETAK := Bab3Sfx.GEMERETAK
const HANTAM := Bab3Sfx.HANTAM
const RAUNGAN := "res://asset/SFX/mandate/portal tp.ogg"

## Kalau file bab4 hilang: bunyi Bab 3 yang paling dekat.
const PENGGANTI := {
	LEDAKAN_EPIK: Bab3Sfx.LEDAKAN,
	MECHA_HANTAM: Bab3Sfx.HANTAM,
	BEAM_TEMBAK: Bab3Sfx.MERIAM,
	BEAM_ADU: Bab3Sfx.REAKTOR,
	SUPERNOVA_ISI: Bab3Sfx.REAKTOR,
	SUPERNOVA_LEDAK: Bab3Sfx.LEDAKAN,
	WARP_MASUK: Bab3Sfx.GELOMBANG,
	LOGAM_PATAH: Bab3Sfx.ASTEROID_PECAH,
	DENTUM: Bab3Sfx.HANTAM,
	RISER: Bab3Sfx.REAKTOR,
	THRUSTER_BERAT: Bab3Sfx.ASTEROID_LEWAT,
	DATA_KIRIM: Bab3Sfx.RADIO,
	SENJATA_RUSAK: Bab3Sfx.PERCIK,
	ALARM_CEPAT: Bab3Sfx.BIP,
	PALKA: Bab3Sfx.ENGSEL_KLANG,
	THRUSTER: Bab3Sfx.ASTEROID_LEWAT,
	TEBASAN: Bab3Sfx.MERIAM,
	BERADU: Bab3Sfx.HANTAM,
	LENGAN_LEDAK: Bab3Sfx.ASTEROID_PECAH,
	MERIAM_ISI: Bab3Sfx.REAKTOR,
	MERIAM_TEMBAK: Bab3Sfx.MERIAM,
	GUNDAM_LEDAK: Bab3Sfx.LEDAKAN,
	PINTU_SEKAT: Bab3Sfx.HIDROLIK,
	HOLOGRAM: Bab3Sfx.PERCIK,
	PLANET_HANCUR: Bab3Sfx.GELOMBANG,
	RADAR_PING: Bab3Sfx.BIP,
	WARP_DENGUNG: Bab3Sfx.MESIN,
	PORTAL_BUKA: Bab3Sfx.REAKTOR,
	PORTAL_TUTUP: Bab3Sfx.GELOMBANG,
	DENYUT_HIJAU: Bab3Sfx.BENIH,
}


## Cari berkas bunyi: path persis, lalu ekstensi lain (.ogg / .wav / .mp3) dengan
## nama dasar yang sama. Jadi bunyi boleh diganti ke format apa pun tanpa mengubah
## konstanta di sini.
static func _cari(path: String) -> String:
	if ResourceLoader.exists(path):
		return path
	var dasar := path.get_basename()
	for ext: String in [".ogg", ".wav", ".mp3"]:
		if ResourceLoader.exists(dasar + ext):
			return dasar + ext
	return ""


## Muat satu bunyi; null + peringatan kalau filenya dan penggantinya tak ada.
static func stream(path: String) -> AudioStream:
	var ketemu := _cari(path)
	if ketemu != "":
		return load(ketemu) as AudioStream
	var ganti: String = PENGGANTI.get(path, "")
	if ganti != "" and _cari(ganti) != "":
		return load(_cari(ganti)) as AudioStream
	push_warning("Bab4Sfx: bunyi tidak ada: %s" % path)
	return null


## Putar sekali, lalu pemutarnya membebaskan diri. `dari` = mulai dari detik ke-.
static func main(host: Node, path: String, db := -4.0, nada := 1.0, dari := 0.0) -> AudioStreamPlayer:
	var s := stream(path)
	if s == null or host == null or not host.is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = nada
	host.add_child(p)
	p.play(dari)
	p.finished.connect(p.queue_free)
	return p


## Putar berulang (loop) sampai dihentikan lewat Bab1Fx.redam(host, pemutar).
static func ulang(host: Node, path: String, db := -10.0, nada := 1.0) -> AudioStreamPlayer:
	var s := stream(path)
	if s == null or host == null or not host.is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = nada
	host.add_child(p)
	p.finished.connect(func() -> void:
		if is_instance_valid(p):
			p.play())
	p.play()
	return p


## Putar bunyi dari awal, tapi berhenti memudar setelah `lama` detik (bunyi panjang
## yang dipakai untuk momen pendek: tebasan, beam, supernova). `masuk` = lama fade-in.
static func main_pendek(host: Node, path: String, lama: float, db := -4.0, nada := 1.0,
		dari := 0.0, keluar := 0.25) -> AudioStreamPlayer:
	var p := main(host, path, db, nada, dari)
	if p == null:
		return null
	var t := host.create_tween()
	t.tween_interval(maxf(lama - keluar, 0.0))
	t.tween_property(p, "volume_db", -50.0, keluar)
	# Bunyi bisa selesai & membebaskan dirinya lebih dulu (finished -> queue_free): jangan
	# tangkap `p` di lambda (Godot lapor "Lambda capture was freed"). Callable ke metode
	# objeknya sendiri otomatis tidak dipanggil kalau objeknya sudah tiada.
	t.tween_callback(p.queue_free)
	return p


## Potongan pendek dari rekaman panjang: main dari posisi acak `lama` detik, lalu memudar.
static func potong(host: Node, path: String, lama := 0.8, db := -10.0) -> void:
	var s := stream(path)
	if s == null or host == null or not host.is_inside_tree():
		return
	var dari := randf_range(0.0, maxf(s.get_length() - lama - 0.1, 0.0))
	var p := main(host, path, db, 1.0, dari)
	if p == null:
		return
	var t := host.create_tween()
	t.tween_interval(maxf(lama - 0.25, 0.0))
	t.tween_property(p, "volume_db", -40.0, 0.25)
	# Bunyi bisa selesai & membebaskan dirinya lebih dulu (finished -> queue_free): jangan
	# tangkap `p` di lambda (Godot lapor "Lambda capture was freed"). Callable ke metode
	# objeknya sendiri otomatis tidak dipanggil kalau objeknya sudah tiada.
	t.tween_callback(p.queue_free)
