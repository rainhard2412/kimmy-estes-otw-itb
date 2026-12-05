class_name ArenaInput
extends RefCounted
## Semua input battle real-time: didaftarkan ke InputMap saat runtime, bukan di
## project.godot. Jadi folder lama & Project Settings sama sekali tidak tersentuh,
## dan action lama (attack, move_left, skill_1, ...) tetap utuh untuk battle lama.
##
## Semua action di sini diawali "rt_" (real-time) supaya tidak mungkin bentrok.
##
## Pemain bisa mengganti tombol sendiri (ControlsPanel.gd). Hasilnya disimpan ke
## user://battle_new_controls.cfg, jadi setting-nya awet antar sesi.
##
## Pakai:
##     ArenaInput.install()                  # sekali, di awal arena
##     Input.is_action_pressed(ArenaInput.UP)
##     ArenaInput.set_binding(ArenaInput.ATTACK, 0, {"type": "key", "code": KEY_J})
##     ArenaInput.apply_preset(ArenaInput.Preset.KEYBOARD)

const UP := &"rt_up"
const DOWN := &"rt_down"
const LEFT := &"rt_left"
const RIGHT := &"rt_right"
const ATTACK := &"rt_attack"
const SKILL1 := &"rt_skill1"
const ULT := &"rt_ult"
const DASH := &"rt_dash"
const GUARD := &"rt_guard"
const SPRINT := &"rt_sprint"
const BEAT_LEFT := &"rt_beat_left"
const BEAT_RIGHT := &"rt_beat_right"
const RESTART := &"rt_restart"
const CONTROLS := &"rt_controls"
const PAUSE := &"rt_pause"

const SAVE_PATH := "user://battle_new_controls.cfg"

## Cara skill 1 (dan bidikan manual lain) menentukan arah.
enum Aim {
	AUTO,    ## pakai mouse kalau mouse baru digerakkan, kalau tidak pakai arah hadap
	MOUSE,   ## selalu ke kursor
	FACING,  ## selalu ke arah gerak/hadap terakhir (tanpa mouse)
}

## Paket tombol siap pakai yang bisa dipilih pemain di panel kontrol.
enum Preset { MOUSE, KEYBOARD }

## Urutan action di panel kontrol, lengkap dengan nama Indonesianya.
const ORDER: Array[StringName] = [
	UP, DOWN, LEFT, RIGHT, ATTACK, SKILL1, ULT, DASH, GUARD, SPRINT,
	BEAT_LEFT, BEAT_RIGHT, RESTART, CONTROLS, PAUSE,
]

const LABELS := {
	UP: "Gerak atas",
	DOWN: "Gerak bawah",
	LEFT: "Gerak kiri",
	RIGHT: "Gerak kanan",
	ATTACK: "Serang",
	SKILL1: "Skill 1 (bidik)",
	ULT: "Ultimate (drum)",
	DASH: "Dash",
	GUARD: "Tahan (guard)",
	SPRINT: "Lari (sprint)",
	BEAT_LEFT: "Drum kiri",
	BEAT_RIGHT: "Drum kanan",
	RESTART: "Ulang",
	CONTROLS: "Panel kontrol",
	PAUSE: "Jeda",
}

