class_name ArenaEnemyData
extends EnemyData
## EnemyData (data lama, tidak diubah) + beberapa angka khusus arena real-time.
## Semua musuh lama (data/enemies/*.tres) tetap bisa dipakai apa adanya; kelas
## ini hanya untuk varian baru, mis. "Kapak Raksasa" di gelombang terakhir.
##
## Cara bikin varian di Inspector: New Resource -> ArenaEnemyData, isi field
## EnemyData biasa (nama, HP, damage, skor, telegraphs) + field di bawah.
##
## Field di grup "Per-musuh" adalah PENIMPA: 0 berarti "pakai angka default dari
## ArenaConfig.gd". Jadi untuk membuat, mis., Tombak yang bidikannya lebih tajam
## cukup isi `prediction`, tanpa menyentuh kode.

enum Behavior {
	AUTO,     ## ikut EnemyData.telegraphs: true = pemanah, false = pengejar
	CHASER,   ## kejar lalu tebas (pakai sprite Kapak)
	ARCHER,   ## jaga jarak lalu panah (pakai sprite Panah)
	TIANG,    ## tiang diam: berdengung, lalu menyodok sepanjang garis (model 3D)
	HEALER,   ## tidak menyerang: mengikuti kawan terluka, denyut menyembuhkan
	TOMBAK,   ## berkeliling, lalu menyeruduk ke posisi TEBAKAN gerak Bara
	MBAH,     ## jaga jarak; kalau tenang, mengisi bola api yang membesar
	CRADLE,   ## A Cradle: melayang mengelilingi Bara, lalu mencakar dengan tangannya
	MANDATE,  ## Mandate of Heaven: retakan muncul dekat Bara, pecah, lalu mata menatap
}

@export var behavior := Behavior.AUTO
## Besar sprite & badan (1.0 = normal). Bos biasanya 1.3 - 1.5.
@export var size_scale := 1.0
## Pengali kecepatan gerak.
@export var speed_mult := 1.0
## Pengali lama ancang-ancang (lebih besar = lebih gampang dihindari).
@export var windup_mult := 1.0
## Pengali dorongan yang DITERIMA (bos berat: < 1.0).
@export var knockback_taken := 1.0
## Pemanah: jumlah panah per tembakan (menyebar seperti kipas).
@export var arrows_per_shot := 1
## Tampilkan bar HP besar di atas layar (untuk bos).
@export var is_boss := false

@export_group("Per-musuh (0 = default ArenaConfig)")
@export_subgroup("Healer")
## Jari-jari lingkaran penyembuhan (px).
@export_range(0.0, 300.0, 1.0, "or_greater") var heal_radius := 0.0
## Sekali denyut menyembuhkan sebanyak ini dari max HP kawan (0..1).
@export_range(0.0, 1.0, 0.01) var heal_percent := 0.0
## Lama merapal sebelum denyut (detik).
@export_range(0.0, 10.0, 0.05, "or_greater") var heal_cast_time := 0.0
## Jeda antar denyut (detik).
@export_range(0.0, 30.0, 0.1, "or_greater") var heal_cooldown := 0.0

@export_subgroup("Tombak")
## Ketepatan prediksi: 0 = bidik posisi sekarang, 1 = memimpin sempurna.
## Catatan: 0 di sini berarti "pakai default"; isi angka kecil (mis. 0.01)
## kalau benar-benar ingin tanpa prediksi.
@export_range(0.0, 3.0, 0.05) var prediction := 0.0
## Lama meluncur menyeruduk (detik).
@export_range(0.0, 3.0, 0.02, "or_greater") var charge_duration := 0.0

@export_subgroup("Mbah Bagas")
## Lama mengisi bola api (detik).
@export_range(0.0, 15.0, 0.05, "or_greater") var charge_time := 0.0
## Lama "tidak perlu bergerak" sebelum mulai mengisi (detik).
@export_range(0.0, 15.0, 0.05, "or_greater") var calm_time := 0.0
## Radius bola api penuh (px).
@export_range(0.0, 60.0, 0.5, "or_greater") var fireball_radius := 0.0

@export_subgroup("Mandate of Heaven")
## Rentetan TENTAKEL: kecepatan retakan mengikuti Bara, sebagai kelipatan kecepatan
## maksimum Bara (1.0 = sama cepat). Keempat retakan memakai `tentacle_follow_fast`
## pada sumbu searah tentakel yang sedang giliran, dan `tentacle_follow_slow` pada
## sumbu melintangnya.
## Catatan: 0 = pakai default ArenaConfig, jadi isi 0.01 kalau ingin nyaris diam.
@export_range(0.0, 3.0, 0.01, "or_greater") var tentacle_follow_fast := 0.0
@export_range(0.0, 3.0, 0.01, "or_greater") var tentacle_follow_slow := 0.0
## Tarikan ke retakan besar saat terbentuk: kecepatan dorong (px/detik) di pusat
## (Bara berlari 95 px/s). 0 = pakai ArenaConfig.MANDATE_PULL_SPEED; isi 0.01 untuk
## nyaris mematikan tarikan.
@export_range(0.0, 400.0, 1.0, "or_greater") var pull_force := 0.0


## Penimpa kalau diisi (> 0), kalau tidak pakai default-nya.
static func pick(override_value: float, default_value: float) -> float:
	return override_value if override_value > 0.0 else default_value
