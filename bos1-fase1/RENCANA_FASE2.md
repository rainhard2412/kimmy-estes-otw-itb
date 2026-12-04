# RENCANA — Bos 1 Fase 2 "ANTI-SPIRAL"

Status: **SUDAH JADI & terverifikasi (4 Des 2026).** 55 cek otomatis lulus,
fase 1 tetap 86 cek lulus. Belum di-main-tes manusia (tuning rasa).

Kalau sesi Claude hilang, bilang: **"lanjutin bos 1 fase 2, baca bos1-fase1/RENCANA_FASE2.md"**

## Cara main / cek

| Apa | Cara |
|---|---|
| Main (fase 1 -> fase 2) | Buka `bos1-fase1/BossArena.tscn` di Godot, **F6**. Kalahkan fase 1, fase 2 lanjut sendiri |
| Tes fase 2 (55 cek) | `godot --headless --path . res://bos1-fase2/tests/TestFase2.tscn` |
| Stress-test (60+ dtk, cari bug) | `godot --headless --path . res://bos1-fase2/tests/StressFase2.tscn` |
| Foto layar fase 2 | `godot --path . res://bos1-fase2/tests/ShotFase2.tscn` -> `bos1-fase2/tests/_shots/` |
| Siapkan ulang gambar | `python -I _tools/siapkan_gambar_fase2.py` (hapus hijau + potong) |

Godot: `C:\Users\HP\OneDrive\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`

## Struktur kode (sudah dibuat)

`Fase2Head extends BossHead` supaya HUD bos (`BossHud`) langsung kepakai, tapi
semua logika fase 1 (balok, lumpuh, anak bos) dimatikan — `_ready` &
`_physics_process` ditulis ulang. `battle-new/` tidak disentuh.

| File | Isi |
|---|---|
| `bos1-fase2/Fase2Config.gd` | SEMUA angka fase 2 |
| `bos1-fase2/Fase2Art.gd` | Path + skala + pivot (titik mata) tiap pose |
| `bos1-fase2/Fase2Head.gd` | Kepala: RISE -> FIGHT_A -> BREAK -> REBIRTH -> FIGHT_B -> DIE; flip-blink; stagger |
| `bos1-fase2/Fase2Brain.gd` | Otak: nilai keadaan, belajar, acak-berbobot, tak mengulang |
| `bos1-fase2/Fase2Cube.gd` | Satu kotak putih (HP kecil, follow/fly) |
| `bos1-fase2/Fase2CubePool.gd` | Stok kotak, batas 50 |
| `bos1-fase2/Fase2Skill.gd` | Kelas dasar skill |
| `bos1-fase2/skills/` | hantam, hujan, tongkat, barisan, summon, **kurungan, spiral, rudal** |
| `bos1-fase2/Fase2Minion.gd` | Kroco: banteng / gurita / chimera (+ mode `ambush`) |

Sambungan di `bos1-fase1/BossArena.gd`: `_on_boss_died` -> `_begin_phase2()`
kalau `phase2_enabled`. `boss2` = Fase2Head. `boss_actor()`, kamera,
`living_enemies()` sudah sadar fase 2. `BossHud` baca `hud_name()`,
`hud_state_tag()`, `hud_move_labels()` dari bos (fase 1 tak terpengaruh).

Gambar: `_tools/siapkan_gambar_fase2.py` -> `asset/FelixArea/bos1-fase2/`
(01_A_idle.png dst, kotak_putih.png, 20..25 kroco). Latar hijau dihapus
berdasarkan WARNA (hijau-chroma B rendah), permata teal dahi pose 05 selamat.

## Bug yang sudah dibetulkan (4 Des 2026, ronde debug)

Semua ini lolos tes headless tapi kelihatan/terasa saat dimainkan:

1. **Gambar bos kebalik horizontal.** `_orbit` mengubah `rig.facing_right` ikut
   posisi Bara. Semua pose fase 2 digambar menghadap DEPAN dan pivotnya titik
   mata (tidak di tengah), jadi tiap bos berpindah sisi Bara gambarnya
   dicerminkan dan kepalanya melompat. -> `facing_right` tidak lagi diubah.
