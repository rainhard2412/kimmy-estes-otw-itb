# HANDOFF — catatan untuk yang melanjutkan `battle-new/`

Ditulis 29 November 2026. Dibaca siapa pun (manusia atau Claude) yang nanti
menjadikan arena real-time ini sistem utama game.

**Status: jalan & lengkap.** 229 pemeriksaan otomatis lulus (termasuk tes
regresi untuk bug yang ditemukan review kode), sudah diuji visual lewat screenshot. Belum disambungkan ke game — itu keputusan pemilik repo.

---

## 1. Aturan yang WAJIB dipatuhi

1. **Jangan buat aset baru.** Ini untuk lomba dengan aturan *no AI generated
   asset*. Semua gambar/bunyi harus yang sudah ada di `asset/`, atau dibuat
   lewat kode (lihat `ArenaFx.gd`, `ArenaSfx.gd`). Kalau butuh gambar baru,
   **minta pemiliknya menggambar** — jangan bikin sendiri.
2. **Animasi maksimal 3 frame per aksi; Bara (Gundam baru,
   `asset/Char/GundamBaru.png`) cuma 1 frame per gerakan.** Jangan minta frame
   tambahan. Rasa dinamisnya datang dari kode: lihat bagian `juice` dan
   "penghalus" (`enable_smoothing`: crossfade, badan menyusul target, `pop`,
   balik arah, condong) di `PoseAnimator.gd`, plus nilai-nilai di `ArenaArt.gd`.
   Potongan tiap pose (`GUNDAM_REGIONS`) dan pivot-nya (`GUNDAM_PIVOTS`) diukur
   dari pixel gambar; kalau sheet-nya digambar ulang, ukur ulang.
3. **Jangan ubah `battle/` (turn-based) dan `project.godot`.** Arena ini sengaja
   berdiri sendiri. Input didaftarkan runtime (`ArenaInput.gd`), bukan di
   Project Settings.

---

## 2. Peta kode secepat mungkin

Mau ubah **rasa pertarungan** (terlalu susah/gampang/lambat)?
→ `ArenaConfig.gd` saja. Semua angka ada di situ, berkomentar.

Mau ubah **angka satu musuh** (jangkauan sembuh dukun, ketepatan tebakan
Tombak, lama isi bola api Mbah)? → `ArenaConfig.gd` bagian `HEALER_*` /
`TOMBAK_*` / `MBAH_*`. Mau beda per varian tanpa menyentuh kode? Isi field di
`ArenaEnemyData` (grup "Per-musuh"); **0 = pakai default ArenaConfig**.

Mau **musuh tipe baru**? Pola yang sudah dipakai tiga kali (Tiang, Tombak, Mbah):
1. tambah satu nilai di `ArenaEnemyData.Behavior` dan `ArenaEnemy.Kind`;
2. `ArenaArt.apply_<nama>_poses()` (skala & pivot diukur dari gambarnya);
3. angka-angkanya di `ArenaConfig.gd`;
4. satu cabang di `setup()` + fungsi gerak sendiri di `ArenaEnemy.gd`;
5. `.tres` data biasa di `data/enemies/` + builder di `ArenaWaves.gd`.

Catatan pivot: kanvas gambar musuh baru ukurannya campur (1416x1488 sampai
4096x4096). Skala & pivot tiap pose diukur supaya **tinggi badan ~36 px** dan
kakinya menapak sama. Kalau gambarnya diganti, ukur lagi; `tests/ShotEnemies.tscn`
menghasilkan `enemy_shot_0_lineup.png` (semua musuh berjajar) untuk memeriksanya.
`PoseAnimator.frame(..., faces_left)` dipakai untuk gambar yang aslinya
menghadap KIRI (mis. `tombak-idle.png`).

Mau ubah **gelombang / musuh**? → `ArenaWaves.gd`. Memakai `WaveData` dan
`data/enemies/*.tres` yang lama. Varian baru (bos) dibuat dari
`ArenaEnemyData.gd`. Catatan: HP & damage data lama dikali
`ENEMY_HP_SCALE` / `ENEMY_DAMAGE_SCALE` di `ArenaConfig.gd`, karena angka
turn-based terlalu cepat habis di real-time — data `.tres` lamanya tidak diubah.

