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

## SPRINT: tahan tombolnya untuk melaju lebih cepat, tanpa batas waktu (tidak
## ada stamina). Hanya mengubah kecepatan puncak. Saat guard, guard yang menang.
const SPRINT_SPEED_MULT := 1.6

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

# ------------------------------------------------------------------ musuh: Tiang Dunia (tiang diam, serangan garis)

## Kubusnya sekitar 52 px lebar, jadi badan tabrakannya lebih besar dari musuh lain.
const TIANG_RADIUS := 20.0
## Tiang melayang sangat pelan mendekati Bara; yang berbahaya garis sodoknya.
const TIANG_SPEED := 8.0
const TIANG_ACCEL := 60.0
## Mulai ancang-ancang kalau Bara berada dalam jarak ini (garis sodok ~455 px
## pada skala 1, jadi Tiang bisa menyerang dari jauh).
const TIANG_TRIGGER_RANGE := 200.0
## Waktu tunggu antar sodokan (detik), dihitung sejak sodokan sebelumnya selesai.
const TIANG_COOLDOWN := 2.6
## Garis bidik terkunci pada titik ini dari ancang-ancang (0..1); sisanya waktu
## untuk menghindar. Lebih kecil dari AIM_LOCK_AT musuh lain karena garisnya
## tebal dan panjang, dan butuh lebih banyak waktu menghindar.
const TIANG_AIM_LOCK_AT := 0.5
## Sodokan: garis muncul penuh di awal animasi `attack`, lalu menyusut jadi
## kubus pada ~0.3 detik. Bahaya hanya selama jendela ini (detik sejak animasi
## mulai); 0.2 = saat garisnya masih >= 90% panjang penuh (diukur dengan
## battle-new/tests/MeasureTiang.tscn). Lewat itu garisnya tampak pendek, jadi
## tidak adil kalau masih melukai di ujung jauhnya.
const TIANG_STRIKE_START := 0.0
const TIANG_STRIKE_END := 0.2
const TIANG_KNOCKBACK := 170.0

# --- Tiang sebagai BOS (Ramiel) ---
## Radius lingkaran hitbox pada penanda %Hit berskala 1.0 (px). Radius nyata =
## ini x scale.x penanda yang di-keyframe pemilik.
const TIANG_HIT_UNIT := 26.0
## Hitbox dianggap mati kalau scale.x penanda <= ini (jadi 0 = tidak berbahaya).
const TIANG_HIT_MIN := 0.05
## Fase bos per sisa HP (pecahan max HP), `below` menurun. Tiap fase punya daftar
## nama animasi serangan; satu dipilih acak saat menyerang. Animasi yang belum
## dibuat otomatis jatuh ke "attack". Kosong = selalu "attack" (= Tiang biasa).
## Pemilik menambah serangan baru cukup dengan membuat animasi + menaruh namanya
## di sini. Contoh setelah ada animasi "attack_spikes" & "attack_split":
##   [{"below": 1.0, "attacks": ["attack"]},
##    {"below": 0.6, "attacks": ["attack", "attack_spikes"]},
##    {"below": 0.3, "attacks": ["attack_spikes", "attack_split"]}]
const TIANG_BOSS_PHASES: Array = [
	{"below": 1.0, "attacks": ["attack"]},
]

# ------------------------------------------------------------------ musuh: A Cradle (bos tangan)

