class_name ArenaArt
extends RefCounted
## Satu-satunya tempat yang menyebut path gambar. Semua aset di sini SUDAH ADA
## di proyek — tidak ada aset baru (syarat lomba: no AI generated asset).
##
## Tiap pose dibangun dari 3 frame atau kurang, lengkap dengan skala dan titik
## tumpu (pivot) masing-masing. Pivot = titik di gambar yang jadi "kaki"
## karakter, dalam pixel texture asli. Karena kanvas tiap gambar beda ukuran,
## pivot per-frame inilah yang membuat karakter tidak melompat saat ganti frame.
##
## Kalau nanti ada sprite baru dari ilustrator, cukup ubah file ini.

# ------------------------------------------------------------------ Bara (WAHANA) = Gundam baru
# Satu sprite sheet 1920x1080 dari ilustrator: 6 pose, SATU gambar per gerakan.
#   baris atas : diam, pukul, tendang
#   baris bawah: perisai, pukulan api (ultimate), terbang (dash)
# Semua menghadap kanan. Tiap pose dipotong (AtlasTexture) dengan kotak di bawah,
# hasil ukur otomatis dari pixel gambarnya (margin 3px, tidak menyentuh pose lain).
#
# Pivot (dalam pixel potongan) = titik tumpu yang diselaraskan antar pose:
#   x = titik berat badan (sayap/api/perisai tidak dihitung), supaya badan
#       tidak bergeser ke samping saat ganti pose
#   y = telapak kaki; pose terbang (badan mendatar) memakai titik berat yang
#       disamakan tingginya dengan pose diam
# Karena cuma 1 gambar per gerakan, kehalusan datang dari kode: crossfade,
# badan yang menyusul target, sentakan kecil saat ganti gambar, dan condong ke
# arah gerak (lihat "penghalus" di PoseAnimator.gd).

const GUNDAM_SHEET := preload("res://asset/Char/GundamBaru.png")

const GUNDAM_REGIONS := {
	&"idle": Rect2(39, 38, 327, 459),
	&"punch": Rect2(541, 60, 405, 438),
	&"kick": Rect2(963, 81, 462, 447),
	&"guard": Rect2(79, 619, 329, 423),
	&"power": Rect2(518, 568, 440, 444),
	&"fly": Rect2(1009, 605, 423, 318),
}
const GUNDAM_PIVOTS := {
	&"idle": Vector2(170.5, 455.0),
	&"punch": Vector2(177.2, 434.0),
	&"kick": Vector2(192.8, 443.0),
	&"guard": Vector2(147.4, 419.0),
	&"power": Vector2(202.8, 440.0),
	&"fly": Vector2(241.2, 417.5),
}
## Pose diam ~453px tinggi -> ~36px di layar (sama dengan Bara lama).
const GUNDAM_SCALE := 0.08
## Gambar besar diperkecil ~12x: filter linear + mipmap supaya tidak berkedip
## (aliasing) saat badan diputar / di-squash. Ganti ke TEXTURE_FILTER_NEAREST
## kalau mau tampilan pixel tajam.
const GUNDAM_FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static var _gundam_cache := {}

# ------------------------------------------------------------------ senjata: Masamura
# VFX tebasan dari tim: 1 gambar 336x268 berisi 11 frame dalam kisi 3x4
# (112x67 per sel), dibaca kiri->kanan lalu atas->bawah. Sel ke-12 kosong.
#   frame 1-6  = tebasan melengkung (tebasan pertama)
#   frame 7-11 = tebasan mendatar   (tebasan kedua)
# Semua menghadap kanan; arah tebasan diatur dengan memutar node-nya.

const MASAMURA_SHEET := preload("res://asset/weapon/masamura/pedang-darah.png")
const MASAMURA_CELL := Vector2i(112, 67)
const MASAMURA_COLS := 3
const MASAMURA_FRAMES := 11

static var _masamura_cache: Array[AtlasTexture] = []


