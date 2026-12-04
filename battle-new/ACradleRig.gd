class_name ACradleRig
extends PoseAnimator
## "A Cradle": kepala melayang + sepasang tangan di bawahnya, tiap tangan
## dihubungkan lengan. Turunan PoseAnimator (seperti TiangRig) supaya seluruh
## kode arena memperlakukannya persis seperti rig sprite biasa: play, tint,
## flash, shake, time_scale, is_busy.
##
## Animasi dimainkan AnimationPlayer (%Anim) dari scene ini, jadi serangan baru
## cukup dibuat di editor: bikin animasi yang menggerakkan HandL/HandR, lalu
## taruh namanya di ArenaConfig.CRADLE_ATTACKS. Lengan TIDAK pernah di-keyframe
## dan TIDAK pernah berubah panjang. Tiap lengan dua ruas (lengan atas + lengan
## bawah, sprite yang sama); tiap frame siku dihitung (IK 2 ruas) supaya
## pundak -> siku -> pergelangan tersambung, lalu kedua ruas hanya diputar.
##
## Node (semua bisa diatur di editor):
##   %Body = skala & tinggi seluruh bos (satu tempat untuk mengatur besarnya)
##   %Aim  = diputar kode supaya tangan menghadap Bara (kepala TIDAK berputar)
##   %Head %HandL %HandR
##   %ArmL %ArmR           = lengan atas (pangkal di pundak)
##   %ForearmL %ForearmR   = lengan bawah (pangkal di siku, ujung di pergelangan)
##   %ShoulderL %ShoulderR = pangkal lengan di dekat kepala (Marker2D)
##   %WristL %WristR       = titik tempel lengan di tangan (Marker2D, anak tiap
##                           tangan; ikut pindah, putar & flip bersama tangannya)
##
## Hitbox: HANYA tangan (kepala tidak melukai). Radius = CRADLE_HAND_RADIUS
## dalam pixel sprite, jadi ikut sendiri kalau bosnya diperbesar.
##
## BESAR BOS: ArenaConfig.CRADLE_BODY_SCALE. Satu angka itu mengubah gambar,
## hitbox tangan, dan badan tabrakannya. (Mengubah skala %Body di editor juga
## bisa, tapi badan tabrakannya tidak ikut.)
##
## Tiap bagian (kepala, tangan, lengan) adalah sprite sheet 2 frame bertumpuk
## (vframes = 2). Frame-nya ditukar terus-menerus (FRAME_FPS) supaya garisnya
## "bergetar" seperti animasi tangan — sama untuk semua bagian, jadi satu
## detak saja.

## Pose arena -> animasi di scene. Pose tanpa animasi (move, hurt) dipetakan ke
## idle; kena pukul cukup kedip + getar dari kode.
const POSE_TO_ANIM := {
	&"idle": &"idle", &"move": &"idle",
	&"windup": &"windup", &"attack": &"attack",
}
## Pose yang memakai kepala "menyerang" (gambar mulut menyala): semua yang
## namanya mulai dengan ini (attack, attack_2_shoot, attack_4), KECUALI
## ancang-ancang (nama berisi "windup", mis. attack_2_windup).
const ATTACK_POSE_PREFIX := "attack"
const DIE_TIME := 0.45
## Kecepatan tukar frame sheet (frame per detik). Kecil = goyangan lambat.
const FRAME_FPS := 8.0
## Panjang satu ruas lengan dalam pixel sprite (isi gambar a-cradle-arm.png,
## x 20..235). Dikali scale.x node-nya, jadi bisa diatur di editor.
const ARM_SEGMENT := 216.0
## Siku menekuk ke LUAR (menjauhi garis tengah badan). false = ke dalam.
const ELBOWS_OUT := true
## Seberapa cepat tangan berputar mengejar bidikan (per detik).
const AIM_FOLLOW := 7.0
## Ujung kuku pada gambar tangan (256x256), relatif ke pusat gambar. Diukur
## dari asset/a-cradle/a-cradle-hand.png (isi teratas di y=40 -> 128-40=88 ke atas).
const FINGERTIP_LOCAL := Vector2(-7, -88)

