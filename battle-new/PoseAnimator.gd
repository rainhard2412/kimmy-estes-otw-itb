class_name PoseAnimator
extends Node2D
## Pemutar animasi 3-frame + "juice" prosedural. INI inti aturan aset:
## kita TIDAK membuat frame baru. Tiap pose cuma urutan texture yang sudah ada,
## lalu kode yang membuatnya terasa hidup (dorongan maju, squash, putaran,
## getaran, kedip putih, trail).
##
## Kenapa bukan AnimationPlayer? Karena sprite-sprite di proyek ini punya ukuran
## kanvas dan titik tumpu berbeda (515x484 vs 2716x2552). Di sini tiap frame
## menyimpan skala + pivot-nya sendiri, jadi karakter tidak "melompat" waktu
## ganti frame. Ukuran dan pivot tinggal diisi sekali per aktor.
##
## Pakai:
##     var rig := PoseAnimator.new()
##     add_child(rig)
##     rig.add_pose(&"idle", [PoseAnimator.frame(tex, 0.084, Vector2(259, 455))], 6.0, true)
##     rig.add_pose(&"attack", [f1, f2, f3], 14.0, false, {"lunge": 7.0, "squash": 0.14})
##     rig.play(&"attack")
##
## Semua pose otomatis balik ke `idle` setelah selesai, kecuali yang `hold`.

signal pose_finished(pose: StringName)

## Skala waktu khusus rig ini (1.0 = normal). Dipakai untuk mempercepat
## animasi skill tanpa menyentuh frame-nya ("animation juice" lewat kode).
@export var speed_scale := 1.0

## Skala waktu dunia (slow-mo ultimate, hitstop). Diisi aktor tiap frame.
## Terpisah dari speed_scale: speed_scale = "pose ini dipercepat", time_scale =
## "seluruh dunia sedang melambat".
var time_scale := 1.0

## true = sprite menghadap kanan. Mengubahnya membalik gambar + arah juice.
var facing_right := true:
	set(value):
		if value == facing_right:
			return
		_capture_ghost()   # gambar lama memudar -> balik arah tidak "patah"
		facing_right = value
		if smooth:
			_turn = 1.0
		_apply_frame()

var current_pose: StringName = &""
## 0..1 kemajuan pose yang sedang jalan (1.0 kalau sudah selesai / loop).
var progress := 0.0

# ------------------------------------------------------------------ penghalus (1 frame per gerakan)
# Untuk sprite yang cuma punya SATU gambar per gerakan, ganti gambar langsung
# terasa patah. Kalau `smooth` aktif (lihat enable_smoothing):
#   - crossfade : gambar lama memudar di atas gambar baru (`blend` detik)
#   - follow    : posisi/putaran/skala badan menyusul target secara halus,
#                 jadi ganti pose tidak pernah meloncat
#   - pop       : sentakan skala kecil tepat saat gambar berganti (impact)
#   - turn      : badan "memipih" sebentar saat balik arah
#   - lean      : condong ke arah gerak (diisi aktor tiap frame)
# Default mati, jadi musuh tetap berperilaku persis seperti dulu.

var smooth := false
## Lama crossfade default (detik waktu dunia). Pose boleh menimpa lewat juice "blend".
var blend_time := 0.0
## Kecepatan badan menyusul target juice (per detik). Makin besar makin nyentak.
var follow_rate := 0.0
## Kemiringan tambahan (radian) dari luar, mis. condong ke arah gerak.
var lean := 0.0

const GHOST_ALPHA := 0.85

var _poses := {}
var _time := 0.0
var _length := 0.0
var _done := false
## Getaran tambahan (dipakai saat kena serangan), meluruh sendiri.
var _shake := 0.0
var _sprite := Sprite2D.new()
## Node yang digeser/diputar oleh juice; sprite ada di dalamnya.
var _pivot := Node2D.new()
## Salinan gambar sebelumnya untuk crossfade (di atas sprite utama).
var _ghost := Sprite2D.new()
var _ghost_time := 0.0
var _ghost_life := 0.0
var _ghost_alpha := 1.0
var _pop := 0.0
var _pop_amount := 0.0
var _turn := 0.0
# Target juice dan nilai yang sedang tampil (dihaluskan menuju target).
var _tgt_pos := Vector2.ZERO
var _tgt_rot := 0.0
var _tgt_scale := Vector2.ONE
var _cur_pos := Vector2.ZERO
var _cur_rot := 0.0
var _cur_scale := Vector2.ONE
var _shake_off := Vector2.ZERO


