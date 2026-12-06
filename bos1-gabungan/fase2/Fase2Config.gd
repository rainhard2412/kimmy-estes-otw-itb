class_name GFase2Config
extends RefCounted
## SEMUA angka Bos 1 Fase 2 "Timira" ada di sini. Satuan: jarak = pixel
## (layar 320x180, arena 960x540), waktu = detik.
##
## Fase 2 beda dari fase 1 (lihat bos1-fase1/RENCANA_FASE2.md):
##   - TIDAK ADA LUMPUH. Kepala bos selalu bisa dilukai.
##   - Kotak putih bisa dihancurkan Bara, tapi itu tidak membuat bos lumpuh.
##   - Maksimal 50 kotak putih hidup sekaligus (satu stok bersama).
##   - Flip-blink = reaksi saat ditekan.
##   - Pose 07/16 = kesakitan parah sesaat (bukan lumpuh 10 detik).

const BOSS_NAME := "ANTI-SUNYATA"
## Nama setelah bos pecah & bangkit putih (bentuk kedua).
const BOSS_NAME_B := "ANTI-SUNYATA (2ND FORM)"

# ------------------------------------------------------------------ kepala (ber-HP)

## HP total fase 2. Setengah atas = Bentuk A, setengah bawah = Bentuk B.
const HP := 1200
## Di rasio HP ini (0..1) Bentuk A pecah dan bangkit jadi Bentuk B.
const FORM_B_AT := 0.5
## Di bawah rasio ini Bentuk B jadi "nekat" (pose 17): lebih cepat, hujan terus.
const DESPERATE_AT := 0.15
## Dorongan yang diterima kepala (bos berat).
const KNOCKBACK_TAKEN := 0.1
## Skor saat fase 2 tumbang.
const SCORE := 5000
## HP Bara diisi sebanyak ini (pecahan dari max) saat masuk fase 2.
const PLAYER_HEAL_FRAC := 0.3

# ------------------------------------------------------------------ gerak kepala

const MOVE_SPEED := 58.0
const MOVE_ACCEL := 150.0
## Jarak ideal ke Bara saat bos "berpikir".
const ORBIT_RANGE := 86.0
const ORBIT_SPIN := 0.7
const ORBIT_SPIN_B := 1.0
## Bos selalu dijaga di dalam pandangan kamera (biar tidak hilang dari layar):
## maksimal sejauh ini dari Bara. Viewport 320x180, jadi setengahnya 160x90.
const KEEP_IN_VIEW_X := 132.0
const KEEP_IN_VIEW_Y := 70.0

# ------------------------------------------------------------------ transisi bentuk

## Lama pose 01->02 saat bangkit dari fase 1 (kebal).
const RISE_TIME := 2.0
## Lama pose 08 pecah di HP 50% (kebal).
const BREAK_TIME := 1.1
## Lama pose 09 bangkit jadi Bentuk B (kebal).
const REBIRTH_TIME := 1.4

# ------------------------------------------------------------------ kesakitan parah (pose 06/15 lalu 07/16)

## Kalau menerima >= damage ini dalam satu pukulan (mis. ultimate), bos
## tersentak kesakitan: menunduk sebentar dan damage berikutnya lebih sakit.
const STAGGER_DAMAGE := 40
const STAGGER_TIME := 1.4
## Damage ke kepala selama tersentak dikali ini.
const STAGGER_DAMAGE_MULT := 1.4

# ------------------------------------------------------------------ kotak putih (stok bersama)

## Maksimal kotak putih hidup sekaligus. Permintaan desain: 50.
const CUBE_MAX := 50
## HP satu kotak (serangan dasar Bara 5 -> 2 pukulan).
const CUBE_HP := 8
## Damage maksimal ke kotak per serangan (ultimate tidak menghapus semuanya).
const CUBE_MAX_HIT := 6
const CUBE_SCORE := 10
## Kotak menyusul target secepat ini (untuk tongkat).
const CUBE_FOLLOW := 11.0
const CUBE_MAX_SPEED := 460.0
## Kotak kena Bara = damage sentuh.
const CUBE_TOUCH_DAMAGE := 7
const CUBE_TOUCH_KNOCKBACK := 150.0
const CUBE_TOUCH_COOLDOWN := 0.5

# ------------------------------------------------------------------ skill: HANTAM

const HANTAM_WINDUP := 0.75
const HANTAM_WINDUP_B := 0.6
const HANTAM_STRIKE := 0.22
const HANTAM_RECOVER := 0.55
const HANTAM_REACH := 120.0
const HANTAM_HIT_RADIUS := 20.0
const HANTAM_DAMAGE := 12
const HANTAM_DAMAGE_B := 16
const HANTAM_KNOCKBACK := 230.0
## Gelombang kejut di titik hantam (damage lebih kecil, radius lebih besar).
const HANTAM_SHOCK_RADIUS := 46.0
const HANTAM_SHOCK_DAMAGE := 6

