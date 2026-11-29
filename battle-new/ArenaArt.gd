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

# ------------------------------------------------------------------ Bara (WAHANA)
# Kanvas 518x455, karakter berdiri di dasar gambar. Pivot = tengah-bawah.

const BARA_IDLE := preload("res://asset/Char/bara/bara_idle.png")
const BARA_PUNCH := preload("res://asset/Char/bara/bara_punch.png")
const BARA_KICK := preload("res://asset/Char/bara/bara_kick.png")
const BARA_SMASH := preload("res://asset/Char/bara/bara_smash.png")
const BARA_SHIELD := preload("res://asset/Char/bara/bara_shield.png")

const BARA_SCALE := 0.082
const BARA_PIVOT := Vector2(248.0, 450.0)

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

## Pose Bara, siap dipasang ke PoseAnimator. Nilai "juice"-nya sengaja berbeda
## per pose supaya 3 frame yang sama terasa macam-macam.
static func apply_bara_poses(rig: PoseAnimator) -> void:
	var idle := _bara(BARA_IDLE)
	var punch := _bara(BARA_PUNCH)
	var kick := _bara(BARA_KICK)
	var smash := _bara(BARA_SMASH)
	var shield := _bara(BARA_SHIELD)

	# idle: melayang naik-turun (zero-g), tanpa ganti gambar.
	rig.add_pose(&"idle", [idle], 1.4, true, {"rise": 1.6, "curve": "wave"})
	# gerak: badan sedikit miring ke depan, pakai pose pukul sebagai "dorong".
	rig.add_pose(&"move", [idle, punch], 3.0, true, {"rise": 1.0, "rot": 0.05, "curve": "wave"})
	# serangan dasar: 3 frame cepat + sentakan maju.
	rig.add_pose(&"attack", [punch, punch, idle], 13.0, false, {"lunge": 6.0, "squash": 0.1})
	# skill 1: tendangan; lebih panjang, lebih jauh, badan memanjang.
	rig.add_pose(&"kick", [kick, kick, punch], 11.0, false, {"lunge": 9.0, "squash": 0.16, "rot": 0.1})
	# ultimate: hantaman; berat, getar, sedikit terangkat.
	rig.add_pose(&"smash", [smash, smash, punch], 9.0, false, {"lunge": 7.0, "squash": 0.2, "shake": 1.2, "rise": 3.0})
	# ancang-ancang ultimate: tahan pose hantaman sambil bergetar.
	rig.add_pose(&"cast", [smash], 2.0, true, {"rise": 2.5, "shake": 0.8, "curve": "wave"})
	# guard: tahan pose perisai.
	rig.add_pose(&"guard", [shield], 2.5, true, {"recoil": 1.2, "curve": "wave"})
	# kena serangan: terdorong ke belakang + goyang.
	rig.add_pose(&"hurt", [shield, idle], 10.0, false, {"recoil": 7.0, "rot": -0.12, "shake": 1.0})
	# dash: pose pukul condong, dipakai sebentar saja.
	rig.add_pose(&"dash", [punch], 6.0, false, {"lunge": 4.0, "rot": 0.18, "squash": 0.18})
	# mati: jatuh berputar, tahan frame terakhir.
	rig.add_pose(&"die", [shield, idle], 3.0, false, {"rot": 1.1, "rise": -6.0, "hold": true, "curve": "ease"})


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


static func _bara(tex: Texture2D) -> Dictionary:
	return PoseAnimator.frame(tex, BARA_SCALE, BARA_PIVOT)


static func _panah(tex: Texture2D) -> Dictionary:
	return PoseAnimator.frame(tex, PANAH_SCALE, PANAH_PIVOT)
