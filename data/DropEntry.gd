class_name DropEntry
extends Resource
## Satu baris tabel jatuhan musuh: "barang X, peluang Y, sebanyak A..B".
## Dipakai di EnemyData.drops (isi di Inspector per musuh).

@export var item: ItemData
## Peluang menjatuhkan, 0..1 (1 = selalu).
@export_range(0.0, 1.0, 0.01) var chance := 0.5
@export_range(1, 30, 1) var min_amount := 1
@export_range(1, 30, 1) var max_amount := 1


## Jumlah yang jatuh sekali mati: 0 = tidak jatuh.
## `rng` dikirim dari arena supaya hasilnya ikut rng_seed (tes bisa diulang).
func roll(rng: RandomNumberGenerator) -> int:
	if item == null or chance <= 0.0 or rng.randf() > chance:
		return 0
	# Urutan min/max yang kebalik (salah isi di Inspector) tidak bikin crash.
	var lo := mini(min_amount, max_amount)
	var hi := maxi(min_amount, max_amount)
	return rng.randi_range(lo, hi)
