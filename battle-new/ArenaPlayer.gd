class_name ArenaPlayer
extends ArenaActor
## Bara di arena real-time. Semua angka ada di ArenaConfig.gd.
##
## Kemampuan
##   gerak   : 8 arah zero-g. Tekan = dorong, lepas = meluncur lalu berhenti.
##   dash    : lompatan cepat ke arah gerak, kebal sesaat. Tanpa mana.
##   serang  : tombol serang (bisa ditahan) -> bola api ke musuh TERDEKAT (auto-aim).
##   skill 1 : dibidik manual (mouse / arah gerak, lihat ArenaInput.aim_mode).
##             Bara meluncur ke arah bidikan dan menembus musuh yang dilewati.
##   ultimate: minta arena membuka minigame drum, lalu dentuman melingkar.
##   guard   : tahan tombol guard -> damage dikurangi, gerak melambat, mana terkuras.
##
## Senjata (Inventory.equipped) bisa mengganti tombol serang / skill 1: kalau
## tombolnya dipakai senjata, aksinya milik senjata itu (lihat WeaponAction);
## kalau tidak, aksi bawaan di bawah ini yang jalan.
##
## Arena yang memerintah skill (lihat BattleArena.gd); di sini hanya aksinya.

signal attacked(dir: Vector2)
signal skill_used(index: int)
signal mana_changed(mana: float, max_mana: float)
signal hp_changed(hp: int, max_hp: int)

## WEAPON = gerak Bara dipegang aksi senjata (mis. tusukan A Certain Lance):
## input gerak, dash, guard, skill & ultimate tidak jalan sampai aksinya selesai.
enum State { FREE, DASH, SKILL1, CASTING, DEAD, WEAPON }

## Kemiringan maksimal badan saat melaju (radian).
const LEAN_MAX := 0.1
## Input horizontal minimal untuk memakai pose terbang (diagonal = 0.707 ikut terbang).
const FLY_INPUT_X := 0.3

var state := State.FREE
var mana := ArenaConfig.MANA_MAX
## Arah hadap terakhir (untuk bidikan tanpa mouse). Selalu ternormalisasi.
var facing := Vector2.RIGHT
var guarding := false
## Tahan tombol sprint = melaju lebih cepat, selama apa pun (tanpa stamina).
var sprinting := false
## true = kendali DICABUT: input gerak/dash/senjata diabaikan dan Bara tidak
## bergerak sendiri. Dipakai ganti dimensi Mandate fase 2, yang memindahkannya
## dengan tween. Kebal diurus pemanggil (grant_invuln).
var controls_locked := false

## Cooldown sisa, dalam detik waktu dunia.
var cd_attack := 0.0
var cd_skill1 := 0.0
var cd_ult := 0.0
var cd_dash := 0.0

## Statistik untuk layar hasil.
var damage_dealt := 0
var damage_taken := 0

var _state_time := 0.0
var _dash_dir := Vector2.RIGHT
## Musuh yang sudah kena skill 1 pada luncuran ini (biar tidak kena 2x).
var _skill1_hit: Array = []
var _afterimage_gap := 0.0
## Berapa lama sejak terakhir menyerang (untuk regen mana "tenang").
var _calm := 0.0
var _tick := 0.0
## Sisa kebal KHUSUS setelah kena pukul (bukan dash/skill). Serangan yang
## menembus dodge (laser attack_6) hanya dihalangi kebal jenis ini.
var _hurt_invuln := 0.0
## Senjata yang dipasang saat arena dibuat: "lmb"/"rmb" -> WeaponData.
## Disalin sekali supaya mengubah tas di tengah pertarungan tidak mengacaukannya.
var _weapons := {}
## Salinan aksi per tombol (state animasi/target tidak dibagi antar tombol atau
## antar arena): "lmb"/"rmb" -> WeaponAction.
var _actions := {}


