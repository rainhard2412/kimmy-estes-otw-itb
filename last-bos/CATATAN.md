# CATATAN — Bos Terakhir "SANG MATA SERIBU"

Catatan serah-terima. Kalau sesi Claude hilang, bilang:
**"lanjutin bos terakhir di folder last-bos, baca CATATAN.md"**

## Cara main / cek

| Apa | Cara |
|---|---|
| Main bosnya | Buka `last-bos/LastBossArena.tscn` di Godot, tekan **F6** |
| Tes otomatis (84 cek) | `godot --headless --path . res://last-bos/tests/TestLastBoss.tscn` |
| Foto layar 22 momen | `godot --path . res://last-bos/tests/ShotLastBoss.tscn` → hasil di `last-bos/tests/_shots/` |

Godot di laptop ini: `C:\Users\naelk\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`

Kalau Godot mengeluh "hides a global script class": ada folder salinan di dalam
proyek (mis. backup). Pindahkan keluar proyek, hapus
`.godot/global_script_class_cache.cfg`, lalu jalankan `godot --headless --path . --import`.

## Aturan yang diikuti (sama seperti bos 1)

- **Tidak ada aset AI.** Gambar bos dari `asset/LastBoss/` (4 gambar buatan pemilik: idle, JurusMata, SeranganPortalHitam, seranganPetir). Batu planet memakai sprite asteroid yang sudah ada di `asset/asteroids/small/`. Semua efek lain (bola merah, portal, petir, sinar penyapu, mata raksasa, dinding kegelapan, teleport, buta) **digambar lewat kode**. Bunyi memakai `ArenaSfx` dari `battle-new/`.
- **`battle-new/` TIDAK diubah sama sekali.** Bos dibuat sebagai turunan: `LastBossArena extends BattleArena`, `LastBoss extends ArenaEnemy`.
- Semua angka tuning ada di **`LastBossConfig.gd`** saja.

## Desain pertarungan

Satu bos besar (HP 1100, melayang di atas layar). Hanya bos yang punya HP. **Marah** di HP < 40% (jeda lebih pendek, serangan lebih banyak). Alur: `ENTER` (masuk, kebal) → `IDLE` (teleport berpindah + lempar batu) → `SKILL` (satu dari enam skill besar) → `IDLE` … → `DEAD`.

**TELEPORT** (gaya video referensi *RISE, ASPIRANT*): badan **melar ke samping dengan bayangan merah & biru** (blur), lenyap ~0.4 dtk (kebal, peluru menembus), lalu muncul dengan **ledakan bintang pink-putih + bola cahaya putih** yang memudar jadi badan. Dipakai dua hal:
- **Gerak idle**: bos tidak melayang pelan lagi — tiap ~1.7–2.6 dtk (lebih cepat saat marah) dia teleport ke titik acak di atas Bara.
- **Menghindar**: kalau peluru Bara mendekat (≤34 px dan mengarah ke bos) atau Bara menerjang dengan skill 1, bos teleport kabur. **Dibatasi sekali tiap 4 detik** (`DODGE_COOLDOWN`) supaya bos tetap bisa dilukai. Peluru pengejar (homing) kehilangan bidikannya saat bos menghindar.

**Serangan dasar — Batu planet** (saat idle): melempar rentetan batu kecil (3, atau 5 saat marah) ke arah Bara, terbang lurus, pecah kalau kena.

**Enam skill besar** (dipilih acak-berbobot, tidak mengulang yang barusan):