## Satu frame: texture + skalanya + titik tumpu (dalam pixel texture).
## Pivot biasanya di tengah-bawah badan karakter supaya kaki tidak bergeser.
## `faces_left` = gambar ini aslinya menghadap KIRI (semua gambar lain dianggap
## menghadap kanan). Dibalik otomatis supaya cocok dengan arah hadap rig.
static func frame(tex: Texture2D, scale: float, pivot: Vector2, faces_left := false) -> Dictionary:
	return {"tex": tex, "scale": scale, "pivot": pivot, "faces_left": faces_left}


func _init() -> void:
	_pivot.add_child(_sprite)
	add_child(_pivot)
	_sprite.centered = false
	_ghost.centered = false
	_ghost.visible = false
	add_child(_ghost)   # setelah _pivot = digambar di atas, jadi benar-benar crossfade


## Nyalakan penghalus untuk sprite 1-frame-per-gerakan (lihat catatan di atas).
func enable_smoothing(blend := 0.09, follow := 26.0) -> void:
	smooth = true
	blend_time = maxf(blend, 0.0)
	follow_rate = maxf(follow, 0.0)


## true kalau crossfade sedang tampil (dipakai tes).
func is_blending() -> bool:
	return _ghost.visible and _ghost_time > 0.0


## Daftarkan satu pose.
##   frames : Array hasil PoseAnimator.frame(...) — boleh 1, 2, atau 3 frame.
##   fps    : kecepatan ganti frame. Makin tinggi makin "nyentak".
##   loop   : true = berulang terus (untuk idle).
##   juice  : efek prosedural, semua opsional:
##       lunge  (px)  dorongan maju lalu kembali (serangan)
##       recoil (px)  dorongan ke belakang (kena pukul)
##       squash (0..1) badan memendek/memanjang
##       rot    (rad) putaran badan
##       rise   (px)  terangkat ke atas
##       shake  (px)  getaran acak
##       hold   (bool) tahan frame terakhir, jangan balik ke idle
##       curve  ("snap"|"wave"|"ease") bentuk gerakan juice; default "snap"
func add_pose(pose: StringName, frames: Array, fps := 12.0, loop := false, juice := {}) -> void:
	if frames.is_empty():
		push_warning("PoseAnimator: pose '%s' tanpa frame, diabaikan" % pose)
		return
	_poses[pose] = {
		"frames": frames,
		"fps": maxf(fps, 0.1),
		"loop": loop,
		"juice": juice,
		"length": frames.size() / maxf(fps, 0.1),
	}


func has_pose(pose: StringName) -> bool:
	return _poses.has(pose)


## true kalau pose sekali-jalan (serang, kena pukul) masih diputar. Pose loop
## tidak pernah dianggap sibuk, jadi aktor boleh menggantinya kapan saja.
func is_busy() -> bool:
	if _done or not _poses.has(current_pose):
		return false
	return not bool(_poses[current_pose]["loop"])


## Lama satu pose dalam detik (0.0 kalau pose tidak ada).
func pose_length(pose: StringName) -> float:
	var d: Variant = _poses.get(pose)
	return float(d["length"]) if d is Dictionary else 0.0


## Mainkan pose. `speed` > 1.0 memainkannya lebih cepat (juice tanpa frame baru).
## Mengembalikan lama pose dalam detik setelah dipercepat, 0.0 kalau tidak ada.
func play(pose: StringName, speed := 1.0) -> float:
	if not _poses.has(pose):
		return 0.0
	var d: Dictionary = _poses[pose]
	# Pose loop yang sudah jalan jangan di-restart (idle tidak boleh kedap-kedip).
	if current_pose == pose and bool(d["loop"]) and not _done:
		return float(d["length"])
	current_pose = pose
	speed_scale = maxf(speed, 0.01)
	_time = 0.0
	_length = float(d["length"])
	_done = false
	progress = 0.0
	var juice: Dictionary = d["juice"]
	if smooth and juice.has("pop"):
		_pop = 1.0   # sentakan juga saat pose diulang dengan gambar yang sama
		_pop_amount = float(juice["pop"])
	_apply_frame()
	return _length / speed_scale


