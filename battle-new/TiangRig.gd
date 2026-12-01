class_name TiangRig
extends PoseAnimator
## "Rig" untuk Tiang Dunia: model 3D buatan pemilik (3 animasi: idle, windup,
## attack) yang dibungkus supaya ArenaEnemy bisa memperlakukannya persis seperti
## rig sprite biasa (Kapak, Panah). Sengaja turunan PoseAnimator: ArenaActor
## menyimpan `rig: PoseAnimator`, jadi seluruh kode arena (play, tint, flash,
## shake, time_scale, is_busy) tetap jalan tanpa diubah.
##
## Bedanya dengan PoseAnimator biasa:
##   - pose dimainkan oleh AnimationPlayer (%Anim) dari scene modelnya, bukan
##     urutan texture. Pose yang tidak punya animasi (move, hurt) dipetakan
##     atau cukup berupa kedip + getar dari kode.
##   - ia bisa MEMBIDIK: `aim()` memutar seluruh model supaya garis serangan
##     menghadap Bara. Garis itulah daerah bahaya (lihat beam_*()).
##
## Scene: battle-new/enemies/TiangDuniaModel.tscn (node: %Aim, %Visual, %Anim).
## Dipasang lewat ArenaArt.make_tiang_rig().

## Bentuk garis serangan pada skala 1, di ruang %Aim (origin = pusat kubus,
## sumbu -x = arah serangan). Diukur dari animasi `attack` dengan
## battle-new/tests/MeasureTiang.tscn. Ukur ulang kalau animasinya diubah.
const BEAM_NEAR := -32.0      ## ujung dekat (dekat kubus)
const BEAM_FAR := -456.0      ## ujung jauh
const BEAM_CENTER_Y := -12.0  ## garis tengahnya sedikit di atas pusat kubus
const BEAM_HALF_NEAR := 10.5  ## setengah tebal di ujung dekat (diukur: 21 px)
const BEAM_HALF_FAR := 23.0   ## setengah tebal di ujung jauh (diukur: 46 px; garisnya melebar)

## Pose arena -> animasi di model. Pose yang tidak ada di sini tidak punya
## animasi (hurt: cukup kedip + getar; die: gerak dari kode).
const POSE_TO_ANIM := {
	&"idle": &"idle", &"move": &"idle", &"windup": &"windup", &"attack": &"attack",
}
const DIE_TIME := 0.35

var _aim_node: Node2D
var _visual: Node2D
var _visual_rest := Vector2.ZERO   # posisi istirahat %Visual (dari scene), supaya getar tidak menggesernya
var _container: CanvasItem
var _anim: AnimationPlayer
var _tween: Tween
var _shake_amount := 0.0
var _speed := 1.0
var _dying := false


func _ready() -> void:
	_aim_node = get_node("%Aim")
	_visual = get_node("%Visual")
	_visual_rest = _visual.position
	_container = get_node("%Visual/SubViewportContainer")
	_anim = _anim_player()
	# Tanpa ini model sempat tampil sebentar dalam bentuk garis sebelum idle jalan.
	play(&"idle")


# ------------------------------------------------------------------ pose

func has_pose(pose: StringName) -> bool:
	if pose == &"die":
		return true
	var player := _anim_player()
	return player != null and player.has_animation(_anim_name(pose))


## Nama animasi untuk pose: lewat POSE_TO_ANIM kalau dipetakan (move -> idle),
## kalau tidak namanya sendiri. Jadi animasi baru buatan pemilik (mis.
## `attack_spikes`) langsung bisa dimainkan tanpa mengubah kode.
func _anim_name(pose: StringName) -> StringName:
	return POSE_TO_ANIM.get(pose, pose)


func pose_length(pose: StringName) -> float:
	if pose == &"die":
		return DIE_TIME
	var a := _anim_name(pose)
	var player := _anim_player()
	if a != &"" and player != null and player.has_animation(a):
		return player.get_animation(a).length
	return 0.0


## AnimationPlayer dari scene model. Dicari saat dibutuhkan (bukan hanya di
## _ready): ArenaEnemy.setup() menanyakan lama pose SEBELUM rig masuk tree, dan
## saat itu _ready belum jalan, jadi tanpa ini lama ancang-ancang terbaca 0.
func _anim_player() -> AnimationPlayer:
	if _anim == null:
		_anim = get_node_or_null("%Anim") as AnimationPlayer
	return _anim