1. **MATA** (`EyeOrb.gd`): banyak bola merah (12, atau 16 saat marah) keluar dari mata di bahu bos, menyembur lalu **mengejar** Bara dengan belokan terbatas. Kena = **BUTA**: layar gelap kecuali lingkaran kecil di sekitar Bara (5 dtk, kena lagi = diperpanjang sampai maks 8 dtk). Dihindari dengan terus bergerak + dash menyamping (bola sedikit lebih lambat dari Bara).
2. **PORTAL** (`BlackPortal.gd`): banyak portal hitam (8, atau 11 saat marah) muncul acak di lantai, menyedot Bara yang masuk jangkauan ke tengah. Sampai di tengah = **tersedot**: tidak bisa bergerak **2 detik**. Tarikan lebih lemah dari kecepatan Bara, jadi langsung lari keluar = lolos; dash juga lolos.
3. **PETIR** (`LightningPillar.gd`): **jaring sinar MIRING menyilang** beruntun (6 gelombang, atau 8 saat marah). Tiap gelombang: satu sinar lewat posisi Bara sekarang + beberapa sinar lain dengan sudut tersebar, menyambar beruntun (`LIGHTNING_STAGGER`). Tanda garis tipis dulu (~0.95 dtk), lalu **pita lebar: inti putih + glow biru + percikan bintang ✦**. Kena = **damage besar** (22; 3x = Bara HP 60 tumbang).
   - Pola **"berani"**: sinar boleh menyilang bebas (tidak ada aturan jarak kaku), tapi perencana gelombang menjamin **selalu ada titik aman dalam 70 px dari Bara** — kalau pola acak tidak menyisakan titik aman, pola diacak ulang sampai dapat (`plan_lightning_wave` + `safe_spot_exists`, keduanya diuji 200 kali di tes).
4. **SINAR PENYAPU** → diganti **LASER PAMUNGKAS** (`SweepBeam.gd`, class masih `LastBossSweep`): bos teleport ke dekat Bara (menjauh dari tepi arena), mengumpulkan tenaga (inti putih di badan + panah lengkung penunjuk arah), lalu menembakkan **sinar RAKSASA** (setengah lebar 16 px) yang **BERPUTAR** mengelilingi badannya satu putaran penuh. Bara harus **berlari memutari bos** searah putaran. Inti di badan bos juga berbahaya (tidak bisa menempel). Marah: 2 sinar berlawanan arah. Adil: di jarak < ~86 px Bara (95) lebih cepat memutar daripada sinar.
5. **MATA RAKSASA** (`BigEye.gd`): **mata besar memenuhi layar** (300×150 px, pupil spiral). Lingkaran bidik **membuntuti** Bara **lebih cepat dari jalan** (110 > 95) — jadi lari lurus TIDAK melepasnya — tapi bidik **kehilangan jejak saat Bara dash** (kebal). Cincin hitung-mundur menyempit ke bidik sebagai aba-aba, lalu **TERKUNCI sekejap (0.22 dtk)** dan meledak + 8 serpihan. **Harus dash** untuk lolos (jalan 0.22 dtk cuma 21 px, < radius 34; dash ~54 px, cukup). Diulang 3 kali (4 marah).
6. **LUBANG HITAM** (`BlackHole.gd`): lubang hitam berkorona ungu berduri + pilar cahaya menembus (gaya video Lunar Veil 0:20-0:30). Garis bidik pink tipis mengikuti Bara → terkunci & berkedip → **laser pink tebal** menyambar (beberapa kali, 3–4). Menarik Bara pelan (lebih lemah dari Bara). Di akhir **runtuh** (cincin berkedip) lalu **meledak putih**. 2 lubang (3 marah), menembak bergantian.

## Isi folder

| File | Isi |
|---|---|
| `LastBossArena.gd/.tscn` | Arena bos (turunan `BattleArena`). Mengurus keadaan khusus Bara: **BUTA** & **TERSEDOT** (root), supaya `battle-new/` tetap utuh. Kamera menengahi Bara & bos. |
| `LastBoss.gd` | Otak bos: fase ENTER/IDLE/SKILL/DEAD, **teleport + menghindar**, lempar batu, pemilih skill, coroutine tiap skill, perencana gelombang petir. `use_skill(id)` untuk memaksa (tes/cerita). |
| `LastBossConfig.gd` | **Semua angka.** |
| `LastBossArt.gd` | Potongan/skala/pivot 4 gambar bos + titik mata & tangan. |
| `LastBossData.gd` | "Kartu nama" bos untuk bar HP. |
| `LastBossHud.gd` | Bar HP bos ungu + nama + chip status (skill/BUTA/TERSEDOT) di atas layar. |
| `LastBossBlind.gd` | Efek buta (lingkaran terang mengikuti Bara, sisanya gelap). Di CanvasLayer UI. |
| `LastBossFx.gd` | Kilat mata, runtuh, tanda "!" ancang-ancang, **blur & letupan teleport**. |
| `LastBossHazard.gd` | Dasar semua serangan yang hidup sendiri (batu/bola/portal/petir/sinar/mata/dinding). |
| `hazards/PlanetRock.gd` | Batu planet (serangan dasar). |
| `hazards/EyeOrb.gd` | Bola mata merah pengejar (→ buta). |
| `hazards/BlackPortal.gd` | Portal hitam penyedot (→ root 2 dtk). |
| `hazards/LightningPillar.gd` | Sinar petir ke segala arah (titik + sudut), visual inti putih + glow + ✦. |
| `hazards/SweepBeam.gd` | Laser pamungkas raksasa yang berputar mengelilingi bos. |
| `hazards/BigEye.gd` | Mata raksasa (bidik membuntuti → terkunci → meledak). |
| `hazards/EyeShard.gd` | Serpihan merah dari ledakan mata raksasa. |
| `hazards/BlackHole.gd` | Lubang hitam berkorona: laser pink bergantian, lalu meledak putih. |
| `tests/` | Tes otomatis (84 cek) + skrip foto layar (22 momen). |

