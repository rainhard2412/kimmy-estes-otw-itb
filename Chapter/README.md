# Chapter — cerita per bab

Satu folder per bab. Isinya **hanya cerita**: urutan babak, cutscene, dialog,
dan minigame khas bab itu. Sistem besarnya tetap di tempatnya masing-masing dan
**tidak diubah**:

| Yang dipakai | Ada di | Status |
|---|---|---|
| Pertarungan real-time | `battle-new/` | tidak disentuh (dipakai lewat turunan) |
| Peta & ruangan dalam kapal | `DalamKapal/` | tidak disentuh (dipakai lewat scene turunan) |
| Kotak dialog, bar timing, tema | `ui/` | tidak disentuh |
| Data musuh & skill | `data/` | tidak disentuh |

Aturan lomba **no AI generated asset** tetap dipegang: tidak ada satu pun file
gambar/suara baru. Semua tampilan baru (layar judul, puzzle kabel, teks sinyal)
digambar lewat kode, dan suaranya memakai yang sudah ada di `asset/`.

---

## Cara coba

```bash
GODOT="C:/Users/Felix/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"

# main dari awal: main menu -> START -> STORY
"$GODOT" --path .

# langsung ke satu babak (F6 di editor juga bisa)
"$GODOT" --path . res://Chapter/Chapter1/JudulBab1.tscn

# tes otomatis seluruh Bab 1 (81 pemeriksaan, tanpa jendela)
"$GODOT" --headless --path . res://Chapter/Chapter1/tests/TesBab1.tscn

# sama, tapi sambil memotret tiap babak -> Chapter/Chapter1/tests/_foto/
"$GODOT" --path . --resolution 1280x720 res://Chapter/Chapter1/tests/TesBab1.tscn -- --foto
```

---

## UI pertarungan & Endless Mode

**`ArenaHudBaru.gd`** — UI pertarungan yang dipakai SEMUA pertarungan di sini.
Turunan dari `bos1-fase1/BossHud.gd` (tampilan arena bos: tabung HP & mana
tegak, medali + skor, slot skill berbingkai baja, potret Bara dalam cincin
bergemata, sorotan gaya "SUPER MASSIVE ATTACK", petunjuk kecil, panah penunjuk
musuh di luar layar). Yang ditambahkan: **panel gelombang** di atas layar,
untuk mengisi tempat bar HP bos saat pertarungannya tidak punya bos.
`bos1-fase1/` dan `battle-new/` tidak diubah.

Terpasang di: `MimpiBab1`, `PerangBab1` (lewat `Bab1Arena`), dan `EndlessArena`.
HUD lama (`battle-new/ArenaHud`) tetap hidup karena arena menulis banner /
petunjuk / kilau slot ke sana, tapi disembunyikan — UI ini yang menggambarnya.

**`Endless/EndlessArena.tscn`** — Endless Mode. Dulu Endless menjalankan
`battle/Battle.tscn` (turn-based); UI arena bos dibuat untuk arena REAL-TIME
(ia membaca `ArenaHud` + `ArenaPlayer`), jadi Endless dipindah ke arena
real-time supaya UI-nya bisa dipakai. `battle/` tidak diubah dan masih bisa
dijalankan sendiri (F6).

Gelombangnya disambung terus tanpa batas: makin lama musuh makin banyak & kuat,
jenis musuh baru terbuka bertahap (panah → tombak → Mbah Bagas → dukun), dan
tiap 5 gelombang muncul musuh besar. Kalah = benar-benar selesai (tidak ada
pertolongan Haikal seperti Story Mode). Skor tertinggi ke `GameState.high_score`.

```bash
# tes UI baru + Endless (23 pemeriksaan)
"$GODOT" --headless --path . res://Chapter/tests/TesUiEndless.tscn
# main Endless langsung
"$GODOT" --path . res://Chapter/Endless/EndlessArena.tscn
```

---

## Bab 1 — "MULAI DARI DASAR"

Urutan babaknya ada di **`Chapter1/Bab1.gd`** (satu layar, bisa dibaca & diubah
di satu tempat). Tiap scene tidak memanggil scene berikutnya langsung; dia cuma
bilang `Bab1.lanjut(Bab1.<BABAK>)`, dan `Bab1.gd` yang memutuskan ke mana.