## Getaran sesaat (mis. saat kena serangan). Meluruh sendiri.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


## Kedip putih sebentar (kena serangan / kena heal).
func flash(color := Color(4.0, 4.0, 4.0), seconds := 0.12) -> void:
	_sprite.modulate = color
	var t := create_tween()
	t.tween_property(_sprite, "modulate", Color.WHITE, maxf(seconds, 0.01))


## Warnai sprite terus-menerus (mis. musuh yang sedang ancang-ancang).
func tint(color: Color) -> void:
	_sprite.modulate = color


## Sprite mentahnya, untuk afterimage / trail.
func sprite() -> Sprite2D:
	return _sprite


## Texture frame yang sedang tampil (untuk afterimage).
func current_texture() -> Texture2D:
	return _sprite.texture


func _process(delta: float) -> void:
	if current_pose == &"" or not _poses.has(current_pose):
		return
	var dt := delta * time_scale
	var d: Dictionary = _poses[current_pose]
	if not _done:
		_time += dt * speed_scale
		if _time >= _length:
			if bool(d["loop"]):
				_time = fmod(_time, _length)
			else:
				_time = _length
				_done = true
				progress = 1.0
				var juice: Dictionary = d["juice"]
				var finished := current_pose
				_apply_frame()
				pose_finished.emit(finished)
				# Pose "hold" menahan frame terakhir; sisanya balik ke idle.
				if not bool(juice.get("hold", false)) and _poses.has(&"idle"):
					play(&"idle")
				_commit(dt)
				return
		progress = clampf(_time / maxf(_length, 0.001), 0.0, 1.0)
	_shake = maxf(_shake - dt * 28.0, 0.0)
	_apply_frame()
	_commit(dt)


# ------------------------------------------------------------------ internal

## Lama crossfade untuk pose sekarang (0 = tanpa crossfade).
func _current_blend() -> float:
	if not smooth:
		return 0.0
	var d: Variant = _poses.get(current_pose)
	if d is Dictionary:
		return maxf(float((d["juice"] as Dictionary).get("blend", blend_time)), 0.0)
	return blend_time


## Simpan tampilan sekarang ke ghost, lalu ghost memudar.
func _capture_ghost() -> void:
	var blend := _current_blend()
	if blend <= 0.0 or _sprite.texture == null:
		return
	_ghost.texture = _sprite.texture
	_ghost.offset = _sprite.offset
	_ghost.flip_h = _sprite.flip_h
	_ghost.transform = _pivot.transform * _sprite.transform
	_ghost_alpha = _sprite.modulate.a * GHOST_ALPHA
	_ghost.modulate = Color(_sprite.modulate, _ghost_alpha)
	_ghost_life = blend
	_ghost_time = blend
	_ghost.visible = true


func _apply_frame() -> void:
	var d: Variant = _poses.get(current_pose)
	if not (d is Dictionary):
		return
	var frames: Array = d["frames"]
	var idx := clampi(int(progress * frames.size()), 0, frames.size() - 1)
	var f: Dictionary = frames[idx]
	var tex: Texture2D = f["tex"]
	var scale_value: float = float(f["scale"])
	var pivot: Vector2 = f["pivot"]
	if smooth and tex != _sprite.texture and _sprite.texture != null:
		_capture_ghost()
		_pop = 1.0
		_pop_amount = float((d["juice"] as Dictionary).get("pop", 0.05))
	_sprite.texture = tex
	_sprite.scale = Vector2(scale_value, scale_value)
	# Dibalik kalau arah hadap rig berbeda dengan arah hadap gambar aslinya.
	var flipped := (not facing_right) != bool(f.get("faces_left", false))
	_sprite.flip_h = flipped
	# Titik tumpu ditaruh tepat di origin node. Catatan: flip_h di Godot
	# mencerminkan gambar DI DALAM kotaknya (bukan terhadap origin), jadi saat
	# dibalik, pivot-nya ikut dicerminkan: x jadi (lebar - pivot.x).
	# Tanpa ini karakter yang pivot-nya tidak di tengah akan bergeser tiap balik arah.
	var px := pivot.x
	if flipped and tex != null:
		px = tex.get_width() - pivot.x
	_sprite.offset = Vector2(-px, -pivot.y)
	_apply_juice(d["juice"])