## A Cradle melayang MENGELILINGI Bara (bukan mengejar lurus), kedua tangannya
## selalu menghadap Bara. Kepalanya tidak melukai; HANYA tangannya.
## BESAR A CRADLE (1.0 = ukuran di scene ACradleModel.tscn). Gambar, hitbox
## tangan, dan badan tabrakannya ikut membesar bersama angka ini.
const CRADLE_BODY_SCALE := 1.8
## Radius badan untuk serangan pemain (kepalanya besar), pada CRADLE_BODY_SCALE 1.0.
const CRADLE_RADIUS := 18.0
## Radius lingkaran hitbox SATU tangan, dalam pixel sprite (ruang %Body di
## ACradleModel.tscn). Mengubah skala %Body di editor otomatis mengubah hitbox.
const CRADLE_HAND_RADIUS := 95.0
## Jari-jari lingkaran yang diputarinya di sekitar Bara.
const CRADLE_ORBIT_RANGE := 130.0
## Kecepatan melayang mengelilingi Bara.
const CRADLE_SPEED := 180.0
const CRADLE_ACCEL := 300.0
## Arah putar berganti setiap sekian detik (acak dalam rentang ini).
const CRADLE_TURN_EVERY := Vector2(2.4, 4.5)
## Serangan hanya kalau Bara berada dalam jarak ini.
const CRADLE_TRIGGER_RANGE := 200.0
## Jeda antar serangan (detik, setelah serangan selesai).
const CRADLE_COOLDOWN := 1.0
## SUB-ATTACK: tiap Cradle selesai menyerang, dilempar peluang sebesar ini
## (0..1) untuk memainkan animasi `sub_attack` di tengah jedanya. Bintang besar
## muncul dari tangan kanan setelah penanda `start_spawn_star`, menyebar
## mengikuti arah bidikan lengan, dan lajunya naik eksponensial. 0 = mati.
const CRADLE_SUB_ATTACK_CHANCE := 0.3
## Mulai saat sekian bagian CRADLE_COOLDOWN sudah lewat (0.5 = pas tengah).
## Animasinya bisa lebih panjang dari sisa jeda: serangan berikutnya menunggu.
const CRADLE_SUB_ATTACK_AT := 1.0
## Selama sub_attack Cradle menjaga jarak sekian px (pusat ke pusat) dari Bara;
## lebih dekat = kabur dengan CRADLE_FLEE_SPEED / CRADLE_FLEE_ACCEL.
const CRADLE_SUB_STANDOFF := 200.0
## Bintang keluar tiap INTERVAL detik (detik ANIMASI), selama SPAWN_TIME sejak
## penanda. Samakan SPAWN_TIME dengan lama ayunan tangan di animasi.
const CRADLE_SUB_STAR_INTERVAL := 0.04
const CRADLE_SUB_SPAWN_TIME := 0.55
## Lebar kipas (DERAJAT, total) di sekitar arah bidikan lengan. Bintang menyapu
## dari satu tepi kipas ke tepi lain selama SPAWN_TIME.
const CRADLE_SUB_FAN_DEGREES := 90.0
## Radius (px) = hitbox. Damage & dorongan sama dengan bintang attack_4.
const CRADLE_SUB_STAR_RADIUS := 12.0
## Laju awal (px/detik); laju = awal x exp(ACCEL x umur), dibatasi MAX_SPEED.
const CRADLE_SUB_STAR_SPEED := 20.0
const CRADLE_SUB_STAR_ACCEL := 4.0
const CRADLE_SUB_STAR_MAX_SPEED := 600.0
## Umur bintang (detik) sebelum lenyap sendiri.
const CRADLE_SUB_STAR_LIFE := 5.0
## Mencakar hanya kalau jaraknya minimal sebanyak ini x CRADLE_ORBIT_RANGE.
## Mencegah cakaran berantai dari posisi menempel (dia harus menjauh dulu).
const CRADLE_ATTACK_MIN_RANGE := 0.7
## Mengangkat tangan: lama ancang-ancang = lama animasi `windup`, dikali ini.
const CRADLE_WINDUP_MULT := 1.0
## Anti-cheese: selama ancang-ancang cakaran (`attack`), kalau Bara lebih dekat
## dari FLEE_RANGE (pusat ke pusat, px) Cradle kabur menjauh dengan laju FLEE_SPEED
## (percepatan FLEE_ACCEL). Bara yang menempel di kepala tidak terjangkau tangan.
## ANGKA AWAL, belum disetel.
const CRADLE_FLEE_RANGE := 200.0
const CRADLE_FLEE_SPEED := 500.0
const CRADLE_FLEE_ACCEL := 2500.0
## Saat mencakar ia melayang MENGEJAR Bara, sedikit lebih cepat dari Bara.
## 1.12 x PLAYER_MAX_SPEED: cukup untuk menyusul, tidak mustahil dihindari
## (Bara masih punya dash).
const CRADLE_CLAW_SPEED_MULT := 3.0
## Lama mencakar sambil mengejar (detik). Animasi `attack` di-loop selama ini.
const CRADLE_CLAW_TIME := 1.4
## Dorongan saat cakaran kena.
const CRADLE_KNOCKBACK := 150.0
## Daftar animasi serangan. Menambah serangan = buat animasi di
## ACradleModel.tscn yang menggerakkan HandL/HandR, lalu tulis namanya di sini.
## Satu dipilih acak; animasi yang belum ada otomatis jatuh ke "attack".
##   "attack"   = cakaran (mengejar Bara)
##   "attack_2" = empat sinar bintang (hitscan) dari sela telapak
##   "attack_4" = segerombol bintang menyebar lalu sedikit mengejar Bara
##   "attack_5" = rentetan ledakan bintang melingkar, celahnya berselang-seling
##   "attack_6" = empat laser dari samping Bara, bidikannya menebak gerak Bara
const CRADLE_ATTACKS: Array = ["attack", "attack_2", "attack_4", "attack_5", "attack_6"]
## Cooldown ANTI-ULANG: sebuah serangan baru boleh dipakai lagi setelah Cradle
## memakai sekian serangan LAIN. 3 = tidak mungkin kembali sebelum tiga serangan
## lain lewat. Dihitung per serangan yang DIPILIH (yang batal pun dihitung).
## Kalau terlalu besar untuk jumlah serangan, bos memakai yang paling lama
## tidak dipakai (tidak pernah macet).
const CRADLE_ATTACK_COOLDOWN := 3
## Cooldown khusus per serangan (menimpa yang di atas), mis. {"attack_4": 4}.
## Kosong = semua pakai CRADLE_ATTACK_COOLDOWN. 0 = boleh langsung berulang.
const CRADLE_ATTACK_COOLDOWN_OVERRIDE := {"attack_5": 2}

# --- A Cradle: attack_2 (sinar bintang / hitscan) ---
## Bintang terbentuk di sela telapak, membesar sampai sebesar ini (radius px
## sprite) tepat sebelum ditembak. Juga ukuran sinar yang memanjang saat ditembak.
const CRADLE_BEAM_STAR_RADIUS := 12.0
## Setengah lebar PITA bahaya sinar (px). Terpisah dari ukuran bintang saat
## mengisi: "seberapa lebar yang melukai" beda urusan dari "seberapa besar
## tampak saat mengisi". Kecilkan kalau sinarnya terasa tidak adil.
const CRADLE_BEAM_HALF_WIDTH := 12.0
## Berapa kali menembak dalam satu serangan attack_2.
const CRADLE_BEAM_SHOTS := 4
## JEDA antar tembakan attack_2 (detik, dihitung dari satu tembakan ke
## berikutnya). 0 = pakai panjang satu siklus animasi `attack_2_shoot` apa
## adanya. Isi angka untuk mengatur ritme tembakan tanpa mengubah animasi:
## animasi dipercepat/diperlambat supaya satu siklus = jeda ini.
const CRADLE_BEAM_SHOT_INTERVAL := 1.0
## Lama sinar tampak di layar setelah ditembak sebelum memudar (detik). Visual
## saja, tidak melukai selama ini.
const CRADLE_BEAM_LINGER := 0.3
## Damage satu sinar.
const CRADLE_BEAM_DAMAGE := 10
const CRADLE_BEAM_KNOCKBACK := 160.0

