class_name PersiapanPerang
extends CanvasLayer
## LAYAR PERSIAPAN SEBELUM PERANG — pemain boleh mengganti senjata dulu, lalu
## menekan "GO TO THE BATTLE" saat sudah siap. Dipakai sebelum pertarungan cerita
## (permintaan pemilik: "sebelum perang kasih waktu dulu, biar kalau mau ganti
## senjata juga bisa, ada button go to the battle").
##
## Isi layar:
##   - judul + keterangan lawan ("Bersiap: gelombang Batara Kala di sekitar kapal")
##   - daftar senjata di tas: PAKAI / LEPAS (hanya kalau fitur senjata sudah terbuka,
##     lihat Kemajuan.senjata_terbuka(); sebelum itu cuma info "belum punya senjata")
##   - info singkat tombol (Z/klik = serang ... )
##   - tombol [ GO TO THE BATTLE ]
##
## Pakai (dari scene apa pun, di dalam coroutine):
##     await PersiapanPerang.tampilkan(self, "Gelombang Batara Kala", "Sekitar kapal")
##
## Tampilan digambar lewat kode & memakai StyleBox/font game (tanpa aset baru).

signal siap

## KHUSUS TES: true = layar persiapan langsung dianggap GO (tes otomatis tidak
## perlu mencari tombolnya). Jangan dinyalakan di game.
static var lewati_otomatis := false

const BG := Color(0.03, 0.05, 0.1, 0.96)
const TEPI := Color(0.45, 0.85, 1.0, 0.9)
const EMAS := Color(1.0, 0.85, 0.5)
const REDUP := Color(0.62, 0.68, 0.8)
const BAIK := Color(0.55, 1.0, 0.7)

var _judul := "BERSIAP"
var _sub := ""
var _list: VBoxContainer
var _info: Label
var _btn_go: Button
var _sudah := false


## Tampilkan layar persiapan di atas `host` & tunggu sampai pemain menekan GO.
static func tampilkan(host: Node, judul := "BERSIAP", sub := "", paksa := false) -> void:
	# Bab 1 belum punya senjata: layar tetap tampil (ada tombol GO) tapi tanpa daftar senjata.
	var p := PersiapanPerang.new()
	p._judul = judul
	p._sub = sub
	host.add_child(p)
	await p.siap
	if is_instance_valid(p):
		p.queue_free()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	GameFont.pasang(root)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var box := PanelContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(250, 130)
	box.position = Vector2(-125, -66)
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.border_color = TEPI
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(7)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 5
	box.add_theme_stylebox_override("panel", sb)
	root.add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	box.add_child(v)

	var t := _label(_judul, 11, EMAS, GameFont.judul("bold"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if _sub != "":
		var s := _label(_sub, 7, REDUP, GameFont.ui("medium"))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)

	v.add_child(_label("SENJATA", 7, TEPI, GameFont.ui("bold")))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 46)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	_info = _label("", 6, REDUP, GameFont.ui("regular"))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(236, 14)
	v.add_child(_info)

	_btn_go = Button.new()
	_btn_go.text = "GO TO THE BATTLE"
	_btn_go.custom_minimum_size = Vector2(0, 15)
	_btn_go.add_theme_font_size_override("font_size", 9)
	_btn_go.add_theme_font_override("font", GameFont.judul("bold"))
	_btn_go.add_theme_color_override("font_color", BAIK)
	_btn_go.add_theme_color_override("font_hover_color", Color.WHITE)
	_btn_go.pressed.connect(_mulai)
	v.add_child(_btn_go)

	Inventory.changed.connect(_isi)
	_isi()
	_btn_go.grab_focus.call_deferred()
	if lewati_otomatis:
		_mulai.call_deferred()


func _exit_tree() -> void:
	if Inventory.changed.is_connected(_isi):
		Inventory.changed.disconnect(_isi)


## Isi daftar senjata dari TAS.
func _isi() -> void:
	for c in _list.get_children():
		c.queue_free()
	var ada := false
	if Kemajuan.senjata_terbuka():
		for it in Inventory.all_items():
			if not it is WeaponData or Inventory.count(it) <= 0:
				continue
			ada = true
			_list.add_child(_baris_senjata(it as WeaponData))
	if not ada:
		var kosong := "Belum ada senjata. Pukulan dasar & tendangan Bara sudah cukup." \
			if not Kemajuan.senjata_terbuka() else "Tas belum punya senjata. Rakit dulu di bengkel."
		_list.add_child(_label(kosong, 6, REDUP, GameFont.ui("regular")))
	_info.text = "Z / klik kiri: serang   K / klik kanan: tendang   Shift: perisai   Spasi/X: dash   Esc: jeda"


func _baris_senjata(w: WeaponData) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var sw := ColorRect.new()
	sw.custom_minimum_size = Vector2(6, 6)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.color = w.color
	row.add_child(sw)
	var nm := _label(w.label(), 7, Color.WHITE, GameFont.ui("semibold"))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nm)
	var pakai := Inventory.is_equipped(w)
	row.add_child(_label("DIPAKAI (%s)" % w.slot_text() if pakai else w.slot_text(), 6,
		BAIK if pakai else REDUP, GameFont.ui("medium")))
	var b := Button.new()
	b.text = "LEPAS" if pakai else "PAKAI"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 6)
	b.pressed.connect(func() -> void:
		if pakai:
			Inventory.unequip(w)
		else:
			Inventory.equip(w))
	row.add_child(b)
	return row


func _mulai() -> void:
	if _sudah:
		return
	_sudah = true
	siap.emit()


func _unhandled_input(event: InputEvent) -> void:
	# Enter / Spasi juga memulai (selain klik).
	if event.is_action_pressed("ui_accept") and not _sudah:
		get_viewport().set_input_as_handled()
		_mulai()


func _label(teks: String, ukuran: int, warna: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	if font != null:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
