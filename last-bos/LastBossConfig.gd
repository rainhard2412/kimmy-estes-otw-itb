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

# ------------------------------------------------------------------ skill: PETIR (pilar horizontal & vertikal beruntun)

const LIGHTNING_WAVES := 6
const LIGHTNING_WAVES_ENRAGED := 8
const LIGHTNING_WAVE_GAP := 0.85
const LIGHTNING_WAVE_GAP_ENRAGED := 0.7
## Pilar per gelombang (satu selalu mengarah ke posisi Bara sekarang).
const LIGHTNING_PER_WAVE := 3
const LIGHTNING_PER_WAVE_ENRAGED := 4
## Garis tanda sebelum petir menyambar. Cukup untuk lari ~90 px.
const LIGHTNING_TELEGRAPH := 0.95
## Lama petir aktif (berbahaya).
const LIGHTNING_STRIKE := 0.22
const LIGHTNING_FADE := 0.3
## Setengah lebar pilar.
const LIGHTNING_HALF_WIDTH := 9.0
## Jarak minimal antar pilar searah dalam satu gelombang: selalu ada celah aman.
const LIGHTNING_MIN_GAP := 30.0
## Damage BESAR (Bara HP 60 -> 3 kali kena = kalah).
const LIGHTNING_DAMAGE := 22
const LIGHTNING_KNOCKBACK := 140.0
