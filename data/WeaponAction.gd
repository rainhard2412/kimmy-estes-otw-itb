class_name WeaponAction
extends Resource
## Apa yang dilakukan satu tombol saat senjata dipakai. Satu script per senjata,
## pola yang sama dengan `SkillEffect` (battle lama): tambah senjata = tambah
## script + satu .tres, tanpa mengubah kode inti.
##
## Semua ANGKA senjata ada di script turunannya sebagai @export, jadi tuning
## untuk balancing cukup di file .tres senjata itu saja.
##
## Alur pemakaian (ArenaPlayer yang memanggil):
##     start(player, dir, button) -> true kalau benar-benar dipakai
##     tick(player, dt)     -> tiap frame selama is_running()
##     stop(player)         -> dibatalkan (Bara mati)
##
## Sifat seperti lifesteal / status ditulis di dalam aksi masing-masing (lewat
## heal_from() & inflict()), supaya senjata aneh bebas melakukan apa pun.

## Jeda sebelum tombol bisa dipakai lagi (detik), dihitung sejak ditekan.
@export_range(0.0, 10.0, 0.05) var cooldown := 0.5
@export_range(0.0, 100.0, 1.0) var mana_cost := 0.0
## true = tombol boleh DITAHAN: begitu cooldown habis, senjata dipakai lagi
## sendiri (seperti serangan bawaan). false = satu tekan satu pemakaian.
@export var repeat_on_hold := false
## false = arena memainkan bunyi tebasan bawaan saat senjata dipakai.
## true = senjata ini mengurus bunyinya sendiri (jangan ditimpa arena).
@export var own_sfx := false


## Mulai dipakai. `button` = "lmb" / "rmb" (berguna untuk senjata BOTH).
## false = gagal (pemanggil tidak memotong mana / cooldown).
func start(_player: ArenaPlayer, _dir: Vector2, _button: String) -> bool:
	return false


## Dipanggil tiap frame fisika selama aksi berjalan. `dt` = waktu dunia
## (sudah ikut slow-mo arena).
func tick(_player: ArenaPlayer, _dt: float) -> void:
	pass


## Dibatalkan di tengah jalan: bersihkan node/efek yang masih hidup.
func stop(_player: ArenaPlayer) -> void:
	pass


## Masih berjalan? false = ArenaPlayer berhenti memanggil tick().
func is_running() -> bool:
	return false


# ------------------------------------------------------------------ bantu untuk aksi

## Lifesteal: sembuhkan Bara sebagian dari damage yang masuk. Mengembalikan
## jumlah HP yang diberikan. `pct` 0.15 = 15%; damage sekecil apa pun yang
## kena tetap menyembuhkan minimal 1 (biar tidak terasa "tidak ada efeknya").
func heal_from(player: ArenaPlayer, dealt: int, pct: float) -> int:
	if player == null or not is_instance_valid(player) or dealt <= 0 or pct <= 0.0:
		return 0
	var amount := maxi(int(round(dealt * pct)), 1)
	player.heal(amount)
	return amount


## Tempelkan status ke musuh (lihat ArenaActor.Status). Bos menolak STUN saja.
func inflict(target: ArenaActor, kind: int, duration: float, value := 0.0) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	return target.apply_status(kind, duration, value)
