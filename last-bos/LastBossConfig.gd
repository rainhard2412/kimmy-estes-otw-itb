class_name LastBossConfig
extends RefCounted
## SEMUA angka pertarungan Bos Terakhir ada di sini. Mau lebih ganas / lebih
## gampang? Ubah di file ini saja.
##
## Satuan: jarak = pixel (layar 320x180, arena 960x540), waktu = detik.
## Patokan Bara (battle-new/ArenaConfig.gd): HP 60, kecepatan 95 px/dtk,
## dash 300 px/dtk (kebal ~0.38 dtk), serangan dasar 5 damage.

# ------------------------------------------------------------------ nama & badan

const BOSS_NAME := "AMORA"
const HP := 120
const SCORE := 5000
## Dorongan yang diterima (bos berat, nyaris tidak tergeser).
const KNOCKBACK_TAKEN := 0.05
## Lama muncul (kebal, melayang masuk sambil memudar).
const ENTER_TIME := 1.8
## Di bawah rasio HP ini bos marah: jeda lebih pendek, serangan lebih banyak.
const ENRAGE_HP_RATIO := 0.4

# ------------------------------------------------------------------ gerak

const MOVE_SPEED := 38.0
const MOVE_ACCEL := 90.0
## Jarak ideal ke Bara saat melayang (idle). Layar cuma 180 px tinggi dan bos
## ~93 px, jadi jangan terlalu jauh atau bos keluar layar.
const ORBIT_RANGE := 88.0
## Kecepatan mengitari Bara (radian/detik).
const ORBIT_SPIN := 0.35

# ------------------------------------------------------------------ IDLE: lempar batu planet kecil (serangan dasar)

## Lama idle (diacak MIN..MAX) sebelum memakai skill berikutnya.
const IDLE_MIN := 3.2
const IDLE_MAX := 4.6
## Saat MARAH jeda dipotong banyak: bos nyaris terus-menerus memakai skill
## ("spam"). Masih bisa dikalahkan karena selama memakai skill bos BERDIRI DIAM
## dan tidak bisa teleport menghindar (_try_dodge hanya jalan saat idle) — jadi
## makin sering dia menyerang, makin banyak jendela untuk melukainya.
const IDLE_ENRAGED_MULT := 0.1
## Idle pertama setelah masuk.
const FIRST_IDLE := 2.5
## Tiap sekian detik selama idle, bos melempar satu rentetan batu.
const ROCK_INTERVAL := 1.25
const ROCK_INTERVAL_ENRAGED := 0.85
const ROCK_COUNT := 3
const ROCK_COUNT_ENRAGED := 5
## Sebaran kipas lemparan (radian, total).
const ROCK_SPREAD := 0.5
const ROCK_SPEED := 125.0
const ROCK_DAMAGE := 6
const ROCK_KNOCKBACK := 110.0
const ROCK_RADIUS := 5.5
const ROCK_LIFE := 4.0

# ------------------------------------------------------------------ skill (umum)

## Ancang-ancang sebelum skill (pose skill + tanda "!"). Tidak bisa dibatalkan.
const SKILL_WINDUP := 1.0
const SKILL_WINDUP_ENRAGED := 0.55
## Bobot acak tiap skill. Skill yang baru dipakai ditekan (x REPEAT_PENALTY)
## supaya tidak sering berulang.
const SKILL_WEIGHTS := {
	&"eye": 1.0,
	&"portal": 1.0,
	&"lightning": 1.0,
	&"sweep": 0.9,
	&"bigeye": 0.9,
	&"blackhole": 1.0,
	&"nova": 1.0,
}
## Pengali bobot skill yang barusan dipakai. Saat marah lebih longgar: skill
## yang sama kadang keluar dua kali beruntun (terasa panik/spam).
const SKILL_REPEAT_PENALTY := 0.25
const SKILL_REPEAT_PENALTY_ENRAGED := 0.6

# ------------------------------------------------------------------ KOMBO SKILL (5 Des 2026)
# Permintaan pemilik: "last boss masih mudah". Saat memakai skill MATA atau
# PORTAL, ada PELUANG skill lain keluar BERSAMAAN (dua serangan sekaligus).
# Skill kombo berjalan paralel (tidak mengambil alih fase/pose bos), jadi hanya
# menambah bahaya — bos tetap diam & bisa dilukai selama memakainya.
## Peluang muncul skill kombo saat MATA/PORTAL dipakai.
const COMBO_CHANCE := 0.4
## Saat marah, lebih sering lagi.
const COMBO_CHANCE_ENRAGED := 0.6
## Skill yang BOLEH jadi partner kombo: hanya yang tidak memindah/teleport bos
## (bukan sweep/planet), supaya badan bos tetap diam dan adil. SUPER NOVA juga
## DIKECUALIKAN (permintaan pemilik 5 Des 2026 sesi 4): nova hanya boleh keluar
## SENDIRIAN — mata/portal tidak boleh mensummonnya, karena nova punya animasi
## muncul khusus (hitam-putih seluruh layar) yang tidak masuk akal kalau tumpang
## tindih dengan skill lain.
const COMBO_POOL: Array[StringName] = [&"eye", &"portal", &"lightning", &"bigeye", &"blackhole"]
## Skill yang MEMICU kemungkinan kombo saat dipakai.
const COMBO_TRIGGERS: Array[StringName] = [&"eye", &"portal"]