# --- A Cradle: attack_4 (gerombolan bintang) ---
## Jumlah bintang per serangan (diacak dalam rentang ini, inklusif).
const CRADLE_SWARM_COUNT := Vector2i(15, 25)
## Radius satu bintang (px) = hitbox-nya; ekornya ikut skala ini.
const CRADLE_SWARM_STAR_RADIUS := 6.0
## Damage satu bintang.
const CRADLE_SWARM_DAMAGE := 4
const CRADLE_SWARM_KNOCKBACK := 90.0
## Fase gerak tiap bintang:
## 1) menyebar dari Cradle dengan kecepatan ACAK dalam rentang ini (px/detik)
##    selama CRADLE_SWARM_OUT_TIME. Rentang (bukan satu angka) membuat
##    gerombolannya tidak terlihat seperti satu dinding rapi.
const CRADLE_SWARM_OUT_SPEED := Vector2(150.0, 220.0)
const CRADLE_SWARM_OUT_TIME := 0.5
## 2) melambat ke sekian x kecepatan selama perlambatan.
const CRADLE_SWARM_SLOW_MULT := 0.1
## 3) mengejar Bara sambil belok lembut (radian/detik) lalu kembali ke laju ini.
const CRADLE_SWARM_HOME_TURN := 20.0
const CRADLE_SWARM_CHASE_SPEED := 300.0
## Pengejaran (homing) BERHENTI kira-kira sekian detik sebelum mengenai Bara,
## jadi dodge di saat terakhir selalu berhasil (jendela homing "hampir kena").
const CRADLE_SWARM_HOME_STOP_LEAD := 0.1
## Umur bintang attack_4 (gerombolan & ledakan kepala), detik; juga umur bawaan.
## Umur serangan lain: CRADLE_RING_LIFE (attack_5), CRADLE_LASER_STAR_LIFE (attack_6).
const CRADLE_SWARM_MAX_LIFE := 5.0

## Bintang MENYEBAR RADIAL (seperti kipas) ke kedua sisi Cradle, bukan dua
## berkas lurus. Sudut sebarnya: 0 = lurus ke samping, makin besar makin
## melebar ke depan/belakang. Setengah-sudut tiap kipas, dalam DERAJAT.
const CRADLE_SWARM_SPREAD_DEGREES := 20.0

# --- A Cradle: suara bintang (bintang bisa puluhan sekaligus, jadi dibatasi) ---
const CRADLE_STAR_SPAWN_SFX := preload("res://asset/a-cradle/sfx/star-spawn.ogg")
const CRADLE_STAR_LOOP_SFX := preload("res://asset/a-cradle/sfx/star_loop.ogg")
## Volume (dB). Spawn: jarak minimal antar bunyi spawn (detik, bintang yang
## muncul lebih rapat dari ini diam, supaya gerombolan tidak jadi satu letupan).
## Loop: maksimum bintang yang boleh berdengung bersamaan (sisanya diam).
## ANGKA AWAL, belum disetel.
const CRADLE_STAR_SPAWN_DB := -14.0
const CRADLE_STAR_SPAWN_MIN_GAP := 0.04
const CRADLE_STAR_LOOP_DB := -4.0
const CRADLE_STAR_LOOP_VOICES := 3
## Tiap bintang mulai berbunyi setelah jeda acak ini (detik), dan nadanya
## diacak sedikit: tanpa itu puluhan bunyi yang sama menumpuk jadi satu letupan.
const CRADLE_STAR_SFX_DELAY := Vector2(0.02, 0.1)
const CRADLE_STAR_SFX_PITCH := Vector2(0.9, 1.15)
## attack_5: tiap ledakan membunyikan bunyi spawn sebanyak ini (tanpa dengung),
## masing-masing mulai berselang acak dalam rentang STAGGER (detik) dari yang
## sebelumnya. DB lebih kecil karena beberapa bunyi bertumpuk. ANGKA AWAL.
const CRADLE_RING_SFX_COUNT := 5
const CRADLE_RING_SFX_STAGGER := Vector2(0.03, 0.08)
const CRADLE_RING_SFX_DB := -18.0

# --- A Cradle: attack_4 ledakan kedua (dari atas kepala) ---
## Saat gerombolan pertama terbang (penanda star_fly_out), sekian bintang
## meledak MELINGKAR penuh dari satu titik di kepala. 0 = matikan ledakan ini.
## Ukuran & damage sama dengan gerombolan, tapi terbang LURUS (tidak mengejar).
const CRADLE_HEAD_BURST_COUNT := 32
## Laju awal bintang ledakan (px/detik). ANGKA SEMENTARA, belum disetel.
const CRADLE_HEAD_BURST_SPEED := 50.0
## Pusat ledakan, dalam PIXEL GAMBAR KEPALA dari pusatnya (frame 256x256,
## -y = atas). (0, -110) = dekat ubun-ubun. Ikut skala Cradle otomatis.
const CRADLE_HEAD_BURST_CENTER := Vector2(0.0, -110.0)

# --- A Cradle: attack_5 (rentetan ledakan melingkar) ---
## Ancang-ancangnya ada di animasi `attack_5` sendiri: ledakan pertama keluar
## saat animasi melewati penanda `start_shoot`, sisanya tiap RING_INTERVAL. Ledakan ke-2, ke-4, ... diputar setengah celah (180/COUNT derajat)
## supaya bintangnya tepat di celah ledakan sebelumnya.
## Jumlah ledakan dalam satu serangan.
const CRADLE_RING_BURSTS := 36
## Jeda antar ledakan (detik).
const CRADLE_RING_INTERVAL := 0.15
## Bintang per ledakan (satu lingkaran penuh).
const CRADLE_RING_COUNT := 14
## Putaran tiap ledakan dari ledakan sebelumnya (DERAJAT, menumpuk: ledakan
## ke-k diputar k x ini). -1 = otomatis setengah celah (180/COUNT), jadi
## bintangnya tepat menutup celah ledakan sebelumnya.
const CRADLE_RING_ROTATION := 80.0
## Laju bintang (px/detik). Terbang lurus, tidak mengejar.
const CRADLE_RING_SPEED := 100.0
## Umur bintang attack_5 (detik) sebelum lenyap sendiri.
const CRADLE_RING_LIFE := 15.0
## Pusat ledakan, PIXEL GAMBAR KEPALA dari pusatnya (sama seperti
## CRADLE_HEAD_BURST_CENTER).
const CRADLE_RING_CENTER := Vector2(0.0, 0.0)

