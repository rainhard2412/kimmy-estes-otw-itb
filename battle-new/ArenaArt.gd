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