## Default tiap action: 2 slot (utama, cadangan). null = slot kosong.
const DEFAULTS := {
	UP: [{"type": "key", "code": KEY_W}, {"type": "key", "code": KEY_UP}],
	DOWN: [{"type": "key", "code": KEY_S}, {"type": "key", "code": KEY_DOWN}],
	LEFT: [{"type": "key", "code": KEY_A}, {"type": "key", "code": KEY_LEFT}],
	RIGHT: [{"type": "key", "code": KEY_D}, {"type": "key", "code": KEY_RIGHT}],
	ATTACK: [{"type": "mouse", "code": MOUSE_BUTTON_LEFT}, {"type": "key", "code": KEY_J}],
	SKILL1: [{"type": "mouse", "code": MOUSE_BUTTON_RIGHT}, {"type": "key", "code": KEY_K}],
	ULT: [{"type": "key", "code": KEY_L}, {"type": "key", "code": KEY_2}],
	DASH: [{"type": "key", "code": KEY_SPACE}, {"type": "mouse", "code": MOUSE_BUTTON_MIDDLE}],
	GUARD: [{"type": "key", "code": KEY_F}, {"type": "key", "code": KEY_TAB}],
	SPRINT: [{"type": "key", "code": KEY_SHIFT}, {"type": "key", "code": KEY_ALT}],
	BEAT_LEFT: [{"type": "key", "code": KEY_A}, {"type": "key", "code": KEY_LEFT}],
	BEAT_RIGHT: [{"type": "key", "code": KEY_D}, {"type": "key", "code": KEY_RIGHT}],
	RESTART: [{"type": "key", "code": KEY_R}, null],
	CONTROLS: [{"type": "key", "code": KEY_F1}, {"type": "key", "code": KEY_C}],
	PAUSE: [{"type": "key", "code": KEY_ESCAPE}, {"type": "key", "code": KEY_P}],
}

## Tombol gamepad (Xbox) default tiap aksi. Satu tombol joypad per aksi; null =
## tidak ada. Gerak juga selalu bisa pakai stik kiri (lihat STICK_DEADZONE).
const JOY_DEFAULTS := {
	UP: {"type": "joy", "code": JOY_BUTTON_DPAD_UP},
	DOWN: {"type": "joy", "code": JOY_BUTTON_DPAD_DOWN},
	LEFT: {"type": "joy", "code": JOY_BUTTON_DPAD_LEFT},
	RIGHT: {"type": "joy", "code": JOY_BUTTON_DPAD_RIGHT},
	ATTACK: {"type": "joy", "code": JOY_BUTTON_X},
	SKILL1: {"type": "joy", "code": JOY_BUTTON_Y},
	ULT: {"type": "joy", "code": JOY_BUTTON_B},
	DASH: {"type": "joy", "code": JOY_BUTTON_A},
	GUARD: {"type": "joy", "code": JOY_BUTTON_LEFT_SHOULDER},
	SPRINT: {"type": "joy", "code": JOY_BUTTON_RIGHT_SHOULDER},
	BEAT_LEFT: {"type": "joy", "code": JOY_BUTTON_LEFT_SHOULDER},
	BEAT_RIGHT: {"type": "joy", "code": JOY_BUTTON_RIGHT_SHOULDER},
	RESTART: null,
	CONTROLS: {"type": "joy", "code": JOY_BUTTON_BACK},
	PAUSE: {"type": "joy", "code": JOY_BUTTON_START},
}

## Nama tombol Xbox untuk tampilan.
const JOY_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-Pad Atas", JOY_BUTTON_DPAD_DOWN: "D-Pad Bawah",
	JOY_BUTTON_DPAD_LEFT: "D-Pad Kiri", JOY_BUTTON_DPAD_RIGHT: "D-Pad Kanan",
	JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_MISC1: "Share",
}

## Gerak via stik kiri selalu aktif (di luar binding tombol). 0 = matikan.
const STICK_DEADZONE := 0.5

## Paket alternatif: tanpa mouse sama sekali.
const PRESETS := {
	Preset.MOUSE: {},   # = DEFAULTS
	Preset.KEYBOARD: {
		ATTACK: [{"type": "key", "code": KEY_J}, {"type": "key", "code": KEY_Z}],
		SKILL1: [{"type": "key", "code": KEY_K}, {"type": "key", "code": KEY_1}],
		DASH: [{"type": "key", "code": KEY_SPACE}, {"type": "key", "code": KEY_X}],
	},
}

const PRESET_LABELS := {
	Preset.MOUSE: "Mouse + WASD",
	Preset.KEYBOARD: "Keyboard saja",
}

