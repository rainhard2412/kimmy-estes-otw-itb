class_name GBossConfig
extends RefCounted
## SEMUA angka pertarungan Bos 1 Fase 1 ada di sini. Mau bosnya lebih ganas /
## lebih gampang? Ubah di file ini saja.
##
## Satuan: jarak = pixel (layar 320x180, arena 960x540), waktu = detik.
## Angka Bara (HP, damage, kecepatan) tetap milik battle-new/ArenaConfig.gd.
##
## Patokan damage Bara: serangan dasar 5 (tiap 0.32 dtk), tendangan 14,
## ultimate 34 s/d 88 (tergantung hasil drum).

# ------------------------------------------------------------------ nama

const BOSS_NAME := "GOOD BOY"

# ------------------------------------------------------------------ kepala (satu-satunya bagian ber-HP)

## HP kepala. Dirancang habis dalam 2-3 kali lumpuh (lihat PARALYZE_*).
const HEAD_HP := 700
## Dorongan yang diterima kepala (bos berat, nyaris tidak tergeser).
const HEAD_KNOCKBACK_TAKEN := 0.12
## Damage ke kepala dari arah TAMENG dikali ini. Pemain yang nekat menembak
## tameng dari depan masih dapat sedikit, tapi jelas salah pilihan.
const GUARDED_DAMAGE_MULT := 0.15
## Setengah sudut tameng (radian). Serangan dari dalam sudut ini = tertahan.
const GUARDED_HALF_ANGLE := 1.05
## Skor saat bos kalah.
const HEAD_SCORE := 3000

# ------------------------------------------------------------------ gerak kepala

const MOVE_SPEED := 46.0
const MOVE_ACCEL := 120.0
## Jarak ideal ke pemain saat bos sedang "berpikir".
const ORBIT_RANGE := 120.0
## Kecepatan mengitari pemain (radian/detik).
const ORBIT_SPIN := 0.45

# ------------------------------------------------------------------ balok

## Jumlah balok. Keputusan desain: 22 balok x 3 pukulan (bukan sedikit-tebal
## atau banyak-tipis). Cukup tebal untuk jadi tameng, cukup banyak untuk dua
## kreasi berjalan BERSAMAAN (lihat MAX_MOVES) plus cadangan yang mengitari kepala.
const BLOCK_COUNT := 22
## Serangan dasar 5 -> 3 pukulan per balok.
const BLOCK_HP := 14
## Damage maksimal ke balok per serangan. Tanpa ini ultimate (34+) langsung
## menghapus semua balok sekaligus = lumpuh gratis tiap ultimate. Dengan batas
## ini ultimate menyisakan 5 HP di tiap balok: tetap hadiah besar, bukan instan.
const BLOCK_MAX_HIT := 9
const BLOCK_SCORE := 20
## Balok baru tumbuh satu per sekian detik (kalau belum BLOCK_COUNT). Jadi pemain tidak
## bisa santai: memecah balok harus lebih cepat daripada bos menumbuhkannya.
const BLOCK_REGROW_TIME := 9.0
const BLOCK_REGROW_TIME_ENRAGED := 6.0
## Balok yang sedang dirakit kebal & tidak menyakiti selama ini.
const BLOCK_ASSEMBLE_TIME := 0.6
## Kecepatan balok menyusul posisi di formasi.
const BLOCK_FOLLOW_RATE := 9.0
const BLOCK_MAX_SPEED := 380.0

# ------------------------------------------------------------------ lumpuh

## Lama lumpuh setelah SEMUA balok hancur. Permintaan desain: 10 detik.
const PARALYZE_TIME := 10.0
## Damage ke kepala selama lumpuh dikali ini (hadiah memecah formasi).
const PARALYZE_DAMAGE_MULT := 1.3
## Setelah lumpuh, bos merakit ulang 14 balok selama ini (balok kebal).
const REBUILD_TIME := 1.4

# ------------------------------------------------------------------ marah (enrage)

## Di bawah rasio HP ini bos marah: jeda berpikir lebih pendek, serangan
## beruntun, langsung menumbuhkan semua balok sekali.
const ENRAGE_HP_RATIO := 0.45
const ENRAGE_GAP_MULT := 0.55
const ENRAGE_WINDUP_MULT := 0.8

# ------------------------------------------------------------------ kreasi: PEDANG

const SWORD_BLOCKS := 6
const SWORD_WINDUP := 0.8
const SWORD_SWING_TIME := 0.34
const SWORD_RECOVER := 0.6
const SWORD_DAMAGE := 9
const SWORD_KNOCKBACK := 170.0
## Lebar busur tebasan (radian).
const SWORD_ARC := 2.3

# ------------------------------------------------------------------ kreasi: KAPAK

