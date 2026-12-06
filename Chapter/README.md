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

---

## BAB 2 — "Apa Memang Harus Seperti Ini"

Filenya di `Chapter/Chapter2/`, polanya sama dengan Bab 1 (`Bab2.gd` = daftar
babak + titik simpan, `Bab2Story.gd` = kemajuan cerita, `Bab2Fx.gd` = efek).

### Cara masuk Bab 2

Lewat **main menu → STORY**. Penyambungnya `Chapter/BabFlow.gd`:

| Simpanan | Tombol STORY |
|---|---|
| belum ada | Bab 1 dari awal |
| bab 1, babak apa pun | LANJUT ke Bab 1 |
| **bab 1, `tamat`** | **LANJUT — BAB 2** (tas & senjata dibawa) |
| bab 2, babak apa pun | LANJUT ke Bab 2 |

Jadi menamatkan Bab 1 adalah pemicunya; tidak ada tombol terpisah.

### Urutan babak

| Babak | Scene | Isinya |
|---|---|---|
| `judul` | `JudulBab2.tscn` | layar gelap "CHAPTER 2 / APA MEMANG HARUS SEPERTI INI" |
| `kewalahan` | `KewalahanBab2.tscn` | pertarungan yang **tidak bisa dimenangkan**: gelombang disambung terus, Dukun penyembuh + Mbah Bagas; setelah 4 gelombang (atau HP Bara tipis) cerita mengambil alih — Reyhan & Felix turun tangan, lalu kapal kena serangan |
| `lorong` | `LorongBab2.tscn` | Bara dimarahi (dialog naskah), lalu **tambal 2 lubang lambung** |
| `bengkel` | `BengkelBab2.tscn` | Felix mengajari, **rakit senjata**, lalu pengumuman pusat (POV Haikal) + briefing |
| `bos` | `BosBab2.tscn` | POV Bara: balok berwarna, bos bangkit, fase 1 → kapal Reyhan melindungi → fase 2 |
| `penutup` | `PenutupBab2.tscn` | dialog di luar angkasa, lalu **foto kapal yang rusak** + bocoran Bab 3 |
| `tamat` | — | kembali ke main menu |

### Dua minigame-nya

**Tambal lambung** (`minigame/TambalLambung.gd`) — dua tahap: seret pelat yang
**bentuknya cocok** ke lubang (bentuk salah mental), lalu **las**: titik las
mengitari tepi pelat, tahan klik / `E` sambil kursor mengikutinya sampai
jahitannya penuh.

| Mau ubah | Di mana |
|---|---|
| Susahnya las | `LAJU`, `LUNTUR`, `TOLERANSI_LAS` |
| Bentuk lubang tiap titik | `LorongBab2.gd` → `BENTUK_BOCOR` |
| Letak lubang di lorong | `LorongBab2.gd` → `TITIK_BOCOR` |

**Rakit senjata** (`minigame/RakitSenjata.gd`) — ada cetak biru bernomor;
bagiannya diseret ke slotnya **sesuai nomor** (salah urut → Felix menegur, bukan
gagal), tiap bagian dikunci dengan satu ketukan `TimingBar`.

### ➜ Memasang senjata buatan temanmu nanti

Bentuk senjatanya belum diketahui, jadi minigame-nya **digerakkan data**. Yang
perlu diubah cuma dua tempat:

1. `minigame/RakitSenjata.gd` → `CETAK_BIRU`. Satu entri = satu senjata:

   ```gdscript
   "wahana_blade": {
       "nama": "WAHANA BLADE",
       "bagian": [
           {"nama": "Gagang", "kotak": Rect2(0.42, 0.55, 0.16, 0.34),
            "bentuk": Bentuk.BALOK, "warna": Color(...),
            "tex": preload("res://asset/.../gagang.png"),   # <- gambar temanmu
            "felix": "Gagangnya dulu, Bar."},
           ...
       ],
   }
   ```

   - `kotak` = letak & ukuran bagian itu di cetak biru, dalam **pecahan 0..1**
     (jadi tidak tergantung ukuran gambar). Urutan di `bagian` = urutan memasang.
   - `tex` opsional: kalau ada, gambar itu yang dipakai; kalau tidak ada,
     bentuk `bentuk` + `warna` yang digambar lewat kode. Jadi gambarnya bisa
     dipasang satu per satu, tidak harus sekaligus.
   - Senjata lain bisa ditambah sebagai entri baru, lalu pilih lewat
     `RakitSenjata.senjata = "<kunci>"`.

2. `BengkelBab2.gd` → `SENJATA_HADIAH`. Sekarang menunjuk
   `res://data/items/cold_line.tres`; ganti ke
   file `.tres` senjata yang asli (dan di `BengkelBab2.gd` → `CETAK_BIRU`
   sesuaikan kunci cetak birunya kalau namanya beda).

### Angka yang sering diutak-atik

| Mau ubah | Di mana |
|---|---|
| Berapa gelombang sebelum cerita mengambil alih | `KewalahanBab2.gd` → `BATAS_GELOMBANG` |
| Batas HP yang memicu "cukup, Bara" | `KewalahanBab2.gd` → `BATAS_HP` |
| Isi & kekuatan gelombang, Dukun, Mbah | `Bab2Waves.gd` |
| Dialog tiap gelombang | `KewalahanBab2.gd` → `_dialog_gelombang()` |
| Adegan kapal Reyhan di transisi fase 2 | `BosBab2.gd` → `_kapal_datang()`, `_perisai_kapal()` |
| Isi pengumuman pusat | `BengkelBab2.gd` → `_pengumuman()` |
| Kerusakan kapal di foto penutup | `PenutupBab2.gd` → `TITIK_RUSAK`, `LEBAR_KAPAL` |
| Keterangan di bawah foto | `PenutupBab2.gd` → `_jadi_foto()` |

### Tes

```
godot --headless --path . res://Chapter/Chapter2/tests/TesBab2.tscn
```

Menjalankan Bab 2 dari awal sampai tamat (dialog dimajukan otomatis, minigame
diselesaikan lewat kodenya), plus memeriksa sambungan simpanan Bab 1 → Bab 2.
Tambahkan `-- --foto` (tanpa `--headless`) untuk menyimpan foto layar tiap
babak ke `Chapter/Chapter2/tests/_foto/`.

### Menambah Bab 3 nanti

1. Buat `Chapter/Chapter3/Bab3.gd` dengan pola `Bab2.gd`.
2. Scene ruangannya: buat **scene turunan** dari ruangan `DalamKapal/` yang
   dipakai (klik kanan scene asli → New Inherited Scene), ganti skrip root-nya.
   Jangan menyalin isi ruangannya — biar petanya tetap satu sumber.
3. Di `Chapter/BabFlow.gd`, tambahkan baris untuk "bab 2 `tamat` → Bab 3"
   seperti yang sekarang dilakukan untuk Bab 1 → Bab 2. Main menu ikut otomatis.

---

## BAB 3 — "Tuhan, apakah ini takdirnya?" (Wijayakusuma / Kalpataru)

Urutan babaknya ada di **`Chapter3/Bab3.gd`** (pola sama dengan Bab 1 & 2:
satu tempat untuk urutan cerita + titik simpannya). Dimasuki dari simpanan
"Bab 2 tamat" lewat `BabFlow.gd`, jadi tas & senjata Bara terbawa.