# ------------------------------------------------------------------ skill: MATA (bola merah pengejar -> BUTA)

const EYE_ORBS := 12
const EYE_ORBS_ENRAGED := 16
## Jeda keluar antar bola (bola keluar beruntun dari mata).
const EYE_LAUNCH_GAP := 0.07
## Bola menyembur keluar dulu (tidak mengejar) selama ini, lalu mengejar.
const EYE_BURST_SPEED := 120.0
const EYE_BURST_TIME := 0.4
## Kecepatan mengejar. Sedikit LEBIH CEPAT dari Bara (95): lari lurus TIDAK
## melepaskan diri (dulu 82 -> bola selalu tertinggal, skillnya sia-sia).
## Imbangannya: belokan dibuat TUMPUL (EYE_ORB_TURN), jadi jalannya melengkung
## lebar dan DASH menyamping tetap melepasnya. Cepat + tumpul, bukan lambat + tajam.
const EYE_ORB_SPEED := 104.0
const EYE_ORB_SPEED_ENRAGED := 116.0
const EYE_ORB_ACCEL := 140.0
## Belokan maksimal (radian/detik). Sengaja TUMPUL supaya bola yang lebih cepat
## itu tetap bisa dikelabui: dash menyamping membuat bola melebar melewati Bara.
const EYE_ORB_TURN := 1.5
const EYE_ORB_LIFE := 5.0
const EYE_ORB_RADIUS := 3.5
const EYE_ORB_DAMAGE := 3
## Skill selesai sekian detik setelah bola terakhir keluar (bolanya tetap hidup).
const EYE_AFTER := 1.5
## BUTA: layar gelap kecuali lingkaran kecil di sekitar Bara.
const BLIND_TIME := 5.0
## Kena lagi saat masih buta = tambah sekian detik (maks BLIND_MAX).
const BLIND_EXTRA := 1.0
const BLIND_MAX := 8.0
## Jari-jari lingkaran yang masih terlihat (px layar, layar tingginya 180).
## (5 Des 2026, pemilik: "lebih gelap lagi" — dulu 26 / 14 / 0.96.)
const BLIND_RADIUS := 17.0
const BLIND_SOFT := 9.0
## Kegelapan di luar lingkaran (1.0 = hitam total).
const BLIND_DARKNESS := 1.0
## Lingkaran yang terlihat pun ikut diredupkan sebanyak ini (0 = terang biasa).
const BLIND_INNER_DIM := 0.35
## LAMBAT saat kena bola mata: kecepatan gerak Bara dikali ini selama
## BLIND_SLOW_TIME detik (status SLOW bawaan battle-new/, dash tetap jalan).
const BLIND_SLOW_MULT := 0.55
const BLIND_SLOW_TIME := 2.5

# ------------------------------------------------------------------ skill: PORTAL HITAM (tersedot -> tidak bisa bergerak)

const PORTAL_COUNT := 10
const PORTAL_COUNT_ENRAGED := 11
const PORTAL_SPAWN_GAP := 0.09
## Portal membuka (tanda, belum menyedot).
const PORTAL_OPEN_TIME := 0.8
## Portal terbuka dan menyedot selama ini.
const PORTAL_ACTIVE_TIME := 3.6
const PORTAL_CLOSE_TIME := 0.35
## Ukuran lubang hitam (gambar).
const PORTAL_RADIUS := 13.0
## Jangkauan sedotan. Masuk sini = ditarik ke tengah.
const PORTAL_PULL_RADIUS := 56.0
## Sampai di tengah = tertangkap.
const PORTAL_CAPTURE_RADIUS := 9.0
## Tarikan terkuat (di dekat tengah). DI ATAS kecepatan Bara (95): dekat tengah,
## jalan saja tidak cukup — harus DASH keluar. Dulu 75 (selalu kalah dari Bara,
## jadi portal tidak pernah menangkap siapa pun).
const PORTAL_PULL_SPEED := 125.0
## Tarikan di TEPI jangkauan = PULL_SPEED x ini. Di tepi masih bisa lari keluar
## (125 x 0.45 = 56 < 95), makin ke tengah makin tidak bisa.
const PORTAL_PULL_EDGE := 0.45
## Portal tidak muncul sedekat ini dari Bara (supaya tidak langsung tersedot).
## Sengaja LEBIH KECIL dari PULL_RADIUS: Bara lahir DI DALAM tepi sedotan, dan
## harus segera bereaksi. (Dulu 46 > jangkauan 38: portal lahir di luar
## jangkauannya sendiri.) Masih jauh dari tengah, dan portal butuh
## PORTAL_OPEN_TIME sebelum menyedot, jadi selalu sempat kabur.
const PORTAL_MIN_PLAYER_DIST := 36.0
## Satu portal SELALU dibidik ke dekat Bara (yang lain acak di arena). Tanpa ini
## portal acak di arena 960x540 hampir tidak pernah mengenai Bara.
const PORTAL_AIMED := 2
const PORTAL_AIMED_ENRAGED := 3
const PORTAL_AIM_DIST_MAX := 48.0
## Portal acak lainnya muncul di sekitar Bara (bukan seluruh arena).
const PORTAL_SCATTER := 150.0
const PORTAL_MIN_GAP := 34.0
const PORTAL_DAMAGE := 4
const PORTAL_AFTER := 1.0
## Lama tidak bisa bergerak setelah tersedot (permintaan desain: 2 detik).
const ROOT_TIME := 2.0
## Setelah lepas, kebal sedotan sebentar (tidak langsung tersedot lagi).
const ROOT_IMMUNE := 1.2

