# CATATAN — Bos Terakhir "SANG MATA SERIBU"

Catatan serah-terima. Kalau sesi Claude hilang, bilang:
**"lanjutin bos terakhir di folder last-bos, baca CATATAN.md"**

## Permintaan pemilik 5 Des 2026 (sesi 4) — SKILL TANPA NAMA + ABA-ABA

Pemilik: *"skill-nya sekarang sudah tidak ada namanya, jadi skill ya langsung
skill. Tetapi setiap skill ada loading-nya dulu atau gerakan dulu sebelum
skill."*

**1. Nama skill dibuang.** Banner "JURUS SERIBU MATA!" dll dihapus
(`SKILL_BANNER` hilang dari `LastBoss.gd`), dan SOROTAN besar nama skill di HUD
dipadamkan (`LastBossHud._process` menulis `_move_call_left = 0`). Yang tersisa:
**chip kecil** di bawah bar HP (pilihan pemilik). Banner cerita (kemarahan,
berubah wujud) tetap ada.

**2. Tiap skill punya ABA-ABA / LOADING** sebelum bahayanya keluar
(`LastBoss._prelude`, angkanya di bagian "ABA-ABA / LOADING" di
`LastBossConfig.gd`):

| Skill | Aba-aba |
|---|---|
| **MATA** | **Partikel merah mengitari Amora lalu TERHISAP ke matanya** (`LastBossFx.eye_charge`), baru bola keluar. `EYE_CHARGE_TIME` 0,75 dtk. |
| **LUBANG HITAM** | Amora **LENYAP tersedot "masuk ke lubang"** (`_hide_into_hole`, kebal & tak terlihat), lubang muncul dengan aba-abanya, lalu Amora **MUNCUL LAGI** (`_reveal`) tepat saat lubang terbuka. |
| **PETIR** | **Kilat-kilat kecil menyambar dulu** di sekitar Bara (`lightning_charge`, memakai gambar pemilik `efekSerangan/efek1-3.png`), baru jaring sinar besar. Sengaja pendek (0,6 dtk). |
| **SUPER NOVA** | **Layar player jadi HITAM-PUTIH** (`shaders/gray_world.gdshader`), indikator tiang terlihat jelas, lalu saat tiang **NAIK** hitam-putihnya hilang (`SuperNova._erupt` memanggil `set_gray(0)`). |
| **LASER** & **MATA RAKSASA** | **Tidak diubah** (pemilik: "samakan saja seperti sebelumnya"). |

**3. LUBANG HITAM: MENEKUK MAP + anti-lag + jumpscare.**
- **Menekuk map** seperti lubang hitam asli: `shaders/black_hole_lens.gdshader`
  membaca layar (BackBufferCopy) dan menarik+memelintir gambarnya ke pusat
  lubang — latar bintang, Bara, dan serangan lain semuanya ikut tertekuk.
- **SATU pass untuk SEMUA lubang** (array `holes[8]` di shader). Penting: kalau
  tiap lubang punya pass sendiri, 3 lubang saat marah = 3 kali membaca layar
  (mahal). Lubang melapor tiap frame lewat `arena.bend_space()`.
- **Anti-lag:** badan lubang sekarang **SATU sprite** (`portalblackhole.png`,
  gambar pemilik) yang cukup diputar/diskalakan. Versi lama menggambar ulang
  poligon korona 28 titik + 3 busur + beberapa lingkaran lewat `_draw` TIAP
  FRAME untuk tiap lubang. `_draw` sekarang hanya garis bidik / laser / cincin
  runtuh, dan `_needs_draw()` melewatkan redraw saat tidak ada yang berubah.
- **JUMPSCARE:** saat laser menembak, layar **tiba-tiba GELAP** lalu langsung
  balik normal (`arena.jumpscare`, `BH_JUMPSCARE_DARK` 0,09 dtk).

**4. SUPER NOVA hanya keluar SENDIRIAN.** `nova` dihapus dari `COMBO_POOL`, jadi
MATA/PORTAL tidak bisa mensummonnya (animasi hitam-putihnya tidak masuk akal
kalau tumpang tindih). Dijaga tes.

**5. FASE 3 dirombak** — lihat bagian "FASE 3" di bawah.

**Efek seluruh layar** diurus satu node: **`LastBossScreenFx.gd`** (lensa lubang
hitam, hitam-putih, jumpscare). Ketiganya butuh membaca layar, dan menyalin
layar itu mahal — jadi hanya ADA SATU `BackBufferCopy`, dipakai bersama, dan
seluruh rantai **dimatikan saat tidak ada efek** (`_refresh_active`). Dipasang di
CanvasLayer 1 (di atas dunia, DI BAWAH HUD yang dinaikkan ke layer 5), supaya
bar HP & slot skill **tidak** ikut tertekuk/abu-abu.

## Cara main / cek