## Binding yang sedang aktif: action -> Array[Dictionary/null] berisi 2 slot.
static var bindings := {}
## Tombol gamepad tiap aksi: action -> Dictionary {"type":"joy","code":..} / null.
static var joy_bindings := {}
## Cara bidik yang dipilih pemain.
static var aim_mode := Aim.AUTO
## Serangan dasar mengunci musuh terdekat (true) atau ditembak ke arah bidikan
## manual (false, sama seperti Skill 1). Diatur dari panel kontrol, disimpan.
static var auto_aim := true
## Berapa arena yang sedang memakai action ini. install()/release() menghitung,
## supaya satu arena yang ditutup tidak mencabut input arena lain yang masih
## jalan (bisa terjadi saat transisi scene atau di tes otomatis).
static var _users := 0


## Daftarkan semua action ke InputMap dan muat setting pemain. Aman dipanggil
## berulang kali (misal arena di-restart).
static func install() -> void:
	if bindings.is_empty():
		bindings = _copy_defaults()
		joy_bindings = _copy_joy_defaults()
		_load()
	_apply_all()
	_users += 1


## Pastikan binding sudah dimuat dari file TANPA memasang action ke InputMap
## (dipakai panel pengaturan di main menu, di luar arena).
static func ensure_loaded() -> void:
	if bindings.is_empty():
		bindings = _copy_defaults()
		joy_bindings = _copy_joy_defaults()
		_load()


static func is_installed() -> bool:
	return _users > 0 and InputMap.has_action(ATTACK)


## Satu pemakai selesai. Action dilepas kalau tidak ada arena lain yang pakai.
static func release() -> void:
	_users = maxi(_users - 1, 0)
	if _users == 0:
		uninstall()


## Lepas kembali semua action "rt_" dari InputMap, apa pun hitungannya.
## Dipakai saat benar-benar keluar dari arena (mis. reload scene).
static func uninstall() -> void:
	for action: StringName in ORDER:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	_users = 0


# ------------------------------------------------------------------ baca binding

## Slot binding satu action (selalu 2 slot; isinya Dictionary atau null).
static func slots_of(action: StringName) -> Array:
	var got: Variant = bindings.get(action)
	if got is Array:
		return got
	return [null, null]


## Tombol gamepad satu aksi (Dictionary) atau null kalau tidak dipasang.
static func joy_of(action: StringName) -> Variant:
	var got: Variant = joy_bindings.get(action)
	return got if got is Dictionary else null


## Teks tombol gamepad satu aksi, mis. "A" / "LB" / "-".
static func joy_text(action: StringName) -> String:
	var d: Variant = joy_of(action)
	return describe(d) if d is Dictionary else "-"


## Teks tombol untuk satu slot, mis. "Klik Kiri" / "W" / "-".
static func slot_text(action: StringName, slot: int) -> String:
	var list := slots_of(action)
	if slot < 0 or slot >= list.size() or list[slot] == null:
		return "-"
	return describe(list[slot])


## Teks gabungan semua slot, mis. "Klik Kiri / J".
static func binding_text(action: StringName) -> String:
	var parts: Array[String] = []
	for d in slots_of(action):
		if d != null:
			parts.append(describe(d))
	return " / ".join(parts) if not parts.is_empty() else "-"


## Nama tombol yang enak dibaca di HUD.
static func describe(desc: Dictionary) -> String:
	match String(desc.get("type", "")):
		"key":
			var code: int = int(desc.get("code", 0))
			match code:
				KEY_SPACE: return "Spasi"
				KEY_SHIFT: return "Shift"
				KEY_CTRL: return "Ctrl"
				KEY_ALT: return "Alt"
				KEY_ESCAPE: return "Esc"
				KEY_ENTER: return "Enter"
				KEY_UP: return "Atas"
				KEY_DOWN: return "Bawah"
				KEY_LEFT: return "Kiri"
				KEY_RIGHT: return "Kanan"
				KEY_TAB: return "Tab"
			return OS.get_keycode_string(code)
		"joy":
			var jc: int = int(desc.get("code", -1))
			if JOY_NAMES.has(jc):
				return String(JOY_NAMES[jc])
			return "Tombol %d" % jc
		"mouse":
			match int(desc.get("code", 0)):
				MOUSE_BUTTON_LEFT: return "Klik Kiri"
				MOUSE_BUTTON_RIGHT: return "Klik Kanan"
				MOUSE_BUTTON_MIDDLE: return "Klik Tengah"
				MOUSE_BUTTON_WHEEL_UP: return "Scroll Atas"
				MOUSE_BUTTON_WHEEL_DOWN: return "Scroll Bawah"
			return "Mouse %d" % int(desc.get("code", 0))
	return "-"