const AXE_BLOCKS := 5
const AXE_WINDUP := 1.05
const AXE_SLAM_TIME := 0.24
const AXE_RECOVER := 0.85
const AXE_DAMAGE := 14
const AXE_KNOCKBACK := 240.0
## Radius mata kapak (kena langsung).
const AXE_HIT_RADIUS := 16.0
## Gelombang kejut di titik hantam (damage lebih kecil).
const AXE_SHOCK_RADIUS := 44.0
const AXE_SHOCK_DAMAGE := 6

# ------------------------------------------------------------------ kreasi: TAMENG

## Tameng meminjam sampai sebanyak ini balok (minimal 4).
const SHIELD_BLOCKS := 9
const SHIELD_HOLD := 3.4
## Tameng memutar mengikuti pemain, tapi tidak instan: pemain yang mengitari
## dengan cepat bisa menembak kepala dari samping/belakang.
const SHIELD_TURN_RATE := 2.2
const SHIELD_RADIUS := 26.0
const SHIELD_LAYER_GAP := 13.0
const SHIELD_TOUCH_DAMAGE := 4
const SHIELD_TOUCH_KNOCKBACK := 160.0
## Saat marah, tameng diakhiri dorongan (bash).
const SHIELD_BASH_WINDUP := 0.45
const SHIELD_BASH_TIME := 0.22
const SHIELD_BASH_PUSH := 52.0
const SHIELD_BASH_DAMAGE := 9

# ------------------------------------------------------------------ kreasi: KURUNGAN (spam mengelilingi)

## Kurungan meminjam sebanyak ini kalau ada (minimal CAGE_MIN_BLOCKS).
const CAGE_BLOCKS := 10
const CAGE_MIN_BLOCKS := 5
const CAGE_GATHER := 0.95
const CAGE_TIME := 3.0
const CAGE_RADIUS_START := 74.0
const CAGE_RADIUS_END := 24.0
const CAGE_SPIN := 2.2
## Pusat kurungan menyusul pemain sepelan ini: lari lurus = bisa lolos,
## diam = terjepit. Dash juga lolos (kebal).
const CAGE_FOLLOW := 1.2
const CAGE_DAMAGE := 7
const CAGE_KNOCKBACK := 120.0
const CAGE_TOUCH_COOLDOWN := 0.7

# ------------------------------------------------------------------ kreasi: BUMERANG (lempar)

const THROW_BLOCKS := 4
const THROW_BLOCKS_ENRAGED := 6
const THROW_WINDUP := 0.6
const THROW_GAP := 0.2
const THROW_SPEED := 165.0
const THROW_RETURN_SPEED := 150.0
const THROW_MAX_DIST := 230.0
const THROW_DAMAGE := 7
const THROW_KNOCKBACK := 110.0
const THROW_RECOVER := 0.4

# ------------------------------------------------------------------ kreasi: GASING (seruduk)

const SAW_RADIUS := 27.0
const SAW_SPIN := 7.0
const SAW_WINDUP := 0.6
const SAW_CHARGE_SPEED := 250.0
const SAW_CHARGE_MAX := 200.0
const SAW_CHARGES := 2
const SAW_CHARGES_ENRAGED := 3
const SAW_PAUSE := 0.3
const SAW_RECOVER := 0.8
const SAW_DAMAGE := 8
const SAW_KNOCKBACK := 170.0
const SAW_TOUCH_COOLDOWN := 0.6

# ------------------------------------------------------------------ anak bos (peledak berjalan)
##
## Muncul dari kepala, BERPUTAR di tempat 4 detik (kesempatan terbaik untuk
## dihancurkan), lalu MELUNCUR mengejar Bara dan meledak. Kalau sampai, damagenya
## besar. Kalau dihancurkan dulu, dia meledak kecil tanpa melukai Bara.