# ------------------------------------------------------------------ skill: HUJAN KOTAK

## Berapa kotak dalam satu hujan.
const RAIN_CUBES := 10
const RAIN_CUBES_B := 14
## Lama tanda bayangan di tanah sebelum kotak jatuh.
const RAIN_TELEGRAPH := 0.8
const RAIN_TELEGRAPH_DESPERATE := 0.5
## Kecepatan jatuh.
const RAIN_SPEED := 300.0
## Jeda antar kotak jatuh (gelombang, bukan serempak).
const RAIN_DROP_GAP := 0.08
const RAIN_DAMAGE := 9
const RAIN_KNOCKBACK := 160.0

# ------------------------------------------------------------------ skill: TONGKAT KOTAK

## Berapa kotak menyusun tongkat.
const STAFF_CUBES := 8
const STAFF_WINDUP := 0.9
## Panjang tongkat (pixel) = jumlah kotak x jarak ini.
const STAFF_SEGMENT := 11.0
## Lama & lebar ayunan (radian).
const STAFF_SWING_TIME := 0.4
const STAFF_SWING_ARC := 2.6
const STAFF_RECOVER := 0.6
const STAFF_DAMAGE := 13
const STAFF_KNOCKBACK := 210.0

# ------------------------------------------------------------------ skill: BARISAN KOTAK

## Berapa kotak dalam satu barisan menyapu.
const SWEEP_CUBES := 9
const SWEEP_CUBES_B := 12
const SWEEP_WINDUP := 0.85
## Kecepatan barisan menyapu arena.
const SWEEP_SPEED := 150.0
const SWEEP_SPEED_B := 185.0
## Jarak antar kotak dalam barisan.
const SWEEP_GAP := 46.0
const SWEEP_DAMAGE := 10
const SWEEP_KNOCKBACK := 180.0

# ------------------------------------------------------------------ skill: KURUNGAN (bungkus Bara)

## Kotak putih mengurung Bara dalam cincin yang menyempit, lalu menutup.
## Ada CELAH yang berputar: pemain harus lari/dash lewat celah sebelum menutup.
const CAGE_CUBES := 14
const CAGE_CUBES_B := 18
const CAGE_WINDUP := 0.7
## Lama cincin menahan + menyempit sebelum menutup.
const CAGE_HOLD := 2.4
const CAGE_RADIUS_START := 96.0
const CAGE_RADIUS_END := 40.0
## Kecepatan cincin berputar (radian/dtk) — celah ikut berputar.
const CAGE_SPIN := 1.4
## Lebar celah (radian). Lebih sempit di Bentuk B.
const CAGE_GAP_ARC := 1.1
const CAGE_GAP_ARC_B := 0.8
## Pusat kurungan menyusul Bara sepelan ini (lari lurus = lolos).
const CAGE_FOLLOW := 1.6
const CAGE_DAMAGE := 10
const CAGE_KNOCKBACK := 150.0
const CAGE_TOUCH_COOLDOWN := 0.6

# ------------------------------------------------------------------ skill: PELURU KOTAK (tembakan spiral)

## Bos melepas kotak putih satu-satu dalam pola spiral ke segala arah.
## Mengisi layar dengan "peluru" yang harus dihindari (bukan ditembak).
const SPIRAL_SHOTS := 18
const SPIRAL_SHOTS_B := 28
const SPIRAL_WINDUP := 0.8
## Jeda antar tembakan (detik).
const SPIRAL_GAP := 0.09
const SPIRAL_GAP_B := 0.07
const SPIRAL_SPEED := 120.0
## Putaran sudut tiap tembakan (radian) — bikin pola spiral.
const SPIRAL_TURN := 0.55
## Di Bentuk B menembak DUA lengan sekaligus (berlawanan).
const SPIRAL_DAMAGE := 8
const SPIRAL_KNOCKBACK := 120.0

# ------------------------------------------------------------------ skill: RUDAL KOTAK (homing)

## Beberapa kotak melayang dulu lalu meluncur mengejar Bara (sedikit homing).
const MISSILE_CUBES := 4
const MISSILE_CUBES_B := 6
const MISSILE_WINDUP := 0.9
## Lama kotak mengambang mengincar sebelum meluncur.
const MISSILE_HOVER := 0.6
const MISSILE_SPEED := 155.0
## Ketajaman belok saat mengejar (radian/dtk). Tidak tajam: dash tetap lolos.
const MISSILE_TURN := 2.2
const MISSILE_LIFETIME := 2.6
const MISSILE_DAMAGE := 9
const MISSILE_KNOCKBACK := 150.0