var _body: Node2D
var _body_rest := Vector2.ZERO
var _aim_node: Node2D
var _anim: AnimationPlayer
var _tween: Tween
var _shake_amount := 0.0
var _speed := 1.0
var _dying := false
var _frame_time := 0.0
var _base_scale := Vector2.ONE
var _parts: Array[Sprite2D] = []
var _head_normal: Texture2D = null   ## kepala biasa (dari scene), dipulihkan setelah menyerang

## Besar seluruh bos. 1.0 = ukuran %Body di scene. Diisi ArenaEnemy dari
## ArenaConfig.CRADLE_BODY_SCALE.
var body_scale := 1.0:
	set(value):
		body_scale = maxf(value, 0.05)
		_apply_body_scale()


func _ready() -> void:
	# Jalan SETELAH %Anim (anak rig ini) menggerakkan tangan di frame yang sama.
	# Tanpa ini lengan tertinggal satu frame dan terlihat lepas saat mencakar.
	process_priority = 1
	_body = get_node("%Body")
	_aim_node = get_node("%Aim")
	_body_rest = _body.position
	_base_scale = _body.scale
	_apply_body_scale()
	for name_ in ["%Head", "%HandL", "%HandR", "%ArmL", "%ArmR", "%ForearmL", "%ForearmR"]:
		var sp := get_node_or_null(name_) as Sprite2D
		if sp != null:
			_parts.append(sp)
	_anim = _anim_player()
	play(&"idle")
	_update_arms()


func _process(delta: float) -> void:
	_frame_time += delta * time_scale
	var f := int(_frame_time * FRAME_FPS) % 2
	for sp in _parts:
		sp.frame = f
	if _anim != null:
		_anim.speed_scale = _speed * time_scale
	if _shake_amount > 0.0 and _body != null:
		_shake_amount = maxf(_shake_amount - delta * 28.0 * time_scale, 0.0)
		_body.position.x = _body_rest.x + randf_range(-_shake_amount, _shake_amount)
		_body.position.y = _body_rest.y + randf_range(-_shake_amount, _shake_amount)
		if _shake_amount <= 0.0:
			_body.position = _body_rest
	_update_arms()


func _apply_body_scale() -> void:
	if _body != null and not _dying:
		_body.scale = _base_scale * body_scale


# ------------------------------------------------------------------ pose

func has_pose(pose: StringName) -> bool:
	if pose == &"die":
		return true
	var player := _anim_player()
	return player != null and player.has_animation(_anim_name(pose))


## Nama animasi untuk pose: lewat POSE_TO_ANIM kalau dipetakan, kalau tidak
## namanya sendiri — jadi animasi baru (mis. `attack_sapu`) langsung bisa
## dimainkan tanpa mengubah kode.
func _anim_name(pose: StringName) -> StringName:
	return POSE_TO_ANIM.get(pose, pose)


func pose_length(pose: StringName) -> float:
	if pose == &"die":
		return DIE_TIME
	var player := _anim_player()
	var a := _anim_name(pose)
	if player != null and player.has_animation(a):
		return player.get_animation(a).length
	return 0.0


## Dicari saat dibutuhkan: ArenaEnemy.setup() menanyakan lama pose SEBELUM rig
## masuk tree (jadi _ready belum jalan).
func _anim_player() -> AnimationPlayer:
	if _anim == null:
		_anim = get_node_or_null("%Anim") as AnimationPlayer
	return _anim


## Sibuk = animasi sekali-jalan (windup, attack) masih berputar.
func is_busy() -> bool:
	if _dying:
		return true
	if _anim == null or not _anim.is_playing():
		return false
	var a := _anim.get_animation(_anim.current_animation)
	return a != null and a.loop_mode == Animation.LOOP_NONE