## Sibuk = animasi sekali-jalan (windup, attack) masih berputar. Idle (loop)
## tidak pernah dianggap sibuk.
func is_busy() -> bool:
	if _dying:
		return true
	if _anim == null or not _anim.is_playing():
		return false
	var a := _anim.get_animation(_anim.current_animation)
	return a != null and a.loop_mode == Animation.LOOP_NONE


## Mainkan pose; mengembalikan lamanya dalam detik (setelah dipercepat).
func play(pose: StringName, speed := 1.0) -> float:
	if _anim == null or _dying:
		return 0.0
	if pose == &"die":
		_die()
		return DIE_TIME
	var a := _anim_name(pose)
	if not _anim.has_animation(a):
		return 0.0
	_speed = maxf(speed, 0.01)
	# Idle yang sudah jalan jangan di-restart (kubus tidak boleh tersentak).
	var already := _anim.current_animation == String(a) and _anim.is_playing()
	if a == &"idle" and already:
		_anim.speed_scale = _speed * time_scale
		return 0.0
	current_pose = pose
	# Hanya speed_scale yang diatur. Argumen custom_speed milik play() akan
	# DIKALIKAN lagi dengan speed_scale, jadi percepatannya terhitung dua kali.
	_anim.speed_scale = _speed * time_scale
	_anim.play(a)
	return _anim.get_animation(a).length / _speed


func _process(delta: float) -> void:
	# Slow-mo ultimate / hitstop: arena menyetel time_scale tiap frame.
	if _anim != null:
		_anim.speed_scale = _speed * time_scale
	if _shake_amount > 0.0 and _visual != null:
		_shake_amount = maxf(_shake_amount - delta * 28.0 * time_scale, 0.0)
		var base := _visual_rest
		_visual.position = base + Vector2(randf_range(-_shake_amount, _shake_amount),
				randf_range(-_shake_amount, _shake_amount))
		if _shake_amount <= 0.0:
			_visual.position = base


# ------------------------------------------------------------------ efek

func shake(strength: float) -> void:
	_shake_amount = maxf(_shake_amount, strength)


## Kedip terang sebentar (kena pukul).
func flash(color := Color(4.0, 4.0, 4.0), seconds := 0.12) -> void:
	if _aim_node == null:
		return
	_aim_node.modulate = color
	create_tween().tween_property(_aim_node, "modulate", Color.WHITE, maxf(seconds, 0.01))


## Warnai model terus-menerus (mis. memerah saat ancang-ancang).
func tint(color: Color) -> void:
	if _container != null:
		_container.self_modulate = color


## Mati: berputar lalu mengecil, semuanya dari kode (tanpa animasi baru).
func _die() -> void:
	_dying = true
	current_pose = &"die"
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_aim_node, "rotation", _aim_node.rotation + PI, DIE_TIME)
	_tween.tween_property(_aim_node, "scale", Vector2(0.15, 0.15), DIE_TIME)


# ------------------------------------------------------------------ membidik

## Seberapa cepat model berputar mengejar bidikan (per detik). Besar = sigap.
const AIM_FOLLOW := 14.0


## Putar model supaya garis serangan menuju `dir` (arah dunia). `distance` =
## jarak ke sasaran dari pusat kubus; dipakai untuk mengoreksi karena garis
## serangan sejajar tapi bergeser BEAM_CENTER_Y dari pusat kubus, bukan lewat
## pusatnya. Tanpa koreksi ini bidikan meleset ~7 derajat pada jarak 100 px.
## `dt` > 0 = berputar halus menuju arah itu; 0 = langsung (dipakai tes).
func aim(dir: Vector2, distance := 1000.0, dt := 0.0) -> void:
	if _aim_node == null or dir.length_squared() < 0.0001 or _dying:
		return
	var off := absf(BEAM_CENTER_Y)
	var d := maxf(distance, off + 0.5)
	# Garis serangan = sumbu -x lokal yang digeser BEAM_CENTER_Y. Agar garis itu
	# melewati sasaran: sudut lokal sasaran = PI + asin(off / d) (garis ada di
	# atas pusat, y negatif).
	var local_angle := PI + asin(off / d)
	var target := dir.angle() - local_angle
	if dt <= 0.0:
		_aim_node.rotation = target
	else:
		_aim_node.rotation = lerp_angle(_aim_node.rotation, target, 1.0 - exp(-AIM_FOLLOW * dt))