func _init() -> void:
	super._init()
	max_hp = ArenaConfig.PLAYER_MAX_HP
	hp = max_hp
	radius = ArenaConfig.PLAYER_RADIUS
	collision_layer = LAYER_PLAYER
	collision_mask = LAYER_SOLID   # cuma asteroid; musuh tidak saling blokir
	_make_body_shape(radius)
	ArenaArt.apply_bara_poses(rig)


func _ready() -> void:
	for b in ["lmb", "rmb", "ult"]:
		var w := Inventory.weapon_on(b)
		if w != null and w.action != null:
			_weapons[b] = w
			_actions[b] = w.action.duplicate()
	rig.play(&"idle")
	hp_changed.emit(hp, max_hp)
	mana_changed.emit(mana, ArenaConfig.MANA_MAX)


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt := world_delta(delta)
	_tick += dt
	_hurt_invuln = maxf(_hurt_invuln - dt, 0.0)
	_state_time += dt
	_cool_down(dt)
	_regen_mana(dt)
	# Kendali dicabut (ditarik ke dimensi lain): posisi diatur tween pemanggil,
	# jadi jangan bergerak sendiri dan jangan jalankan aksi apa pun.
	if controls_locked:
		velocity = Vector2.ZERO
		knock = Vector2.ZERO
		_invuln = maxf(_invuln - dt, 0.0)
		rig.time_scale = time_scale()
		_update_lean(dt)
		return
	_tick_weapons(dt)

	match state:
		State.FREE:
			_process_free(dt)
		State.DASH:
			_process_dash(dt)
		State.SKILL1:
			_process_skill1(dt)
		State.WEAPON:
			pass   # kecepatan diatur aksi senjata di _tick_weapons()
		State.CASTING:
			# Selama minigame drum Bara mengambang di tempat, aman.
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	step_motion(dt)
	_update_lean(dt)


## Condong ke arah gerak (sprite Gundam cuma 1 gambar per gerakan, jadi rasa
## "melaju" datang dari kemiringan badan ini). Dihaluskan supaya tidak patah.
func _update_lean(dt: float) -> void:
	var target := 0.0
	if state == State.FREE or state == State.DASH:
		target = clampf(velocity.x / ArenaConfig.PLAYER_MAX_SPEED, -1.0, 1.0) * LEAN_MAX
		if guarding:
			target *= 0.4
	rig.lean = lerpf(rig.lean, target, 1.0 - exp(-10.0 * dt))


# ------------------------------------------------------------------ gerak bebas

func _process_free(dt: float) -> void:
	var input := _move_input()
	if input != Vector2.ZERO:
		facing = input
		var mult := 1.0
		if guarding:
			mult = ArenaConfig.GUARD_SPEED_MULT   # guard menang: sambil menahan tidak bisa lari
		elif sprinting:
			mult = ArenaConfig.SPRINT_SPEED_MULT
		var top := ArenaConfig.PLAYER_MAX_SPEED * mult
		velocity += input * ArenaConfig.PLAYER_ACCEL * dt
		if velocity.length() > top:
			velocity = velocity.normalized() * top
	else:
		velocity *= exp(-ArenaConfig.PLAYER_DRAG * dt)
		if velocity.length() < 2.0:
			velocity = Vector2.ZERO
	_face_toward_aim(input)
	_update_free_pose(input)


## Pose saat bebas: guard > sedang menyerang > terbang maju > bergerak > idle.
func _update_free_pose(input: Vector2) -> void:
	if rig.is_busy():
		return   # biarkan pose serangan / kena pukul selesai
	if guarding:
		rig.play(&"guard")
	elif absf(input.x) > FLY_INPUT_X:
		rig.play(&"fly")    # kiri/kanan (termasuk diagonal) = pose terbang maju
	elif input != Vector2.ZERO:
		rig.play(&"move")   # murni naik/turun = pose diam yang melayang
	else:
		rig.play(&"idle")