## Potongan satu frame VFX Masamura (0..10). Dibuat sekali, dipakai bersama.
static func masamura_frame(i: int) -> AtlasTexture:
	if _masamura_cache.is_empty():
		for n in MASAMURA_FRAMES:
			var tex := AtlasTexture.new()
			tex.atlas = MASAMURA_SHEET
			tex.region = Rect2(
				Vector2(n % MASAMURA_COLS, n / MASAMURA_COLS) * Vector2(MASAMURA_CELL),
				Vector2(MASAMURA_CELL))
			tex.filter_clip = true   # jangan mengambil pixel frame sebelah
			_masamura_cache.append(tex)
	return _masamura_cache[clampi(i, 0, MASAMURA_FRAMES - 1)]


# ------------------------------------------------------------------ senjata: A Certain Lance
# 1 gambar 256x256 berisi 7 frame dalam kisi 2x4 (128x64 per sel), dibaca
# kiri->kanan lalu atas->bawah; sel ke-8 kosong.
#   frame 1   = tombak ditahan rendah di samping badan (ancang-ancang)
#   frame 2-7 = tusukan
# Menghadap kanan; arahnya diatur dengan memutar node-nya.

const LANCE_SHEET := preload("res://asset/weapon/a-certain-lance/a-certain-lance.png")
const LANCE_CELL := Vector2i(128, 64)
const LANCE_COLS := 2
const LANCE_FRAMES := 7
## Kelopak yang berhamburan dari ujung tombak saat menusuk.
const LANCE_PETAL := preload("res://asset/weapon/a-certain-lance/lance-petal.png")

static var _lance_cache: Array[AtlasTexture] = []


## Potongan satu frame VFX A Certain Lance (0..6). Dibuat sekali, dipakai bersama.
static func lance_frame(i: int) -> AtlasTexture:
	if _lance_cache.is_empty():
		for n in LANCE_FRAMES:
			var tex := AtlasTexture.new()
			tex.atlas = LANCE_SHEET
			tex.region = Rect2(
				Vector2(n % LANCE_COLS, n / LANCE_COLS) * Vector2(LANCE_CELL),
				Vector2(LANCE_CELL))
			tex.filter_clip = true   # jangan mengambil pixel frame sebelah
			_lance_cache.append(tex)
	return _lance_cache[clampi(i, 0, LANCE_FRAMES - 1)]


# ------------------------------------------------------------------ Kapak (pengejar)
# Hati-hati: "Kapak_prepare" kanvasnya 515x484, dua yang lain 2716x2552.
# Karena itu skalanya berbeda jauh, tapi hasil di layar jadi sama besar.

const KAPAK_PREPARE := preload("res://asset/enemy/Kapak_prepare-removebg-preview.png")
const KAPAK_LUNGE := preload("res://asset/enemy/kapak meluncur.png")
const KAPAK_FINISH := preload("res://asset/enemy/kapak finish.png")

const KAPAK_PREPARE_SCALE := 0.072
const KAPAK_PREPARE_PIVOT := Vector2(205.0, 481.0)
const KAPAK_BIG_SCALE := 0.0145
const KAPAK_BIG_PIVOT := Vector2(1358.0, 2543.0)

# ------------------------------------------------------------------ Panah (pemanah)
# Ketiganya kanvas 2716x2552.

const PANAH_IDLE := preload("res://asset/enemy/panah-prepare.png")
const PANAH_WIND1 := preload("res://asset/enemy/panah-wind-1.png")
const PANAH_WIND2 := preload("res://asset/enemy/panah-wind-2.png")

const PANAH_SCALE := 0.0145
const PANAH_PIVOT := Vector2(1358.0, 2521.0)

# ------------------------------------------------------------------ Dukun Penyembuh (healer)
# Tiga gambar: diam, merapal (aura hijau), menyebar (denyut). Kanvasnya beda
# ukuran, jadi skala & pivot diukur per gambar dengan
# battle-new/tests/measure_sprites.gd -> tinggi badan sama (~36 px di layar).
# Pivot = (titik berat badan, baris kaki) dalam pixel gambar aslinya.

const HEALER_IDLE := preload("res://asset/enemy/healer-idle.png")
const HEALER_CAST := preload("res://asset/enemy/healer-casting.png")
const HEALER_SPREAD := preload("res://asset/enemy/healer-spread.png")