## Maksimal anak bos di layar BERSAMAAN. 2 = susah tapi selalu bisa dihindari.
const CHILD_MAX := 2
## Tiap berapa detik bos mencoba melahirkan anak (diacak MIN..MAX).
const CHILD_SPAWN_MIN := 5.0
const CHILD_SPAWN_MAX := 8.0
## Saat bos LUMPUH, anak muncul jauh lebih sering: lumpuh jadi tidak gratis,
## pemain harus memilih antara memukul kepala atau membereskan anaknya.
const CHILD_SPAWN_PARALYZED_MIN := 1.6
const CHILD_SPAWN_PARALYZED_MAX := 2.6
## Saat bos marah, jeda lahir dikali ini.
const CHILD_SPAWN_ENRAGED_MULT := 0.75
## Anak pertama tidak muncul sebelum pertarungan berjalan sekian detik.
const CHILD_FIRST_DELAY := 4.0
## HP anak. Serangan dasar 5 -> 3 pukulan; tendangan (14) -> 1 kali.
const CHILD_HP := 14
const CHILD_SCORE := 60
## Lama muncul (keluar dari kepala, kebal sebentar).
const CHILD_SPAWN_TIME := 0.45
## Lama BERPUTAR sebelum meluncur. Ini jendela utama untuk menghancurkannya.
const CHILD_SPIN_TIME := 4.0
## Kecepatan putaran (radian/detik): pelan di awal, makin cepat menjelang luncur.
const CHILD_SPIN_START := 2.5
const CHILD_SPIN_END := 22.0
## Kecepatan meluncur: lebih cepat dari Bara berjalan, jadi harus dash / belok.
const CHILD_DASH_SPEED := 175.0
## Seberapa tajam dia berbelok mengejar Bara saat meluncur (radian/detik).
## Tidak terlalu tajam: pemain yang dash ke samping di detik terakhir lolos.
const CHILD_DASH_TURN := 2.6
## Paling lama meluncur; lewat ini dia meledak di tempat (tidak mengejar selamanya).
const CHILD_DASH_MAX_TIME := 3.2
## Jarak ke Bara yang memicu ledakan.
const CHILD_TRIGGER_RADIUS := 12.0
## Ledakan: damage BESAR (Bara HP 60), radius, dan dorongan.
const CHILD_BOOM_DAMAGE := 18
const CHILD_BOOM_RADIUS := 34.0
const CHILD_BOOM_KNOCKBACK := 260.0
## Lama frame BOOM tampil sebelum hilang.
const CHILD_BOOM_TIME := 0.5
## Jarak lahir dari kepala.
const CHILD_SPAWN_OFFSET := 30.0
## Jarak lahir dari BARA dijaga di rentang ini. Batas bawah: tidak lahir di muka
## pemain (dia butuh waktu untuk bereaksi). Batas atas: tetap DI DALAM LAYAR
## (viewport 320x180, jadi setengah tinggi layar cuma 90px) — kalau lahir lebih
## jauh, anak berputar di luar layar dan pemain kehilangan satu-satunya
## kesempatan menembaknya.
const CHILD_MIN_PLAYER_DIST := 62.0
const CHILD_MAX_PLAYER_DIST := 82.0

# ------------------------------------------------------------------ otak (bot)

## Berapa kreasi boleh jalan BERSAMAAN. 2 = bos bisa, misalnya, memasang tameng
## sambil melempar balok, atau mengurung Bara sambil menebas. 1 = seperti dulu.
const MAX_MOVES := 2
## Kreasi kedua hanya dimulai kalau cadangan balok masih >= ini SETELAH
## dipinjam. Tanpa ini bos memakai semua baloknya untuk 2 kreasi, lalu lumpuh
## terus-terusan karena pemain cuma perlu memecah satu formasi kecil.
const SECOND_MOVE_SPARE := 3
## Kreasi kedua tidak dimulai kalau balok hidup di bawah rasio ini (0..1):
## bos yang baloknya tipis memilih bertahan dengan satu kreasi kuat.
const SECOND_MOVE_BLOCK_RATIO := 0.5
## Jeda minimal antara kreasi pertama dan kedua (detik). Supaya dua serangan
## tidak muncul di frame yang sama — pemain harus bisa membaca keduanya.
const SECOND_MOVE_DELAY := 0.55
## Nilai kreasi kedua dikali ini: bos lebih memilih kreasi tunggal yang kuat,
## kreasi kedua jadi bumbu, bukan keharusan.
const SECOND_MOVE_SCORE_MULT := 0.75

## Pasangan kreasi yang TIDAK boleh jalan bersamaan, karena keduanya menggerakkan
## kepala (bos akan tersentak) atau tandanya saling menutupi sampai pemain tidak
## bisa membaca apa pun. Dibaca dua arah.
const MOVE_CONFLICTS := {
	## Gasing menyeruduk, tameng mendorong: dua-duanya mengambil alih gerak kepala.
	&"saw": [&"shield", &"cage", &"axe"],
	## Tameng menutup kepala; kurungan menarik balok ke pemain. Jadi mustahil.
	&"shield": [&"saw", &"cage"],
	## Kurungan sudah memakai banyak balok dan sudah memenuhi layar.
	&"cage": [&"saw", &"shield", &"axe"],
	## Kapak dan pedang dua-duanya tebasan berat dari atas: tandanya bertumpuk.
	&"axe": [&"saw", &"cage", &"sword"],
	&"sword": [&"axe"],
}

## Jeda berpikir antar kreasi. Kecil = bos agresif.
const THINK_GAP_MIN := 0.35
const THINK_GAP_MAX := 0.85
## Peluang langsung menyambung kreasi berikutnya tanpa jeda (saat marah).
const ENRAGE_CHAIN_CHANCE := 0.35
## Bos "merasa ditekan" dari damage yang diterimanya dalam jendela ini (detik).
const PRESSURE_WINDOW := 5.0
## Seberapa cepat bos belajar kreasi mana yang berhasil (0..1).
const LEARN_RATE := 0.35
## Ancang-ancang terkunci arahnya pada titik ini (0..1), sama seperti musuh lama.
const AIM_LOCK_AT := 0.68
