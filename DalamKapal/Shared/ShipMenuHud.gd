class_name ShipMenuHud
extends CanvasLayer
## Tombol sementara di dalam kapal: TAS (I), MERAKIT (C), dan menu DEBUG (F9,
## hanya build debug). Dipasang sendiri oleh ShipRoom._ready(), jadi semua
## ruangan kapal punya ini tanpa diatur per scene.
##
## Meja rakit sungguhan (objek di peta, nanti) cukup memanggil:
##     ShipMenuHud.find(self).open_crafting()
##
## Panel hanya bisa dibuka saat Bara bebas bergerak (bukan saat cutscene /
## dialog), dan selama panel terbuka Bara tidak bisa bergerak atau memakai E.
## Semua tampilan digambar lewat kode (aturan lomba: tanpa aset baru).

const GROUP := &"ship_menu_hud"

enum Tab { NONE, INVENTORY, CRAFTING, DEBUG }

const BG := Color(0.05, 0.07, 0.12, 0.94)
const EDGE := Color(0.45, 0.85, 1.0, 0.8)
const DIM := Color(0.6, 0.65, 0.75)
const BAD := Color(1.0, 0.45, 0.45)
const GOOD := Color(0.5, 1.0, 0.6)

var player: ShipPlayer
var current := Tab.NONE

var _buttons: HBoxContainer
var _btn_tas: Button
var _btn_rakit: Button
var _dim: ColorRect
var _box: PanelContainer
var _title: Label
var _list: VBoxContainer
var _footer: HBoxContainer
var _info: Label


## TAS & MERAKIT terkunci sampai fitur senjata terbuka (Chapter/Kemajuan.gd):
## di Chapter 2 terbuka begitu Felix mengajari merakit, lalu permanen setelah
## Chapter 2 tamat. Selama Chapter 1 tombolnya tidak tampil sama sekali.
static func fitur_terbuka() -> bool:
	return Kemajuan.senjata_terbuka()


## HUD kapal di scene yang sedang jalan, atau null (mis. di arena).
static func find(from: Node) -> ShipMenuHud:
	return from.get_tree().get_first_node_in_group(GROUP) as ShipMenuHud


func _ready() -> void:
	layer = 20
	add_to_group(GROUP)
	_build()
	Inventory.changed.connect(_refresh)


func _process(_delta: float) -> void:
	# Sembunyi selama cutscene / dialog supaya tidak menutupi adegan.
	_buttons.visible = current != Tab.NONE or _can_open()
	# TAS / MERAKIT muncul hanya kalau fitur senjata sudah terbuka.
	var buka := fitur_terbuka()
	if _btn_tas != null:
		_btn_tas.visible = buka
	if _btn_rakit != null:
		_btn_rakit.visible = buka


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_I:
				if fitur_terbuka():
					_toggle(Tab.INVENTORY)
			KEY_C:
				if fitur_terbuka():
					_toggle(Tab.CRAFTING)
			KEY_F9:
				_toggle(Tab.DEBUG)
			KEY_ESCAPE:
				if current != Tab.NONE:
					close()
			_:
				pass
	# Panel terbuka: tidak ada input yang tembus ke ruangan (mis. E di objek).
	if current != Tab.NONE:
		get_viewport().set_input_as_handled()


func open_inventory() -> void:
	_open(Tab.INVENTORY)


func open_crafting() -> void:
	_open(Tab.CRAFTING)


func open_debug() -> void:
	_open(Tab.DEBUG)


func close() -> void:
	if current == Tab.NONE:
		return
	current = Tab.NONE
	_dim.visible = false
	_box.visible = false
	if is_instance_valid(player):
		player.can_move = true


# ------------------------------------------------------------------ buka / tutup

func _can_open() -> bool:
	return is_instance_valid(player) and player.can_move


func _toggle(p: Tab) -> void:
	if current == p:
		close()
	else:
		_open(p)


func _open(p: Tab) -> void:
	if p == Tab.DEBUG and not OS.is_debug_build():
		return
	# TAS & MERAKIT masih terkunci (Chapter 1): abaikan.
	if (p == Tab.INVENTORY or p == Tab.CRAFTING) and not fitur_terbuka():
		return
	# Pindah antar panel boleh; membuka dari keadaan tertutup hanya kalau bebas.
	if current == Tab.NONE and not _can_open():
		return
	current = p
	player.can_move = false
	_dim.visible = true
	_box.visible = true
	_refresh()


func _refresh() -> void:
	if current == Tab.NONE:
		return
	for c in _list.get_children():
		c.queue_free()
	for c in _footer.get_children():
		c.queue_free()
	_info.text = ""
	match current:
		Tab.INVENTORY:
			_fill_inventory()
		Tab.CRAFTING:
			_fill_crafting()
		Tab.DEBUG:
			_fill_debug()
	_footer.add_child(_button("TUTUP [Esc]", close))


# ------------------------------------------------------------------ isi panel