2. **Gambar kroco kebalik.** Banteng & chimera digambar menghadap KIRI, tapi
   PoseAnimator menganggap semua gambar menghadap kanan. -> `faces_left: true`
   di `Fase2Art.MINIONS`, dan pivot kroco dipindah ke PUSAT BADAN (dulu titik
   mata, membuat kroco "berputar" di sekitar matanya).
3. **Hujan kotak kadang tidak pernah jatuh.** Tinggi lahir dihitung dari posisi
   Bara (`pc.y - 100`); kalau Bara dekat tepi atas arena, kotak lahir DI BAWAH
   titik jatuhnya lalu langsung pecah. -> tinggi lahir dihitung dari titik jatuh
   tertinggi.
4. **Titik jatuh hujan bisa bergeser.** `_points` diisi penuh tapi `_cubes` bisa
   lebih sedikit (stok habis), jadi indeksnya tidak sejajar dan kotak jatuh ke
   bayangan milik kotak lain. -> titik dicatat bersamaan dengan kotaknya.
5. **Auto-aim Bara terbuang menembak langit.** Kotak hujan yang masih berkumpul
   di luar layar sudah jadi sasaran auto-aim. -> `Fase2Cube.aimable`, baru true
   saat kotak mulai jatuh.
6. **Flip-blink terasa batal.** Teleport sampai 150px, tapi `_keep_in_view`
   (maks 132px) menariknya kembali di frame yang sama. -> jarak flip dijepit ke
   kotak pandangan kamera, dan dicari titik terjauh yang masih di layar.
7. **Bos masih mengitari Bara saat tersentak kesakitan.** Pose 07/16 harusnya
   lemas diam (jendela serang untuk Bara). -> gerak dibekukan selama stagger.
8. **Barisan kotak memboroskan stok.** Satu kotak diambil dari stok lalu
   langsung dibuang untuk membuat celah. -> slot celah dibiarkan kosong,
   `cubes_needed()` = jumlah slot - 1.

## Tambahan variasi & mekanik (4 Des 2026, ronde 2)

Permintaan pemilik: "kurang banyak variasi skill & mekanik, spawn-nya banyakin
dan bisa tiba-tiba dekat player, skill balok yang ngebungkus player, gerakannya
agak cepet."

**3 skill kotak baru** (jadi 8 skill total):

| Skill | Bentuk | Isi |
|---|---|---|
| **KURUNGAN KOTAK** | A & B | Cincin kotak membungkus Bara, MENYEMPIT sambil berputar, lalu menutup. Ada CELAH hijau yang ikut berputar — pemain harus keluar lewat celah (atau pecahkan dinding). Pusatnya menyusul Bara pelan, jadi lari lurus = lolos. |
| **PELURU KOTAK** | A & B | Kotak dilepas satu-satu dalam pola SPIRAL ke segala arah, mengisi layar. Bentuk B: dua lengan berlawanan sekaligus, lebih cepat & lebih banyak. Dihindari, bukan ditembak. |
| **RUDAL KOTAK** | B saja | Kotak mengambang di belakang bos + garis incar, lalu meluncur MENGEJAR Bara (homing, belok tidak tajam: dash di detik terakhir tetap lolos). Lenyap setelah `MISSILE_LIFETIME`. |

**Kroco: lebih banyak + bisa tiba-tiba (ambush)**
- Maks hidup bersamaan `3 -> 6`, sekali memanggil `2 -> 3` (Bentuk B: 4).
- **AMBUSH** (`MINION_AMBUSH_CHANCE` 35%): kroco lahir dekat Bara
  (`MINION_AMBUSH_DIST` 70px) dan **langsung ancang-ancang** tanpa jeda diam.
  Tandanya MERAH & berkedip (yang biasa ungu), jadi tetap bisa dibaca.
- Semua kroco lebih cepat: banteng 230->290 px/dtk & jeda diam 1.0->0.55,
  gurita ikut Bara 44->68 & menyerang tiap 2.2->1.4 dtk, chimera 190->235.