# ------------------------------------------------------------------ skill: PETIR (sinar diagonal menyilang beruntun)
# Gaya video referensi: garis tanda TIPIS dulu (banyak, membentuk jaring),
# lalu tiap garis menyala jadi pita lebar berinti putih + glow biru + percikan
# bintang. Arah bebas (miring segala sudut), bukan cuma horizontal/vertikal.

const LIGHTNING_WAVES := 6
const LIGHTNING_WAVES_ENRAGED := 8
const LIGHTNING_WAVE_GAP := 0.85
const LIGHTNING_WAVE_GAP_ENRAGED := 0.7
## Sinar per gelombang (satu selalu lewat posisi Bara sekarang).
const LIGHTNING_PER_WAVE := 4
const LIGHTNING_PER_WAVE_ENRAGED := 4
## Sinar dalam satu gelombang menyambar beruntun, bukan serentak (lebih hidup).
const LIGHTNING_STAGGER := 0.09
## Sinar acak lewat titik sejauh paling banyak segini dari Bara (supaya terlihat
## di layar 320x180, bukan di ujung arena yang tidak kelihatan).
const LIGHTNING_SCATTER := 95.0
## Garis tanda sebelum petir menyambar. Cukup untuk lari ~90 px.
const LIGHTNING_TELEGRAPH := 0.95
## Lama petir aktif (berbahaya).
const LIGHTNING_STRIKE := 0.22
const LIGHTNING_FADE := 0.35
## Setengah lebar sinar.
const LIGHTNING_HALF_WIDTH := 9.0
## Pola "berani": sinar boleh menyilang bebas, tapi tiap gelombang DIJAMIN ada
## titik aman dalam jarak segini dari Bara (bisa dicapai selama tanda).
const LIGHTNING_SAFE_RADIUS := 70.0
## Damage BESAR (Bara HP 60 -> 3 kali kena = kalah).
const LIGHTNING_DAMAGE := 22
const LIGHTNING_KNOCKBACK := 140.0
## Jumlah percikan bintang saat menyambar.
const LIGHTNING_SPARKS := 9

# ------------------------------------------------------------------ TELEPORT (gerak idle + menghindar)
# Gaya video RISE ASPIRANT: badan melar ke samping + bayangan merah/biru
# (blur), hilang sebentar, lalu muncul dengan ledakan bintang + bola cahaya
# putih yang memudar jadi badan.

## Badan melar & memudar.
const TELEPORT_VANISH := 0.2
## Kosong (bos tidak ada, kebal). Titik tujuan sudah ditandai kilauan.
const TELEPORT_GONE := 0.38
## Bola cahaya -> badan terbentuk.
const TELEPORT_APPEAR := 0.3
## Saat idle bos tidak lagi melayang pelan: berpindah tiap sekian detik.
const TELEPORT_IDLE_MIN := 1.7
const TELEPORT_IDLE_MAX := 2.6
const TELEPORT_IDLE_ENRAGED_MULT := 0.7
## Jarak lompatan minimal dari posisi lama.
const TELEPORT_MIN_HOP := 60.0
## Jarak tujuan ke Bara (bos selalu muncul di atas Bara, tidak menindih).
const TELEPORT_NEAR := 70.0
const TELEPORT_FAR := 100.0
## MENGHINDAR: peluru Bara mendekat / Bara menerjang -> bos teleport.
## Paling sering sekali tiap sekian detik (supaya bos tetap bisa dilukai).
const DODGE_COOLDOWN := 4.0
## Peluru Bara sedekat ini dan mengarah ke bos -> menghindar.
const DODGE_SENSE := 34.0

# ------------------------------------------------------------------ skill: LASER PAMUNGKAS (sinar raksasa berputar)
# Seperti ultimate: bos teleport ke dekat Bara, mengumpulkan tenaga, lalu
# menembakkan sinar RAKSASA yang BERPUTAR mengelilingi dirinya. Bara harus
# berlari MEMUTARI bos searah putaran (panah di tanda menunjukkan arahnya).
# Marah: dua sinar berlawanan arah (180 derajat).
#
# Hitungan adil: Bara (95 px/dtk) di jarak r dari bos berputar 95/r rad/dtk.
# Sinar berputar ULT_OMEGA rad/dtk, jadi Bara selalu menang selama
# r < 95 / ULT_OMEGA (~86 px saat marah). Bos muncul ULT_BOSS_DIST dari Bara.