| Apa | Cara |
|---|---|
| Main bosnya | Buka `last-bos/LastBossArena.tscn` di Godot, tekan **F6** |
| Tes otomatis (193 cek) | `godot --headless --path . res://last-bos/tests/TestLastBoss.tscn` |
| Foto layar 31 momen | `godot --path . res://last-bos/tests/ShotLastBoss.tscn` → hasil di `last-bos/tests/_shots/` |

Godot di laptop ini: `C:\Users\naelk\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`

Kalau Godot mengeluh "hides a global script class": ada folder salinan di dalam
proyek (mis. backup). Pindahkan keluar proyek, hapus
`.godot/global_script_class_cache.cfg`, lalu jalankan `godot --headless --path . --import`.

## Aturan yang diikuti (sama seperti bos 1)

- **Tidak ada aset AI.** Gambar bos dari `asset/LastBoss/` (4 gambar buatan pemilik: idle, JurusMata, SeranganPortalHitam, seranganPetir). Batu planet memakai sprite asteroid yang sudah ada di `asset/asteroids/small/`. Semua efek lain (bola merah, portal, petir, sinar penyapu, mata raksasa, dinding kegelapan, teleport, buta) **digambar lewat kode**. Bunyi memakai `ArenaSfx` dari `battle-new/`.
- **`battle-new/` TIDAK diubah sama sekali.** Bos dibuat sebagai turunan: `LastBossArena extends BattleArena`, `LastBoss extends ArenaEnemy`.
- Semua angka tuning ada di **`LastBossConfig.gd`** saja.

## Desain pertarungan

Satu bos besar (HP 1100, melayang di atas layar). Hanya bos yang punya HP. **Marah** di HP < 40% (jeda lebih pendek, serangan lebih banyak). Alur: `ENTER` (masuk, kebal) → `IDLE` (teleport berpindah + lempar batu) → `SKILL` (satu dari enam skill besar) → `IDLE` … → `DEAD` → **FASE 3** (bukan mati: wujud sejati bangkit, Bara kabur).

**TANGAN CANGKANG A-CRADLE** (`CradleHands.gd`) — penjaga jarak. Amora keluar
dari cangkang A-Cradle, dan sepasang tangan cangkang itu masih melindunginya.
Kalau Bara **menempel** di badan Amora (dalam 46 px) selama **0,5 dtk**, tangan
menjulur keluar (cincin merah = peringatan), terbuka sebagai ancang-ancang
(0,45 dtk), lalu **MENAMPAR**: 8 damage + **dorongan ~89 px** (terlempar keluar
dari badan bos). Jeda 2,5 dtk (1,6 dtk saat marah).

**Aturan desainnya:** ambang 0,5 dtk sengaja LEBIH LAMA dari dash-tusuk Bara
(`ArenaConfig.SKILL1_DASH_TIME` = 0,26 dtk). Jadi masuk-tusuk-keluar **tetap
aman**; yang dihukum hanya "parkir" di badan bos. Mendekat tetap boleh, tapi
harus berirama. Kalau nanti Bara dapat lifesteal dari tusukan, tangan ini yang
mencegah "nempel terus sambil nyedot HP" — tanpa melarang build-nya.
Jangan turunkan `HAND_DWELL` di bawah 0,4.

Catatan teknis: tangan adalah anak node bos (ikut teleport sendirinya), dan bos
**tidak bisa teleport** selama tangan bangun (`teleport_to` menolak) — kalau
tidak, tangan terbawa pindah dengan bidikan lama dan menampar ke arah kosong.
Lengan digambar lewat kode (dua ruas pucat ber-IK), karena `a-cradle-arm.png`
berupa coretan hitam tipis yang hilang di latar angkasa gelap; telapaknya tetap
memakai `a-cradle-hand.png` asli.

**TELEPORT** (gaya video referensi *RISE, ASPIRANT*): badan **melar ke samping dengan bayangan merah & biru** (blur), lenyap ~0.4 dtk (kebal, peluru menembus), lalu muncul dengan **ledakan bintang pink-putih + bola cahaya putih** yang memudar jadi badan. Dipakai dua hal:
- **Gerak idle**: bos tidak melayang pelan lagi — tiap ~1.7–2.6 dtk (lebih cepat saat marah) dia teleport ke titik acak di atas Bara.
- **Menghindar**: kalau peluru Bara mendekat (≤34 px dan mengarah ke bos) atau Bara menerjang dengan skill 1, bos teleport kabur. **Dibatasi sekali tiap 4 detik** (`DODGE_COOLDOWN`) supaya bos tetap bisa dilukai. Peluru pengejar (homing) kehilangan bidikannya saat bos menghindar.

**Serangan dasar — Batu planet** (saat idle): melempar rentetan batu kecil (3, atau 5 saat marah) ke arah Bara, terbang lurus, pecah kalau kena.

**Enam skill besar** (dipilih acak-berbobot, tidak mengulang yang barusan)
plus **satu skill khusus** (`planet`, hanya keluar sekali saat mulai marah):

