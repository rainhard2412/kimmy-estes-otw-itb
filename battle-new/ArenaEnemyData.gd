class_name ArenaEnemyData
extends EnemyData
## EnemyData (data lama, tidak diubah) + beberapa angka khusus arena real-time.
## Semua musuh lama (data/enemies/*.tres) tetap bisa dipakai apa adanya; kelas
## ini hanya untuk varian baru, mis. "Kapak Raksasa" di gelombang terakhir.
##
## Cara bikin varian di Inspector: New Resource -> ArenaEnemyData, isi field
## EnemyData biasa (nama, HP, damage, skor, telegraphs) + field di bawah.

enum Behavior {
	AUTO,     ## ikut EnemyData.telegraphs: true = pemanah, false = pengejar
	CHASER,   ## kejar lalu tebas (pakai sprite Kapak)
	ARCHER,   ## jaga jarak lalu panah (pakai sprite Panah)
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
