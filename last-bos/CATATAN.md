# CATATAN — Bos Terakhir "SANG MATA SERIBU"

Catatan serah-terima. Kalau sesi Claude hilang, bilang:
**"lanjutin bos terakhir di folder last-bos, baca CATATAN.md"**

## Cara main / cek

| Apa | Cara |
|---|---|
| Main bosnya | Buka `last-bos/LastBossArena.tscn` di Godot, tekan **F6** |
| Tes otomatis (80 cek) | `godot --headless --path . res://last-bos/tests/TestLastBoss.tscn` |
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
4. **SINAR PENYAPU** (`SweepBeam.gd`): sinar tebal berkilau dari tangan bos **menyapu perlahan** seperti jarum jam (~126°, 1.9 dtk; marah = menyapu balik sekali lagi). Inti putih + glow ungu + kilauan bintang berjalan. Tanda: busur jangkauan sapuan, jadi pemain tahu arahnya. Dihindari dengan lari ke sisi yang **sudah** dilewati, atau dash menembus.
5. **MATA RAKSASA** (`BigEye.gd`): **mata besar memenuhi layar** (300×150 px, pupil spiral berputar). Lingkaran bidik **membuntuti** Bara dengan kecepatan 80 px/dtk (lebih lambat dari Bara 95, jadi bisa ditinggal), lalu **TERKUNCI** 0.4 dtk sambil berkedip, lalu **meledak** + memercikkan 8 serpihan merah (`EyeShard.gd`). Diulang 3 kali (4 saat marah).
6. **MENYEMPIT** (`ShrinkWalls.gd`): bos teleport ke atas Bara, lalu **dinding kegelapan berduri** datang dari kiri & kanan menyisakan **lorong tegak** (300 px → 76 px dalam 1.4 dtk, ditahan 3.4 dtk). Menyentuh kegelapan = didorong masuk + damage tiap 0.6 dtk. Selama lorong sempit bos melempar batu ke dalamnya. Lorong selalu lebih lebar dari Bara (diuji).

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
| `hazards/SweepBeam.gd` | Sinar ungu berkilau yang menyapu. |
| `hazards/BigEye.gd` | Mata raksasa (bidik membuntuti → terkunci → meledak). |
| `hazards/EyeShard.gd` | Serpihan merah dari ledakan mata raksasa. |
| `hazards/ShrinkWalls.gd` | Dinding kegelapan berduri (lorong menyempit). |
| `tests/` | Tes otomatis (80 cek) + skrip foto layar (22 momen). |

## Status (3 Des 2026)

**Sudah jadi & terverifikasi (80 cek lulus, foto diperiksa mata):**
- Masuk (kebal) → bertarung → tumbang → MENANG, `battle_finished` terkirim sekali.
- Batu planet terlempar saat idle.
- MATA: 12 bola keluar, mengejar Bara, kena = buta; buta hilang sendiri setelah 5 dtk, diperpanjang tapi ≤ 8 dtk, dibersihkan saat bos mati.
- PORTAL: 8 portal sekaligus; tersedot = tidak bisa bergerak 2 dtk, lalu lepas + kebal sedotan sebentar; fisika Bara nyala lagi.
- PETIR: sinar miring menyilang, tiap gelombang punya titik aman dalam 70 px dari Bara (diuji 200 pola acak), damage besar, berbahaya hanya di jendela sambaran.
- TELEPORT: bos berpindah saat idle; kebal & tidak bisa dilukai selama lenyap; benar-benar pindah ke titik tujuan.
- MENGHINDAR: bos teleport kabur dari peluru Bara, lalu ada jeda sebelum bisa menghindar lagi.
- SINAR PENYAPU: muncul, tidak berbahaya selama tanda, lalu benar-benar berputar menyapu.
- MATA RAKSASA: muncul, bidik membuntuti lalu terkunci & meledak; bidik lebih lambat dari Bara.
- MENYEMPIT: lorong menyempit, tetap lebih lebar dari Bara, Bara yang kena kegelapan didorong masuk.
- Banyak skill terpakai (bukan satu pola).
- Bos 1 fase 1 tetap tidak ada regresi di `battle-new/`.

**Belum / bisa dilanjut:**
1. **Main-tes manual oleh manusia** — tuning rasa (terlalu susah/gampang?) belum dicoba orang. Sekarang ada 6 skill + teleport, jadi kemungkinan **lebih susah** dari sebelumnya; kalau kewalahan, turunkan bobot skill baru di `SKILL_WEIGHTS` atau perpanjang `IDLE_MIN/MAX`.
2. **Belum disambung ke alur game** (Management/peta). Cara panggil sama seperti bos 1 — lihat komentar atas `LastBossArena.gd`.
3. Bos besar bisa sedikit keluar layar atas saat Bara di bawah; kamera sudah digeser ke arah bos (`CAMERA_BOSS_BIAS`), tapi bisa ditala lagi.
4. SFX masih memakai bunyi `ArenaSfx` lama (tembak/hit/tick/dash/spawn). Kalau mau, tambah SFX khusus (petir, teleport, mata raksasa) di `asset/SFX/` lalu panggil dari skill masing-masing.
5. Ide dari video referensi yang **belum** dibuat: hujan meteor melengkung, laser pink dari lubang hitam, nova putih seluruh layar, terjangan melesat (bos jadi garis panjang), dua cakram spiral berputar, lorong aman berpola, tangga putih untuk animasi kalah.