## Mengumpulkan tenaga (tanda: garis awal + panah arah putaran).
const ULT_CHARGE := 1.3
## Setengah lebar sinar (besar, seperti ultimate).
const ULT_HALF_WIDTH := 16.0
const ULT_LENGTH := 900.0
## Kecepatan putar (radian/detik).
const ULT_OMEGA := 0.95
const ULT_OMEGA_ENRAGED := 1.1
## Total putaran (radian). Normal: satu putaran penuh. Marah: 2 sinar x 3/4.
const ULT_TURN := TAU
const ULT_TURN_ENRAGED := TAU * 0.75
const ULT_BEAMS := 1
const ULT_BEAMS_ENRAGED := 2
## Sinar mulai sedikit DI BELAKANG Bara (searah putaran) -> Bara harus segera
## mulai berlari. Dalam radian.
const ULT_START_LEAD := 0.9
## Inti cahaya di badan bos juga berbahaya (tidak bisa "menempel" di bos).
const ULT_CORE_RADIUS := 22.0
const ULT_DAMAGE := 14
## Kena lagi paling cepat tiap sekian detik.
const ULT_HIT_CD := 0.55
const ULT_KNOCKBACK := 160.0
## Bos teleport sejauh ini di atas Bara sebelum menembak.
const ULT_BOSS_DIST := 75.0
## Bos menjauhi tepi arena sejauh ini (Bara butuh ruang untuk memutar).
const ULT_EDGE_MARGIN := 110.0
const SWEEP_AFTER := 0.5

# ------------------------------------------------------------------ skill: MATA RAKSASA (menatap -> sorot)
# Video RISE ASPIRANT 5:02: mata raksasa memenuhi layar, pupil spiral. Pupil
# mengikuti Bara, lingkaran bidik membuntuti, lalu TERKUNCI dan sorot meledak.

## Kelopak membuka / menutup.
const BIGEYE_OPEN := 0.7
const BIGEYE_CLOSE := 0.45
## Ukuran mata (px dunia; layar 320x180, jadi hampir penuh layar).
const BIGEYE_SIZE := Vector2(300.0, 150.0)
## Jumlah tatapan.
const BIGEYE_STARES := 3
const BIGEYE_STARES_ENRAGED := 4
## Lingkaran bidik membuntuti Bara selama ini. Cincin hitung mundur menyempit
## ke lingkaran bidik -> saat bertemu, bidik TERKUNCI: itu tanda untuk DASH.
const BIGEYE_TRACK := 1.0
const BIGEYE_TRACK_ENRAGED := 0.8
## Kecepatan bidik LEBIH CEPAT dari Bara (95): jalan biasa tidak bisa lepas.
const BIGEYE_TRACK_SPEED := 110.0
## Terkunci sebentar saja sebelum meledak. Jalan 0.22 dtk = 21 px (tidak cukup
## keluar dari 34+9 px), dash = ~54 px (cukup) -> HARUS dash.
const BIGEYE_LOCK := 0.22
const BIGEYE_BLAST_RADIUS := 34.0
const BIGEYE_DAMAGE := 16
const BIGEYE_KNOCKBACK := 150.0
## Tiap ledakan memercikkan serpihan merah ke segala arah.
const BIGEYE_SHARDS := 8
const BIGEYE_SHARD_SPEED := 70.0
const BIGEYE_SHARD_DAMAGE := 4
const BIGEYE_GAP := 0.25

# ------------------------------------------------------------------ skill: LUBANG HITAM (laser pink)
# Video referensi (Lunar Veil 0:20-0:30): lubang hitam berkorona ungu-biru,
# pilar putih tipis menembusnya, menembakkan LASER PINK tebal bergantian ke
# arah Bara. Di akhir runtuh lalu MELEDAK putih.
#
#   membuka  -> menembak laser beberapa kali (garis bidik dulu) -> runtuh
#   (cincin ledakan berkedip) -> ledakan putih

const BH_COUNT := 2
const BH_COUNT_ENRAGED := 3
const BH_SPAWN_GAP := 0.35
## Jarak lubang dari Bara saat muncul.
const BH_DIST_MIN := 90.0
const BH_DIST_MAX := 135.0
const BH_MIN_GAP := 80.0
const BH_RADIUS := 11.0
const BH_OPEN := 0.7
## Laser per lubang.
const BH_SHOTS := 3
const BH_SHOTS_ENRAGED := 4
## Garis bidik: mengikuti Bara sebagian waktu, lalu terkunci & berkedip.
const BH_AIM := 0.7
const BH_AIM_LOCK := 0.3
const BH_FIRE := 0.32
const BH_SHOT_GAP := 0.25
const BH_LASER_HALF_WIDTH := 7.0
const BH_LASER_LENGTH := 900.0
const BH_LASER_DAMAGE := 12
const BH_LASER_KNOCKBACK := 110.0
## Tarikan pelan (lebih lemah dari Bara 95) selama lubang aktif.
const BH_PULL_RADIUS := 110.0
const BH_PULL_SPEED := 32.0
## Runtuh: cincin jangkauan ledakan berkedip, lalu meledak.
const BH_COLLAPSE := 0.7
const BH_BLAST_RADIUS := 46.0
const BH_BLAST_DAMAGE := 14