# --- A Cradle: attack_6 (empat laser, bidikan prediktif) ---
## Cradle melesat ke sisi Bara (setinggi Bara, sekian px ke samping) lalu
## MENGUNCI posisi di situ sampai serangan selesai. Sisinya BERGANTIAN tiap
## serangan: kanan Bara, lalu kiri, lalu kanan, dst.
const CRADLE_LASER_SIDE_DISTANCE := 200.0
## Lama melesat ke posisi itu (detik), seperti attack_4.
const CRADLE_LASER_SNAP_TIME := 0.4
## BIDIKAN PREDIKTIF. Saat TELL mulai (CRADLE_LASER_TELL_TIME sebelum tembak),
## bidikan DIKUNCI pada tebakan posisi Bara: Bara + kecepatannya x TELL_TIME x
## ini. 1.0 = tebakan pas untuk Bara yang lurus terus (= kena kalau tidak belok
## di saat terakhir). Bukan lagi "jauh menebak", tapi "seberapa percaya tebakan".
const CRADLE_LASER_LEAD_SCALE := 2.0
## Kepekaan bidikan: kecepatan Bara dirata-rata selama ini (detik) sebelum
## dipakai menebak. Kecil = cepat bereaksi tapi gelisah; besar = tenang/lambat.
const CRADLE_LASER_VELOCITY_WINDOW := 0.02
## Kecepatan tangan (dan garis bidik) berbelok mengikuti Bara. Makin besar
## makin lekat; kecil = garis tertinggal & menyapu pelan. 0 = seketika.
const CRADLE_LASER_TURN_SPEED := 8.0
## Setelah menembak, tangan DIAM (tidak membidik Bara) sampai sekian detik
## sebelum tembakan berikutnya, lalu mulai membidik lagi ("mengisi"). Jadi
## tangan yang bergerak membidik = tembakan sebentar lagi. Termasuk TELL_TIME
## (yang bagian akhirnya beku), jadi minimal = TELL_TIME.
const CRADLE_LASER_CHARGE_TIME := 0.5
## Jumlah tembakan dalam satu serangan.
const CRADLE_LASER_SHOTS := 6
## Jeda antar tembakan (detik), dihitung dari penanda `start_shoot`.
const CRADLE_LASER_INTERVAL := 0.8
## Garis bidik membeku pada tebakan lalu MELEBAR selama sekian detik sebelum
## tembakan (telegraf). Juga = seberapa jauh ke depan tebakannya. Dikecilkan =
## lebih sedikit waktu untuk belok menghindar.
const CRADLE_LASER_TELL_TIME := 0.3
## Setengah lebar laser saat menyala (px) = setengah lebar hitbox-nya.
const CRADLE_LASER_HALF_WIDTH := 12.0
## Setengah lebar garis bidik saat istirahat (px). Tipis: hanya penunjuk arah.
const CRADLE_LASER_REST_HALF_WIDTH := 1.5
## Lama laser menyala setelah ditembak sebelum surut jadi garis bidik (detik).
## Visual saja: yang melukai hanya satu uji garis saat ditembak.
const CRADLE_LASER_LINGER := 0.45
## Panjang gelombang riak yang merambat di sepanjang laser saat ditembak (px,
## dari puncak ke puncak). Kecil = riak rapat; besar = ayunan lebar & landai.
const CRADLE_LASER_RIPPLE_WAVELENGTH := 80.0
## Bintang besar yang muncul sepanjang garis laser tiap tembakan lalu pelan-pelan
## membelok mengejar Bara (tanpa berhenti mengejar). Radius = hitbox. 0 bintang
## = matikan. Mulai di START px dari ujung jari, berjarak SPACING; yang jatuh di
## luar arena dilewati. ANGKA AWAL, belum disetel.
const CRADLE_LASER_STAR_COUNT := 5
const CRADLE_LASER_STAR_RADIUS := 20.0
const CRADLE_LASER_STAR_START := 20.0
const CRADLE_LASER_STAR_SPACING := 200.0
const CRADLE_LASER_STAR_SPEED := 35.0
## Kecepatan belok (rad/detik). Kecil = lambat & mudah dihindari.
const CRADLE_LASER_STAR_TURN := 50.0
## Umur bintang attack_6 (detik) sebelum lenyap sendiri.
const CRADLE_LASER_STAR_LIFE := 1.5
const CRADLE_LASER_DAMAGE := 8
const CRADLE_LASER_KNOCKBACK := 140.0

# --- A Cradle: attack_4 posisi ---
## Saat attack_4, Cradle melesat ke ATAS Bara dan TETAP di atasnya selama
## serangan: mengikuti posisi X Bara persis, sekian px di atasnya.
const CRADLE_SWARM_HOVER_ABOVE := 70.0
## Lama melesat ke posisi itu saat serangan dimulai (detik). Sangat pendek =
## praktis langsung di atas Bara, tanpa percepatan bertahap.
const CRADLE_SWARM_HOVER_SNAP_TIME := 0.3

# --- A Cradle: umum untuk proyektil ---
## Dikurangi dari setiap uji kena proyektil Cradle (px, menguntungkan pemain):
## bintang/sinar yang cuma menyerempet garis tubuh tidak dihitung kena.
const CRADLE_HIT_GRACE := 2.0


