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
	&"sweep": 1.0,
	&"bigeye": 0.9,
	&"shrink": 0.8,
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

# ------------------------------------------------------------------ skill: SINAR MENYAPU (laser ungu berkilau)
# Video RISE ASPIRANT 3:08: sinar tebal berkilau dari tangan bos, menyapu
# perlahan. Kabur ke sisi yang SUDAH dilewati, atau dash menembus sinar.

## Tanda: garis tipis + busur jangkauan sapuan + panah arah.
const SWEEP_TELEGRAPH := 0.75
## Lama menyapu dari ujung ke ujung.
const SWEEP_TIME := 1.9
## Lebar sudut sapuan (radian, ~126 derajat).
const SWEEP_ARC := 2.2
const SWEEP_HALF_WIDTH := 7.0
const SWEEP_LENGTH := 700.0
const SWEEP_DAMAGE := 16
const SWEEP_KNOCKBACK := 120.0
## Marah: menyapu balik sekali lagi.
const SWEEP_PASSES := 1
const SWEEP_PASSES_ENRAGED := 2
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
## Lingkaran bidik membuntuti Bara selama ini (sedikit tertinggal).
const BIGEYE_TRACK := 1.05
const BIGEYE_TRACK_ENRAGED := 0.85
## Kecepatan bidik mengejar (lebih lambat dari Bara 95).
const BIGEYE_TRACK_SPEED := 80.0
## Terkunci (berhenti mengikuti, berkedip) sebelum meledak. Lari keluar sekarang!
const BIGEYE_LOCK := 0.4
const BIGEYE_BLAST_RADIUS := 24.0
const BIGEYE_DAMAGE := 16
const BIGEYE_KNOCKBACK := 150.0
## Tiap ledakan memercikkan serpihan merah ke segala arah.
const BIGEYE_SHARDS := 8
const BIGEYE_SHARD_SPEED := 70.0
const BIGEYE_SHARD_DAMAGE := 4
const BIGEYE_GAP := 0.25

# ------------------------------------------------------------------ skill: ARENA MENYEMPIT (kegelapan berduri)
# Video RISE ASPIRANT 3:24: tepi layar tertutup kegelapan berduri. Lorong
# menyempit di sekitar Bara, lalu bos melempar batu ke lorong itu.

## Lebar lorong awal -> akhir (px).
const SHRINK_FROM := 300.0
const SHRINK_TO := 76.0
const SHRINK_CLOSE_TIME := 1.4
const SHRINK_HOLD := 3.4
const SHRINK_OPEN_TIME := 0.6
## Menyentuh kegelapan: damage tiap sekian detik + didorong masuk lorong.
const SHRINK_DAMAGE := 6
const SHRINK_TICK := 0.6
const SHRINK_PUSH := 120.0
## Selama lorong sempit, bos melempar batu beruntun.
const SHRINK_ROCK_EVERY := 0.9
const SHRINK_ROCK_EVERY_ENRAGED := 0.65