## Arah hadap sprite: ikut bidikan kalau mouse dipakai, kalau tidak ikut gerak.
func _face_toward_aim(input: Vector2) -> void:
	var look := input
	if ArenaInput.aim_mode == ArenaInput.Aim.MOUSE:
		look = aim_direction()
	if absf(look.x) > 0.1:
		rig.facing_right = look.x > 0.0


func _move_input() -> Vector2:
	var v := Vector2(
		Input.get_action_strength(ArenaInput.RIGHT) - Input.get_action_strength(ArenaInput.LEFT),
		Input.get_action_strength(ArenaInput.DOWN) - Input.get_action_strength(ArenaInput.UP))
	return v.normalized() if v.length() > 0.1 else Vector2.ZERO


## Arah bidikan manual sesuai pilihan pemain (mouse / arah gerak / otomatis).
func aim_direction() -> Vector2:
	match ArenaInput.aim_mode:
		ArenaInput.Aim.FACING:
			return facing
		ArenaInput.Aim.MOUSE:
			return _mouse_direction()
		_:
			# AUTO: pakai mouse kalau pemain memang menggerakkannya belakangan ini,
			# kalau tidak (mis. main pakai keyboard saja) pakai arah gerak.
			if arena != null and is_instance_valid(arena) and arena.mouse_active:
				return _mouse_direction()
			return facing


func _mouse_direction() -> Vector2:
	var to_mouse := get_global_mouse_position() - center()
	return to_mouse.normalized() if to_mouse.length() > 2.0 else facing


# ------------------------------------------------------------------ dash

func try_dash() -> bool:
	if controls_locked or state != State.FREE or cd_dash > 0.0 or not is_alive():
		return false
	var dir := _move_input()
	if dir == Vector2.ZERO:
		dir = facing
	_dash_dir = dir
	facing = dir
	state = State.DASH
	_state_time = 0.0
	cd_dash = ArenaConfig.DASH_COOLDOWN
	velocity = dir * ArenaConfig.DASH_SPEED
	grant_invuln(ArenaConfig.DASH_TIME + ArenaConfig.DASH_INVULN)
	rig.play(&"dash", 1.6)
	if absf(dir.x) > 0.1:
		rig.facing_right = dir.x > 0.0
	_afterimage_gap = 0.0
	return true


func _process_dash(dt: float) -> void:
	velocity = _dash_dir * ArenaConfig.DASH_SPEED
	_spawn_afterimages(dt, Color(0.6, 0.85, 1.0, 0.5))
	if _state_time >= ArenaConfig.DASH_TIME:
		state = State.FREE
		_state_time = 0.0
		velocity = _dash_dir * ArenaConfig.PLAYER_MAX_SPEED


func _spawn_afterimages(dt: float, tint: Color) -> void:
	_afterimage_gap -= dt
	if _afterimage_gap <= 0.0:
		_afterimage_gap = ArenaConfig.DASH_TIME / maxf(ArenaConfig.DASH_AFTERIMAGES, 1.0)
		if arena != null and is_instance_valid(arena):
			ArenaFx.afterimage(arena.fx_layer(), rig.sprite(), tint)


# ------------------------------------------------------------------ senjata

## Senjata di tombol ini (null = aksi bawaan). "lmb" = serang, "rmb" = skill 1.
func weapon(button: String) -> WeaponData:
	return _weapons.get(button)


## Aksi senjata di tombol ini (null = aksi bawaan).
func weapon_action(button: String) -> WeaponAction:
	return _actions.get(button)


## Senjata di tombol ini boleh ditahan? (bawaan: serangan dasar boleh, skill tidak)
func weapon_repeats(button: String) -> bool:
	var act: WeaponAction = _actions.get(button)
	return act != null and act.repeat_on_hold


## Senjata di tombol ini punya bunyi sendiri? (arena tidak usah berbunyi)
func weapon_has_own_sfx(button: String) -> bool:
	var act: WeaponAction = _actions.get(button)
	return act != null and act.own_sfx


