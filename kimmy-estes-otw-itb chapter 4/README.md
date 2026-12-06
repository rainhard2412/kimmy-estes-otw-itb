# Chapter 4 (FINALE) — "End of Wijayakusuma"

Semua file Chapter 4 ada di folder ini. Pola sama dengan Bab 1-3: `Bab4.gd` =
urutan babak + titik simpan, scene tiap babak cukup memanggil `Bab4.lanjut(...)`.
Folder `battle-new/`, `last-bos/`, `DalamKapal/`, `ui/` **tidak diubah**; yang
disentuh di luar folder ini hanya `Chapter/BabFlow.gd` (sambungan main menu:
Bab 3 tamat -> tawarkan Bab 4) dan aset audio baru di `asset/Backsound/bab4/` &
`asset/SFX/bab4/`.

## Cara coba

```bash
GODOT="C:/Users/HP/OneDrive/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"

# langsung ke satu babak (F6 di editor juga bisa)
"$GODOT" --path . "res://kimmy-estes-otw-itb chapter 4/JudulBab4.tscn"

# tes otomatis seluruh Bab 4 (122 pemeriksaan, tanpa jendela)
"$GODOT" --headless --path . "res://kimmy-estes-otw-itb chapter 4/tests/TesBab4.tscn"

# sama, tapi memotret tiap babak -> tests/_foto/
"$GODOT" --path . --resolution 960x540 "res://kimmy-estes-otw-itb chapter 4/tests/TesBab4.tscn" -- --foto
```

Jangan jalankan dua tes bersamaan: keduanya menulis file simpanan yang sama.
Main menu: tamatkan Bab 3 -> tombol STORY menawarkan **LANJUT — BAB 4**.

## Urutan babak

| # | Babak | Scene | Isi |
|---|---|---|---|
| 1 | `judul` | `JudulBab4` | "CHAPTER 4 / END OF WIJAYAKUSUMA" |
| 2 | `anjungan` | `AnjunganBab4` | Adegan 1. Lampu redup, percikan, layar radar merah berkedip, **tanpa BGM**. Bara masuk membawa tabung benih, dilepas berjalan menuju Haikal; dialog Felix membuka kedoknya, alarm cepat |
| 3 | `duel` | `DuelBab4` | Adegan 2. **Duel epik ~1 menit+**: kartu "KAPTEN HAIKAL VS FELIX", dua bar HP + label nama di atas tiap Gundam, kejar-kejaran & tembak-menembak, 8 pertukaran jarak dekat, adu sinar, **tangan Haikal copot, lalu kaki copot (satu per satu)**, lalu **Amora datang menjatuhkan supernova ke Haikal & Felix kabur** |
| 4 | `kehancuran` | `KehancuranBab4` | Adegan 3. Hologram Planet Kalpataru, Amora melepas gelombang, planet retak lalu pecah (0%), radar nyaring (Amora tidak bicara) |
| 5 | `cradle` | `CradleBab4` | Adegan 4a. Bara vs **A Cradle** (bos `battle-new/`, Story Mode, bangkit di tempat). Cradle kalah -> layar hitam -> Amora. Tanpa dialog |
| 5b | `amora` | `AmoraBab4` | Adegan 4b. Bara vs Amora (bos terakhir `last-bos/`, versi terbaru tim). HP habis -> Amora berubah wujud, video, **Bara kabur di dimensi putih tanpa bisa menyerang**, layar putih -> portal. **Tanpa dialog** |
| 6 | `portal` | `PortalBab4` | Adegan 5. Pot umpan vs benih asli, portal raksasa, kapal Roiyan, portal kecil, kapal Roiyan meledak, Wijayakusuma masuk portal |
| 7 | `epilog` | `EpilogBab4` | Adegan 6. Bara di depan kapsul inkubator, monolog, kamera zoom out, fade hitam |
| 8 | `penutup` | `PenutupBab4` | **Bingkai ilustrasi KOSONG** + dua baris kutipan |

## Hal-hal yang diminta secara khusus