Mau ubah **minigame drum**? → `RhythmUltimate.gd` (mekanik + penilaian) dan
`RhythmConfig.gd` (BPM, jumlah not). Pengali damage maksimum ada di
`ArenaConfig.ULT_MAX_MULTIPLIER`.

Mau ubah **tampilan HUD**? → `ArenaHud.gd`, semuanya `_draw()` manual.

Mau pasang **sprite baru** dari ilustrator? → `ArenaArt.gd` saja. Tiap frame
punya `scale` dan `pivot` sendiri (dalam pixel texture), karena kanvas gambar
di proyek ini ukurannya campur (518×455 vs 2716×2552). Pivot = titik "kaki"
karakter. Kalau karakter kelihatan melompat waktu ganti frame, pivot-nya salah.

---

## 3. Menjadikannya sistem utama

```gdscript
# management/Management.gd baris 45
const BattleScene := preload("res://battle-new/BattleArena.tscn")
```

API-nya sudah sengaja dibuat sama: `waves` (`Array[WaveData]`), `pace`,
`auto_block` (diterima lalu diabaikan — lihat komentarnya di `BattleArena.gd`),
dan `await battle.battle_finished`. Hasilnya `{won, score, ...}` seperti dulu,
plus `waves_cleared`, `enemies_killed`, `time`, `damage_taken`, `damage_dealt`.

`ui/MainMenuAwal.gd` baris 11 (`BATTLE_SCENE`) juga perlu diarahkan ke scene
baru kalau menu mau langsung masuk arena.

**Yang perlu diperiksa setelah disambungkan:**

- `Management._run_contact()` menyembunyikan dunia lalu `add_child(battle)`.
  Arena memasang action `rt_*` di `_ready` dan melepasnya di `_exit_tree`
  (dihitung, jadi dua arena bersamaan aman). Pastikan scene pembungkusnya
  tidak ikut membaca action `rt_*`.
- Arena memakai `time_scale`-nya **sendiri** (bukan `Engine.time_scale`), jadi
  slow-mo ultimate tidak mengganggu `Management`. Jangan menambah
  `Engine.time_scale` di jalur ini.
- `Encounter.MAX_PER_WAVE = 4` dibuat untuk medan 320px. Di arena 960×540
  angka itu boleh dinaikkan (6–8 masih enak) kalau mau pertarungan lebih ramai.
- Mode cerita: `GameState.story_mode == true` membuat Bara ditolong Haikal
  (HP penuh) alih-alih kalah, sama seperti battle lama.

---

## 4. Keputusan desain yang jangan dibatalkan tanpa alasan

- **Ancang-ancang musuh tidak bisa dibatalkan pukulan.** Kalau bisa, spam
  serangan dasar membuat musuh tidak pernah menyerang. Pukulan hanya mendorong.
- **Anti asal-pencet di drum**: tekan terlalu cepat = not itu MISS, tekan saat
  tidak ada not = combo putus + penalti kecil. Tanpa ini, menggebuk A/D
  secepat mungkin akan selalu dapat pengali maksimum.
- **Bara kebal selama minigame drum.** Pemain sedang fokus ke ritme; dipukul
  dari belakang saat itu terasa curang.
- **Skor & hitungan kill dari sinyal `died`**, bukan dari jalur damage, supaya
  apa pun penyebab kematian terhitung tepat sekali.
- **Peluru pakai tabrakan swept** (garis, bukan titik), supaya peluru cepat
  tidak menembus badan. Ada tesnya.
- **Jeda = flag `paused`, bukan state.** Bisa dipakai di state apa pun
  (termasuk saat drum, minigame ikut beku). Panel kontrol memulihkan keadaan
  jeda sebelumnya saat ditutup.