## Nama & cooldown untuk slot HUD. [nama, cooldown penuh] atau [] kalau bawaan.
func weapon_slot_info(button: String) -> Array:
	var w: WeaponData = _weapons.get(button)
	if w == null:
		return []
	var act: WeaponAction = _actions[button]
	return [w.label(), act.cooldown, act.mana_cost]


## Pakai senjata di tombol ini. false = tidak bisa (cooldown, mana, sedang sibuk).
func _use_weapon(button: String) -> bool:
	var act: WeaponAction = _actions.get(button)
	if act == null or not is_alive() or state != State.FREE:
		return false
	var cd: float = {"lmb": cd_attack, "rmb": cd_skill1, "ult": cd_ult}[button]
	if cd > 0.0 or mana < act.mana_cost or act.is_running():
		return false
	if not act.start(self, aim_direction(), button):
		return false
	spend_mana(act.mana_cost)
	_calm = 0.0
	# Cooldown mulai dihitung sejak DITEKAN (bukan sejak animasinya habis).
	match button:
		"lmb": cd_attack = act.cooldown
		"rmb": cd_skill1 = act.cooldown
		"ult": cd_ult = act.cooldown
	return true


func _tick_weapons(dt: float) -> void:
	for act: WeaponAction in _actions.values():
		if act.is_running():
			act.tick(self, dt)


## Hentikan semua aksi senjata (Bara mati / arena ditutup).
func cancel_weapons() -> void:
	for act: WeaponAction in _actions.values():
		if act.is_running():
			act.stop(self)


# ------------------------------------------------------------------ serangan dasar (auto-aim)

## Tembak musuh terdekat (atau pakai senjata LMB kalau ada).
## Mengembalikan true kalau benar-benar menyerang.
func try_attack() -> bool:
	if controls_locked:
		return false
	if _actions.has("lmb"):
		return _use_weapon("lmb")
	if not is_alive() or cd_attack > 0.0:
		return false
	if state != State.FREE and state != State.DASH:
		return false
	# Auto-aim mati: tembak lurus ke arah bidikan manual, tanpa peluru mengejar.
	var target := nearest_enemy(ArenaConfig.ATTACK_RANGE) if ArenaInput.auto_aim else null
	var dir := aim_direction()
	if target != null:
		dir = (target.center() - center()).normalized()
	cd_attack = ArenaConfig.ATTACK_INTERVAL
	_calm = 0.0
	if absf(dir.x) > 0.1:
		rig.facing_right = dir.x > 0.0
	# speed 1.5x: 3 frame yang sama terasa lebih nyentak (juice tanpa frame baru).
	rig.play(&"attack", 1.5)
	if arena != null and is_instance_valid(arena):
		var muzzle := center() + dir * 9.0
		var p := ArenaProjectile.fire(arena.projectile_layer(), arena, muzzle, dir,
			ArenaConfig.ATTACK_BULLET_SPEED, ArenaProjectile.Team.PLAYER,
			ArenaConfig.ATTACK_DAMAGE, ArenaConfig.ATTACK_BULLET_RADIUS, ArenaConfig.ATTACK_KNOCKBACK)
		p.homing_target = target
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SHOT, muzzle, dir)
	attacked.emit(dir)
	return true


## Musuh hidup terdekat dalam `range_limit` (null kalau tidak ada).
func nearest_enemy(range_limit := 1e9) -> ArenaActor:
	if arena == null or not is_instance_valid(arena):
		return null
	var best: ArenaActor = null
	var best_d := range_limit * range_limit
	for e: ArenaActor in arena.living_enemies():
		var d := center().distance_squared_to(e.center())
		if d < best_d:
			best_d = d
			best = e
	return best


# ------------------------------------------------------------------ skill 1 (bidik manual)

