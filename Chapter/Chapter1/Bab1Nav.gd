class_name Bab1Nav
extends RefCounted
## Penyambung pintu untuk ruangan Bab 1.
##
## Ruangan Bab 1 adalah scene turunan dari ruangan asli di DalamKapal/ (peta &
## aset sama persis, tidak diubah). Tapi pintu asli (`ExitDoor`) langsung
## pindah ke ruangan DalamKapal yang lain lewat SceneManager — itu melewati
## titik simpan dan membawa pemain keluar dari alur Bab 1.
##
## Jadi di tiap ruangan Bab 1, pintu yang asli "dicabut otaknya": handler
## bawaannya dilepas, lalu diganti dengan satu yang memanggil `Bab1.lanjut(...)`
## (menyimpan + pindah ke scene babak berikutnya). Tidak ada file DalamKapal
## yang disentuh — hanya sambungan sinyal di runtime.


## Alihkan satu pintu supaya masuk ke babak `babak` (lewat titik simpan).
## Pintu lain yang tidak dialihkan sebaiknya dikunci dengan `kunci()`.
##
## `aktif` false mematikan zonanya dulu (pintu belum boleh dilewati, mis. pintu
## bengkel sebelum Haikal memanggil); nyalakan nanti dengan `set_aktif()`.
##
## `lanjut` (opsional): fungsi pindah-babak bab lain, mis. `Bab2.lanjut`.
## Kosong = `Bab1.lanjut`.
static func alihkan(pintu: ExitDoor, babak: String, aktif := true, lanjut := Callable()) -> void:
	if pintu == null or not is_instance_valid(pintu):
		return
	# Lepas handler bawaan ExitDoor (ia memanggil SceneManager langsung).
	if pintu.body_entered.is_connected(pintu._on_body_entered):
		pintu.body_entered.disconnect(pintu._on_body_entered)
	pintu.locked = true   # kalau ada jalur lain yang membangunkannya, tetap diam
	var pindah := func(body: Node2D) -> void:
		if not body is ShipPlayer:
			return
		(body as ShipPlayer).can_move = false
		# Spawn tujuan diambil dari pintu aslinya (mis. "DariVentilasi"), jadi
		# Bara muncul di depan pintu yang benar di ruangan berikutnya.
		ShipStory.pending_spawn = pintu.target_spawn
		if lanjut.is_valid():
			await lanjut.call(babak)
		else:
			await Bab1.lanjut(babak)
	pintu.body_entered.connect(pindah, CONNECT_ONE_SHOT)
	set_aktif(pintu, aktif)


## Nyalakan / matikan zona pindah-babak sebuah pintu yang sudah dialihkan.
static func set_aktif(pintu: ExitDoor, aktif: bool) -> void:
	if pintu == null or not is_instance_valid(pintu):
		return
	# Ditunda: mengubah `monitoring` di tengah callback fisika ditolak Godot.
	pintu.set_deferred("monitoring", aktif)


## Matikan sebuah pintu sepenuhnya (tidak mengarah ke mana pun).
static func kunci(pintu: ExitDoor) -> void:
	if pintu == null or not is_instance_valid(pintu):
		return
	if pintu.body_entered.is_connected(pintu._on_body_entered):
		pintu.body_entered.disconnect(pintu._on_body_entered)
	pintu.locked = true
	pintu.set_deferred("monitoring", false)