const HEALER_IDLE_SCALE := 0.0308
const HEALER_IDLE_PIVOT := Vector2(674.0, 1274.0)
const HEALER_CAST_SCALE := 0.0337
const HEALER_CAST_PIVOT := Vector2(794.0, 1384.0)
const HEALER_SPREAD_SCALE := 0.0233
const HEALER_SPREAD_PIVOT := Vector2(1116.0, 1917.0)

# ------------------------------------------------------------------ Tombak (serudukan)
# Dua gambar: diam (tombak teracung, menghadap KIRI — sengaja begitu kata
# pemiliknya) dan meluncur (tombak lurus ke depan, menghadap kanan).

const TOMBAK_IDLE := preload("res://asset/enemy/tombak-idle.png")
const TOMBAK_CHARGE := preload("res://asset/enemy/tombak-charge.png")

const TOMBAK_IDLE_SCALE := 0.0150
const TOMBAK_IDLE_PIVOT := Vector2(1419.0, 2429.0)
const TOMBAK_CHARGE_SCALE := 0.0156
const TOMBAK_CHARGE_PIVOT := Vector2(1748.0, 2415.0)

# ------------------------------------------------------------------ Mbah Bagas (bola api)
# Dua pose + satu bola api. Bola apinya dipotong rapat (AtlasTexture) dari
# kanvas 4096x4096 supaya bisa dipakai sebagai proyektil tanpa ruang kosong.

const MBAH_IDLE := preload("res://asset/enemy/mbah-bagas-idle.png")
const MBAH_CAST := preload("res://asset/enemy/mbah-bagas-cast.png")
const MBAH_FIREBALL := preload("res://asset/enemy/mbah-bagas-fireball.png")

const MBAH_IDLE_SCALE := 0.0194
const MBAH_IDLE_PIVOT := Vector2(1285.0, 2339.0)
const MBAH_CAST_SCALE := 0.0164
const MBAH_CAST_PIVOT := Vector2(1518.0, 3149.0)
## Kotak bola api di dalam gambar (diukur): isi gambarnya saja, tanpa margin.
const MBAH_FIREBALL_REGION := Rect2(1347.0, 1201.0, 1781.0, 1621.0)

static var _fireball_cache: AtlasTexture = null

# ------------------------------------------------------------------ latar & rintangan

const NEBULA := preload("res://asset/SBS - Seamless Space Backgrounds - Large 1024x1024/Large 1024x1024/Purple Nebula/Purple_Nebula_03-1024x1024.png")
const STARFIELD := preload("res://asset/SBS - Seamless Space Backgrounds - Large 1024x1024/Large 1024x1024/Starfields/Starfield_01-1024x1024.png")

## Batu luar angkasa: tiap set punya 16 frame rotasi (a1, b1, c1, ...).
const ASTEROID_DIRS := {
	"small": "res://asset/asteroids/small/",
	"medium": "res://asset/asteroids/medium/",
}
const ASTEROID_SETS := {
	"small": ["a1", "a3", "b1", "b3"],
	"medium": ["a1", "c1", "d1", "d3"],
}
const ASTEROID_FRAMES := 16