| # | Babak | Scene | Isi |
|---|---|---|---|
| 1 | JUDUL | `JudulBab3.tscn` | layar hitam "CHAPTER 3 / TUHAN, APAKAH INI TAKDIRNYA?" |
| 2 | ANJUNGAN | `AnjunganBab3.tscn` | **Adegan 1**: kapal rusak pasca-Bab 2 (dek temaram, lampu darurat oranye berkedip, mesin melemah, lambung gemeretak, percikan listrik, tanpa musik). **Adegan 2**: palka lab bawah macet lalu terbuka paksa, kru ambil postur tempur, Roiyan (kru ke-5) keluar dari kabut CO2 membawa benih Kalpataru & menitipkannya ke Bara |
| 3 | PELARIAN | `PelarianBab3.tscn` | **Adegan 3**: pengejaran 90 detik di sabuk asteroid, sudut pandang dari belakang kapal. Kemudi pitch & yaw, meriam haluan (SPASI), Batara Kala menyalip di atas dan menyeruduk dengan garis peringatan merah 1.5 detik |
| 4 | BOS | `BosBab3.tscn` | **Adegan 4**: mesin samping meledak, Bara mengamankan benih & meluncur dengan WAHANA. Lawan bos 1 **fase 1 saja** (bos 2 belum ada). HP bos 15% → raungan + laser pemusnah → kontrol dikunci |
| 5 | PENGORBANAN | `PengorbananBab3.tscn` | **Adegan 5**: kapal kargo Reyhan menghantam dada Batara Kala, slow-motion di kokpit Reyhan, 1.5 detik audio sunyi, lalu DUARRR + gelombang kejut |
| 6 | EPILOG | `EpilogBab3.tscn` | **Adegan 6**: anjungan sunyi (debu melayang, desah pendingin), Bara free-roam memeriksa jaket Reyhan, dolly out, foto polaroid + "Good bye, pilot from Wijayakusuma." |

Peta baru: **`DalamKapal/RuangKendali/`** (anjungan, 14×10 tile). Dulu "rencana,
terkunci" di DENAH.md; sekarang dibuat dari ShipTileSet & perabot `asset/Topdown`
yang sudah ada. `AnjunganBab3` & `EpilogBab3` adalah scene **turunan** darinya —
file aslinya tidak diubah, sama seperti pola Bab 1 & 2.

```bash
# tes otomatis seluruh Bab 3 (45 pemeriksaan, tanpa jendela)
"$GODOT" --headless --path . res://Chapter/Chapter3/tests/TesBab3.tscn
# langsung ke satu babak
"$GODOT" --path . res://Chapter/Chapter3/PelarianBab3.tscn
```

### Bunyi Bab 3