## Nama cara bidik untuk HUD.
static func aim_text() -> String:
	match aim_mode:
		Aim.MOUSE: return "Mouse"
		Aim.FACING: return "Arah gerak"
		_: return "Otomatis"


# ------------------------------------------------------------------ ubah binding

## Ganti satu slot. `desc` null = kosongkan slot. Binding yang sama di action
## lain dalam grup yang sama dibiarkan (A/D sengaja dipakai gerak DAN drum).
static func set_binding(action: StringName, slot: int, desc: Variant) -> void:
	if not DEFAULTS.has(action):
		return
	var list := slots_of(action).duplicate()
	while list.size() < 2:
		list.append(null)
	if slot < 0 or slot >= list.size():
		return
	list[slot] = desc.duplicate() if desc is Dictionary else null
	bindings[action] = list
	_apply(action)
	save()


## Ganti tombol gamepad satu aksi. `desc` null = kosongkan.
static func set_joy_binding(action: StringName, desc: Variant) -> void:
	if not DEFAULTS.has(action):
		return
	joy_bindings[action] = desc.duplicate() if desc is Dictionary else null
	_apply(action)
	save()


## Kembalikan satu action ke default pabrik (keyboard/mouse + gamepad).
static func reset_action(action: StringName) -> void:
	if not DEFAULTS.has(action):
		return
	bindings[action] = _copy_slots(DEFAULTS[action])
	var jd: Variant = JOY_DEFAULTS.get(action)
	joy_bindings[action] = jd.duplicate() if jd is Dictionary else null
	_apply(action)
	save()


## Kembalikan SEMUA tombol ke default dan hapus file setting.
static func reset_all() -> void:
	bindings = _copy_defaults()
	joy_bindings = _copy_joy_defaults()
	aim_mode = Aim.AUTO
	auto_aim = true
	_apply_all()
	save()


## Pasang paket tombol siap pakai (mouse / keyboard saja).
static func apply_preset(preset: int) -> void:
	bindings = _copy_defaults()
	var over: Dictionary = PRESETS.get(preset, {})
	for action: StringName in over:
		bindings[action] = _copy_slots(over[action])
	if preset == Preset.KEYBOARD:
		aim_mode = Aim.FACING
	_apply_all()
	save()


## Nyalakan / matikan auto-aim serangan dasar.
static func set_auto_aim(on: bool) -> void:
	auto_aim = on
	save()


## Ubah cara bidik (Aim.AUTO / MOUSE / FACING).
static func set_aim_mode(mode: int) -> void:
	aim_mode = clampi(mode, 0, Aim.size() - 1)
	save()


## Ubah InputEvent dari pemain jadi descriptor yang bisa disimpan.
## Mengembalikan {} kalau event-nya bukan tombol yang bisa dipakai.
static func describe_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var k := event as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
		if code == 0:
			return {}
		return {"type": "key", "code": int(code)}
	if event is InputEventMouseButton:
		return {"type": "mouse", "code": int((event as InputEventMouseButton).button_index)}
	if event is InputEventJoypadButton:
		return {"type": "joy", "code": int((event as InputEventJoypadButton).button_index)}
	return {}


# ------------------------------------------------------------------ simpan / muat