1. **MATA** (`EyeOrb.gd`): banyak bola merah (12, atau 16 saat marah) keluar dari mata di bahu bos, menyembur lalu **mengejar** Bara dengan belokan terbatas. Kena = **BUTA**: layar gelap kecuali lingkaran kecil di sekitar Bara (5 dtk, kena lagi = diperpanjang sampai maks 8 dtk). Dihindari dengan terus bergerak + dash menyamping (bola sedikit lebih lambat dari Bara).
2. **PORTAL** (`BlackPortal.gd`): banyak portal hitam (8, atau 11 saat marah) muncul acak di lantai, menyedot Bara yang masuk jangkauan ke tengah. Sampai di tengah = **tersedot**: tidak bisa bergerak **2 detik**. Tarikan lebih lemah dari kecepatan Bara, jadi langsung lari keluar = lolos; dash juga lolos.
3. **PETIR** (`LightningPillar.gd`): **jaring sinar MIRING menyilang** beruntun (6 gelombang, atau 8 saat marah). Tiap gelombang: satu sinar lewat posisi Bara sekarang + beberapa sinar lain dengan sudut tersebar, menyambar beruntun (`LIGHTNING_STAGGER`). Tanda garis tipis dulu (~0.95 dtk), lalu **pita lebar: inti putih + glow biru + percikan bintang ✦**. Kena = **damage besar** (22; 3x = Bara HP 60 tumbang).
   - Pola **"berani"**: sinar boleh menyilang bebas (tidak ada aturan jarak kaku), tapi perencana gelombang menjamin **selalu ada titik aman dalam 70 px dari Bara** — kalau pola acak tidak menyisakan titik aman, pola diacak ulang sampai dapat (`plan_lightning_wave` + `safe_spot_exists`, keduanya diuji 200 kali di tes).
4. **SINAR PENYAPU** → diganti **LASER PAMUNGKAS** (`SweepBeam.gd`, class masih `LastBossSweep`): bos teleport ke dekat Bara (menjauh dari tepi arena), mengumpulkan tenaga (inti putih di badan + panah lengkung penunjuk arah), lalu menembakkan **sinar RAKSASA** (setengah lebar 16 px) yang **BERPUTAR** mengelilingi badannya satu putaran penuh. Bara harus **berlari memutari bos** searah putaran. Inti di badan bos juga berbahaya (tidak bisa menempel). Marah: 2 sinar berlawanan arah. Adil: di jarak < ~86 px Bara (95) lebih cepat memutar daripada sinar.
5. **MATA RAKSASA** (`BigEye.gd`): **mata besar memenuhi layar** (300×150 px, pupil spiral). Lingkaran bidik **membuntuti** Bara **lebih cepat dari jalan** (110 > 95) — jadi lari lurus TIDAK melepasnya — tapi bidik **kehilangan jejak saat Bara dash** (kebal). Cincin hitung-mundur menyempit ke bidik sebagai aba-aba, lalu **TERKUNCI sekejap (0.22 dtk)** dan meledak + 8 serpihan. **Harus dash** untuk lolos (jalan 0.22 dtk cuma 21 px, < radius 34; dash ~54 px, cukup). Diulang 3 kali (4 marah).
6. **LUBANG HITAM** (`BlackHole.gd`): lubang hitam berkorona ungu berduri + pilar cahaya menembus (gaya video Lunar Veil 0:20-0:30). Garis bidik pink tipis mengikuti Bara → terkunci & berkedip → **laser pink tebal** menyambar (beberapa kali, 3–4). Menarik Bara pelan (lebih lemah dari Bara). Di akhir **runtuh** (cincin berkedip) lalu **meledak putih**. 2 lubang (3 marah), menembak bergantian.

**PLANET RAKSASA** (`GiantPlanet.gd`) — **pembuka kemarahan, sekali per pertarungan.**
Begitu HP < 40% Amora langsung melempar planet: bidikan merah raksasa mengikuti
Bara (1,1 dtk) → **TERKUNCI** & berkedip (1,5 dtk) → planet turun dari atas layar
(0,85 dtk) → meledak. **Dua zona**: di dalam 95 px = damage 200 yang **menembus
dash DAN guard** (200 × 0,3 = 60 = HP penuh Bara), di luar itu sampai 170 px =
18 damage + terlempar jauh. Satu-satunya jalan selamat: **MENJAUH**. Adil karena
waktu terkunci (1,5 dtk) cukup untuk berjalan keluar zona mematikan (butuh ~1,0
dtk), jadi reaksi cepat = selamat, ragu-ragu = tumbang. Bolanya memakai sprite
asteroid `large` yang sudah ada; zona, bayangan, ledakan, dan kawah digambar kode.

**FASE 3 — AMORA SEJATI + CUTSCENE + BARA KABUR** (`AmoraDefeat.gd`). Saat HP
Amora habis dia **TIDAK mati**. Urutan (enum `Step`), dirombak 5 Des 2026 sesi 4:

`RISE` (membesar, tubuh jadi galaksi lewat shader) → `PHASE3` (**wujud sejati
bangkit**, gambar `asset/LastBoss/fase3.png` menggantikan wujud galaksi, membesar
sampai `PHASE3_GROW` 3,2×) → `CUTSCENE` (**gambar Amora menunjuk**) → `FLEE`
(**Bara kabur di DIMENSI PUTIH**) → `WHITEOUT` → `WHITE` → selesai
(`finished` → arena MENANG seperti biasa).

**Tahap `GRIP` DIHAPUS** (pemilik: *"animasi tangan yang melingkari player hilang,
tetapi hanya memperlihatkan Amora berubah"*). Fungsi `_draw_grip`/`_draw_rubik`/
`_draw_hand` dibuang.

**`CUTSCENE` — `AmoraCutscene.gd`** (pemilik: *"di telunjuknya nanti muncul cahaya,
habis itu cahayanya membesar hingga menutupi semuanya, baru pindah dimensi ke
putih putih"*):
- Gambar `asset/LastBoss/fase3_cutscene.jpeg` (Amora raksasa menunjuk gundam
  kecil) masuk + zoom halus ke arah telunjuk (`SHOW`).
- **Cahaya lahir di ujung telunjuk** (`SPARK`): titik putih berdenyut + kilau
  bintang 4 sudut. Titiknya `FINGER_UV` (0.506, 0.60) — dihitung ulang mengikuti
  potongan `STRETCH_KEEP_ASPECT_COVERED` (`finger_screen()`), jadi cahayanya
  selalu tepat di jari meski ukuran layar berubah.
- **Cahaya MEMBESAR sampai menutupi semuanya** (`GROW`) → putih penuh.
- Lalu **DIMENSI PUTIH**: `_install_white_world()` memasang ColorRect putih
  raksasa di `_world` (z −50), jadi angkasanya putih tapi Bara, Amora & serangan
  lorong tetap terlihat.

**`FLEE` — lorong kabur LEBIH SULIT: lajur + BARIS** (pemilik: *"player bukan
hanya kanan kiri tapi bisa naik turun juga untuk menghindari serangannya"*).
- Dulu 5 lajur saja (kiri/kanan). Sekarang kisi **LANES 5 × ROWS 3**:
  kiri/kanan pindah **lajur**, **ATAS/BAWAH pindah BARIS** (`ROW_GAP` 46 px),
  dash melompat **dua petak** ke arah yang ditekan.
- **Serangan baru `Kind.ROW`**: pita MENDATAR menutup satu/dua **baris** — harus
  naik/turun. `AURA` sekarang meledak di satu **petak** (lajur × baris), bukan
  satu lajur penuh.
- **Keadilan tetap dijaga** (lihat aturan di bawah): `_pick_lanes` **dan**
  `_pick_rows` selalu menyisakan petak aman yang terjangkau (±2).
- **Kamera mengikuti GARIS DASAR lorong (`baseline_y()`), bukan Bara.** Ini
  penting: kalau kamera mengikuti Bara, perpindahan baris tidak terlihat sama
  sekali di layar. Karena itu semua serangan juga dipaku ke garis dasar, bukan ke
  ketinggian Bara (kalau mengikuti Bara, naik/turun tidak menghindari apa pun).
- **Portal kabur** `efekSerangan/portalkaburfase3.png` muncul di ujung lorong di
  paruh akhir dan mendekat — pemain melihat ke mana dia berlari.
- Warna lorong **digelapkan** untuk dimensi putih (`white_dimension`): garis
  terang lama tidak terlihat di latar putih.

Fase `FLEE` (`FLEE_PLAYER_CONTROL = true`): **pemain tetap memegang kontrol**
(gerak + dash) tapi **semua serangan dimatikan** — arena pindah ke `State.INTRO`,
dan serangan di `BattleArena` dijaga `state != State.FIGHT`. (Dash juga ikut
diblokir di sana, jadi arena melayani dash sendiri lewat `_unhandled_input`.)
Pemain yang menekan tombol serang hanya melihat slot berkedip merah + teks "tidak
ada artinya" — frustrasi Bara jadi frustrasi pemain. Amora melayang mengejar
pelan (tidak melukai), tepi layar memerah makin panik. Lolos = ≥300 px dari Amora
atau sampai tepi arena; kalau `FLEE_TIME` (7 dtk) habis, Bara kabur sendiri (tidak
ada game over — ini jalan cerita). `FLEE_PLAYER_CONTROL = false` = sinematik murni
(Bara langsung kabur sendiri).

**6 Des 2026 (sesi 5) — perubahan atas permintaan pemilik:**
- **Kamera** terkunci ke Amora saat `RISE`/`PHASE3` (`cine_cam_on` di arena), supaya
  perubahan ke amoraV2 terlihat.
- **Tahap `VIDEO`** (`AmoraMasukV3.ogv`, hasil konversi VLC dari mp4; Godot hanya
  memutar Ogg Theora) menggantikan cutscene "Amora menunjuk". Habis video **langsung
  pindah dimensi putih** (`_begin_dimension_shift`). `AmoraCutscene.gd` tidak dipakai
  lagi (file dibiarkan). Kalau `.ogv` tak ada, tahap dilewati.
- **Laser HITAM** di lorong: shader baru `*_dark.gdshader` (`blend_mix`, bukan
  `blend_add` — hitam tak bisa digambar aditif). Dipilih lewat `dark` di
  `LastBossShade`; aktif saat `white_dimension`.
- **Lebih sulit & lama:** `FLEE_TIME` 22 → **50 dtk**, jeda serangan & tanda bahaya
  dipersingkat, scroll 155–240.
- **Variasi baru** (semua punya pemeriksa keadilan di tes): **CATUR** (petak
  selang-seling; langkah lurus satu petak selalu aman, dash dua petak TIDAK),
  **KOMBO** (laser tegak + pita mendatar; `plan_combo`/`combo_safe_exists`),
  **INTI CAHAYA** (bola di petak tetangga; diambil = kebal 2 dtk).

**Gambar fase 3 dari pemilik:** `asset/LastBoss/fase3.png` = **salinan
`amoraV2.png`** (5 Des 2026 sesi 4 — pemilik menyebut "amora v3" tapi file v3 tidak
ada di repo; pemilik setuju memakai amoraV2). Kalau v3 datang, **cukup timpa
`fase3.png`** — tidak perlu ubah kode (`LastBossArt.phase3_texture()`).

## Isi folder

| File | Isi |
|---|---|
| `LastBossArena.gd/.tscn` | Arena bos (turunan `BattleArena`). Mengurus keadaan khusus Bara: **BUTA** & **TERSEDOT** (root), supaya `battle-new/` tetap utuh. Kamera menengahi Bara & bos. Fase kabur: `begin_flee`/`end_flee` + dash sendiri. |
| `LastBoss.gd` | Otak bos: fase ENTER/IDLE/SKILL/DEAD, **teleport + menghindar**, lempar batu, pemilih skill, coroutine tiap skill, perencana gelombang petir, planet raksasa. `use_skill(id)` untuk memaksa (tes/cerita). Memiliki `hands` (tangan cangkang). |
| `CradleHands.gd` | **Tangan cangkang A-Cradle** (penjaga jarak). Anak node bos. |
| `AmoraDefeat.gd` | **Fase 3**: wujud sejati bangkit → Bara kabur → dimensi putih. |
| `LastBossConfig.gd` | **Semua angka.** |
| `LastBossArt.gd` | Potongan/skala/pivot 4 gambar bos + titik mata & tangan + gambar fase 3. |
| `LastBossData.gd` | "Kartu nama" bos untuk bar HP. |
| `LastBossHud.gd` | HUD = **turunan BossHud** (UI sama dengan pertarungan awal) + bar HP Amora, nama skill, chip TERSEDOT/BUTA/MARAH. |
| `LastBossModePanel.gd` | Panel **PILIH MODE** kalah (ulang dari awal / tetap bangkit) sebelum bertarung. |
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
| `hazards/SuperNova.gd` | **LASER SUPER NOVA**: tiang cahaya raksasa lantai → langit, menembus dash, selalu ada celah. |
| `hazards/GiantPlanet.gd` | **AURA KIAMAT** pembuka marah (dulu planet batu; class tetap `LastBossPlanet`). Menjauh atau tumbang. |
| `ChaseRun.gd` | **Lorong kabur** fase 3 (`LastBossChase`): kamera naik, 5 lajur, pemilih serangan yang SELALU menyisakan lajur aman. |
| `ChaseStrike.gd` | Satu serangan lorong: LASER / AURA / DINDING berlubang (tanda → serang → pudar). |
| `LastBossShade.gd` | Pembuat node ber-shader. **Pakai `place()` / `place_laser()`** untuk memindah — menulis `position` langsung menggeser efek setengah ukurannya. |
| `LastBossBloom.gd` | Glow/bloom (HDR 2D) **khusus arena ini**, dinyalakan saat runtime, dipulihkan saat keluar. |
| `shaders/aura_blast` · `danger_zone` · `amora_laser` | Ledakan aura · tanda bahaya (lingkaran/pita) · sinar laser. Semua `blend_add`, warna > 1 supaya kena glow. |
| `tests/` | Tes otomatis (126 cek) + skrip foto layar (termasuk tiap serangan lorong). |

## Kesulitan 5 Des 2026 (sesi 3) — pemilik: "walaupun last boss, masih mudah"

**1. AURA KIAMAT lebih sulit.** Dulu JALAN saja sudah pasti lolos (zona mati 100 px,
waktu terkunci 1,5 dtk = 142 px jalan), jadi tidak ada keputusan apa pun.
- waktu terkunci 1,5 → **0,95 dtk**; zona mati 100 → **118 px**; zona luar 170 → 205 px.
  Jalan hanya menempuh ~90 px < 118 → **JALAN TIDAK CUKUP, harus DASH**.
- **GELOMBANG SUSULAN** (`PLANET_WAVES` 2): setelah ledakan inti, cincin kejut
  menyapu dari zona mati ke tepi zona luar. Tidak mematikan (14 damage) & bisa
  dilewati dash — tujuannya memaksa pemain TERUS menjauh, bukan berhenti di tepi.
- Yang dijaga: selalu ADA jalan selamat (dash dari pusat), tanda tetap raksasa.

**2. BUTA lebih gelap + LAMBAT.**
- lubang pandangan 26 → **17 px**, tepi lembut 14 → 9, luar lubang **hitam total**
  (0,96 → 1,0), dan isi lubang pun diredupkan (`BLIND_INNER_DIM` 0,35).
- kena bola mata = status **SLOW** bawaan battle-new/ (`BLIND_SLOW_MULT` 0,55 selama
  2,5 dtk). Dash tetap bisa dipakai — yang dihukum penglihatan & kecepatan jalan.
- HUD menulis "BUTA + LAMBAT".

**3. KOMBO SKILL (40%).** Saat **JURUS MATA** atau **PORTAL** dipakai, ada peluang
`COMBO_CHANCE` **0,4** (marah 0,6) satu skill lain keluar **BERSAMAAN**.
- Skill kombo berjalan paralel: **tidak** mengambil alih `phase`/pose, jadi bos tetap
  berdiri diam & bisa dilukai — hanya bahayanya bertambah (jendela damage tetap ada).
- `COMBO_POOL` sengaja TIDAK memuat `sweep`/`planet`: keduanya memindahkan bos, jadi
  kalau dikombinasikan badan bos akan "ditarik" dua arah.
- `LastBoss.force_combo` (-1 acak / 0 tidak pernah / 1 selalu) untuk tes & foto.
- HUD menulis "JURUS MATA + LASER SUPER NOVA".

**4. SKILL BARU: LASER SUPER NOVA** (`hazards/SuperNova.gd`, `&"nova"`).
Tiang cahaya **RAKSASA** meletus dari lantai arena sampai ke langit; pemain harus
berdiri di CELAH.
- tanda (1,35 dtk) → tiang tumbuh 0,22 dtk → dinding cahaya 0,75 dtk → pudar.
- 1 tiang = **88 px lebar** (layar cuma 320 px), 3 tiang (4 saat marah), 2 gelombang
  (3 marah). Langit **menggelap** selama skill (`LastBossArena.dim_world`).
- Damage 28 dan **MENEMBUS DASH**: yang menyelamatkan adalah BERDIRI DI CELAH,
  bukan menekan dash. Satu tiang = satu kali kena.
- **Random tapi selalu ada tempat aman:** `plan_nova_lanes` mengacak jalur lalu
  memeriksa `nova_safe_spot`; celah bersih selebar `NOVA_SAFE_GAP` (46 px) dijamin
  ada dan tidak lebih jauh dari `NOVA_SAFE_REACH` (112 px) dari Bara — bisa dicapai
  dengan JALAN saja selama waktu tanda (95 x 1,35 = 128 px). Diuji 200 undian.
- Catatan visual: `intensity` shader sengaja rendah (1,15). Arena ini ber-glow HDR,
  dan nilai tinggi membuat pancaran tiang **membanjiri layar sampai celahnya tidak
  terlihat** — pernah terjadi di foto pertama. Jangan naikkan tanpa melihat foto.

Tes: **193 cek lulus**. Foto: `tests/ShotLastBossHard.tscn` → `_shots/hard_*.png`.

## Permintaan pemilik 5 Des 2026 (sesi 2) — glow, tangan, mode kalah, UI

- **Yang menyala HANYA serangan bos.** Bara & Amora tidak boleh berpendar.
  - `LastBossBloom`: ambang glow 1.02 dan **`GLOW_BLOOM = 0`** (di Godot `glow_bloom`
    memancarkan SELURUH layar tanpa peduli ambang — itu sebab badan ikut menyala).
  - `shaders/no_glow.gdshader` (lewat `LastBossShade.no_glow(rig)`) dipasang ke sprite
    Bara & Amora: warna dijepit ≤ 1,0, jadi kedip "kena serangan" battle-new/ (3–5×)
    tetap memutih tapi tidak memancar. Terukur: tanpa shader piksel 5,36, dengan 1,0.
  - Shader galaksi fase 3 juga dijepit ≤ 1,0.
  - Serangan `_draw` lama diberi `self_modulate = ATTACK_GLOW` (1,3) di
    `LastBoss._spawn_hazard` supaya tetap menyala.
- **Tangan A-Cradle berjangkauan lebih jauh:** `HAND_RANGE` 46 → 62, ancang-ancang di
  72 + tarik 14 px, sapuan menyisir dari 86 px masuk ke 28 px (radius kena 30), jadi
  jangkauan terjauh ~116 px (dulu ~92). Lengan ikut dipanjangkan (`HAND_ARM_SEGMENT`
  46). Tanda ancang-ancang sekarang menggambar lajur sapuan. Dash-tusuk tetap aman
  (`HAND_DWELL` tidak diubah).
- **PILIH MODE sebelum bertarung** (`LastBossModePanel.gd`): kiri/kanan atau 1/2
  memilih, ENTER/klik mulai, dunia beku selama panel terbuka.
  - **ULANG DARI AWAL** (`DefeatMode.RESTART`): Bara tumbang → layar KALAH 2,2 dtk →
    arena dibersihkan & Amora baru masuk dengan HP penuh, **di tempat** (scene tidak
    dimuat ulang, `battle_finished` tidak dikirim, jadi pemanggil tetap menunggu).
  - **TETAP BANGKIT** (`DefeatMode.RESPAWN`): Reyhan menolong, Bara bangkit HP penuh,
    HP Amora tidak pulih.
  - Pemanggil/tes bisa melewati panel: set `defeat_mode` sebelum `add_child`.
    `ask_defeat_mode = false` = tanpa panel (dianggap RESPAWN).
  - Lorong kabur fase 3 tetap "bangkit di tempat" di kedua mode (jalan cerita).
- **UI pertarungan sama dengan pertarungan awal:** `LastBossHud` sekarang turunan
  `BossHud` (seperti `Chapter/ArenaHudBaru.gd` di Bab 1): tabung HP/mana, slot baja,
  potret Bara, bilah HP bos berduri, sorotan nama skill, chip TERSEDOT/BUTA/MARAH.
  Font Poppins dipasang ke HUD lama & panel kontrol.
- Tes: **158 cek lulus** (+ tes panel, dua mode, UI, glow, jangkauan tangan). Bos 1
  86/86, UI Endless 23/23. Foto fitur ini: `tests/ShotLastBossMode.tscn` →
  `_shots/mode_*.png`.

## Shader, glow & lorong kabur (5 Des 2026)

- **Glow hanya di arena ini.** `project.godot` tidak diubah; bos 1 (86 + 66 cek) dan
  battle-new (235 cek) tetap lulus.
- **Planet batu → AURA KIAMAT**: energi terhisap ke pusat, lalu inti putih + gelombang
  kejut bergerigi + plasma ungu. Angka bahaya (radius, damage 200, tembus dash/guard) sama.
- **Lorong kabur**: KIRI/KANAN pindah lajur, DASH lompat dua lajur, tombol serang
  sengaja tidak berguna. 22 dtk, makin lama makin cepat & padat. Bara yang tumbang di
  lorong langsung bangkit di tempat (Reyhan) — kabur adalah jalan cerita, bukan ujian
  yang bisa gagal. Kebal setelah bos tumbang dibatasi 1 dtk supaya lorong benar-benar
  bisa melukai.
- **Belum dishader:** bola mata, portal, petir, laser pamungkas, mata raksasa, lubang
  hitam masih gambar `_draw` lama. Bahan shadernya sudah ada (`LastBossShade`), tinggal
  dipasang satu per satu.

## Penyeimbangan 4 Des 2026 (pemilik: "terlalu mudah")

Pemilik melaporkan **portal hitam & jurus seribu mata tidak pernah kena**. Penyebabnya
matematis, bukan selera — keduanya **lebih lambat dari jalan Bara (95)**, jadi lari
lurus = kebal selamanya. Aturan baru: **tiap serangan harus mengalahkan JALAN, dan
hanya bisa dilewati dengan DASH / reaksi.**

| | Dulu | Sekarang | Kenapa |
|---|---|---|---|
| Bola mata: kecepatan | 82 | **104** (marah 116) | > 95: lari lurus tersusul |
| Bola mata: belokan | 2,3 | **1,5** | tumpul → dash menyamping tetap lolos |
| Portal: tarikan maks | 75 | **125** | > 95 dekat tengah: harus dash |
| Portal: jangkauan | 38 | **52** | |
| Portal: jarak lahir min | 46 | **36** | dulu lahir DI LUAR jangkauannya sendiri |
| Portal: penempatan | acak seluruh arena 960×540 | **2–3 dibidik dekat Bara**, sisanya tersebar 150 px | dulu nyaris mustahil kena |
| Marah: jeda idle | ×0,65 | **×0,3** (≈1 dtk) | spam skill |
| Marah: ancang-ancang | 0,75 | **0,55** | |
| Marah: skill mengulang | ×0,25 | **×0,6** | kadang skill sama beruntun |

**Kenapa spam tetap bisa dikalahkan:** `_try_dodge()` hanya jalan saat IDLE. Saat
memakai skill, Amora **berdiri diam & tidak bisa menghindar** — jadi makin sering
dia menyerang, makin banyak jendela untuk melukainya. Penyeimbangnya sudah ada.

**Perbaikan bug ikutan:** hitungan jeda idle dulu **berhenti selama teleport** (dan bos
selalu teleport sehabis skill), jadi tiap teleport ~0,9 dtk diam-diam menambah jeda.
Sekarang jeda tetap berjalan saat teleport — tanpa ini "spam" tidak pernah terasa.

## Status (5 Des 2026)

**Sudah jadi & terverifikasi (116 cek lulus, foto diperiksa mata):**
- Semua di bawah (status 3 & 4 Des) masih lulus, **plus**:
- **TANGAN CANGKANG A-CRADLE**: tusukan cepat lalu keluar **tidak** membangunkan
  tangan; menempel lama membangunkan & **menampar**; tamparan melukai dan melempar
  Bara keluar dari badan bos (97 px); bos tidak bisa teleport saat tangan bangun.
- **FASE 3**: RISE → GRIP → PHASE3 → FLEE → PUTIH semua berjalan; wujud fase 3
  terukur 3,2× badan biasa; fase kabur aktif dan sinematik tetap selesai dengan
  `battle_finished` (menang).
- Bos 1 fase 1 tetap 86/86 (tidak ada regresi di `battle-new/`).

**Catatan tes:** `GameState.story_mode` (default `true`) membuat Reyhan langsung
membangkitkan Bara saat HP 0 — jadi tes kematian memeriksa sinyal `died`, **bukan**
`is_alive()` setelahnya. Fase `FLEE` menunggu pemain berlari, jadi tes harus
**menggerakkan Bara** (lihat `run_cinematic`), kalau tidak sinematik menunggu
sampai `FLEE_TIME`.

## Status lama (4 Des 2026)

**Sudah jadi & terverifikasi (103 cek lulus, foto diperiksa mata):**
- Semua di bawah (status 3 Des) masih lulus, **plus**:
- Bola mata lebih cepat dari jalan, belokan tumpul; Bara yang diam **tersedot portal** (dulu mustahil).
- Portal dibidik lahir di dalam jangkauan sedotan (40/40), tidak pernah tepat di atas Bara.
- Marah: jeda idle terlama ~1,3 dtk (spam); planet raksasa keluar **sekali** sebagai pembuka.
- Planet: Bara yang diam **tumbang**; yang lari saat terkunci **selamat**; dash & guard di pusat **tidak** menyelamatkan.
- Bos 1 fase 1 tetap 86/86 (tidak ada regresi di `battle-new/`).

**Catatan tes:** `GameState.story_mode` (default `true`) membuat Reyhan langsung
membangkitkan Bara saat HP 0 — jadi tes kematian memeriksa sinyal `died`, **bukan**
`is_alive()` setelahnya.

## Status lama (3 Des 2026)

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

**Sudah dikerjakan (tangan & fase 3 — 5 Des):** lihat bagian "Desain pertarungan"
di atas untuk TANGAN CANGKANG A-CRADLE dan FASE 3.

**Belum / bisa dilanjut:**
1. **Main-tes manual oleh pemilik** — penyeimbangan 4 Des + tangan + fase 3 **belum**
   dicoba manusia. Portal & mata sekarang benar-benar mengancam dan marah = spam
   (pemilik malah menaikkan `IDLE_ENRAGED_MULT` ke 0,1 = sangat ganas), jadi
   kemungkinan **jauh lebih susah**. Kalau kewalahan: naikkan `IDLE_ENRAGED_MULT`,
   turunkan `PORTAL_PULL_SPEED` / `EYE_ORB_SPEED`, turunkan `HP` (1100), atau naikkan
   `ENRAGE_HP_RATIO` (0,4 → 0,5).
2. **Gambar fase 3 dari pemilik** — taruh di `asset/LastBoss/fase3.png` (latar
   transparan, pusat gambar = pusat badan). Otomatis dipakai; tidak perlu ubah kode.
   Selama belum ada, fase 3 memakai wujud galaksi.
3. **Mode fase kabur** — sekarang `FLEE_PLAYER_CONTROL = true` (pemain lari sendiri,
   serangan mati). Kalau pemilik lebih suka sinematik murni, ubah ke `false`.
4. **Lifesteal gundam — BUKAN tugas Claude** (dikerjakan orang lain, kata pemilik).
   Tangan A-Cradle sudah disiapkan supaya tetap masuk akal kalau lifesteal ada:
   dash-tusuk tetap aman, hanya "parkir" yang dihukum. Jangan sentuh ini.
5. **Belum disambung ke alur game** (Management/peta). Cara panggil sama seperti bos 1 —
   lihat komentar atas `LastBossArena.gd`.
6. Bos besar bisa sedikit keluar layar atas saat Bara di bawah; kamera sudah digeser ke
   arah bos (`CAMERA_BOSS_BIAS`), tapi bisa ditala lagi.
7. SFX masih memakai bunyi `ArenaSfx` lama (tembak/hit/tick/dash/spawn). Kalau mau,
   tambah SFX khusus (petir, teleport, mata raksasa, planet, tamparan tangan) di
   `asset/SFX/` lalu panggil dari masing-masing.
8. Ide dari video referensi yang **belum** dibuat: hujan meteor melengkung, nova putih
   seluruh layar, terjangan melesat (bos jadi garis panjang), dua cakram spiral berputar,
   lorong aman berpola.