## Tukar gambar kepala: sheet menyerang saat menyerang, kepala biasa selain itu.
## Kedua sheet sama ukurannya (2 frame), jadi frame & posisi tidak berubah.
func _set_attack_head(on: bool) -> void:
	var h := get_node_or_null("%Head") as Sprite2D
	if h == null:
		return
	if _head_normal == null:
		_head_normal = h.texture
	h.texture = ArenaArt.cradle_head_attack_texture() if on else _head_normal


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
	# Animasi loop yang sudah jalan jangan di-restart (idle tidak boleh tersentak).
	var already := _anim.current_animation == String(a) and _anim.is_playing()
	if already and _anim.get_animation(a).loop_mode != Animation.LOOP_NONE:
		_anim.speed_scale = _speed * time_scale
		return 0.0
	current_pose = pose
	_set_attack_head(String(a).begins_with(ATTACK_POSE_PREFIX) and not String(a).contains("windup"))
	_anim.speed_scale = _speed * time_scale
	_anim.play(a)
	return _anim.get_animation(a).length / _speed


# ------------------------------------------------------------------ efek

func shake(strength: float) -> void:
	_shake_amount = maxf(_shake_amount, strength)


func flash(color := Color(4.0, 4.0, 4.0), seconds := 0.12) -> void:
	if _body == null:
		return
	_body.modulate = color
	create_tween().tween_property(_body, "modulate", Color.WHITE, maxf(seconds, 0.01))


func tint(color: Color) -> void:
	if _body != null:
		_body.modulate = color


func _die() -> void:
	_dying = true
	current_pose = &"die"
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_body, "scale", _body.scale * 0.2, DIE_TIME)
	_tween.tween_property(_body, "rotation", 0.6, DIE_TIME)


# ------------------------------------------------------------------ waktu animasi & penanda

## Detik ke berapa animasi yang sedang jalan sekarang. -1.0 kalau tidak ada.
## Dipakai serangan proyektil: waktunya ditentukan PENANDA di animasi, bukan
## angka tebakan di kode.
func anim_position() -> float:
	if _anim == null or _anim.current_animation == "":
		return -1.0
	return _anim.current_animation_position


## Detik penanda `marker` pada pose `pose` (-1.0 kalau pose/penanda tidak ada).
## Penanda dibuat pemilik di editor (Animation > Add Marker), jadi mengubah
## timing serangan tidak perlu mengubah kode.
func marker_time(pose: StringName, marker: StringName) -> float:
	var player := _anim_player()
	var a := _anim_name(pose)
	if player == null or not player.has_animation(a):
		return -1.0
	var anim := player.get_animation(a)
	if not anim.has_marker(marker):
		return -1.0
	return anim.get_marker_time(marker)


# ------------------------------------------------------------------ titik tembak

## Titik pada kepala (dunia). `local` = pixel gambar kepala dari pusatnya
## (frame 256x256, -y = atas), jadi ikut skala & posisi kepala di editor.
func head_point(local: Vector2) -> Vector2:
	var h := get_node_or_null("%Head") as Node2D
	return h.to_global(local) if h != null else global_position


## Titik di SELA kedua telapak (dunia) — tempat bintang attack_2 terbentuk.
func palms_midpoint() -> Vector2:
	return (hand_center(true) + hand_center(false)) * 0.5


## Ujung kuku/jari sebuah tangan (dunia) — tempat bintang attack_4 muncul dan
## pangkal sinar attack_2. Diukur dari gambar tangan: isi teratasnya (kuku) ada
## di (-7, -88) dari pusat gambar 256x256, dan kuku menunjuk ke -y lokal tangan.
func fingertip(left: bool) -> Vector2:
	var h: Node2D = _hand(left)
	if h == null:
		return global_position
	return h.to_global(FINGERTIP_LOCAL)


# ------------------------------------------------------------------ membidik

## Titik poros putar tangan (%Aim, dunia). Sinar yang dibidik dari sini
## sejajar dengan arah tangan.
func aim_pivot() -> Vector2:
	return _aim_node.global_position if _aim_node != null else global_position