| # | Babak | Scene | Isi |
|---|---|---|---|
| 1 | `JUDUL` | `JudulBab1.tscn` | layar hitam: "CHAPTER 1" / "MULAI DARI DASAR" |
| 2 | `MIMPI` | `MimpiBab1.tscn` | **langsung gelut**: 1 Kapak, petunjuk "pencet Z buat nyerang", lalu layar berkedip — ternyata mimpi |
| 3 | `KAMAR` | `KamarBab1.tscn` | Bara kaget bangun, Reyhan mendobrak pintu |
| 4 | `VENTILASI` | `VentilasiBab1.tscn` | minigame bar hijau: 3 tekanan pas, "BRESHH!" + combo |
| 5 | `LORONG` | `LorongBab1.tscn` | Haikal memanggil Bara ke bengkel |
| 6 | `BENGKEL` | `BengkelBab1.tscn` | Felix memberi tugas, 2 puzzle kabel, alarm darurat, lalu cutscene kamera: wajah Bara ("Siap, dimengerti kapten!") → WAHANA (kaki ke kepala, mata menyala) |
| 7 | `PERANG` | `PerangBab1.tscn` | 5 Batara Kala dalam 3 gelombang, meriam Reyhan di gelombang 3 |
| 8 | `PENUTUP` | `PenutupBab1.tscn` | hanggar W.A.H.A.N.A. (dibangun lewat kode): WAHANA mendarat, Bara melompat turun, kru menyambut dari atas; lalu bocoran Bab 2 |

Karakter selain Bara (Reyhan di kamar, Haikal di lorong & bengkel) **tidak menghilang** setelah dialog: mereka tetap berdiri di tempatnya.

### Isi folder `Chapter1/`

| File | Tugas |
|---|---|
| `Bab1.gd` | **Mulai dari sini.** Urutan babak, scene tiap babak, titik simpan. |
| `Bab1Waves.gd` | Gelombang & angka musuh Bab 1 (memakai `data/enemies/*.tres`). |
| `Bab1Arena.gd` | Dasar dua babak pertarungan: turunan `BattleArena` + dialog di atas arena + tombol Z/X khas naskah. |
| `Bab1Nav.gd` | Mengalihkan pintu ruangan asli supaya lewat titik simpan Bab 1. |
| `Bab1Fx.gd` | Alat cutscene kecil: napas, tirai, teks tengah layar, bunyi. |
| `Bab1Font.gd` | Font Poppins (SIL OFL, di `asset/Font/Poppins/`) — dipasang lewat kode, uji coba di Chapter 1 saja. |
| `Bab1Navigator.gd` | Penunjuk jalan di lantai: jejak cahaya ke pintu + penanda titik quest. |
| `minigame/BersihVentilasi.gd` | Minigame ventilasi 3 tahap (buka tutup → angkat kotoran → gosok kerak). |
| `Bab1Tujuan.gd` | Teks kotak TUJUAN di pojok kiri atas. |
| `minigame/PuzzleKabel.gd` | Minigame kabel (dua mode: cocokkan warna / kabel ketuker). |
| `tests/tes_bab1.gd` | Tes otomatis seluruh alur + sistem simpanan. |

### Kontrol di pertarungan Bab 1

| Aksi | Tombol |
|---|---|
| Gerak | `W A S D` / panah |
| Pukulan dasar (auto-aim, boleh ditahan) | **`Z`** / klik kiri / `J` |
| Tendangan Bara (bidik) | klik kanan / `K` |
| Perisai Kalpataru (tahan: damage turun + HP pulih sedikit) | `Shift` |
| Menghindar (dash) | **`X`** / `Spasi` |
| Ultimate drum | `L` |
| Jeda / panel kontrol | `Esc` / `F1` |

`Z` dan `X` ditambahkan **khusus selama pertarungan Bab 1** lalu dilepas lagi,
jadi pengaturan tombol pemain di `user://battle_new_controls.cfg` tidak berubah.

---

## Titik simpan (checkpoint otomatis)