**Gerak bos lebih cepat**: `MOVE_SPEED` 40->58, `MOVE_ACCEL` 110->150,
`ORBIT_SPIN` 0.4->0.7 (B: 0.6->1.0).

**Dukungan baru di `Fase2Cube`**: `launch_homing()` (mode rudal) dan `aimable`.

Tes: 66 cek lulus (naik dari 55: + skill baru + ambush), stress 0 masalah,
fase 1 tetap 86 lulus.

## Catatan untuk lanjutan
- **Sambung ke alur game** belum ada (sama seperti fase 1).
- **Tuning rasa** belum dicoba manusia — semua angka di `Fase2Config.gd`.
- Bos dijaga tetap di dalam pandangan kamera (`_keep_in_view`), beda dari fase 1
  yang bisa keluar layar.
- `_pose_for` memetakan jenis pose generik (idle/windup/strike/summon/hurt/
  stagger) ke pose Bentuk A atau B. Menambah skill: tambahkan file di `skills/`
  + daftar di `Fase2Brain.SKILL_SCRIPTS` & `Fase2Config.SKILLS_A/B`.

---

## (Rencana awal — sudah dikerjakan, disimpan untuk riwayat)

## Asalnya

Fase 1 ("Si Ramah", folder `bos1-fase1/`) sudah jadi. Dulu HP kepala habis = langsung
MENANG. Sekarang: habis fase 1 langsung lanjut fase 2 di arena yang sama.

Gambar: 25 pose + 1 balok putih, **digambar sendiri oleh pemilik repo** (dikonfirmasi
4 Des 2026, jadi aturan "tidak ada aset buatan AI" tidak dilanggar).
Sumber mentah: `D:\Claude Work Space\anti spiral (version me) prompt for gemini\_HASIL`
(latar hijau, 1024x1024, belum dipotong). File mentah TIDAK diubah.

## Keputusan desain (sudah dipilih pemilik, 4 Des 2026)

1. **TIDAK ADA LUMPUH** di fase 2. Beda dari fase 1 — kepala bos selalu bisa dilukai.
2. **Kotak putih bisa dihancurkan** Bara (HP kecil), tapi menghancurkan semuanya
   TIDAK membuat bos lumpuh; hanya serangan itu yang gagal.
3. **Maksimal 50 kotak putih hidup sekaligus.** Semua serangan kotak meminjam dari
   satu stok bersama, seperti sistem pinjam balok di fase 1. Otak tidak memilih
   serangan kalau stok tidak cukup.
4. **HP Bara diisi sebagian** (+30% dari max) saat transisi fase 1 -> fase 2.
5. **Flip-blink** (bos berputar jadi kepala di bawah + kedip pindah tempat) =
   REAKSI kalau ditekan: dipakai saat Bara menyerang bertubi-tubi / ultimate.
   Kebal sesaat, ada jeda supaya tidak spam. Di Bentuk B lebih sering.
6. **Pose 07 & 16 = kesakitan parah**, bukan lumpuh: saat kena pukulan berat /
   ultimate, bos menunduk lemas 1-2 detik dan damage masuk lebih sakit.
7. **Asap hijau tua** di gambar kroco 23 & 25 dihapus bareng latar hijau.
   Efek geraknya digambar lewat kode.
8. Transisi di HP 50%: pose 08 pecah -> 09 bangkit jadi putih, bos **kebal** selama
   transisi (seperti ENTER/SPLIT di fase 1).

## Alur fase

| Fase | HP | Pose | Isi |
|---|---|---|---|
| ENTER | - | 01 -> 02 | Balok fase 1 runtuh, Bentuk A bangkit. Kebal. |
| FIGHT_A | 100-50% | 01-07 | Bentuk A: hitam, duduk, bisa flip-blink |
| BREAK | 50% | 08 | Pecah. Kebal. |
| REBIRTH | 50% | 09 | Bangkit jadi putih. Kebal. |
| FIGHT_B | 50-15% | 10-16 | Bentuk B: putih, tanpa kaki, melayang. Lebih kuat & sering. |
| DESPERATE | <15% | 17 | Nekat: hujan kotak terus-terusan, gerak lebih cepat |
| DEAD | 0 | 18 -> 19 | Terurai -> ending berwarna -> MENANG |