# ------------------------------------------------------------------ musuh: Mandate of Heaven (bos retakan)
## Tidak punya badan tetap. Satu siklus:
##   retakan muncul -> retak (TAHAN di frame 3, lalu TAHAN di frame 6) -> PECAH:
##   Bara yang masih di dalam lingkaran kena -> "Retakan" (mata) tampak di tempat
##   itu, pupilnya menatap Bara (HANYA saat ini Mandate bisa dilukai) -> memudar
##   -> retakan berikutnya di titik TEBAKAN gerak Bara.
## Pecah pertama = layar putih; berikutnya = kaca pecah (MandateGlass).
## Gambar: MandateRig.gd. Damage = attack_damage di data (x ENEMY_DAMAGE_SCALE).

## Jari-jari daerah kena saat pecah (px). Lingkaran retakan di layar = ini.
const MANDATE_STRIKE_RADIUS := 200.0
## Badan untuk serangan Bara (kira-kira lubang hitam Retakan).
const MANDATE_RADIUS := 100.0
## Lebar gambar Retakan (mata) di layar (px).
const MANDATE_SHATTER_SIZE := 400.0
## Lama tiap frame retakan saat BERGERAK (frame 1->2->3 dan 4->5->6).
const MANDATE_CRACK_FRAME_TIME := 0.12
## Lama tahan di frame 3 dan frame 6 (detik).
const MANDATE_CRACK_HOLD_3 := 1.0
const MANDATE_CRACK_HOLD_6 := 1.5
## Pengali alpha gambar retakan: frame 1-2 aslinya nyaris transparan (~0.1).
const MANDATE_CRACK_ALPHA_BOOST := 2.5
## Retakan pertama: titik acak sejauh ini dari Bara (px).
const MANDATE_FIRST_OFFSET_MIN := 8.0
const MANDATE_FIRST_OFFSET_MAX := 40.0
## Retakan berikutnya: posisi Bara + kecepatannya x waktu ini (detik), dibatasi.
const MANDATE_PREDICT_TIME := 1.0
const MANDATE_PREDICT_MAX_LEAD := 140.0
## Retakan tidak pernah sedekat ini ke tepi arena (px).
const MANDATE_EDGE_MARGIN := 50.0
const MANDATE_KNOCKBACK := 160.0
## Layar putih (pecah pertama): tahan penuh, lalu pudar (detik).
const MANDATE_WHITE_HOLD := 0.25
const MANDATE_WHITE_FADE := 0.9
## Kaca pecah (pecah berikutnya): lamanya (detik). Pecahannya mulai dari
## lingkaran retakan lalu terlempar ~2x jari-jarinya (MandateGlass.SPREAD).
const MANDATE_GLASS_TIME := 0.75
## Lama Retakan (mata) tampak sebelum memudar, lalu lama memudarnya.
const MANDATE_SHATTER_TIME := 5
const MANDATE_FADE_TIME := 1.5
## Pupil: seberapa sigap menyusul (per detik), dan jarak Bara (px) saat pupil
## sudah di tepi lubang.
const MANDATE_PUPIL_FOLLOW := 10.0
const MANDATE_PUPIL_REACH := 120.0

# --- Mandate: tarikan saat retakan besar terbentuk ---
## Selama retakan terbentuk (sampai pecah) Bara sedikit tertarik ke pusatnya.
## KEKUATAN TARIKAN = kecepatan dorong (px/detik) tepat di pusat; makin jauh
## makin lemah, hilang di MANDATE_PULL_RADIUS. Bara berlari 95 px/s, jadi
## 30-50 masih "sedikit" (bisa dilawan dengan berjalan), 95+ = tidak bisa kabur
## tanpa dash. Bisa ditimpa per bos di data (ArenaEnemyData "pull_force"; 0 = pakai ini).
const MANDATE_PULL_SPEED := 150.0
## Jangkauan tarikan (px dari pusat retakan). Terpisah dari area muncul bintang
## pusaran, yang diatur di scene battle-new/MandateVortex.tscn.
const MANDATE_PULL_RADIUS := 200.0
## Tarikan menguat dari 0 ke penuh selama sekian detik sejak retakan muncul.
const MANDATE_PULL_RAMP := 1.0
## Pusaran bintang (cradle-star.png) adalah scene pemancar partikel yang bisa diedit:
## battle-new/MandateVortex.tscn (jumlah, umur, area muncul, putaran, ukuran, warna).

# --- Mandate: bunyi (satu konstanta per bunyi, setel sendiri dengan telinga) ---
const MANDATE_SFX_CRACK := preload("res://asset/SFX/mandate/portal-cracking.ogg")
const MANDATE_SFX_TP := preload("res://asset/SFX/mandate/portal tp.ogg")
const MANDATE_SFX_LASER := preload("res://asset/SFX/mandate/laser-shot.mp3")
## Diputar tiap retakan muncul (pertama & setiap pindah).
const MANDATE_SFX_CRACK_DB := 0.0
## Diputar tiap retakan PECAH (layar putih & kaca). Aslinya agak keras.
const MANDATE_SFX_TP_DB := -8.0
## Satu kali per rentetan laser, saat menembak.
const MANDATE_SFX_LASER_DB := 0.0

# --- Mandate: rentetan retakan kecil (setelah pecah) ---
## Retakan kecil mulai terbuka sekian detik setelah pecah (layar putih sudah reda).
const MANDATE_BATCH_DELAY := 1.2
## Peluang tiap rentetan jadi tentakel (sisanya laser). Berlaku sejak rentetan
## pertama (tidak lagi digerbang HP).
const MANDATE_TENTACLE_CHANCE := 0.5
## Lebar celah (frame 5) di layar (px).
const MANDATE_FRACTURE_SIZE := 64.0
## Membuka (frame 1 -> 5) dan menutup (5 -> 1) (detik).
const MANDATE_FRACTURE_OPEN_TIME := 0.6
const MANDATE_FRACTURE_CLOSE_TIME := 0.4
## Retakan kecil tidak pernah lebih dekat ke tepi arena dari ini (px).
const MANDATE_FRACTURE_MARGIN := 14.0