- `Chapter/GameSave.gd` — menulis & membaca `user://simpanan_wijayakusuma.cfg`.
- Disimpan **otomatis** setiap kali cerita melewati satu babak: bangun tidur,
  ventilasi bersih, Haikal memanggil, dapat tugas Felix, masuk perang, penutup.
- Main menu: kalau ada simpanan, menekan **STORY** menampilkan pilihan
  **LANJUT** / **MULAI BARU**. Bab 1 yang sudah tamat tidak ditawarkan
  (Bab 2 belum ada), jadi langsung mulai dari awal.
- Yang ikut tersimpan hanya kemajuan cerita (lihat `Bab1._rekam_cerita`).
  Penanda alarm sengaja **tidak** dipulihkan, supaya memuat simpanan di bengkel
  tidak membuat alarmnya terlewat dan pemain terjebak di sana.

---

## Kalau mau mengubah sesuatu

| Mau ubah | Buka |
|---|---|
| Urutan cerita / babak | `Chapter1/Bab1.gd` |
| Dialog satu babak | scene babak itu (mis. `KamarBab1.gd`) |
| Jumlah / kekuatan musuh | `Chapter1/Bab1Waves.gd` |
| Rasa pertarungan (kecepatan, damage) | `battle-new/ArenaConfig.gd` |
| Peta / perabot ruangan | ruangan **aslinya** di `DalamKapal/` — scene Bab 1 ikut otomatis |
| Susahnya minigame ventilasi | `Chapter1/VentilasiBab1.gd` (`TARGET`, `bar.pass_time`, lebar zona) |
| Susahnya puzzle kabel | `Chapter1/minigame/PuzzleKabel.gd` |
| Tampilan UI pertarungan | `bos1-fase1/BossHud.gd` (bentuk dasar), `Chapter/ArenaHudBaru.gd` (panel gelombang) |
| Kecepatan naiknya Endless | `Chapter/Endless/EndlessArena.gd` → `_buat_gelombang()` |
| Tahap / jumlah kotoran-kerak ventilasi | `Chapter1/minigame/BersihVentilasi.gd` (bagian "Angka") |
| Jumlah musuh mimpi | `Chapter1/Bab1Waves.gd` → `mimpi()` |
| Warna / bentuk penunjuk jalan | `Chapter1/Bab1Navigator.gd` |
| Font (Poppins) | `Chapter1/Bab1Font.gd`; file di `asset/Font/Poppins/` (OFL.txt) |
| Berapa HP setelah ditolong Haikal | `Chapter1/PerangBab1.gd` (`BANGKIT_HP`, `BANGKIT_PERISAI`) |

### Menambah Bab 2 nanti

1. Buat `Chapter/Chapter2/Bab2.gd` dengan pola `Bab1.gd` (daftar babak + scene).
2. Scene ruangannya: buat **scene turunan** dari ruangan `DalamKapal/` yang
   dipakai (klik kanan scene asli → New Inherited Scene), ganti skrip root-nya.
   Jangan menyalin isi ruangannya — biar petanya tetap satu sumber.
3. Di penutup Bab 1 (`PenutupBab1.gd`), ganti `Bab1.lanjut(Bab1.TAMAT)` jadi
   masuk ke babak pertama Bab 2.

---

## Aset yang masih placeholder

Tidak menghalangi (semuanya sudah jalan), tapi kalau nanti gambarnya jadi:

| Yang masih kotak/placeholder | Cara memasang gambarnya |
|---|---|
| Bara di dalam kapal (masih ikon Godot) | `DalamKapal/Shared/PlayerBara.tscn` → `texture` |
| Bara & Felix di kotak dialog + hanggar penutup | `DalamKapal/Shared/ShipChars.gd` → `TEX_*` |
| Tata letak hanggar penutup (posisi WAHANA, kru, perabot) | `PenutupBab1.gd` → konstanta `POS_*`, `_perabot()` |
| Sampah di ventilasi (poligon cokelat) | `VentilasiBab1.gd` → `_buat_sampah()` |
| Papan & kabel di puzzle | `minigame/PuzzleKabel.gd` → `_draw()` |
