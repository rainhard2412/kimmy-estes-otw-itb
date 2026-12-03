class_name ControlsPanel
extends Control
## Panel pengaturan tombol. Buka dengan tombol "Panel kontrol" (default F1 / C)
## atau dari layar jeda. Game dijeda selama panel terbuka.
##
## Fitur:
##   - Ganti tombol tiap aksi, 2 slot (utama & cadangan). Klik slot lalu tekan
##     tombol keyboard ATAU klik mouse yang diinginkan. Esc = batal,
##     Backspace/Delete = kosongkan slot.
##   - Preset siap pakai: "Mouse + WASD" dan "Keyboard saja".
##   - Cara bidik skill 1: Otomatis / Mouse / Arah gerak.
##   - Semua disimpan otomatis (ArenaInput -> user://battle_new_controls.cfg).
##
## Dibangun lewat kode (tanpa .tscn) supaya daftar aksi selalu sama dengan
## ArenaInput.ORDER — menambah aksi baru otomatis muncul di sini.

signal closed()

const ROW_H := 11
const FONT := 7

var _rows := {}           # action -> [Button slot0, Button slot1]
var _waiting_action: StringName = &""
var _waiting_slot := -1
var _aim_button: Button
var _auto_aim_button: Button
var _status: Label
var _list: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS   # tetap jalan walau game dijeda
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 8
	root.offset_right = -8
	root.offset_top = 4
	root.offset_bottom = -4
	root.add_theme_constant_override("separation", 2)
	add_child(root)

	var title := _label("PENGATURAN KONTROL", 10, Color(1.0, 0.88, 0.45))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	# Baris preset + cara bidik
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 3)
	root.add_child(top)
	for preset: int in ArenaInput.PRESET_LABELS:
		var b := _button(String(ArenaInput.PRESET_LABELS[preset]))
		b.pressed.connect(_on_preset.bind(preset))
		top.add_child(b)
	_aim_button = _button("")
	_aim_button.pressed.connect(_on_aim_cycle)
	top.add_child(_aim_button)
	_auto_aim_button = _button("")
	_auto_aim_button.pressed.connect(_on_auto_aim_toggle)
	top.add_child(_auto_aim_button)

	# Daftar aksi dalam scroll (14 aksi tidak muat di 180px tanpa scroll)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 1)
	scroll.add_child(_list)
	for action: StringName in ArenaInput.ORDER:
		_add_row(action)

	_status = _label("", FONT, Color(0.7, 0.9, 1.0))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_status)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 3)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bottom)
	var reset := _button("Reset semua")
	reset.pressed.connect(_on_reset)
	bottom.add_child(reset)
	var close := _button("Tutup")
	close.pressed.connect(close_panel)
	bottom.add_child(close)
	_refresh()


func _add_row(action: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var name_label := _label(String(ArenaInput.LABELS.get(action, action)), FONT, Color(0.9, 0.88, 1.0))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.custom_minimum_size = Vector2(110, ROW_H)
	row.add_child(name_label)
	var slots: Array[Button] = []
	for slot in 2:
		var b := _button("")
		b.custom_minimum_size = Vector2(80, ROW_H)
		b.pressed.connect(_on_slot.bind(action, slot))
		row.add_child(b)
		slots.append(b)
	_list.add_child(row)
	_rows[action] = slots


func open_panel() -> void:
	visible = true
	_waiting_action = &""
	_waiting_slot = -1
	_status.text = "klik slot lalu tekan tombol / klik mouse baru"
	_refresh()


func close_panel() -> void:
	if not visible:
		return
	_waiting_action = &""
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _waiting_action == &"":
		if event.is_action_pressed(ArenaInput.CONTROLS) or event.is_action_pressed(ArenaInput.PAUSE):
			close_panel()
			get_viewport().set_input_as_handled()
		return
	# Menunggu tombol baru untuk satu slot.
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_ESCAPE:
			_status.text = "batal"
			_waiting_action = &""
			_refresh()
			return
		if k.physical_keycode == KEY_BACKSPACE or k.physical_keycode == KEY_DELETE:
			ArenaInput.set_binding(_waiting_action, _waiting_slot, null)
			_status.text = "slot dikosongkan"
			_waiting_action = &""
			_refresh()
			return
	var desc := ArenaInput.describe_event(event)
	if desc.is_empty():
		return
	var clash := _find_clash(desc, _waiting_action)
	ArenaInput.set_binding(_waiting_action, _waiting_slot, desc)
	_status.text = "%s = %s" % [ArenaInput.LABELS.get(_waiting_action, ""), ArenaInput.describe(desc)]
	if clash != "":
		_status.text += "  (juga dipakai: %s)" % clash
	_waiting_action = &""
	_refresh()


## Cari aksi lain dengan tombol yang sama — cuma diberi tahu, tidak dilarang,
## karena tombol drum memang sengaja sama dengan tombol gerak kiri/kanan.
func _find_clash(desc: Dictionary, except: StringName) -> String:
	for action: StringName in ArenaInput.ORDER:
		if action == except:
			continue
		for d in ArenaInput.slots_of(action):
			if d is Dictionary and d.get("type") == desc.get("type") and int(d.get("code", -1)) == int(desc.get("code", -2)):
				return String(ArenaInput.LABELS.get(action, action))
	return ""


func _on_slot(action: StringName, slot: int) -> void:
	_waiting_action = action
	_waiting_slot = slot
	_status.text = "tekan tombol baru untuk \"%s\"  (Esc batal, Backspace kosongkan)" % ArenaInput.LABELS.get(action, action)
	_refresh()


func _on_preset(preset: int) -> void:
	ArenaInput.apply_preset(preset)
	_status.text = "preset: %s" % ArenaInput.PRESET_LABELS.get(preset, "")
	_refresh()


func _on_auto_aim_toggle() -> void:
	ArenaInput.set_auto_aim(not ArenaInput.auto_aim)
	_refresh()


func _on_aim_cycle() -> void:
	ArenaInput.set_aim_mode((ArenaInput.aim_mode + 1) % ArenaInput.Aim.size())
	_refresh()


func _on_reset() -> void:
	ArenaInput.reset_all()
	_status.text = "semua tombol kembali ke awal"
	_refresh()


func _refresh() -> void:
	if _aim_button == null:
		return
	_aim_button.text = "Bidik: %s" % ArenaInput.aim_text()
	_auto_aim_button.text = "Auto-aim: %s" % ("NYALA" if ArenaInput.auto_aim else "MATI")
	for action: StringName in _rows:
		var buttons: Array = _rows[action]
		for slot in buttons.size():
			var b: Button = buttons[slot]
			if action == _waiting_action and slot == _waiting_slot:
				b.text = "...tekan..."
			else:
				b.text = ArenaInput.slot_text(action, slot)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 2)
	l.clip_text = true
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", FONT)
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	return b