# ------------------------------------------------------------------ skill: AURA KIAMAT (sekali, saat mulai marah)
# Dipakai SEKALI PERSIS saat bos masuk mode marah, sebagai "serangan pembuka
# kemarahan". Amora mengumpulkan energi di satu titik lalu AURANYA MELEDAK;
# pemain harus MENJAUH sejauh mungkin atau mati.
# (Dulu berupa planet batu yang jatuh — diganti aura ber-shader atas permintaan
# pemilik. Nama const & class masih PLANET_* / LastBossPlanet.)
#
#   bidik   tanda bahaya raksasa mengikuti Bara, lalu TERKUNCI
#   isi     energi berkumpul (cahaya terhisap ke pusat), tanda makin terang
#   ledak   di dalam KILL_RADIUS = damage mematikan (menembus dash DAN guard,
#           karena yang menyelamatkan adalah JARAK); di luar itu sampai
#           BLAST_RADIUS = damage biasa + terlempar jauh
#
## Bidikan mengikuti Bara selama PLANET_AIM, lalu TERKUNCI selama PLANET_LOCK
## sebelum jatuh.
##
## PENYEIMBANGAN 5 Des 2026 (pemilik: "masih sangat mudah dihindari").
## Dulu: AIM 1,1 + LOCK 1,5 dtk, zona mati 100 px → jalan saja (95 px/dtk) sudah
## pasti lolos dengan sisa setengah detik, jadi tidak ada keputusan apa pun.
## Sekarang:
##   - waktu kabur dipotong: LOCK 1,5 → 0,95 dtk. Jalan lurus dari pusat hanya
##     menempuh ~90 px, KURANG dari zona mati 118 px → jalan saja TIDAK CUKUP.
##   - DASH (330 px/dtk selama 0,26 dtk ~ 86 px + sisa jalan) cukup: jadi
##     serangan ini sekarang menuntut dash / sudah bergerak lebih awal.
##   - setelah meledak ada GELOMBANG SUSULAN (PLANET_WAVES) yang memuai keluar,
##     jadi tidak bisa "berhenti tepat di tepi zona" lalu santai.
## Yang dijaga: masih selalu ADA jalan selamat (dash dari pusat, atau sudah di
## luar zona), dan tandanya tetap raksasa & terlihat dari awal.
const PLANET_AIM := 1.0
const PLANET_LOCK := 0.95
## Sisa dari versi planet batu (tidak dipakai aura ber-shader). Dibiarkan supaya
## angka lama tidak hilang kalau versi batu mau dipulihkan.
const PLANET_RADIUS := 86.0
## Zona MEMATIKAN: di dalam sini damage sangat besar (praktis mati).
const PLANET_KILL_RADIUS := 118.0
## Zona luar: masih sakit + terlempar, tapi tidak mematikan.
const PLANET_BLAST_RADIUS := 205.0
## Damage di zona mematikan. MENEMBUS dash (on_enemy_piercing_hit), dan cukup
## besar supaya GUARD juga tidak menyelamatkan: guard menahan 70% damage
## (ArenaConfig.GUARD_DAMAGE_TAKEN 0.3), jadi 200 x 0.3 = 60 = HP penuh Bara.
## Satu-satunya jalan selamat: MENJAUH.
const PLANET_KILL_DAMAGE := 200
## Damage di zona luar (tidak mematikan dari HP penuh).
const PLANET_EDGE_DAMAGE := 18
const PLANET_KNOCKBACK := 420.0
## Lama energi berkumpul setelah titik terkunci, tepat sebelum MELEDAK.
const PLANET_FALL := 0.85
## Bara api sisa setelah meledak.
const PLANET_AFTER := 1.2

## GELOMBANG SUSULAN: setelah ledakan inti, cincin kejut memuai keluar sebanyak
## ini. Tiap cincin menyapu dari zona mati ke tepi zona luar, jadi pemain tidak
## bisa berhenti tepat di tepi zona lalu santai — harus terus menjauh. Cincin
## TIDAK mematikan (damage tepi) dan BISA dilewati dengan dash.
const PLANET_WAVES := 2
## Jeda antar gelombang susulan.
const PLANET_WAVE_GAP := 0.55
## Lama satu cincin menyapu dari dalam ke luar.
const PLANET_WAVE_SWEEP := 0.5
## Tebal cincin (px) — bagian yang berbahaya.
const PLANET_WAVE_THICK := 26.0
const PLANET_WAVE_DAMAGE := 14