# --- Mandate: rentetan LASER ---
## Jumlah retakan per rentetan (acak, batas kedua ujung ikut).
const MANDATE_LASER_COUNT := Vector2i(8, 12)
## Jarak tiap retakan dari tempat Bara berdiri saat dimunculkan (acak, px).
const MANDATE_LASER_DISTANCE := Vector2(90.0, 200.0)
## Setengah lebar sinar = setengah lebar daerah kena (px).
const MANDATE_LASER_HALF_WIDTH := 4.0
## Sinar menyala sebelum surut (detik); selama itu TIDAK melukai (uji kena 1x saat tembak).
const MANDATE_LASER_LINGER := 0.45
## Menembus kebal dash (kebal setelah kena pukul tetap berlaku -> paling banyak 1 kena/rentetan).
const MANDATE_LASER_DAMAGE := 6
const MANDATE_LASER_KNOCKBACK := 120.0
## Garis peringatan: setipis ini saat retakan mulai terbuka (makin terang dan
## sedikit melebar sampai sama dengan lebar sinar saat menembak).
const MANDATE_LASER_LINE_HALF_WIDTH := 1.2
## Garis peringatan laser: seredup ini saat retakan mulai terbuka, penuh saat menembak.
const MANDATE_LASER_WARN_MIN_ALPHA := 0.3
const MANDATE_LASER_GLOW := Color(0.25, 0.55, 1.0)
const MANDATE_LASER_CORE := Color(0.0, 0.0, 0.02)
const MANDATE_LASER_CORE_RATIO := 0.6

# --- Mandate: rentetan TENTAKEL ---
## Empat retakan di utara/timur/selatan/barat Bara sejauh ini (px), mengikutinya.
const MANDATE_TENTACLE_DISTANCE := 110.0
## Kecepatan ikut Bara (x PLAYER_MAX_SPEED), berlaku untuk KEEMPAT retakan, sesuai
## tentakel yang sedang giliran: sumbu SEARAH tentakel itu = FAST (tidak bisa mundur
## menghindar), sumbu melintang = SLOW (bisa menyamping). Utara/selatan menyerang:
## vertikal FAST, horizontal SLOW. Timur/barat menyerang: horizontal FAST, vertikal SLOW.
## Bisa ditimpa per bos di data (ArenaEnemyData, grup "Mandate of Heaven"; 0 = pakai ini).
const MANDATE_TENTACLE_FOLLOW_FAST := 0.7
const MANDATE_TENTACLE_FOLLOW_SLOW := 0.7
## Ukuran tentakel di layar (px). Skala boleh tidak proporsional.
const MANDATE_TENTACLE_LENGTH := 320.0
const MANDATE_TENTACLE_WIDTH := 24.0
## Lebar daerah kena = bagian ini dari lebar gambar (menguntungkan pemain).
const MANDATE_TENTACLE_HIT_WIDTH := 0.6
## Tentakel selebar penuh sampai sejauh ini (0..1 panjangnya), lalu meruncing ke ujung.
const MANDATE_TENTACLE_TAPER_START := 0.55
## Garis peringatan pertama (dari retakan terbuka penuh sampai tusukan utara).
const MANDATE_TENTACLE_FIRST_TELEGRAPH := 0.9
## Tusukan: memanjang, bertahan penuh, menarik kembali (detik). Tusukan berikutnya
## mulai persis setelah yang ini selesai; garis peringatannya muncul begitu yang
## ini mulai memanjang.
const MANDATE_TENTACLE_EXTEND := 0.2
const MANDATE_TENTACLE_HOLD := 0.35
const MANDATE_TENTACLE_RETRACT := 0.35
## Tentakel yang tidak giliran hanya mengintip keluar sejauh ini (px, tanpa hitbox).
const MANDATE_TENTACLE_PEEK := 5.0
## Kena pukul biasa (dash MENYELAMATKAN).
const MANDATE_TENTACLE_DAMAGE := 9
const MANDATE_TENTACLE_KNOCKBACK := 150.0

# --- Mandate FASE 2 (setelah HP habis pertama kali; MandatePhase2.gd) ---
## Urutan tetap: edgeball -> dash -> laser barrage -> ulang. Tiap pergantian
## serangan = "ganti dimensi" penuh: kaca pecah + phase2intro, Bara ditarik ke
## pusat (tanpa kendali), kamera zoom + layar hitam, latar ganti, dimensi kosong
## sebentar. Selama ganti dimensi Bara KEBAL dan Mandate tidak bisa dilukai.
## Ganti dimensi: tarikan Bara ke pusat (detik), zoom kamera (x zoom normal).
const MANDATE_P2_PULL_TIME := 1.0
const MANDATE_P2_ZOOM := 2.0
## Layar hitam: naik, tahan (latar ganti di sini), turun (detik).
const MANDATE_P2_BLACK_IN := 0.5
const MANDATE_P2_BLACK_HOLD := 0.3
const MANDATE_P2_BLACK_OUT := 0.4
## Dimensi kosong setelah layar hitam, sebelum serangan dimulai (detik).
const MANDATE_P2_EMPTY_TIME := 1.0
## Lebar gambar phase2intro di layar (px) saat ganti dimensi.
const MANDATE_P2_INTRO_SIZE := 400.0
## Latar: lama cross-fade antar mode shader (detik).
const MANDATE_P2_BG_FADE := 0.25
## Kamera fase 2 DIKUNCI di tengah arena (dimensi ini satu panggung tetap: bola
## edgeball di tepi & terjangan dari luar layar harus terlihat). 1.0 = seluruh
## arena masuk layar; lebih kecil = lebih dekat.
const MANDATE_P2_CAMERA_FIT := 1.0