## Daftar skill

Otak memakai sistem fase 1 (`BossBrain`): nilai keadaan -> belajar dari yang kena ->
acak berbobot -> tidak mengulang. Jadi polanya tidak bisa ditebak.

| Skill | Pose | Isi | Bentuk |
|---|---|---|---|
| Hantam | 03 -> 04 | Ancang-ancang, tangan menghantam + gelombang kejut | A: 1 tangan |
| Hantam ganda | 12 -> 13 | Dua tangan sekaligus, lebih cepat | B saja |
| Hujan kotak | balok putih | Kotak berjejer di atas, bayangan tanda di tanah, lalu jatuh | A & B |
| Tongkat kotak | balok putih | Kotak menyusun jadi tongkat panjang, diayun / dihantamkan | A & B |
| Barisan kotak | balok putih | Kotak meluncur berjejer menyapu arena | A & B |
| Memanggil | 05 / 14 | Spawn kroco | A & B |
| Flip-blink | semua | Berputar + kedip pindah tempat, kebal sesaat | A & B (B lebih sering) |

Kroco:
- **Banteng** (20 diam, 21 nyeruduk): menyeruduk lurus
- **Gurita** (22 melayang, 23 nyambar): menyambar area sekitarnya
- **Chimera** (24 diam, 25 nyerang): menyerang 3 arah, **hanya di Bentuk B**

## Rencana file

```
asset/FelixArea/bos1-fase2/     <- hasil potong+hapus hijau (01_A_idle.png dst)
bos1-fase2/
  Fase2Config.gd      semua angka
  Fase2Art.gd         path + crop gambar (satu-satunya tempat sebut path)
  Fase2Head.gd        kepala: ENTER -> FIGHT_A -> BREAK -> REBIRTH -> FIGHT_B -> DESPERATE -> DEAD
  Fase2Brain.gd       otak (pola sama fase 1)
  Fase2Cube.gd        satu kotak putih (HP kecil, bisa dihancurkan)
  Fase2CubePool.gd    stok kotak, batas 50
  Fase2Minion.gd      kroco: banteng / gurita / chimera
  skills/             satu file per skill
  tests/              tes otomatis + skrip foto layar
_tools/siapkan_gambar_fase2.py   skrip potong + hapus hijau (jalan sekali)
```

`BossArena.gd` diubah: saat kepala fase 1 mati, jangan `_end(true)` — lanjut fase 2.
**`battle-new/` tetap TIDAK disentuh.**

## Catatan gambar

- Nomor **02 tidak ada**; file `0-5_20261204100134.png` isinya pose 02 (bangkit).
  Ada DUA file bernama 0-5; yang satu itu sebenarnya 02.
- Latar hijau tiap gambar warnanya **beda-beda** (dari `(0,255,0)` sampai
  `(135,255,0)`), jadi skrip hapus latar harus baca warna sudut tiap file, bukan
  pakai satu nilai tetap.
- Gambar 08, 09, 16 punya ribuan warna (dither/anti-alias). Hapus latar pakai
  toleransi + bersihkan sisa pinggiran.

## Urutan kerja

1. Skrip siapkan gambar: potong + hapus hijau -> `asset/FelixArea/bos1-fase2/`.
   Pemilik periksa hasilnya dulu sebelum lanjut.
2. `Fase2Config.gd` + `Fase2Art.gd` (angka & gambar).
3. `Fase2Head.gd` rangka fase + sambungan dari fase 1 (belum ada skill).
4. Kotak putih + stok 50.
5. Skill satu per satu, tes tiap selesai satu.
6. Kroco.
7. Flip-blink + pose kesakitan parah.
8. Transisi 08 -> 09, ending 18 -> 19.
9. Tes otomatis + foto layar, lalu pemilik main-tes buat tuning rasa.