# ------------------------------------------------------------------ skill: LASER SUPER NOVA (tiang raksasa dari bawah ke atas)
# Permintaan pemilik 5 Des 2026: "laser super nova yang keluar dari bawah sampai
# atas map, player harus dodge, muncul random tapi tetap ada tempat save-nya,
# dan SANGAT BESAR supaya terlihat seperti skill dewa."
#
#   isi     seluruh arena menggelap, energi terhisap ke lantai, garis tanah
#           menyala di tiap jalur yang akan meletus (tanda SELEBAR lasernya)
#   bangkit tiang cahaya TUMBUH dari lantai ke langit (sangat cepat)
#   murka   tiang penuh: dinding cahaya setinggi layar. Damage BESAR, dan
#           damage itu MENEMBUS DASH (dinding tidak bisa "ditembus" dengan
#           kebal sesaat — yang menyelamatkan adalah BERDIRI DI CELAH)
#   pudar   tiang menyusut, tidak berbahaya
#
## ATURAN KEADILAN (dijaga tes): jalur diacak, tapi `plan_nova_lanes` SELALU
## menyisakan celah selebar NOVA_SAFE_GAP, dan jaraknya dari Bara tidak lebih
## dari NOVA_SAFE_REACH px — jadi selalu bisa dicapai dengan jalan biasa selama
## waktu tanda (NOVA_TELEGRAPH). Random tapi tidak pernah mustahil.
## Setengah lebar satu tiang (px dunia). SANGAT BESAR: 1 tiang = 88 px lebar,
## lebih dari seperempat layar (layar 320 px lebar). Tidak dibuat lebih lebar
## dari ini karena 3-4 tiang sekaligus harus tetap menyisakan celah yang
## TERLIHAT — kalau tiangnya memenuhi layar, pemain tidak bisa membaca celahnya.
const NOVA_HALF_WIDTH := 44.0
## Jumlah tiang per gelombang.
const NOVA_PILLARS := 3
const NOVA_PILLARS_ENRAGED := 4
## Gelombang per pemakaian skill.
const NOVA_WAVES := 2
const NOVA_WAVES_ENRAGED := 3
## Jeda antar gelombang (tanda gelombang berikutnya muncul setelah ini).
const NOVA_WAVE_GAP := 1.5
const NOVA_WAVE_GAP_ENRAGED := 1.1
## Lama TANDA sebelum tiang meletus. Harus cukup untuk berjalan ke celah
## terdekat: NOVA_SAFE_REACH / 95 px/dtk + waktu bereaksi.
const NOVA_TELEGRAPH := 1.35
const NOVA_TELEGRAPH_ENRAGED := 1.1
## Tiang tumbuh dari lantai ke langit secepat ini (detik) — terasa meletus.
const NOVA_RISE := 0.22
## Lama tiang penuh & berbahaya.
const NOVA_HOLD := 0.75
## Tiang menyusut & memudar.
const NOVA_FADE := 0.45
## Damage tiang. MENEMBUS DASH (seperti AURA KIAMAT): yang menyelamatkan adalah
## berdiri di celah, bukan menekan dash. 28 = Bara (60 HP) tumbang dalam 3 kena.
const NOVA_DAMAGE := 28
const NOVA_KNOCKBACK := 260.0
## CELAH AMAN: lebar celah bersih yang selalu disisakan (px). Bara radius 9,
## jadi 46 px = ruang longgar untuk berdiri, bukan celah setipis rambut.
const NOVA_SAFE_GAP := 46.0
## Celah aman terdekat tidak boleh lebih jauh dari ini dari Bara (px).
## 95 px/dtk x NOVA_TELEGRAPH (1,35) = 128 px, jadi 112 px = selalu terjangkau
## dengan JALAN saja, dan jauh lebih longgar kalau dash.
const NOVA_SAFE_REACH := 112.0
## Seluruh arena menggelap sebanyak ini selama skill (biar terasa "skill dewa").
const NOVA_DIM := 0.45