- **`_over` dipasang paling awal di `_end()`.** `RhythmUltimate.cancel()`
  membangunkan `_use_ultimate` secara sinkron; tanpa flag ini ultimate meletus
  setelah layar MENANG dan `battle_finished` bisa terkirim dua kali.
- **`spawn_pos` disimpan sebagai meta** oleh spawner — dipakai tes untuk
  memastikan musuh tidak muncul menempel di Bara.

---

## 5. Aset yang bikin ini lebih bagus (buat digambar nanti)

Semua di bawah ini **opsional** — sekarang sudah jalan tanpanya. Diurut dari
yang paling terasa. Gaya: pixel art, palet mengikuti aset yang ada.

### Supaya ultimate drum terasa mantap (prioritas)
| Aset | Ukuran saran | Catatan |
|---|---|---|
| **Not drum** | 16×16, 2 warna (ungu & jingga) | Sekarang cuma lingkaran kode. Bentuk "bedug"/"kendang" kecil akan langsung terasa Indonesia. |
| **Cincin pendekat** | 24×24, 1 frame | Lingkaran yang mengecil menuju not. Sekarang `draw_arc`. |
| **Zona pukul** | 20×20, 2 frame (diam + kena) | Penanda tempat memukul di kiri jalur. |
| **Jalur / papan drum** | 320×28, bisa diulang | Latar jalur not. Sekarang cuma garis + kotak gelap. |
| **Teks penilaian** | 3 gambar: PERFECT / GOOD / MISS | Sekarang teks font bawaan. |
| **Bara pose ultimate** | 3 frame, 518×455 (sama seperti pose lain) | Sekarang memakai ulang `bara_smash`. Pose "mukul bedug / menyerap energi" akan beda jauh rasanya. |
| **Bunyi drum** | 3 WAV pendek: perfect, good, miss | Sekarang dibangkitkan kode (nada sinus). Rekaman kendang asli akan jauh lebih enak. |
| **Musik 1 loop** | ±8 detik, 150 BPM | Supaya ritmenya benar-benar mengikuti lagu, bukan metronom. |

### Pelengkap arena
| Aset | Ukuran saran | Catatan |
|---|---|---|
| **Panah pemanah** | 16×6 | Sekarang digambar kode, karena panah di sprite pemanah menempel ke badannya (tidak bisa dipotong bersih). |
| **Bola api serangan dasar** | 8×8, 3 frame | Sekarang bulatan jingga. |
| **Ledakan ultimate** | 64×64, 3 frame | Sekarang cincin + partikel kode. |
| **Efek tabrakan** | 16×16, 3 frame | Untuk pukulan biasa. |
| **Bara pose dash/guard khusus** | 3 frame | Sekarang memakai ulang punch & shield. |
| **Ikon slot skill** | 4× 16×16 | Sekarang ikon garis sederhana di HUD. |
| **Bar HP/mana** | 80×6 | Aset `ProgressBar_*` yang ada berwarna abu & terlalu besar (270px) untuk layar 320×180. |

Kalau aset baru sudah ada: pose karakter → daftarkan di `ArenaArt.gd`; not drum
& jalur → `RhythmUltimate._draw()`; peluru → `ArenaProjectile._draw_arrow()` /
`_draw_orb()`; bunyi → ganti isi fungsi di `ArenaSfx.gd` dengan `load()` file WAV.

---

## 6. Yang belum dikerjakan (ide lanjutan)

- Layar hasil yang lebih kaya (sekarang cuma banner + satu baris teks).
- Mode endless / high score (kerangkanya ada: `ArenaWaves.quick()`).
- Gamepad: `ArenaInput` baru menangani keyboard & mouse. Menambah joystick
  berarti menambah tipe `"joy"` di `_to_event()` / `describe()`.
- Musuh tipe ketiga (mis. peledak) — tinggal tambah `Behavior` baru di
  `ArenaEnemyData.gd` dan satu cabang di `ArenaEnemy._physics_process`.
- Efek suara belum ada mixer/volume setting (ada `ArenaSfx.volume_db`).
