# CATATAN — Bos Terakhir "SANG MATA SERIBU"

Catatan serah-terima. Kalau sesi Claude hilang, bilang:
**"lanjutin bos terakhir di folder last-bos, baca CATATAN.md"**

## Cara main / cek

| Apa | Cara |
|---|---|
| Main bosnya | Buka `last-bos/LastBossArena.tscn` di Godot, tekan **F6** |
| Tes otomatis (52 cek) | `godot --headless --path . res://last-bos/tests/TestLastBoss.tscn` |
| Foto layar 15 momen | `godot --path . res://last-bos/tests/ShotLastBoss.tscn` → hasil di `last-bos/tests/_shots/` |

Godot di laptop ini: `C:\Users\naelk\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`

## Aturan yang diikuti (sama seperti bos 1)

- **Tidak ada aset AI.** Gambar bos dari `asset/LastBoss/` (4 gambar buatan pemilik: idle, JurusMata, SeranganPortalHitam, seranganPetir). Batu planet memakai sprite asteroid yang sudah ada di `asset/asteroids/small/`. Semua efek lain (bola merah, portal, petir, buta) **digambar lewat kode**. Bunyi memakai `ArenaSfx` dari `battle-new/`.
- **`battle-new/` TIDAK diubah sama sekali.** Bos dibuat sebagai turunan: `LastBossArena extends BattleArena`, `LastBoss extends ArenaEnemy`.
- Semua angka tuning ada di **`LastBossConfig.gd`** saja.

## Desain pertarungan

Satu bos besar (HP 1100, melayang di atas layar). Hanya bos yang punya HP. **Marah** di HP < 40% (jeda lebih pendek, serangan lebih banyak). Alur: `ENTER` (masuk, kebal) → `IDLE` (melayang + lempar batu) → `SKILL` (satu dari tiga skill besar) → `IDLE` … → `DEAD`.

**Serangan dasar — Batu planet** (saat idle): melempar rentetan batu kecil (3, atau 5 saat marah) ke arah Bara, terbang lurus, pecah kalau kena.

**Tiga skill besar** (dipilih acak-berbobot, tidak mengulang yang barusan):

1. **MATA** (`EyeOrb.gd`): banyak bola merah (12, atau 16 saat marah) keluar dari mata di bahu bos, menyembur lalu **mengejar** Bara dengan belokan terbatas. Kena = **BUTA**: layar gelap kecuali lingkaran kecil di sekitar Bara (5 dtk, kena lagi = diperpanjang sampai maks 8 dtk). Dihindari dengan terus bergerak + dash menyamping (bola sedikit lebih lambat dari Bara).
2. **PORTAL** (`BlackPortal.gd`): banyak portal hitam (8, atau 11 saat marah) muncul acak di lantai, menyedot Bara yang masuk jangkauan ke tengah. Sampai di tengah = **tersedot**: tidak bisa bergerak **2 detik**. Tarikan lebih lemah dari kecepatan Bara, jadi langsung lari keluar = lolos; dash juga lolos.
3. **PETIR** (`LightningPillar.gd`): gelombang pilar petir beruntun (6 gelombang, atau 8 saat marah), **horizontal & vertikal berganti-ganti**. Tiap gelombang: satu pilar mengarah ke posisi Bara sekarang + beberapa acak, selalu dengan celah aman (jarak antar pilar ≥ 30 px, lebih lebar dari Bara+pilar). Tanda garis biru dulu (~0.95 dtk), lalu menyambar singkat. Kena = **damage besar** (22; 3x = Bara HP 60 tumbang).

## Isi folder

| File | Isi |
|---|---|
| `LastBossArena.gd/.tscn` | Arena bos (turunan `BattleArena`). Mengurus keadaan khusus Bara: **BUTA** & **TERSEDOT** (root), supaya `battle-new/` tetap utuh. Kamera menengahi Bara & bos. |
| `LastBoss.gd` | Otak bos: fase ENTER/IDLE/SKILL/DEAD, lempar batu, pemilih skill, coroutine tiap skill. `use_skill(id)` untuk memaksa (tes/cerita). |
| `LastBossConfig.gd` | **Semua angka.** |
| `LastBossArt.gd` | Potongan/skala/pivot 4 gambar bos + titik mata & tangan. |
| `LastBossData.gd` | "Kartu nama" bos untuk bar HP. |
| `LastBossHud.gd` | Bar HP bos ungu + nama + chip status (skill/BUTA/TERSEDOT) di atas layar. |
| `LastBossBlind.gd` | Efek buta (lingkaran terang mengikuti Bara, sisanya gelap). Di CanvasLayer UI. |
| `LastBossFx.gd` | Kilat mata, runtuh, tanda "!" ancang-ancang. |
| `LastBossHazard.gd` | Dasar semua serangan yang hidup sendiri (batu/bola/portal/petir). |
| `hazards/PlanetRock.gd` | Batu planet (serangan dasar). |
| `hazards/EyeOrb.gd` | Bola mata merah pengejar (→ buta). |
| `hazards/BlackPortal.gd` | Portal hitam penyedot (→ root 2 dtk). |
| `hazards/LightningPillar.gd` | Pilar petir horizontal/vertikal. |
| `tests/` | Tes otomatis (52 cek) + skrip foto layar. |

## Status (2 Des 2026)

**Sudah jadi & terverifikasi (52 cek lulus, foto diperiksa mata):**
- Masuk (kebal) → bertarung → tumbang → MENANG, `battle_finished` terkirim sekali.
- Batu planet terlempar saat idle.
- MATA: 12 bola keluar, mengejar Bara, kena = buta; buta hilang sendiri setelah 5 dtk, diperpanjang tapi ≤ 8 dtk, dibersihkan saat bos mati.
- PORTAL: 8 portal sekaligus; tersedot = tidak bisa bergerak 2 dtk, lalu lepas + kebal sedotan sebentar; fisika Bara nyala lagi.
- PETIR: pilar horizontal & vertikal, selalu ada celah aman (terukur 75 px > 36 px), damage besar, berbahaya hanya di jendela sambaran.
- Ketiga skill terpakai (bukan satu pola).
- Bos 1 fase 1 tetap 86/86 (tidak ada regresi di `battle-new/`).

**Belum / bisa dilanjut:**
1. **Main-tes manual oleh manusia** — tuning rasa (terlalu susah/gampang?) belum dicoba orang. Ubah di `LastBossConfig.gd`.
2. **Belum disambung ke alur game** (Management/peta). Cara panggil sama seperti bos 1 — lihat komentar atas `LastBossArena.gd`.
3. Bos besar bisa sedikit keluar layar atas saat Bara di bawah; kamera sudah digeser ke arah bos (`CAMERA_BOSS_BIAS`), tapi bisa ditala lagi.
4. SFX masih memakai bunyi `ArenaSfx` lama (tembak/hit/tick). Kalau mau, tambah SFX khusus (mata, portal, petir) di `asset/SFX/` lalu panggil dari skill masing-masing.