func _apply_juice(juice: Dictionary) -> void:
	var dir := 1.0 if facing_right else -1.0
	var p := progress
	var shape := String(juice.get("curve", "snap"))
	var amount := _shape(shape, p)
	var offset := Vector2.ZERO
	var rot := 0.0
	var squash := Vector2.ONE

	var lunge := float(juice.get("lunge", 0.0))
	if lunge != 0.0:
		offset.x += lunge * dir * amount
	var recoil := float(juice.get("recoil", 0.0))
	if recoil != 0.0:
		offset.x -= recoil * dir * amount
	var rise := float(juice.get("rise", 0.0))
	if rise != 0.0:
		offset.y -= rise * amount
	var squash_amount := float(juice.get("squash", 0.0))
	if squash_amount != 0.0:
		squash = Vector2(1.0 + squash_amount * amount, 1.0 - squash_amount * amount)
	rot += float(juice.get("rot", 0.0)) * dir * amount
	# "breathe": badan mengembang-kempis pelan (idle hidup walau 1 gambar).
	var breathe := float(juice.get("breathe", 0.0))
	if breathe != 0.0:
		var b := sin(p * TAU * 2.0) * breathe
		squash *= Vector2(1.0 - b * 0.5, 1.0 + b)
	if smooth:
		rot += lean

	_shake_off = Vector2.ZERO
	var shake_amount := float(juice.get("shake", 0.0)) * absf(amount) + _shake
	if shake_amount > 0.0:
		_shake_off = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))

	_tgt_pos = offset
	_tgt_rot = rot
	_tgt_scale = squash
	_commit(0.0)


## Tulis transform ke _pivot. `dt` > 0 = maju satu langkah penghalus
## (menyusul target, ghost memudar, pop & turn meluruh). Waktu dunia, jadi
## hitstop / jeda ikut membekukan semuanya.
func _commit(dt: float) -> void:
	if not smooth or follow_rate <= 0.0:
		_cur_pos = _tgt_pos
		_cur_rot = _tgt_rot
		_cur_scale = _tgt_scale
	elif dt > 0.0:
		var k := 1.0 - exp(-follow_rate * dt)
		_cur_pos = _cur_pos.lerp(_tgt_pos, k)
		_cur_rot = lerpf(_cur_rot, _tgt_rot, k)
		_cur_scale = _cur_scale.lerp(_tgt_scale, k)
	if dt > 0.0:
		_pop = maxf(_pop - dt * 9.0, 0.0)
		_turn = maxf(_turn - dt * 8.0, 0.0)
		if _ghost.visible:
			_ghost_time -= dt
			if _ghost_time <= 0.0:
				_ghost.visible = false
				_ghost_time = 0.0
			else:
				var a := _ghost_time / maxf(_ghost_life, 0.001)
				_ghost.modulate.a = _ghost_alpha * a * a
	var s := _cur_scale
	if smooth:
		var pop := _pop * _pop * _pop_amount
		s *= Vector2(1.0 + pop, 1.0 - pop * 0.6)
		s.x *= 1.0 - 0.4 * _turn * _turn
	_pivot.position = _cur_pos + _shake_off
	_pivot.rotation = _cur_rot
	_pivot.scale = s


## Bentuk gerakan juice sepanjang pose (0..1 -> kekuatan 0..1).
func _shape(kind: String, p: float) -> float:
	match kind:
		"wave":    # naik-turun halus (melayang, idle)
			return sin(p * TAU)
		"ease":    # naik perlahan lalu tahan (ancang-ancang)
			return ease(clampf(p, 0.0, 1.0), 0.4)
		"punch":   # tarik sedikit ke belakang -> hentak -> balik dengan pantulan kecil
			if p < 0.15:
				return -0.3 * sin(p / 0.15 * PI * 0.5)
			if p < 0.35:
				var t := (p - 0.15) / 0.2
				return lerpf(-0.3, 1.0, 1.0 - (1.0 - t) * (1.0 - t))
			var u := (p - 0.35) / 0.65
			return (1.0 - u) * (1.0 - u) * cos(u * PI * 1.5)
		_:         # "snap": sentak cepat di awal lalu kembali (pukulan)
			if p < 0.25:
				return p / 0.25
			return maxf(1.0 - (p - 0.25) / 0.75, 0.0)