## Kembali ke posisi tegak pelan-pelan (saat tidak sedang membidik).
func relax(dt: float) -> void:
	if _aim_node == null or _dying:
		return
	_aim_node.rotation = lerp_angle(_aim_node.rotation, 0.0, 1.0 - exp(-4.0 * dt))


# ------------------------------------------------------------------ penanda hitbox

## Penanda hitbox yang di-keyframe pemilik: Node2D bernama `Hit` (Access as
## Unique Name) di bawah %Aim. Lingkaran bahaya = posisinya, radius =
## ArenaConfig.TIANG_HIT_UNIT x scale.x-nya. Bahaya HANYA selama scale.x >
## TIANG_HIT_MIN, jadi animasinya sendiri yang menentukan kapan serangan aktif.
## Pakai penanda kalau ADA node %Hit DAN animasi `pose` benar-benar
## meng-keyframe-nya. Animasi `attack` lama tidak menyentuh %Hit, jadi tetap
## memakai garis serangan lama (beam_*); animasi baru yang menggerakkan %Hit
## otomatis memakai penanda. Jadi menambah node %Hit tidak mengubah apa pun
## sampai pemilik men-keyframe-nya.
func attack_uses_marker(pose: StringName) -> bool:
	if _hit_node() == null:
		return false
	var player := _anim_player()
	if player == null or not player.has_animation(_anim_name(pose)):
		return false
	var anim := player.get_animation(_anim_name(pose))
	for i in anim.get_track_count():
		var path := String(anim.track_get_path(i))
		if path == "Hit" or path.begins_with("Hit:") or path.contains("/Hit:") or path.ends_with("/Hit"):
			return true
	return false


func hit_active() -> bool:
	var h := _hit_node()
	return h != null and h.is_visible_in_tree() and absf(h.global_scale.x) > ArenaConfig.TIANG_HIT_MIN


## {pos: Vector2 (dunia), radius: float}. Ikut putaran & skala %Aim dan model.
func hit_circle() -> Dictionary:
	var h := _hit_node()
	if h == null:
		return {"pos": global_position, "radius": 0.0}
	return {"pos": h.global_position, "radius": ArenaConfig.TIANG_HIT_UNIT * absf(h.global_scale.x)}


## Lingkaran hitbox menyentuh lingkaran (pusat `world_pos`, radius `r`)?
func hit_touches(world_pos: Vector2, r: float) -> bool:
	if not hit_active():
		return false
	var c := hit_circle()
	return world_pos.distance_to(c["pos"]) <= float(c["radius"]) + r


func _hit_node() -> Node2D:
	return get_node_or_null("%Hit") as Node2D


## Arah serangan sekarang (vektor satuan, dunia).
func beam_direction() -> Vector2:
	return Vector2.LEFT.rotated(_aim_node.global_rotation)


## Garis serangan sebagai segi empat (4 titik) dalam koordinat DUNIA.
func beam_polygon() -> PackedVector2Array:
	var local := PackedVector2Array([
		Vector2(BEAM_NEAR, BEAM_CENTER_Y - BEAM_HALF_NEAR),
		Vector2(BEAM_FAR, BEAM_CENTER_Y - BEAM_HALF_FAR),
		Vector2(BEAM_FAR, BEAM_CENTER_Y + BEAM_HALF_FAR),
		Vector2(BEAM_NEAR, BEAM_CENTER_Y + BEAM_HALF_NEAR),
	])
	var out := PackedVector2Array()
	var xf := _aim_node.global_transform
	for p in local:
		out.append(xf * p)
	return out


## Apakah lingkaran (pusat `world_pos`, radius `r`) menyentuh garis serangan?
## Garis melebar ke ujung jauh, jadi ketebalannya dihitung per posisi.
func beam_hits(world_pos: Vector2, r: float) -> bool:
	var p := _aim_node.to_local(world_pos)   # sudah memperhitungkan putaran & skala
	var s := _aim_node.global_scale.x
	if s <= 0.0001:
		return false
	var span := BEAM_FAR - BEAM_NEAR            # negatif
	var t := (p.x - BEAM_NEAR) / span          # 0 di ujung dekat, 1 di ujung jauh
	var reach := r / s
	if t < -reach / absf(span) or t > 1.0 + reach / absf(span):
		return false
	var half := lerpf(BEAM_HALF_NEAR, BEAM_HALF_FAR, clampf(t, 0.0, 1.0))
	return absf(p.y - BEAM_CENTER_Y) <= half + reach