## Status (3 Des 2026)

**Sudah jadi & terverifikasi (84 cek lulus, foto diperiksa mata):**
- Masuk (kebal) → bertarung → tumbang → MENANG, `battle_finished` terkirim sekali.
- Batu planet terlempar saat idle.
- MATA: 12 bola keluar, mengejar Bara, kena = buta; buta hilang sendiri setelah 5 dtk, diperpanjang tapi ≤ 8 dtk, dibersihkan saat bos mati.
- PORTAL: 8 portal sekaligus; tersedot = tidak bisa bergerak 2 dtk, lalu lepas + kebal sedotan sebentar; fisika Bara nyala lagi.
- PETIR: sinar miring menyilang, tiap gelombang punya titik aman dalam 70 px dari Bara (diuji 200 pola acak), damage besar, berbahaya hanya di jendela sambaran.
- TELEPORT: bos berpindah saat idle; kebal & tidak bisa dilukai selama lenyap; benar-benar pindah ke titik tujuan.
- MENGHINDAR: bos teleport kabur dari peluru Bara, lalu ada jeda sebelum bisa menghindar lagi.
- LASER PAMUNGKAS: tidak berbahaya selama mengumpulkan tenaga, lalu berputar mengelilingi bos; ada jarak di mana Bara lebih cepat dari putaran.
- MATA RAKSASA: bidik lebih cepat dari jalan Bara, terkunci sekejap; dash menjangkau keluar radius, jalan tidak; bidik kehilangan jejak saat Bara dash.
- LUBANG HITAM: menembakkan laser pink, lalu runtuh dan meledak; tarikan lebih lemah dari Bara.
- Banyak skill terpakai (bukan satu pola).
- Bos 1 fase 1 tetap tidak ada regresi di `battle-new/`.

**Belum / bisa dilanjut:**
1. **Main-tes manual oleh manusia** — tuning rasa (terlalu susah/gampang?) belum dicoba orang. Sekarang ada 6 skill + teleport, jadi kemungkinan **lebih susah** dari sebelumnya; kalau kewalahan, turunkan bobot skill baru di `SKILL_WEIGHTS` atau perpanjang `IDLE_MIN/MAX`.
2. **Belum disambung ke alur game** (Management/peta). Cara panggil sama seperti bos 1 — lihat komentar atas `LastBossArena.gd`.
3. Bos besar bisa sedikit keluar layar atas saat Bara di bawah; kamera sudah digeser ke arah bos (`CAMERA_BOSS_BIAS`), tapi bisa ditala lagi.
4. SFX masih memakai bunyi `ArenaSfx` lama (tembak/hit/tick/dash/spawn). Kalau mau, tambah SFX khusus (petir, teleport, mata raksasa) di `asset/SFX/` lalu panggil dari skill masing-masing.
5. Ide dari video referensi yang **belum** dibuat: hujan meteor melengkung, laser pink dari lubang hitam, nova putih seluruh layar, terjangan melesat (bos jadi garis panjang), dua cakram spiral berputar, lorong aman berpola, tangga putih untuk animasi kalah.
