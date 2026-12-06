class_name Dubbing
extends RefCounted
## DUBBING SUARA untuk kotak dialog.
##
## Rekaman suara pemain/tim dipasangkan ke baris dialog lewat PETA (DubbingPeta.gd):
##   kunci  = pembicara + "|" + teks yang sudah dinormalkan (huruf kecil, tanpa tanda baca)
##   isi    = [path .ogg, koreksi volume dB]
## Jadi sebuah baris dialog di scene mana pun otomatis bersuara selama teksnya
## sama persis dengan yang direkam — tidak perlu mengubah kode tiap adegan.
## Kalau teks dialog diubah, baris itu jadi bisu (tidak error) sampai petanya
## dibuat ulang (lihat Chapter/dubbing/README di tools/ atau _tools/pasang_dubbing.py).
##
## Dipakai DialogueBox: `Dubbing.cari(nama, teks)` -> {} kalau tidak ada rekaman.

const PetaData := preload("res://Chapter/DubbingPeta.gd")

## Volume dasar semua dubbing (dB). Bisa diubah dari pengaturan nanti.
static var volume_db := 0.0
## false = semua dubbing dimatikan (mis. opsi "teks saja").
static var aktif := true

static var _cache := {}


## Kunci pencarian: pembicara (kata pertama nama, huruf kecil) + teks ternormalisasi.
static func kunci(nama: String, teks: String) -> String:
	return "%s|%s" % [_pembicara(nama), normal(teks)]


## Nama di kotak dialog -> pembicara. "HAIKAL (radio)" -> "haikal".
static func _pembicara(nama: String) -> String:
	var n := nama.strip_edges().to_lower()
	var i := n.find(" ")
	if i > 0:
		n = n.substr(0, i)
	return n


## Normalisasi teks: huruf kecil, hanya huruf/angka/spasi, spasi tunggal.
static func normal(teks: String) -> String:
	var hasil := ""
	for ch in teks.to_lower():
		var c := String(ch)
		if c == " " or c == "\n" or c == "\t":
			hasil += " "
		elif _huruf(c):
			hasil += c
	var bagian := hasil.split(" ", false)
	return " ".join(bagian)


## Hanya angka & huruf ASCII (a-z). Tanda baca, "—", "…", kutip lengkung, dst. dibuang.
## HARUS sama dengan `normal()` di _skrip_dubbing/buat_peta.py.
static func _huruf(c: String) -> bool:
	var u := c.unicode_at(0)
	return (u >= 48 and u <= 57) or (u >= 97 and u <= 122)


## Rekaman untuk satu baris dialog: {"stream": AudioStream, "db": float} atau {}.
static func cari(nama: String, teks: String) -> Dictionary:
	if not aktif or teks == "":
		return {}
	var k := kunci(nama, teks)
	if not PetaData.PETA.has(k):
		return {}
	var d: Array = PetaData.PETA[k]
	var path: String = d[0]
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	var st: AudioStream = _cache[path]
	if st == null:
		push_warning("Dubbing: berkas hilang: %s" % path)
		return {}
	return {"stream": st, "db": float(d[1]) + volume_db, "path": path}


## Jumlah baris dialog yang punya rekaman (info / tes).
static func jumlah() -> int:
	return PetaData.PETA.size()