# ------------------------------------------------------------------ TANGAN CANGKANG A-CRADLE (penjaga jarak)
# Amora keluar dari cangkang A-Cradle; sepasang tangan cangkang itu masih
# melindunginya. Kalau Bara MENEMPEL di badan Amora terlalu lama, tangan bangun
# dari belakang bos lalu MENAMPAR dengan dorongan jauh.
#
#   TIDUR   tangan tidak terlihat (di belakang bos)
#   BANGUN  Bara di dalam HAND_RANGE selama HAND_DWELL -> tangan muncul mengepal
#   ANCANG  tangan terbuka & tertarik ke belakang (tanda, masih belum melukai)
#   TAMPAR  telapak menyapu ke arah Bara: melukai + DORONGAN JAUH
#   PULIH   tangan kembali ke belakang bos, lalu jeda HAND_COOLDOWN
#
## ATURAN DESAIN: HAND_DWELL harus LEBIH LAMA dari dash-tusuk Bara
## (ArenaConfig.SKILL1_DASH_TIME = 0,26 dtk). Jadi masuk-tusuk-keluar tetap
## aman; yang dihukum HANYA "parkir" di badan bos. Jangan turunkan di bawah 0,4.
const HAND_DWELL := 0.5
## Jangkauan "menempel": sejauh ini dari pusat bos dihitung menempel.
## (5 Des 2026, pemilik: jangkauan tangan dibuat lebih jauh — dulu 46.)
const HAND_RANGE := 62.0
## Tangan muncul dari belakang bos.
const HAND_WAKE := 0.22
## Ancang-ancang tamparan (tanda: tangan terbuka & tertarik). Cukup untuk dash keluar.
const HAND_WINDUP := 0.45
## Sapuan telapak (jendela berbahaya).
const HAND_SLAP := 0.22
## Tangan kembali ke belakang bos.
const HAND_RECOVER := 0.35
## Jeda sebelum tangan bisa menampar lagi (bos tetap bisa didekati).
const HAND_COOLDOWN := 2.5
const HAND_COOLDOWN_ENRAGED := 1.6
## Jangkauan tamparan (radius telapak saat menyapu).
const HAND_HIT_RADIUS := 30.0
const HAND_DAMAGE := 8
## DORONGAN JAUH: jarak dorongan = nilai ini / knock_drag (7.0), jadi
## 620 / 7 ~ 89 px — Bara terlempar keluar dari badan bos, bukan cuma tergeser.
const HAND_KNOCKBACK := 620.0
## Besar gambar tangan di layar (gambar aslinya 256x512).
const HAND_SCALE := 0.085
## Jarak telapak dari pusat bos saat beristirahat / mengancam / menampar.
## Sapuan berjalan dari JANGKAUAN (READY + HAND_PULL) masuk ke STRIKE, jadi
## seluruh lajur di antaranya kena — Bara yang menempel di badan maupun yang
## berdiri agak jauh sama-sama tersapu. Jangkauan terjauh ~ 86 + 30 px.
const HAND_REST_DIST := 16.0
const HAND_READY_DIST := 72.0
const HAND_PULL := 14.0
const HAND_STRIKE_DIST := 28.0
## Panjang satu ruas lengan (2 ruas). Harus cukup untuk menjangkau
## READY + PULL dari pundak, kalau tidak lengan "putus" dari telapak.
const HAND_ARM_SEGMENT := 46.0

# ------------------------------------------------------------------ FASE 3: AMORA SEJATI (Bara kabur di lorong berlajur)
# Saat HP Amora habis dia TIDAK mati: wujud sejatinya bangkit (AmoraDefeat.gd
# tahap RISE/GRIP/PHASE3), lalu Bara KABUR menyusuri lorong lurus ke atas
# sementara Amora menembaki dari belakang.
#
# KAMERA NAIK: layar bergerak terus ke atas (auto-scroll). Bara berada di salah
# satu LAJUR; pindah lajur untuk menghindari laser & ledakan aura. Serangan
# TIDAK berguna (arena keluar dari State.FIGHT) — yang tersisa hanya menghindar.
#
## Jumlah lajur. Ganjil supaya ada lajur tengah.
const LANES := 5
## Jarak antar lajur (px). 5 lajur x 54 = 216 px, pas di layar 320 px lebar.
const LANE_GAP := 54.0
## BARIS (ketinggian): permintaan pemilik 5 Des 2026 sesi 4 — "player bukan hanya
## kanan kiri tapi bisa naik turun juga untuk menghindari serangannya." Bara bisa
## pindah ATAS/BAWAH di antara ROWS baris (relatif garis dasar lorong yang naik),
## jadi serangan bisa menutup lajur ATAU baris. Ganjil = ada baris tengah.
const ROWS := 3
## Jarak antar baris (px layar dunia).
const ROW_GAP := 46.0
## Lama Bara pindah satu baris (detik).
const ROW_SHIFT := 0.14
## Lama Bara pindah satu lajur (detik). Pendek = terasa tangkas.
const LANE_SHIFT := 0.16
## Kecepatan kamera/lorong naik (px/dtk). Makin cepat = makin panik.
const SCROLL_SPEED := 155.0
const SCROLL_SPEED_END := 240.0
## Lama seluruh fase kabur (detik) sebelum Bara lolos.
## 6 Des 2026: pemilik minta kejar-kejaran LUMAYAN LAMA (dulu 22 dtk).
const FLEE_TIME := 50.0
## Jeda antar serangan di lorong (diacak). Makin ke akhir makin pendek.
const LANE_ATTACK_GAP := Vector2(1.05, 1.5)
const LANE_ATTACK_GAP_END := Vector2(0.55, 0.85)
## Tanda bahaya sebelum serangan mengenai lajur (detik). Cukup untuk pindah.
const LANE_TELEGRAPH := 0.8
const LANE_TELEGRAPH_END := 0.55
## Lama serangan berbahaya setelah tanda habis.
const LANE_STRIKE := 0.4
## Damage serangan lorong. Bara HP 60; kena 3x = tumbang, jadi masih ada maaf.
const LANE_DAMAGE := 20
const LANE_KNOCKBACK := 120.0
## Wujud fase 3 membesar sampai sekian kali ukuran normal.
const PHASE3_GROW := 3.2
## Amora membayang di belakang Bara selama lorong (px di bawah layar).
const PHASE3_CHASE_BEHIND := 150.0
## Setelah Bara lolos: layar memutih lalu selesai.
const FLEE_WHITEOUT := 1.2
## true  = pemain memegang kontrol & harus menghindar sendiri.
## false = sinematik murni: Bara lolos sendiri tanpa lorong.
const FLEE_PLAYER_CONTROL := true

