class_name Bab3Sfx
extends RefCounted
## Semua bunyi Bab 3 di satu tempat.
##
## File-filenya DIUNDUH dari OpenGameArt (CC0), bukan dibuat lewat kode atau AI.
## Sumber, pembuat & lisensi tiap file: D:\claude work space\assetFelix.md
## (bukti lisensi di assetFelix_bukti_lisensi\). Ganti bunyi? Cukup ganti
## path di sini.
##
## Pakai:
##     Bab3Sfx.main(self, Bab3Sfx.LEDAKAN)                 # sekali
##     var p := Bab3Sfx.ulang(self, Bab3Sfx.MESIN, -14.0)  # loop sampai di-redam
##     Bab3Sfx.potong(self, Bab3Sfx.RADIO, 0.8)            # potongan pendek

const DIR := "res://asset/SFX/bab3/"

# Adegan 1
const MESIN := DIR + "mesin_lemah_loop.ogg"
const GEMERETAK := DIR + "lambung_gemeretak.wav"
const PERCIK := DIR + "percik_listrik.wav"
# Adegan 2
const HIDROLIK := DIR + "hidrolik_macet.wav"
const ENGSEL_KREK := DIR + "engsel_logam_krek.wav"
const ENGSEL_KLANG := DIR + "engsel_logam_klang.ogg"
const BENIH := DIR + "benih_denyut_loop.ogg"
# Adegan 3
const ASTEROID_LEWAT := DIR + "asteroid_lewat.ogg"
const HANTAM := DIR + "lambung_kena_hantam.wav"
const BIP := DIR + "peringatan_bip.ogg"
const MERIAM := DIR + "meriam_tembak.ogg"
const ASTEROID_PECAH := DIR + "asteroid_pecah.ogg"
# Adegan 4-5
const RAUNGAN := DIR + "raungan_ultrasonik_2.ogg"
const REAKTOR := DIR + "reaktor_isi_daya.wav"
const LEDAKAN := DIR + "ledakan_besar.ogg"
const GELOMBANG := DIR + "gelombang_kejut.ogg"
const RADIO := DIR + "radio_statis.wav"
# Adegan 6
const PENDINGIN := DIR + "pendingin_udara_loop.ogg"
const JEPRET := DIR + "jepret_kamera.ogg"


## Muat satu bunyi (null + peringatan kalau filenya hilang; game tetap jalan).
static func stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("Bab3Sfx: bunyi tidak ada: %s" % path)
		return null
	return load(path) as AudioStream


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
static func ulang(host: Node, path: String, db := -10.0, dari := 0.0) -> AudioStreamPlayer:
	var s := stream(path)
	if s == null or host == null or not host.is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	host.add_child(p)
	# Sambung ulang lewat sinyal (tidak mengubah setelan Import file aslinya).
	p.finished.connect(func() -> void:
		if is_instance_valid(p):
			p.play())
	p.play(dari)
	return p


## Potongan pendek dari rekaman panjang (radio statis, gemuruh): main dari
## posisi acak selama `lama` detik, lalu memudar.
static func potong(host: Node, path: String, lama := 0.8, db := -10.0) -> void:
	var s := stream(path)
	if s == null or host == null or not host.is_inside_tree():
		return
	var panjang := s.get_length()
	var dari := randf_range(0.0, maxf(panjang - lama - 0.1, 0.0))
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