func try_skill1() -> bool:
	if controls_locked:
		return false
	if _actions.has("rmb"):
		return _use_weapon("rmb")
	if state != State.FREE or not is_alive() or cd_skill1 > 0.0:
		return false
	if mana < ArenaConfig.SKILL1_MANA:
		return false
	spend_mana(ArenaConfig.SKILL1_MANA)
	cd_skill1 = ArenaConfig.SKILL1_COOLDOWN
	_calm = 0.0
	var dir := aim_direction()
	_dash_dir = dir
	facing = dir
	state = State.SKILL1
	_state_time = 0.0
	_skill1_hit.clear()
	_afterimage_gap = 0.0
	velocity = dir * ArenaConfig.SKILL1_DASH_SPEED
	grant_invuln(ArenaConfig.SKILL1_INVULN)
	if absf(dir.x) > 0.1:
		rig.facing_right = dir.x > 0.0
	rig.play(&"kick", 1.35)
	if arena != null and is_instance_valid(arena):
		ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SLASH, center() + dir * 10.0, dir)
	skill_used.emit(1)
	return true


func _process_skill1(dt: float) -> void:
	velocity = _dash_dir * ArenaConfig.SKILL1_DASH_SPEED
	_spawn_afterimages(dt, Color(1.0, 0.55, 0.15, 0.55))
	# Semua musuh yang dilewati kena, masing-masing sekali. Musuh yang masih
	# kebal (baru muncul) tidak ditandai, jadi masih bisa kena di luncuran ini.
	if arena != null and is_instance_valid(arena):
		for e: ArenaActor in arena.living_enemies():
			if e in _skill1_hit:
				continue
			if center().distance_to(e.center()) <= ArenaConfig.SKILL1_HIT_RADIUS + e.radius:
				var dealt := arena.on_player_melee_hit(e, ArenaConfig.SKILL1_DAMAGE, _dash_dir,
					ArenaConfig.SKILL1_KNOCKBACK, ArenaFx.Kind.SLASH)
				if dealt > 0:
					_skill1_hit.append(e)
	if _state_time >= ArenaConfig.SKILL1_DASH_TIME:
		state = State.FREE
		_state_time = 0.0
		velocity = _dash_dir * ArenaConfig.PLAYER_MAX_SPEED * 0.6


# ------------------------------------------------------------------ ultimate

## Ultimate dari senjata slot ULT (mis. tebasan beruntun), bukan drum.
func try_ult_weapon() -> bool:
	if controls_locked:
		return false
	return _use_weapon("ult")


## Bisa dipakai? (mana & cooldown siap)
func can_ult() -> bool:
	return not controls_locked and is_alive() and state == State.FREE and cd_ult <= 0.0 and mana >= ArenaConfig.ULT_MANA


## Mulai ancang-ancang: Bara mengambang aman, arena membuka minigame drum.
func begin_cast() -> void:
	spend_mana(ArenaConfig.ULT_MANA)
	cd_ult = ArenaConfig.ULT_COOLDOWN
	_calm = 0.0
	state = State.CASTING
	_state_time = 0.0
	velocity = Vector2.ZERO
	guarding = false   # kalau tidak, tombol guard yang ditahan terus mengisap mana
	sprinting = false
	rig.play(&"cast")
	grant_invuln(0.2)   # sedikit, sisanya diurus arena selama slow-mo


## Lepaskan ultimate dengan pengali hasil drum, lalu kembali bebas.
func release_cast() -> void:
	state = State.FREE
	_state_time = 0.0
	rig.play(&"smash", 1.25)
	skill_used.emit(2)


## Batal (mis. minigame ditutup paksa).
func cancel_cast() -> void:
	if state == State.CASTING:
		state = State.FREE
		_state_time = 0.0
		rig.play(&"idle")


# ------------------------------------------------------------------ guard

func set_guarding(on: bool) -> void:
	if on and (state != State.FREE or mana < ArenaConfig.GUARD_MANA_MIN or not is_alive()):
		on = false
	if guarding == on:
		return
	guarding = on
	if on:
		rig.play(&"guard")
	elif not rig.is_busy():
		rig.play(&"idle")