# --- Mandate fase 2: EDGEBALL (latar kaleidoskop) ---
## Dua bola terkunci di kiri & kanan, setinggi tengah arena (px dari tepi).
const MANDATE_P2_ORB_INSET := 90.0
## Tinggi bola di layar (px) dan radius badannya untuk serangan Bara.
const MANDATE_P2_ORB_SIZE := 90.0
const MANDATE_P2_ORB_RADIUS := 32.0
## Jumlah proyektil per serangan (acak) dan jeda antar kemunculan (detik).
const MANDATE_P2_PROJ_COUNT := Vector2i(10, 14)
const MANDATE_P2_PROJ_INTERVAL := 0.5
## Muncul dari latar (tumbuh, gelap, TIDAK melukai), lalu melambat sampai diam.
const MANDATE_P2_PROJ_EMERGE := 0.8
const MANDATE_P2_PROJ_SETTLE := 0.4
## Laju awal saat menetap (px/detik, arah acak) dan laju merayap ke bola.
const MANDATE_P2_PROJ_DRIFT := 60.0
const MANDATE_P2_PROJ_CRAWL := 40.0
## Radius proyektil (= hitbox; bintang Cradle diskalakan ke ini) & warnanya.
const MANDATE_P2_PROJ_RADIUS := 7.0
const MANDATE_P2_PROJ_TINT := Color(0.35, 0.6, 1.0)
## Skala & kegelapan saat baru muncul dari latar (0 = sejauh-jauhnya).
const MANDATE_P2_PROJ_START_SCALE := 0.1
const MANDATE_P2_PROJ_FAR_DARK := 0.25
## Kena pukul biasa (dash MENYELAMATKAN). Sekali kena lalu lenyap.
const MANDATE_P2_PROJ_DAMAGE := 7
const MANDATE_P2_PROJ_KNOCKBACK := 100.0
## Proyektil muncul paling dekat sejauh ini dari tepi arena (px).
const MANDATE_P2_PROJ_MARGIN := 40.0

# --- Mandate fase 2: DASH (latar garis terpelintir) ---
## Tiga kali dash. Tiap dash: garis peringatan lewat Bara, arah TERKUNCI.
const MANDATE_P2_DASH_COUNT := 3
## Lebar gambar blackdashing di layar (px) — sedikit lebih besar dari fase 1.
const MANDATE_P2_DASH_SIZE := 440.0
## Setengah lebar daerah kena dash (px). Menembus kebal dash (keluar lajur!).
const MANDATE_P2_DASH_HALF_WIDTH := 70.0
## Lama garis peringatan sebelum menerjang (detik) dan laju terjangan (px/detik).
const MANDATE_P2_DASH_TELEGRAPH := 0.9
const MANDATE_P2_DASH_SPEED := 900.0
## Mulai sejauh ini di luar tepi arena (px; cukup untuk tidak terlihat, jangan
## besar — terjangan di luar layar tidak kelihatan). Dash 1-2 berhenti sejauh
## END_INSET DI DALAM tepi seberang (pecah + balik warna di situ); dash terakhir
## keluar layar.
const MANDATE_P2_DASH_OFFSCREEN := 120.0
const MANDATE_P2_DASH_END_INSET := 120.0
## Jeda setelah pecah sebelum dash berikutnya (detik).
const MANDATE_P2_DASH_GAP := 0.7
## Ukuran retakan frame 5 yang dicap di ujung dash (px).
const MANDATE_P2_DASH_STAMP_SIZE := 160.0
const MANDATE_P2_DASH_DAMAGE := 14
const MANDATE_P2_DASH_KNOCKBACK := 220.0

# --- Mandate fase 2: LASER BARRAGE (latar pusaran derau biru tua) ---
## Mandate "ke latar": blackstationary diperkecil & digelapkan, X = X Bara
## setiap frame, tinggi tetap. Hitbox ikut skala gambar.
const MANDATE_P2_BODY_SIZE := 220.0
const MANDATE_P2_BODY_RADIUS := 80.0
## Skala "jauh" saat di latar (x ukuran badan) dan kegelapannya (1 = tidak gelap).
const MANDATE_P2_BACK_SCALE := 0.8
const MANDATE_P2_BACK_DARK := 0.85
## Tinggi badan di latar (px dari atas arena) dan lama terbang ke latar (detik).
const MANDATE_P2_BACK_Y := 90.0
const MANDATE_P2_BACK_FLY := 0.8
## Retakan di mana saja di arena (jumlah acak), 3 tembakan serentak, membidik
## ulang Bara sebelum tiap tembakan.
const MANDATE_P2_BARRAGE_COUNT := Vector2i(14, 18)
const MANDATE_P2_BARRAGE_VOLLEYS := 3
## Jeda antar tembakan (detik; termasuk garis peringatan yang makin terang).
const MANDATE_P2_BARRAGE_INTERVAL := 1.1
## Menembus kebal dash (aturan laser fase 1).
const MANDATE_P2_BARRAGE_DAMAGE := 8
const MANDATE_P2_BARRAGE_KNOCKBACK := 120.0


# ------------------------------------------------------------------ musuh: Dukun Penyembuh (healer)

## Healer tidak menyerang. Dia menempel ke kawanan dan menyembuhkan yang paling
## parah. Semua angka di sini bisa ditimpa per-varian lewat ArenaEnemyData
## (heal_radius / heal_percent / heal_cast_time / heal_cooldown; 0 = pakai yang di sini).
const HEALER_RADIUS := 10.0
const HEALER_SPEED := 42.0
const HEALER_ACCEL := 220.0
## Jari-jari lingkaran penyembuhan (px). Semua kawan di dalamnya kena denyut.
const HEALER_HEAL_RADIUS := 70.0
## Sekali denyut menyembuhkan sebanyak ini dari max HP MASING-MASING kawan (0..1).
const HEALER_HEAL_PERCENT := 0.22
## Lama ancang-ancang sebelum denyut (pose casting) — jendela buat membunuhnya dulu.
const HEALER_CAST_TIME := 1.1
## Jeda antar denyut (detik, dihitung setelah denyut selesai).
const HEALER_COOLDOWN := 3.2
## Dia mendekat sampai sasaran berada di dalam jarak ini, baru berhenti dan
## merapal. Sedikit lebih kecil dari HEAL_RADIUS supaya sasaran tidak di tepi.
const HEALER_FOLLOW_RANGE := 52.0
## Kalau Bara lebih dekat dari ini, dia menggeser menjauh sedikit sambil tetap
## di dekat kawanan (bukan kabur: pemain tetap bisa mengejarnya).
const HEALER_PLAYER_SPACE := 46.0
## Jarak nyaman dari pusat kawanan saat tidak ada yang perlu disembuhkan.
const HEALER_HUDDLE_RANGE := 34.0