# ------------------------------------------------------------------ skill: MEMANGGIL (kroco)

## Maksimal kroco hidup bersamaan.
const MINION_MAX := 6
## Berapa kroco lahir sekali memanggil.
const MINION_SUMMON := 3
const MINION_SUMMON_B := 4
const SUMMON_WINDUP := 0.85
const SUMMON_RECOVER := 0.6
## Kroco jenis apa yang boleh muncul per bentuk.
const MINION_TYPES_A: Array[StringName] = [&"banteng", &"gurita"]
const MINION_TYPES_B: Array[StringName] = [&"banteng", &"gurita", &"chimera"]
## AMBUSH: sesekali kroco lahir LANGSUNG dekat Bara & langsung menyerang
## (tanpa jeda diam), supaya serangan bisa datang tiba-tiba. Peluang per kroco.
const MINION_AMBUSH_CHANCE := 0.35
const MINION_AMBUSH_DIST := 70.0

# --- kroco: banteng (menyeruduk lurus)
const BANTENG_HP := 16
const BANTENG_SCORE := 40
const BANTENG_IDLE := 0.55
const BANTENG_WINDUP := 0.5
const BANTENG_SPEED := 290.0
const BANTENG_CHARGE_TIME := 1.1
const BANTENG_DAMAGE := 12
const BANTENG_KNOCKBACK := 240.0
const BANTENG_HIT_RADIUS := 16.0
const BANTENG_RECOVER := 0.55

# --- kroco: gurita (menyambar area sekitarnya)
const GURITA_HP := 14
const GURITA_SCORE := 40
const GURITA_FOLLOW_SPEED := 68.0
const GURITA_WINDUP := 0.65
const GURITA_LASH_TIME := 0.5
const GURITA_RADIUS := 40.0
const GURITA_DAMAGE := 11
const GURITA_KNOCKBACK := 170.0
const GURITA_RECOVER := 0.7
const GURITA_ATTACK_EVERY := 1.4

# --- kroco: chimera (menyerang 3 arah, hanya Bentuk B)
const CHIMERA_HP := 20
const CHIMERA_SCORE := 60
const CHIMERA_IDLE := 0.6
const CHIMERA_WINDUP := 0.65
const CHIMERA_LUNGE_TIME := 0.45
const CHIMERA_LUNGE_SPEED := 235.0
const CHIMERA_DAMAGE := 12
const CHIMERA_KNOCKBACK := 200.0
const CHIMERA_RECOVER := 0.6

# ------------------------------------------------------------------ flip-blink (reaksi)

## Bos flip-blink kalau "tertekan" >= ini (0..1), lihat pressure().
const FLIP_PRESSURE := 0.75
## Jeda minimal antar flip (detik). Bentuk B lebih pendek.
const FLIP_COOLDOWN := 4.5
const FLIP_COOLDOWN_B := 2.8
## Lama animasi flip (muter + kedip). Kebal selama ini.
const FLIP_TIME := 0.5
## Jarak pindah saat blink.
const FLIP_DIST_MIN := 70.0
const FLIP_DIST_MAX := 150.0

# ------------------------------------------------------------------ otak (bot)

## Jeda berpikir antar skill (Bentuk A). Bentuk B lebih pendek (lebih agresif).
const THINK_GAP_MIN := 0.6
const THINK_GAP_MAX := 1.2
const THINK_GAP_MIN_B := 0.4
const THINK_GAP_MAX_B := 0.85
const THINK_GAP_DESPERATE := 0.25
## Bos "merasa ditekan" dari damage dalam jendela ini (detik).
const PRESSURE_WINDOW := 5.0
## Seberapa cepat bos belajar skill mana yang berhasil (0..1).
const LEARN_RATE := 0.3
## Ancang-ancang terkunci arahnya pada titik ini (0..1).
const AIM_LOCK_AT := 0.68

## Skill yang tersedia per bentuk (id).
const SKILLS_A: Array[StringName] = [&"hantam", &"hujan", &"tongkat", &"barisan", &"summon",
	&"kurungan", &"spiral"]
const SKILLS_B: Array[StringName] = [&"hantam", &"hujan", &"tongkat", &"barisan", &"summon",
	&"kurungan", &"spiral", &"rudal"]

## Nama skill untuk HUD.
const SKILL_LABELS := {
	&"hantam": "HANTAM",
	&"hujan": "HUJAN KOTAK",
	&"tongkat": "TONGKAT",
	&"barisan": "BARISAN KOTAK",
	&"summon": "MEMANGGIL",
	&"kurungan": "KURUNGAN KOTAK",
	&"spiral": "PELURU KOTAK",
	&"rudal": "RUDAL KOTAK",
	&"flip": "MENGHILANG",
}