# ------------------------------------------------------------------ mana & cooldown

func spend_mana(amount: float) -> void:
	mana = clampf(mana - amount, 0.0, ArenaConfig.MANA_MAX)
	mana_changed.emit(mana, ArenaConfig.MANA_MAX)


func _regen_mana(dt: float) -> void:
	_calm += dt
	if guarding:
		mana = maxf(mana - ArenaConfig.GUARD_MANA_DRAIN * dt, 0.0)
		if mana <= 0.0:
			set_guarding(false)
		mana_changed.emit(mana, ArenaConfig.MANA_MAX)
		return
	if mana >= ArenaConfig.MANA_MAX:
		return
	var rate := ArenaConfig.MANA_REGEN
	if _calm >= ArenaConfig.MANA_CALM_AFTER:
		rate += ArenaConfig.MANA_REGEN_CALM
	mana = minf(mana + rate * dt, ArenaConfig.MANA_MAX)
	mana_changed.emit(mana, ArenaConfig.MANA_MAX)


func _cool_down(dt: float) -> void:
	cd_attack = maxf(cd_attack - dt, 0.0)
	cd_skill1 = maxf(cd_skill1 - dt, 0.0)
	cd_ult = maxf(cd_ult - dt, 0.0)
	cd_dash = maxf(cd_dash - dt, 0.0)


# ------------------------------------------------------------------ kena serangan

## Selama minigame drum Bara AMAN: tidak bisa kena apa pun. Pemain sedang
## fokus ke ritme, jadi dipukul dari belakang di saat itu terasa curang.
func is_invulnerable() -> bool:
	return state == State.CASTING or super.is_invulnerable()


## Masih kebal terhadap serangan yang MENEMBUS dodge? Hanya kebal setelah kena
## pukul yang dihitung; dash, Tendangan Bara, dan minigame drum tidak melindungi.
func is_hurt_invulnerable() -> bool:
	return _hurt_invuln > 0.0


## Kena serangan yang menembus dodge (dash tidak menyelamatkan). Selain itu sama
## dengan hurt(): guard tetap mengurangi damage.
func hurt_through_dodge(amount: int, from_dir: Vector2, knockback: float) -> int:
	if not is_alive() or is_hurt_invulnerable() or amount <= 0:
		return 0
	var saved := _invuln
	_invuln = 0.0   # abaikan kebal dash/skill sesaat, lalu pulihkan
	var dealt := hurt(amount, from_dir, knockback)
	_invuln = maxf(_invuln, saved)
	return dealt


func _modify_damage(amount: int) -> int:
	if guarding:
		return maxi(int(round(amount * ArenaConfig.GUARD_DAMAGE_TAKEN)), 1)
	return amount


func _modify_knockback(force: float) -> float:
	return force * (0.45 if guarding else 1.0)


func _on_hurt(dealt: int, from_dir: Vector2, _knockback: float) -> void:
	damage_taken += dealt
	grant_invuln(ArenaConfig.PLAYER_HURT_INVULN)
	_hurt_invuln = ArenaConfig.PLAYER_HURT_INVULN
	hp_changed.emit(hp, max_hp)
	if hp > 0:
		rig.play(&"guard" if guarding else &"hurt", 1.3)
		rig.shake(2.0)
	rig.flash(Color(3.0, 1.4, 1.4) if not guarding else Color(1.6, 2.4, 3.2))
	if arena != null and is_instance_valid(arena):
		var kind := ArenaFx.Kind.GUARD if guarding else ArenaFx.Kind.HURT
		ArenaFx.spawn(arena.fx_layer(), kind, center(), -from_dir)


func heal(amount: int) -> void:
	if not is_alive() or amount <= 0:
		return
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func _die() -> void:
	cancel_weapons()
	state = State.DEAD
	guarding = false
	velocity = Vector2.ZERO
	rig.play(&"die")
	hp_changed.emit(0, max_hp)
	super._die()
