class_name ArenaConfig
extends RefCounted
## SEMUA angka yang menentukan "rasa" pertarungan real-time ada di sini.
## Mau battle terasa lebih cepat / lebih sakit / lebih mudah? Ubah di file ini
## saja, jangan sebar angka ke script lain.
##
## Satuan: jarak = pixel (viewport 320x180), waktu = detik, kecepatan = px/detik.

# ------------------------------------------------------------------ arena

## Ukuran arena (3x layar). Kamera mengikuti Bara dan berhenti di tepi ini.
const ARENA_SIZE := Vector2(960.0, 540.0)
## Jarak aman dari tepi arena tempat musuh boleh muncul.
const SPAWN_MARGIN := 28.0
## Musuh tidak pernah muncul lebih dekat dari ini ke Bara (biar tidak curang).
const SPAWN_MIN_DISTANCE := 110.0

# ------------------------------------------------------------------ Bara

const PLAYER_MAX_HP := 60
## Zero-g: tekan arah = dorong, lepas = meluncur pelan berhenti (inersia).
const PLAYER_ACCEL := 900.0
const PLAYER_MAX_SPEED := 95.0
## Seberapa cepat kecepatan meluruh saat tidak ada input (per detik).
const PLAYER_DRAG := 2.4
## Radius tubuh untuk tabrakan.
const PLAYER_RADIUS := 9.0
## Kebal sebentar setelah kena serangan (biar tidak habis dalam sekejap).
const PLAYER_HURT_INVULN := 0.55

const DASH_SPEED := 300.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.85
## Kebal selama dash + sisa waktu ini (dodge yang pas terasa enak).
const DASH_INVULN := 0.22
const DASH_AFTERIMAGES := 5

# ------------------------------------------------------------------ mana

const MANA_MAX := 100.0
## Regen normal per detik.
const MANA_REGEN := 11.0
## Regen tambahan kalau Bara tidak menyerang selama MANA_CALM_AFTER detik.
const MANA_REGEN_CALM := 7.0
const MANA_CALM_AFTER := 1.6

# ------------------------------------------------------------------ serangan dasar (auto-aim)

const ATTACK_DAMAGE := 5
const ATTACK_INTERVAL := 0.32
## Jarak maksimal musuh yang masih dikunci auto-aim.
const ATTACK_RANGE := 150.0
const ATTACK_BULLET_SPEED := 265.0
const ATTACK_BULLET_RADIUS := 3.5
const ATTACK_KNOCKBACK := 55.0

# ------------------------------------------------------------------ skill 1: Tendangan Bara (aim manual)

const SKILL1_MANA := 25.0
const SKILL1_COOLDOWN := 1.1
const SKILL1_DAMAGE := 14
## Bara meluncur sejauh ini ke arah bidikan, menembus musuh yang dilewati.
const SKILL1_DASH_SPEED := 330.0
const SKILL1_DASH_TIME := 0.26
const SKILL1_HIT_RADIUS := 19.0
const SKILL1_KNOCKBACK := 150.0
## Kebal selama meluncur (jadi skill ini juga alat kabur).
const SKILL1_INVULN := 0.3

# ------------------------------------------------------------------ skill 2: ULTIMATE (minigame drum)

const ULT_MANA := 60.0
const ULT_COOLDOWN := 14.0
## Damage dasar sebelum dikali hasil drum (1.0x ... ULT_MAX_MULTIPLIER).
const ULT_DAMAGE := 34
const ULT_RADIUS := 165.0
const ULT_KNOCKBACK := 210.0
const ULT_MAX_MULTIPLIER := 2.6
## Dunia melambat sebanyak ini selama minigame drum.
const ULT_SLOWMO := 0.18

# ------------------------------------------------------------------ guard (tahan tombol)

## Guard memakan mana terus-menerus dan memperlambat gerak, tapi menahan damage.
const GUARD_MANA_DRAIN := 20.0
const GUARD_DAMAGE_TAKEN := 0.3
const GUARD_SPEED_MULT := 0.45
## Mana minimum untuk mulai guard.
const GUARD_MANA_MIN := 8.0

# ------------------------------------------------------------------ musuh: pengejar (Kapak)

const CHASER_SPEED := 44.0
const CHASER_ACCEL := 240.0
const CHASER_RADIUS := 10.0
## Mulai ancang-ancang kalau Bara sudah sedekat ini.
const CHASER_STRIKE_RANGE := 30.0
const CHASER_WINDUP := 0.45
const CHASER_LUNGE_SPEED := 240.0
const CHASER_LUNGE_TIME := 0.22
const CHASER_RECOVER := 0.55
## Radius pukulan saat meluncur.
const CHASER_HIT_RADIUS := 15.0
const CHASER_KNOCKBACK := 120.0

# ------------------------------------------------------------------ musuh: pemanah (Panah)

const ARCHER_SPEED := 36.0
const ARCHER_ACCEL := 200.0
const ARCHER_RADIUS := 10.0
## Pemanah menjaga jarak di antara dua angka ini.
const ARCHER_RANGE_MIN := 85.0
const ARCHER_RANGE_MAX := 145.0
const ARCHER_SHOOT_INTERVAL := 2.3
const ARCHER_WINDUP := 0.7
const ARROW_SPEED := 135.0
const ARROW_RADIUS := 3.0
const ARROW_KNOCKBACK := 70.0

# ------------------------------------------------------------------ musuh: umum

## Data musuh lama (data/enemies/*.tres) dibuat untuk turn-based: HP 14-20,
## damage 6-9 per giliran. Di real-time angka itu terlalu cepat habis / terlalu
## sakit, jadi dikali di sini — data lamanya tidak perlu diubah.
const ENEMY_HP_SCALE := 1.6
const ENEMY_DAMAGE_SCALE := 0.75
## Musuh saling dorong supaya tidak menumpuk jadi satu titik.
const ENEMY_SEPARATION := 22.0
const ENEMY_SEPARATION_FORCE := 90.0
## Lama pose terkena serangan (AI berhenti sebentar).
const ENEMY_STAGGER := 0.16

# ------------------------------------------------------------------ kamera & juice

const CAMERA_SMOOTH := 5.0
## Kamera melihat sedikit ke depan arah gerak Bara.
const CAMERA_LOOKAHEAD := 0.22
const CAMERA_LOOKAHEAD_MAX := 24.0
## Lama diam (freeze) saat pukulan mendarat.
const HITSTOP_SMALL := 0.045
const HITSTOP_BIG := 0.09