## Semua frame satu batu, mis. asteroid_frames("small", "a1").
static func asteroid_frames(size: String, set_name: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var dir: String = String(ASTEROID_DIRS.get(size, ""))
	if dir == "":
		return out
	for i in ASTEROID_FRAMES:
		var path := "%s%s%04d.png" % [dir, set_name, i]
		var tex := load(path) as Texture2D
		if tex != null:
			out.append(tex)
	return out


# ------------------------------------------------------------------ rangkaian pose

## Pose Bara (Gundam baru), siap dipasang ke PoseAnimator. Tiap gerakan cuma
## 1 gambar, jadi "juice"-nya yang membedakan rasa tiap aksi.
## fps di sini = 1 / lama pose (1 frame), mis. 2.0 = 0.5 detik.
static func apply_bara_poses(rig: PoseAnimator) -> void:
	var idle := _gundam(&"idle")
	var punch := _gundam(&"punch")
	var kick := _gundam(&"kick")
	var guard := _gundam(&"guard")
	var power := _gundam(&"power")
	var fly := _gundam(&"fly")

	rig.enable_smoothing(0.09, 26.0)
	rig.texture_filter = GUNDAM_FILTER

	# idle: melayang naik-turun + "bernapas" (zero-g), tanpa ganti gambar.
	rig.add_pose(&"idle", [idle], 1.0 / 1.4, true, {"rise": 1.6, "breathe": 0.012, "curve": "wave"})
	# gerak naik/turun saja: pose diam; condong ke arah gerak diisi ArenaPlayer lewat rig.lean.
	rig.add_pose(&"move", [idle], 1.0 / 0.9, true, {"rise": 1.0, "breathe": 0.008, "curve": "wave"})
	# terbang maju (kiri/kanan): pose terbang, sedikit naik-turun + mengayun
	# supaya tetap terasa melaju walau cuma 1 gambar.
	rig.add_pose(&"fly", [fly], 1.0 / 0.8, true, {"rise": 1.4, "rot": 0.03, "breathe": 0.01, "curve": "wave", "blend": 0.08})
	# serangan dasar: tarik -> hentak -> pantul. Dimainkan 1.5x = 0.33 detik,
	# sedikit lebih lama dari ATTACK_INTERVAL, jadi saat tombol ditahan Gundam
	# tetap di pose pukul (tidak kedap-kedip pukul/diam tiap tembakan).
	rig.add_pose(&"attack", [punch], 2.0, false, {"lunge": 5.0, "squash": 0.08, "rot": 0.04, "curve": "punch", "pop": 0.07, "blend": 0.06})
	# skill 1: tendangan meluncur; lebih jauh, badan memanjang.
	rig.add_pose(&"kick", [kick], 2.2, false, {"lunge": 8.0, "squash": 0.12, "rot": 0.08, "curve": "punch", "pop": 0.1, "blend": 0.05})
	# ancang-ancang ultimate (selama minigame drum): kepal tinju api, bergetar.
	rig.add_pose(&"cast", [power], 2.0, true, {"rise": 2.5, "shake": 0.6, "breathe": 0.02, "curve": "wave"})
	# ultimate: pukulan api; berat, getar, sentakan besar.
	rig.add_pose(&"smash", [power], 1.8, false, {"lunge": 9.0, "squash": 0.18, "shake": 1.0, "rise": 2.0, "curve": "punch", "pop": 0.14})
	# guard: tahan pose perisai.
	rig.add_pose(&"guard", [guard], 0.4, true, {"recoil": 1.2, "breathe": 0.01, "curve": "wave", "blend": 0.07})
	# kena serangan: terdorong ke belakang + goyang.
	rig.add_pose(&"hurt", [idle], 2.5, false, {"recoil": 7.0, "rot": -0.14, "shake": 1.0, "blend": 0.05})
	# dash: pose terbang, dipakai sebentar saja.
	rig.add_pose(&"dash", [fly], 2.6, false, {"lunge": 3.0, "rot": 0.05, "squash": 0.1, "pop": 0.08, "blend": 0.05})
	# mati: terbang lunglai sambil berputar, tahan frame terakhir.
	rig.add_pose(&"die", [fly], 1.5, false, {"rot": 0.5, "rise": -6.0, "hold": true, "curve": "ease", "blend": 0.2})


## Pose musuh pengejar (Kapak): 3 frame = siap, meluncur, selesai menebas.
static func apply_kapak_poses(rig: PoseAnimator) -> void:
	var prepare := PoseAnimator.frame(KAPAK_PREPARE, KAPAK_PREPARE_SCALE, KAPAK_PREPARE_PIVOT)
	var lunge := PoseAnimator.frame(KAPAK_LUNGE, KAPAK_BIG_SCALE, KAPAK_BIG_PIVOT)
	var finish := PoseAnimator.frame(KAPAK_FINISH, KAPAK_BIG_SCALE, KAPAK_BIG_PIVOT)

	rig.add_pose(&"idle", [prepare], 1.6, true, {"rise": 1.4, "curve": "wave"})
	# mengejar: bergantian siap/meluncur supaya kakinya terlihat bergerak.
	rig.add_pose(&"move", [prepare, lunge], 5.0, true, {"rise": 1.2, "rot": 0.04, "curve": "wave"})
	# ancang-ancang: tahan pose siap sambil bergetar makin kuat.
	rig.add_pose(&"windup", [prepare], 2.0, true, {"recoil": 4.0, "shake": 1.0, "curve": "ease"})
	# menebas: meluncur lalu pose selesai.
	rig.add_pose(&"attack", [lunge, lunge, finish], 10.0, false, {"lunge": 8.0, "squash": 0.14})
	rig.add_pose(&"hurt", [finish, prepare], 11.0, false, {"recoil": 6.0, "rot": -0.14, "shake": 1.0})
	rig.add_pose(&"die", [finish, lunge], 3.0, false, {"rot": 1.3, "rise": -5.0, "hold": true, "curve": "ease"})


## Pose musuh pemanah (Panah): 3 frame = diam, tarik busur, lepas.
static func apply_panah_poses(rig: PoseAnimator) -> void:
	var idle := _panah(PANAH_IDLE)
	var wind1 := _panah(PANAH_WIND1)
	var wind2 := _panah(PANAH_WIND2)

	rig.add_pose(&"idle", [idle], 1.5, true, {"rise": 1.3, "curve": "wave"})
	rig.add_pose(&"move", [idle, wind1], 4.0, true, {"rise": 1.1, "curve": "wave"})
	# tarik busur: 2 frame menahan, bergetar makin kuat sampai lepas.
	rig.add_pose(&"windup", [wind1, wind2], 3.2, false, {"recoil": 3.0, "shake": 0.9, "hold": true, "curve": "ease"})
	# lepas panah: frame tali terlepas + sentakan.
	rig.add_pose(&"attack", [wind2, wind2, idle], 12.0, false, {"recoil": 5.0, "squash": 0.1})
	rig.add_pose(&"hurt", [wind2, idle], 11.0, false, {"recoil": 6.0, "rot": -0.14, "shake": 1.0})
	rig.add_pose(&"die", [wind1, idle], 3.0, false, {"rot": 1.2, "rise": -5.0, "hold": true, "curve": "ease"})


## Pose Dukun Penyembuh. Dia tidak menyerang, jadi "attack" = denyut
## penyembuhan (pose menyebar) dan tidak ada pose serangan lain.
static func apply_healer_poses(rig: PoseAnimator) -> void:
	var idle := PoseAnimator.frame(HEALER_IDLE, HEALER_IDLE_SCALE, HEALER_IDLE_PIVOT)
	var cast := PoseAnimator.frame(HEALER_CAST, HEALER_CAST_SCALE, HEALER_CAST_PIVOT)
	var spread := PoseAnimator.frame(HEALER_SPREAD, HEALER_SPREAD_SCALE, HEALER_SPREAD_PIVOT)

	# Gambarnya besar lalu diperkecil ~30x: haluskan supaya tidak berkedip.
	rig.enable_smoothing(0.08, 24.0)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	rig.add_pose(&"idle", [idle], 1.0 / 1.5, true, {"rise": 1.3, "breathe": 0.012, "curve": "wave"})
	rig.add_pose(&"move", [idle], 1.0 / 1.0, true, {"rise": 1.1, "breathe": 0.01, "curve": "wave"})
	# merapal: tongkat diangkat, aura makin kuat (bergetar makin keras).
	rig.add_pose(&"windup", [cast], 1.0 / 1.2, true, {"rise": 2.0, "shake": 0.5, "breathe": 0.02, "curve": "wave"})
	# denyut: pose menyebar, sentakan kecil lalu kembali.
	rig.add_pose(&"attack", [spread], 1.0 / 0.55, false, {"rise": 3.0, "squash": 0.1, "pop": 0.1, "curve": "punch"})
	rig.add_pose(&"hurt", [idle], 2.5, false, {"recoil": 6.0, "rot": -0.14, "shake": 1.0, "blend": 0.05})
	rig.add_pose(&"die", [spread], 1.6, false, {"rot": 1.1, "rise": -5.0, "hold": true, "curve": "ease"})


## Pose Tombak. Gambar diam menghadap KIRI (sengaja, kata pemiliknya), gambar
## meluncur menghadap kanan; PoseAnimator membalik gambar sesuai arah hadap,
## jadi pose diam diberi tanda "flip" supaya keduanya menghadap arah yang sama.
static func apply_tombak_poses(rig: PoseAnimator) -> void:
	var idle := PoseAnimator.frame(TOMBAK_IDLE, TOMBAK_IDLE_SCALE, TOMBAK_IDLE_PIVOT, true)
	var charge := PoseAnimator.frame(TOMBAK_CHARGE, TOMBAK_CHARGE_SCALE, TOMBAK_CHARGE_PIVOT)

	rig.enable_smoothing(0.08, 24.0)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	rig.add_pose(&"idle", [idle], 1.0 / 1.4, true, {"rise": 1.4, "breathe": 0.014, "curve": "wave"})
	rig.add_pose(&"move", [idle], 1.0 / 0.8, true, {"rise": 1.6, "breathe": 0.01, "curve": "wave"})
	# ancang-ancang: menurunkan tombak, badan ditarik ke belakang, bergetar.
	rig.add_pose(&"windup", [charge], 1.0 / 1.2, true, {"recoil": 5.0, "shake": 0.9, "curve": "ease"})
	# menyeruduk: dorongan maju besar.
	rig.add_pose(&"attack", [charge], 1.0 / 0.45, false, {"lunge": 10.0, "squash": 0.14, "pop": 0.12, "curve": "punch"})
	rig.add_pose(&"hurt", [idle], 2.5, false, {"recoil": 6.0, "rot": -0.14, "shake": 1.0, "blend": 0.05})
	rig.add_pose(&"die", [charge], 1.5, false, {"rot": 1.2, "rise": -5.0, "hold": true, "curve": "ease"})


## Pose Mbah Bagas. Bola apinya BUKAN pose: node terpisah yang membesar
## (lihat MbahFireball.gd), jadi di sini hanya badannya.
static func apply_mbah_poses(rig: PoseAnimator) -> void:
	var idle := PoseAnimator.frame(MBAH_IDLE, MBAH_IDLE_SCALE, MBAH_IDLE_PIVOT)
	var cast := PoseAnimator.frame(MBAH_CAST, MBAH_CAST_SCALE, MBAH_CAST_PIVOT)

	rig.enable_smoothing(0.08, 24.0)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	rig.add_pose(&"idle", [idle], 1.0 / 1.6, true, {"rise": 1.2, "breathe": 0.012, "curve": "wave"})
	rig.add_pose(&"move", [idle], 1.0 / 0.9, true, {"rise": 1.0, "breathe": 0.008, "curve": "wave"})
	# mengisi: tongkat diacungkan, badan bergetar makin kuat seiring bola membesar.
	rig.add_pose(&"windup", [cast], 1.0 / 1.4, true, {"rise": 1.8, "shake": 0.7, "breathe": 0.016, "curve": "wave"})
	# melepas: sentakan ke depan.
	rig.add_pose(&"attack", [cast], 1.0 / 0.4, false, {"lunge": 6.0, "squash": 0.1, "pop": 0.1, "curve": "punch"})
	rig.add_pose(&"hurt", [idle], 2.5, false, {"recoil": 6.0, "rot": -0.14, "shake": 1.0, "blend": 0.05})
	rig.add_pose(&"die", [cast], 1.5, false, {"rot": 1.1, "rise": -5.0, "hold": true, "curve": "ease"})


## Texture bola api (potongan rapat), dipakai node pengisian maupun proyektil.
static func fireball_texture() -> Texture2D:
	if _fireball_cache == null:
		var tex := AtlasTexture.new()
		tex.atlas = MBAH_FIREBALL
		tex.region = MBAH_FIREBALL_REGION
		tex.filter_clip = true
		_fireball_cache = tex
	return _fireball_cache


## Rig Tiang Dunia: model 3D buatan pemilik (bukan sprite), dibungkus TiangRig
## supaya arena memperlakukannya sama seperti rig sprite. Lihat TiangRig.gd.
const TIANG_MODEL := preload("res://battle-new/enemies/TiangDuniaModel.tscn")


static func make_tiang_rig() -> TiangRig:
	return TIANG_MODEL.instantiate() as TiangRig


## Rig A Cradle: kepala + tangan + lengan dari asset/a-cradle. Lihat ACradleRig.gd.
const CRADLE_MODEL := preload("res://battle-new/enemies/ACradleModel.tscn")


static func make_cradle_rig() -> ACradleRig:
	return CRADLE_MODEL.instantiate() as ACradleRig


## Kepala A Cradle saat MENYERANG (mulut menyala). Sheet 2 frame seperti kepala
## biasa; dipakai ACradleRig selama pose serangan apa pun.
const CRADLE_HEAD_ATTACK := preload("res://asset/a-cradle/a-cradle-charlotte-attack.png")


static func cradle_head_attack_texture() -> Texture2D:
	return CRADLE_HEAD_ATTACK


## Bintang & ekornya untuk serangan proyektil A Cradle (attack_2 / attack_4).
const CRADLE_STAR := preload("res://asset/a-cradle/cradle-star.png")
const CRADLE_STAR_TRAIL := preload("res://asset/a-cradle/cradle-star-trail.png")


static func cradle_star_texture() -> Texture2D:
	return CRADLE_STAR


static func cradle_star_trail_texture() -> Texture2D:
	return CRADLE_STAR_TRAIL


## Mandate of Heaven (bos retakan). Ukuran, kisi frame & titik pupil: MandateRig.gd.
const MANDATE_CRACK := preload("res://asset/mandate-of-heaven/portal-crack-open.png")
const MANDATE_SHATTER := preload("res://asset/mandate-of-heaven/Retakan.png")
const MANDATE_PUPIL := preload("res://asset/mandate-of-heaven/Pupil.png")
## Retakan kecil (kisi 4x2, 5 frame: 1-4 membuka, 5 = celah hitam) dan tentakel.
const MANDATE_FRACTURES := preload("res://asset/mandate-of-heaven/mini-fractures.png")
const MANDATE_TENTACLE := preload("res://asset/mandate-of-heaven/tentakel.png")
## Fase 2: wujud pecah (ganti dimensi), badan diam & dash (hitam / putih = warna
## terbalik), dan bola tepi.
const MANDATE_P2_INTRO := preload("res://asset/mandate-of-heaven/phase2intro.png")
const MANDATE_P2_STATIONARY_BLACK := preload("res://asset/mandate-of-heaven/blackstationary.png")
const MANDATE_P2_STATIONARY_WHITE := preload("res://asset/mandate-of-heaven/whitestationary.png")
const MANDATE_P2_DASH_BLACK := preload("res://asset/mandate-of-heaven/blackdashing.png")
const MANDATE_P2_DASH_WHITE := preload("res://asset/mandate-of-heaven/whitedashing.png")
const MANDATE_P2_EDGEBALL := preload("res://asset/mandate-of-heaven/edgeball.png")


## Satu pose Gundam sebagai frame PoseAnimator. Potongan AtlasTexture dibuat
## sekali lalu dipakai bersama (arena bisa dibuat ulang berkali-kali).
static func _gundam(pose: StringName) -> Dictionary:
	var tex: AtlasTexture = _gundam_cache.get(pose)
	if tex == null:
		tex = AtlasTexture.new()
		tex.atlas = GUNDAM_SHEET
		tex.region = GUNDAM_REGIONS[pose]
		tex.filter_clip = true   # filter linear tidak boleh mengambil pixel pose sebelah
		_gundam_cache[pose] = tex
	return PoseAnimator.frame(tex, GUNDAM_SCALE, GUNDAM_PIVOTS[pose])


static func _panah(tex: Texture2D) -> Dictionary:
	return PoseAnimator.frame(tex, PANAH_SCALE, PANAH_PIVOT)