Semua di **`asset/SFX/bab3/`** (19 file), dipetakan di **`Chapter3/Bab3Sfx.gd`**.
Semuanya **diunduh dari OpenGameArt, lisensi CC0 — bukan AI, bukan dibuat lewat
kode**. Sumber, pembuat, lisensi & bukti halamannya dicatat di
`D:\claude work space\assetFelix.md` (+ folder `assetFelix_bukti_lisensi\`).
**Belum ada yang pernah didengarkan manusia** — kalau ada yang tidak cocok,
tukar dengan kolom *Cadangan* di assetFelix.md.

### Yang masih sementara di Bab 3

| Yang sementara | Cara menggantinya |
|---|---|
| **Roiyan** masih logo Godot | `Chapter3/Bab3Chars.gd` → `TEX_ROIYAN` |
| **Bos 2** belum ada, dipakai bos 1 fase 1 | `BosBab3.gd` → `phase2_enabled` & gambar di `Pelarian3Art.gd` |
| Jaket Reyhan = sprite gantungan jas diwarnai cokelat | `EpilogBab3.gd` → `_pasang_jaket()` |
| Pot benih Kalpataru = `plantSmall1.png` + cahaya hijau | `AnjunganBab3.gd` → `_buat_pot()` |
| Reyhan di kokpit = potongan badan atas dari 1 pose berdiri | `PengorbananBab3.gd` → `POTONG_REYHAN` |
| WAHANA dari samping belum ada (dipakai kapal induk dikecilkan) | `PengorbananBab3.gd` → `_bangun_aktor()` |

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


---

## ALUR GAME PENUH (Bab 1 -> 4) — 6 Des 2026

Satu game bisa dimainkan dari tombol PLAY sampai tamat. Semua disambung lewat tiga hal:

| File | Tugas |
|---|---|
| `Kemajuan.gd` | Mencatat bab yang sudah **tamat** (`user://kemajuan_wijayakusuma.cfg`) & fitur terbuka. Terpisah dari titik simpan cerita: "mulai baru" tidak mengunci ulang bab yang pernah tamat. |
| `BabFlow.gd` | Menyambung main menu ke bab mana pun (`mulai_bab(n)`, `lanjutkan()`). Bab N tamat -> `Bab N.lanjut(TAMAT)` memanggil `Kemajuan.tandai_tamat(N)`. |
| `PanelCerita.gd` | Panel **MULAI STORY** di main menu: NORMAL / BABY MODE + pilih bab (LANJUT, BAB 1-4). |

**Aturan buka:** Chapter 1 selalu · Chapter 2 setelah 1 tamat · 3 setelah 2 tamat · 4 setelah 3 tamat ·
COMBAT (Endless), CRAFTING, COLLECTION setelah **Chapter 2** tamat ·
TAS/MERAKIT di kapal terbuka begitu Felix mengajari merakit (Bab 2), permanen setelah Bab 2 tamat.

**Baby Mode** (`GameState.difficulty`): damage masuk x0,4 (min 1), HP Bara x1,5, musuh HP x0,8.
Diterapkan lewat `BabyMode.gd` + override `_hurt_player` di tiap arena cerita; `battle-new/` tidak diubah.

**Persiapan perang** (`PersiapanPerang.gd`): sebelum tiap pertarungan cerita (Bab 1 perang, Bab 2 kewalahan & bos,
Bab 3 bos, Bab 4 Amora) dunia dijeda; pemain boleh ganti senjata lalu tekan **GO TO THE BATTLE**.

**Tutorial** (`TutorialArena.gd`, dipasang di mimpi Bab 1, hanya sekali): bidik (auto-aim NYALA/MATI) -> serang ->
**waktu dibekukan** saat musuh akan menyerang, pemain disuruh menahan perisai -> dash -> sprint.

**R untuk main lagi dihapus di semua arena cerita** (`_restart()` kosong); tetap ada di COMBAT/Endless.

**Font** (`GameFont.gd`): Pixelify Sans (dialog), Rajdhani (UI), Oxanium (judul), Orbitron (angka), VT323 (terminal).
Semua OFL; kredit di `asset/Font/KREDIT_FONT.md` dan layar KREDIT di main menu (`KreditGame.gd`).
`Bab1Font` hanya jembatan ke `GameFont` supaya scene lama ikut tanpa diubah.

**Kotak dialog** (`ui/DialogueBox.gd` + `ui/DialogGaya.gd`): bingkai sci-fi bersudut potong; tiga rupa —
normal (cyan), suara hati (ungu), **bos/ancaman** (merah-emas; beri `{"bos": true}` pada baris dialog).

**Tes (jalankan SATU per satu; semua memakai file kemajuan tes terpisah):**
```bash
godot --headless --path . res://Chapter/tests/TesKemajuan.tscn      # 50  kemajuan, menu, Baby Mode, kunci kapal
godot --headless --path . res://Chapter/tests/TesTutorial.tscn      # 19  tutorial
godot --headless --path . res://Chapter/Chapter1/tests/TesBab1.tscn # 102
godot --headless --path . res://Chapter/Chapter2/tests/TesBab2.tscn # 83
godot --headless --path . res://Chapter/Chapter3/tests/TesBab3.tscn # 45
godot --headless --path . "res://kimmy-estes-otw-itb chapter 4/tests/TesBab4.tscn"  # 136
```