func _fill_inventory() -> void:
	_title.text = "TAS BARA"
	var any := false
	for it in Inventory.all_items():
		var n := Inventory.count(it)
		if n <= 0:
			continue
		any = true
		var row := _row(it)
		if it is WeaponData:
			_weapon_buttons(row, it)
		else:
			row.add_child(_label("%d/%d" % [n, Inventory.STACK_MAX], DIM))
	if not any:
		_list.add_child(_label("Tas masih kosong. Kalahkan Batara Kala untuk dapat bahan.", DIM))
	else:
		_info.text = "Arahkan ke barang untuk melihat keterangannya. Senjata: LMB & RMB boleh satu-satu, senjata LMB+RMB dipakai sendirian."


## Senjata di tas: tanda "DIPAKAI (RMB)" + tombol PAKAI / LEPAS.
func _weapon_buttons(row: HBoxContainer, w: WeaponData) -> void:
	if Inventory.is_equipped(w):
		row.add_child(_label("DIPAKAI (%s)" % w.slot_text(), GOOD))
		row.add_child(_button("LEPAS", func() -> void: Inventory.unequip(w)))
	else:
		row.add_child(_label(w.slot_text(), DIM))
		row.add_child(_button("PAKAI", func() -> void: Inventory.equip(w)))


func _fill_crafting() -> void:
	_title.text = "MEJA RAKIT"
	var recipes := Inventory.all_recipes()
	if recipes.is_empty():
		_list.add_child(_label("Belum ada resep.", DIM))
		return
	for r in recipes:
		var row := _row(r.output, r.label())
		var make := _button("RAKIT", func() -> void: Inventory.craft(r))
		make.disabled = not Inventory.can_craft(r)
		row.add_child(make)
		# Baris bahan di bawahnya: merah kalau kurang.
		var need := HBoxContainer.new()
		need.add_theme_constant_override("separation", 6)
		need.add_child(_label("  butuh:", DIM))
		for it: ItemData in r.inputs:
			var want: int = r.inputs[it]
			var have := Inventory.count(it)
			need.add_child(_label("%d %s (%d)" % [want, it.label(), have],
				Color.WHITE if have >= want else BAD))
		_list.add_child(need)
	_info.text = "Bahan habis dipakai saat merakit."


func _fill_debug() -> void:
	_title.text = "DEBUG: TAMBAH BARANG"
	for it in Inventory.all_items():
		var row := _row(it)
		row.add_child(_label("%d" % Inventory.count(it), DIM))
		row.add_child(_button("-1", func() -> void: Inventory.add(it, -1)))
		row.add_child(_button("+1", func() -> void: Inventory.add(it, 1)))
		row.add_child(_button("+10", func() -> void: Inventory.add(it, 10)))
	_footer.add_child(_button("KOSONGKAN", Inventory.clear))
	_info.text = "Hanya ada di build debug."


# ------------------------------------------------------------------ bangun UI

## Satu baris: kotak warna + nama (mengisi lebar). Kanan diisi pemanggil.
func _row(it: ItemData, text := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(7, 7)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = it.color if it != null else DIM
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)
	var name_label := _label(text if text != "" else (it.label() if it != null else "?"))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if it != null:
		row.mouse_entered.connect(func() -> void: _info.text = it.description)
	_list.add_child(row)
	return row


func _label(text: String, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE   # Spasi/Enter tidak "menekan" tombol diam-diam
	b.add_theme_font_size_override("font_size", 7)
	b.pressed.connect(on_press)
	return b


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Tombol sementara di pojok kanan atas.
	_buttons = HBoxContainer.new()
	_buttons.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_buttons.position = Vector2(-4, 4)
	_buttons.add_theme_constant_override("separation", 3)
	root.add_child(_buttons)
	_btn_tas = _button("TAS [I]", _toggle.bind(Tab.INVENTORY))
	_btn_rakit = _button("MERAKIT [C]", _toggle.bind(Tab.CRAFTING))
	_buttons.add_child(_btn_tas)
	_buttons.add_child(_btn_rakit)
	if OS.is_debug_build():
		_buttons.add_child(_button("F9", _toggle.bind(Tab.DEBUG)))

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0, 0, 0, 0.45)
	_dim.visible = false
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close())
	root.add_child(_dim)

	_box = PanelContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.custom_minimum_size = Vector2(250, 140)
	_box.position = Vector2(-125, -70)
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(6)
	_box.add_theme_stylebox_override("panel", style)
	_box.visible = false
	root.add_child(_box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	_box.add_child(v)
	_title = _label("", EDGE)
	_title.add_theme_font_size_override("font_size", 8)
	v.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 92)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)
	_info = _label("", DIM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(238, 0)
	v.add_child(_info)
	_footer = HBoxContainer.new()
	_footer.alignment = BoxContainer.ALIGNMENT_END
	_footer.add_theme_constant_override("separation", 4)
	v.add_child(_footer)