## Putar %Aim supaya tangan menghadap `dir` (arah dunia). Kepala tidak ikut
## berputar: hanya tangan-tangannya yang menoleh. Tangan "istirahat" menunjuk ke
## BAWAH (+y), jadi sudut nolnya PI/2.
func aim(dir: Vector2, dt := 0.0, follow := AIM_FOLLOW) -> void:
	if _aim_node == null or dir.length_squared() < 0.0001 or _dying:
		return
	var target := dir.angle() - PI * 0.5
	if dt <= 0.0 or follow <= 0.0:
		_aim_node.rotation = target
	else:
		_aim_node.rotation = lerp_angle(_aim_node.rotation, target, 1.0 - exp(-follow * dt))


## Arah tangan SEKARANG (dunia), hasil aim() termasuk sisa smoothing-nya.
## Dipakai attack_6 supaya garis laser persis searah cakar yang tampak.
func aim_direction() -> Vector2:
	if _aim_node == null:
		return Vector2.DOWN
	return Vector2.from_angle(_aim_node.global_rotation + PI * 0.5)


# ------------------------------------------------------------------ hitbox tangan

## Pusat kedua tangan (dunia) — satu-satunya bagian yang melukai.
func hand_center(left: bool) -> Vector2:
	var h: Node2D = _hand(left)
	return h.global_position if h != null else global_position


## Radius lingkaran hitbox satu tangan. CRADLE_HAND_RADIUS diukur dalam pixel
## SPRITE (ruang %Body), jadi mengubah skala %Body di editor otomatis mengubah
## hitbox-nya juga.
func hand_radius() -> float:
	if _body == null:
		return ArenaConfig.CRADLE_HAND_RADIUS
	return ArenaConfig.CRADLE_HAND_RADIUS * absf(_body.global_scale.x)


## Salah satu tangan menyentuh lingkaran (pusat `world_pos`, radius `r`)?
func hands_touch(world_pos: Vector2, r: float) -> bool:
	var reach := hand_radius() + r
	return world_pos.distance_to(hand_center(true)) <= reach \
		or world_pos.distance_to(hand_center(false)) <= reach


func _hand(left: bool) -> Node2D:
	return get_node_or_null("%HandL" if left else "%HandR") as Node2D


# ------------------------------------------------------------------ lengan

# Tiap lengan: pundak -> siku -> pergelangan. Dua ruas sama panjang (tidak
# pernah melar), siku dicari dengan hukum cosinus. Kalau tangan lebih jauh dari
# dua ruas, lengan lurus menunjuk ke tangan (tidak bisa menyambung tanpa melar).
func _update_arms() -> void:
	_solve_arm(get_node_or_null("%ArmL"), get_node_or_null("%ForearmL"),
		get_node_or_null("%ShoulderL"), get_node_or_null("%WristL"), 1.0)
	_solve_arm(get_node_or_null("%ArmR"), get_node_or_null("%ForearmR"),
		get_node_or_null("%ShoulderR"), get_node_or_null("%WristR"), -1.0)


## `side` = arah tekuk siku: +1 untuk lengan kiri, -1 kanan (cermin), supaya
## kedua siku menekuk ke luar (atau ke dalam kalau ELBOWS_OUT = false).
func _solve_arm(upper: Node2D, fore: Node2D, shoulder: Node2D, wrist: Node2D, side: float) -> void:
	if upper == null or shoulder == null or wrist == null:
		return
	var start := shoulder.position
	var end: Vector2 = upper.get_parent().to_local(wrist.global_position)
	var to := end - start
	upper.position = start
	if fore == null:
		upper.rotation = to.angle()   # lengan satu ruas: cukup menunjuk ke tangan
		return
	var a := ARM_SEGMENT * absf(upper.scale.x)
	var b := ARM_SEGMENT * absf(fore.scale.x)
	var d := clampf(to.length(), absf(a - b) + 0.001, a + b)
	# Sudut di pundak antara garis pundak->tangan dan lengan atas.
	var cos_s := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var bend := side * (1.0 if ELBOWS_OUT else -1.0)
	upper.rotation = to.angle() + acos(cos_s) * bend
	var elbow := start + Vector2.from_angle(upper.rotation) * a
	fore.position = elbow
	fore.rotation = (end - elbow).angle()