**Gundam Haikal & Felix** memakai dua lembar buatan tim dengan layout sama:
Haikal `asset/Char/GundamBaru.png` (putih), Felix robot hitam
`asset/Tak berjudul3_20261206143044.png`. Bagian yang copot: gambarnya cuma satu per pose, jadi `GundamRig.gd` membuat salinan
lembar dengan **kotak tangan/kaki dihapus** (`POTONGAN`), memasangnya ke badan, dan
mengirim potongan aslinya terbang berputar + asap dari buntung. Urutan di duel:
tangan dulu, kaki menyusul. Murni animasi, tanpa sistem gameplay.

**Karakter:** Roiyan sekarang pakai gambarnya (`asset/roiyan muah_...png`, latar putihnya
dibuang & dikecilkan lewat `_tools/siapkan_roiyan.py` -> `asset/Char/roiyan/`).
Bara berjalan 4 arah dari `asset/Char/baraOrang/` (dikecilkan lewat
`_tools/siapkan_bara_jalan.py` -> `asset/Char/bara_jalan/`, dipasang oleh `BaraJalan.gd`).
Amora memakai `asset/LastBoss/idle.png`.
Interior/eksterior kapal = peta `RuangKendali` + gambar kapal yang sudah ada.

**Bingkai ending** (`PenutupBab4.tscn`): `PanelContainer` berbingkai emas +
`TextureRect` kosong + label `[Area Ilustrasi Ending: Bara Menjaga Benih
Loraspirant]`. **Cara memasukkan gambar:** buka `PenutupBab4.tscn` -> node
`Bingkai/Isi/Ilustrasi` -> isi properti `Texture`. Placeholder hilang sendiri.
(Atau isi konstanta `ILUSTRASI_PATH` di `PenutupBab4.gd`.)

**Bos Amora (Adegan 4):** `AmoraBab4.gd` turunan `LastBossArena`, memakai pertarungan
tim **apa adanya**, termasuk fase 3 (`AmoraDefeat.gd`: Amora berubah wujud -> video
`AmoraMasukV3` -> Bara kabur di dimensi putih; serangan Bara dimatikan, hanya bisa
menghindar) — jadi kalau tim mengubah Amora lagi, Bab 4 ikut otomatis. Yang
ditambahkan Bab 4 hanya: tanpa panel PILIH MODE (tumbang = bangkit di tempat),
kapal Wijayakusuma di latar (memudar saat Amora berubah), dan override `_end(true)`
supaya setelah layar putih cerita lanjut ke PORTAL (bukan layar MENANG). Amora adalah
dewa: **tidak ada satu pun dialog Amora** di Bab 4 (dicek tes).

## Aset audio (semua diunduh, CC0, bukan AI)

Rangkuman: `ASET_AUDIO_CHAPTER4.md` (folder ini). Detail + tautan + bukti lisensi:
`catatan aset tim: assetFelix.md` (bagian "Chapter 4") dan
`catatan aset tim: assetFelix_bukti_lisensi\*bab4*`. Dipetakan di `Bab4Bgm.gd`
dan `Bab4Sfx.gd` (kalau file hilang, ada pengganti otomatis dari bunyi Bab 3).
**Belum ada manusia yang mendengarkannya** — lihat daftar "dengarkan dulu" di
`ASET_AUDIO_CHAPTER4.md` (mis. `warp_dengung_loop` keras, `bab4_epilog` pelan).

## Kalau mau mengubah sesuatu

| Mau ubah | Buka |
|---|---|
| Urutan cerita / babak | `Bab4.gd` |
| Dialog satu adegan | skrip adegannya (mis. `AnjunganBab4.gd`) |
| Warna Gundam Felix | `GundamRig.FELIX_TINT` |
| Kesulitan Amora / lama kabur | `last-bos/LastBossConfig.gd` (dipakai bersama, milik tim) |
| Lagu / bunyi | `Bab4Bgm.gd` / `Bab4Sfx.gd` |
| Volume | argumen `db` di tiap pemanggilan `putar` / `main` |

## Catatan jujur

- Tes otomatis 122/122 lulus & foto tiap adegan sudah dilihat; **belum dimainkan
  manusia**. Koreografi duel dan Adegan 5 hanya diuji lewat tes + foto.
- Pertarungan Amora diuji otomatis (muncul, Bara bangkit, HP habis -> fase 3 -> portal);
  rasa/keseimbangannya perlu dicoba tangan. Video fase 3 butuh `AmoraMasukV3.ogv` (sudah di repo).
- Aset gambar baru: **tidak ada** (tes memeriksa folder ini tanpa png/jpg/svg).
