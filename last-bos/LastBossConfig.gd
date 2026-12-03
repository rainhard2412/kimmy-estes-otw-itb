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
const HP := 1100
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
const IDLE_ENRAGED_MULT := 0.65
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
const SKILL_WINDUP_ENRAGED := 0.75
## Bobot acak tiap skill. Skill yang baru dipakai tidak dipilih dua kali berturut.
const SKILL_WEIGHTS := {
	&"eye": 1.0,
	&"portal": 1.0,
	&"lightning": 1.0,
	&"sweep": 0.9,
	&"bigeye": 0.9,
	&"blackhole": 1.0,
}

# ------------------------------------------------------------------ skill: MATA (bola merah pengejar -> BUTA)

const EYE_ORBS := 12
const EYE_ORBS_ENRAGED := 16
## Jeda keluar antar bola (bola keluar beruntun dari mata).
const EYE_LAUNCH_GAP := 0.07
## Bola menyembur keluar dulu (tidak mengejar) selama ini, lalu mengejar.
const EYE_BURST_SPEED := 120.0
const EYE_BURST_TIME := 0.4
## Kecepatan mengejar. Sedikit LEBIH LAMBAT dari Bara (95) supaya bisa dihindari
## dengan lari, tapi belokannya cukup tajam supaya diam = kena.
const EYE_ORB_SPEED := 82.0
const EYE_ORB_SPEED_ENRAGED := 92.0
const EYE_ORB_ACCEL := 140.0
## Belokan maksimal (radian/detik). Dash ke samping di detik terakhir = lolos.
const EYE_ORB_TURN := 2.3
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
const BLIND_RADIUS := 26.0
const BLIND_SOFT := 14.0
## Kegelapan di luar lingkaran (1.0 = hitam total).
const BLIND_DARKNESS := 0.96

# ------------------------------------------------------------------ skill: PORTAL HITAM (tersedot -> tidak bisa bergerak)

const PORTAL_COUNT := 8
const PORTAL_COUNT_ENRAGED := 11
const PORTAL_SPAWN_GAP := 0.09
## Portal membuka (tanda, belum menyedot).
const PORTAL_OPEN_TIME := 0.8
## Portal terbuka dan menyedot selama ini.
const PORTAL_ACTIVE_TIME := 3.6
const PORTAL_CLOSE_TIME := 0.35
## Ukuran lubang hitam (gambar).
const PORTAL_RADIUS := 11.0
## Jangkauan sedotan. Masuk sini = ditarik ke tengah.
const PORTAL_PULL_RADIUS := 38.0
## Sampai di tengah = tertangkap.
const PORTAL_CAPTURE_RADIUS := 8.0
## Tarikan terkuat (di dekat tengah). Bara (95) masih bisa lari keluar.
const PORTAL_PULL_SPEED := 75.0
## Portal tidak muncul sedekat ini dari Bara (supaya tidak langsung tersedot).
const PORTAL_MIN_PLAYER_DIST := 46.0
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
const LIGHTNING_PER_WAVE := 3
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