static func save() -> void:
	var cfg := ConfigFile.new()
	for action: StringName in ORDER:
		# Seluruh array slot disimpan apa adanya (boleh berisi null), supaya
		# slot yang SENGAJA dikosongkan pemain tetap kosong setelah game dibuka
		# lagi. Dulu slot null tidak ditulis, jadi default-nya kembali sendiri.
		cfg.set_value("bind", String(action), slots_of(action))
	for action: StringName in ORDER:
		cfg.set_value("joy", String(action), joy_of(action))
	cfg.set_value("pref", "aim_mode", int(aim_mode))
	cfg.set_value("pref", "auto_aim", auto_aim)
	var err := cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("ArenaInput: gagal menyimpan kontrol (%s)" % error_string(err))


static func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return   # belum pernah menyimpan: pakai default
	for action: StringName in ORDER:
		var list := _copy_slots(DEFAULTS[action])
		if cfg.has_section_key("bind", String(action)):
			var saved: Variant = cfg.get_value("bind", String(action))
			if saved is Array:
				list = _copy_slots(saved as Array)
		else:
			# Format lama (satu kunci per slot: "aksi/0", "aksi/1").
			for i in list.size():
				var key := "%s/%d" % [action, i]
				if cfg.has_section_key("bind", key):
					var v: Variant = cfg.get_value("bind", key)
					list[i] = v if v is Dictionary else null
		bindings[action] = list
	for action: StringName in ORDER:
		if cfg.has_section_key("joy", String(action)):
			var jv: Variant = cfg.get_value("joy", String(action))
			joy_bindings[action] = jv if jv is Dictionary else null
	aim_mode = clampi(int(cfg.get_value("pref", "aim_mode", Aim.AUTO)), 0, Aim.size() - 1)
	auto_aim = bool(cfg.get_value("pref", "auto_aim", true))


# ------------------------------------------------------------------ internal

static func _copy_defaults() -> Dictionary:
	var out := {}
	for action: StringName in DEFAULTS:
		out[action] = _copy_slots(DEFAULTS[action])
	return out


static func _copy_joy_defaults() -> Dictionary:
	var out := {}
	for action: StringName in ORDER:
		var d: Variant = JOY_DEFAULTS.get(action)
		out[action] = d.duplicate() if d is Dictionary else null
	return out


static func _copy_slots(src: Array) -> Array:
	var out: Array = []
	for d in src:
		out.append(d.duplicate() if d is Dictionary else null)
	while out.size() < 2:
		out.append(null)
	return out


static func _apply_all() -> void:
	for action: StringName in ORDER:
		_apply(action)


static func _apply(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)
	InputMap.action_erase_events(action)
	for desc in slots_of(action):
		var ev := _to_event(desc)
		if ev != null:
			InputMap.action_add_event(action, ev)
	# Gamepad: satu tombol per aksi, plus stik kiri untuk 4 arah gerak.
	var jev := _to_event(joy_of(action))
	if jev != null:
		InputMap.action_add_event(action, jev)
	var stick := _stick_event(action)
	if stick != null:
		InputMap.action_add_event(action, stick)


static func _to_event(desc: Variant) -> InputEvent:
	if not (desc is Dictionary):
		return null
	var d: Dictionary = desc
	match String(d.get("type", "")):
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(d.get("code", 0))
			return k if k.physical_keycode != 0 else null
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(d.get("code", 0))
			return m if m.button_index != 0 else null
		"joy":
			var j := InputEventJoypadButton.new()
			j.button_index = int(d.get("code", -1))
			return j if j.button_index >= 0 else null
	return null


## Stik kiri untuk gerak: selalu terpasang, tidak ikut diubah pemain.
static func _stick_event(action: StringName) -> InputEvent:
	if STICK_DEADZONE <= 0.0:
		return null
	var axis := JOY_AXIS_LEFT_X
	var value := 0.0
	match action:
		LEFT: value = -1.0
		RIGHT: value = 1.0
		UP:
			axis = JOY_AXIS_LEFT_Y
			value = -1.0
		DOWN:
			axis = JOY_AXIS_LEFT_Y
			value = 1.0
		_: return null
	var m := InputEventJoypadMotion.new()
	m.axis = axis
	m.axis_value = value
	return m