# ------------------------------------------------------------------ ABA-ABA / LOADING TIAP SKILL (5 Des 2026 sesi 4)
# Permintaan pemilik: "tiap skill ada loading-nya dulu atau gerakan dulu sebelum
# skill." Tiap skill punya animasi pembuka khas SEBELUM bahayanya keluar. Ini
# TAMBAHAN di atas SKILL_WINDUP (pose + getar), jadi skill tidak langsung
# meledak. Durasi sengaja pendek supaya tidak terasa lamban (pemilik: "jangan
# langsung lama skillnya langsung keluar").

## MATA: partikel merah berputar mengelilingi Amora lalu TERHISAP ke matanya,
## baru bola-bola keluar. Lama putaran partikel sebelum bola pertama.
const EYE_CHARGE_TIME := 0.75
## Jumlah partikel merah yang mengitari lalu masuk ke mata.
const EYE_CHARGE_PARTICLES := 18
## Jari-jari awal cincin partikel (px dunia) sebelum terhisap ke mata.
const EYE_CHARGE_RADIUS := 52.0

## LUBANG HITAM: Amora LENYAP (tersedot "masuk ke lubang") selama BH_HIDE_TIME,
## lalu lubang-lubang muncul dengan aba-aba dan Amora muncul lagi saat itu.
## Selama bersembunyi dia kebal (tidak ada badan untuk dikenai).
const BH_HIDE_TIME := 0.45
## Jumpscare saat laser lubang hitam menembak: layar GELAP sekejap lalu balik.
const BH_JUMPSCARE_DARK := 0.09
const BH_JUMPSCARE_FADE := 0.14

## PETIR: percikan/kilat kecil menyambar-nyambar dulu di sekitar Bara sebagai
## aba-aba, baru jaring sinar besar keluar. Lama pratanda petir.
const LIGHTNING_CHARGE_TIME := 0.6
## Jumlah kilat kecil pratanda.
const LIGHTNING_CHARGE_SPARKS := 7

## SUPER NOVA: layar player jadi HITAM-PUTIH dulu, indikator muncul, lalu saat
## tiang NAIK hitam-putihnya hilang. Lama layar menjadi hitam-putih penuh.
const NOVA_GRAY_IN := 0.45
## Hitam-putih mulai memudar saat tiang mulai naik (RISE); lama pudarnya.
const NOVA_GRAY_OUT := 0.5
## Seberapa pekat hitam-putihnya (1 = penuh).
const NOVA_GRAY_AMOUNT := 1.0
## Hitam-putih MENYEBAR BUNDAR dari tengah layar ke seluruh layar (termasuk UI)
## selama ini (detik). Sama dengan NOVA_GRAY_IN: penuh tepat saat tanda muncul.
const NOVA_GRAY_SPREAD := 0.45
## SOBEKAN: di lajur tiap tiang, hitam-putihnya DIROBEK dulu (retakan merambat
## dari lantai ke langit lalu melebar) selama ini sebelum tiang meletus.
## Harus < NOVA_TELEGRAPH_ENRAGED supaya tanda tetap terbaca dulu.
const NOVA_TEAR_TIME := 0.4
## Lebar sobekan dibanding lebar tiang (sedikit lebih SEMPIT dari tiangnya,
## supaya tepi sobekan tidak menutupi batas CELAH AMAN yang harus pemain baca).
const NOVA_TEAR_WIDTH := 0.92

# ------------------------------------------------------------------ VARIASI LORONG (6 Des 2026)
# Permintaan pemilik: laser HITAM, lebih sulit, lebih lama, dan variasi gameplay
# yang unik. Tambahan: papan catur (CELLS), kombinasi laser tegak+mendatar
# (COMBO), dan INTI CAHAYA (orb) yang memberi kebal sesaat kalau diambil.
## Mulai kapan (pecahan waktu fase kabur) tiap serangan baru boleh muncul.
const CHASE_CELLS_FROM := 0.30
const CHASE_COMBO_FROM := 0.50
## Peluang serangan papan catur / kombinasi (setelah boleh muncul).
const CHASE_CELLS_CHANCE := 0.16
const CHASE_COMBO_CHANCE := 0.16
## INTI CAHAYA: muncul tiap sekian detik di satu petak di depan Bara. Diambil =
## kebal ORB_INVULN detik. Mengambilnya berisiko (harus pindah petak).
const ORB_EVERY := Vector2(7.0, 10.0)
const ORB_INVULN := 2.0
## Seberapa jauh di depan (detik tempuh) inti muncul, dan jarak ambil (px).
const ORB_AHEAD_TIME := 1.5
const ORB_PICK_RADIUS := 15.0