# ------------------------------------------------------------------ musuh: Tombak (serudukan prediktif)

const TOMBAK_RADIUS := 11.0
## Berkeliling pelan di sekitar Bara sebelum menyeruduk.
const TOMBAK_WANDER_SPEED := 34.0
const TOMBAK_ACCEL := 230.0
## Jarak nyaman saat berkeliling (dia menjaga jarak sejauh ini).
const TOMBAK_WANDER_RANGE := 95.0
## Lama berkeliling sebelum boleh menyeruduk lagi (detik).
const TOMBAK_IDLE_TIME := 1.6
## Hanya menyeruduk kalau Bara berada dalam jarak ini. JANGAN jauh lebih besar
## dari jangkauan serudukan (TOMBAK_CHARGE_SPEED x TOMBAK_CHARGE_TIME ~ 122 px),
## kalau tidak Tombak menyeruduk dari jarak yang tidak mungkin sampai.
const TOMBAK_TRIGGER_RANGE := 135.0
## Lama ancang-ancang (menurunkan tombak) sebelum meluncur.
const TOMBAK_WINDUP := 0.75
## KETEPATAN PREDIKSI. 0 = membidik posisi Bara sekarang (gampang dihindari
## dengan bergerak), 1 = memimpin sempurna kalau Bara lanjut lurus, > 1 =
## kelebihan memimpin. Ini "akurasi" yang diminta: naikkan untuk musuh yang
## lebih pintar. Bisa ditimpa per-varian lewat ArenaEnemyData.prediction.
const TOMBAK_PREDICTION := 0.85
## Kecepatan Bara dirata-rata selama ini (detik) sebelum dipakai memprediksi,
## supaya satu sentakan arah tidak langsung membelokkan bidikan.
const TOMBAK_VELOCITY_WINDOW := 0.25
## Prediksi tidak boleh melempar sasaran lebih jauh dari ini dari posisi Bara
## (px), supaya serudukan tidak pernah terlihat asal-asalan.
const TOMBAK_PREDICTION_MAX_LEAD := 120.0
const TOMBAK_CHARGE_SPEED := 290.0
## Lama serudukan DASAR (detik). Lama sebenarnya dihitung saat bidikan terkunci:
## tepat secukupnya untuk sampai ke titik tebakan, dijepit di
## [TOMBAK_CHARGE_TIME x 0.5, TOMBAK_CHARGE_TIME x TOMBAK_CHARGE_STRETCH].
## Tanpa ini, Bara yang lari menjauh membuat titik tebakan berada di luar
## jangkauan dan serudukan selalu berhenti kurang jauh.
const TOMBAK_CHARGE_TIME := 0.42
## Serudukan boleh diperpanjang sampai sekian kali TOMBAK_CHARGE_TIME.
const TOMBAK_CHARGE_STRETCH := 1.8
## Radius ujung tombak saat meluncur. Lebih besar dari Kapak: tombaknya panjang,
## dan tebakan arah tidak pernah tepat 100% (Bara masih bisa menambah kecepatan
## setelah bidikan terkunci), jadi serudukan yang "hampir kena" tetap terasa adil.
const TOMBAK_HIT_RADIUS := 26.0
const TOMBAK_KNOCKBACK := 165.0
## Jeda setelah menyeruduk — lebih lama dari Kapak: ini jendela balasan pemain.
const TOMBAK_RECOVER := 0.95

# ------------------------------------------------------------------ musuh: Mbah Bagas (bola api membesar)

const MBAH_RADIUS := 11.0
const MBAH_SPEED := 40.0
const MBAH_ACCEL := 210.0
## Dia berusaha tetap di antara dua jarak ini dari Bara.
const MBAH_RANGE_MIN := 105.0
const MBAH_RANGE_MAX := 165.0
## Pengali kecepatan saat mundur (lebih panik daripada saat maju).
const MBAH_RETREAT_SPEED_MULT := 1.45
## "Tidak perlu bergerak" selama ini (detik) -> mulai mengisi bola api.
## Timer ini direset setiap kali dia terpaksa mundur atau mengejar jarak.
const MBAH_CALM_TIME := 1.4
## LAMA PENGISIAN bola api (detik). Bisa ditimpa per-varian lewat
## ArenaEnemyData.charge_time.
const MBAH_CHARGE_TIME := 1.9
## Bola api tumbuh dari skala ini ke skala ini selama pengisian (1.0 = ukuran
## penuh = radius MBAH_FIREBALL_RADIUS).
const MBAH_FIREBALL_START_SCALE := 0.2
const MBAH_FIREBALL_END_SCALE := 1.0
## Radius bola api penuh (px) — ini juga radius tabrakannya saat terbang.
const MBAH_FIREBALL_RADIUS := 11.0
## Dia masih boleh mundur selama mengisi, tapi dengan kecepatan sepelan ini.
const MBAH_CHARGE_MOVE_MULT := 0.35
## Pengisian batal kalau Bara sampai sedekat ini (dia kaget dan mundur dulu).
## 0 = tidak pernah batal.
const MBAH_CHARGE_BREAK_RANGE := 55.0
const MBAH_FIREBALL_SPEED := 108.0
const MBAH_FIREBALL_KNOCKBACK := 120.0
## Jeda setelah melepas bola api.
const MBAH_RECOVER := 1.2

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
