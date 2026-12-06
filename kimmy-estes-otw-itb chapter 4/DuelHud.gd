class_name DuelHud
extends CanvasLayer
## HUD duel Gundam: dua bar HP (HAIKAL kiri, FELIX kanan) + kartu pembuka
## "KAPTEN HAIKAL  VS  FELIX" supaya jelas siapa lawan siapa.
## Semua teks & bentuk digambar kode (Font Poppins), tanpa aset gambar.

const BAR_W := 118.0
const BAR_Y := 14.0
const NAMA := ["KAPTEN HAIKAL", "FELIX"]
const SUB := ["Pemimpin kru Wijayakusuma", "Mata-mata Batara Kala"]
const WARNA := [Color(1.0, 0.85, 0.4), Color(0.82, 0.5, 1.0)]

var hp := [1.0, 1.0]
var _tampil := [1.0, 1.0]
var _jejak := [1.0, 1.0]
var _alpha := 0.0
var _ctl: Control


func _ready() -> void:
	layer = 12
	_ctl = Control.new()
	_ctl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ctl.modulate.a = 0.0
	add_child(_ctl)
	_ctl.draw.connect(_gambar)


func _process(delta: float) -> void:
	for i in 2:
		_tampil[i] = lerpf(_tampil[i], hp[i], 1.0 - exp(-14.0 * delta))
		_jejak[i] = lerpf(_jejak[i], hp[i], 1.0 - exp(-2.2 * delta)) if _jejak[i] > hp[i] else hp[i]
	_ctl.queue_redraw()


func muncul(lama := 0.6) -> void:
	create_tween().tween_property(_ctl, "modulate:a", 1.0, lama)


func sembunyi(lama := 0.6) -> void:
	create_tween().tween_property(_ctl, "modulate:a", 0.0, lama)


func atur(haikal: float, felix: float) -> void:
	hp[0] = clampf(haikal, 0.0, 1.0)
	hp[1] = clampf(felix, 0.0, 1.0)


func _font() -> Font:
	var f: Font = Bab1Font.font("bold")
	return f if f != null else ThemeDB.fallback_font


func _teks(f: Font, di: Vector2, t: String, ukuran: int, warna: Color, lebar := -1.0, rata := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_ctl.draw_string(f, di + Vector2(0.6, 0.6), t, rata, lebar, ukuran, Color(0, 0, 0, 0.8))
	_ctl.draw_string(f, di, t, rata, lebar, ukuran, warna)


func _gambar() -> void:
	var f := _font()
	for i in 2:
		var kiri := i == 0
		var x0 := 8.0 if kiri else 320.0 - 8.0 - BAR_W
		var w := WARNA[i] as Color
		# Nama + keterangan.
		if kiri:
			_teks(f, Vector2(x0, 10.0), NAMA[i], 7, w)
			_teks(f, Vector2(x0, 27.0), SUB[i], 4, Color(0.78, 0.8, 0.9, 0.9))
		else:
			_teks(f, Vector2(x0, 10.0), NAMA[i], 7, w, BAR_W, HORIZONTAL_ALIGNMENT_RIGHT)
			_teks(f, Vector2(x0, 27.0), SUB[i], 4, Color(0.78, 0.8, 0.9, 0.9), BAR_W, HORIZONTAL_ALIGNMENT_RIGHT)
		# Bar.
		var rect := Rect2(x0, BAR_Y, BAR_W, 5.0)
		_ctl.draw_rect(rect.grow(1.0), Color(0.02, 0.02, 0.05, 0.9))
		_ctl.draw_rect(rect, Color(0.12, 0.1, 0.16, 0.95))
		var jw: float = BAR_W * _jejak[i]
		var fw: float = BAR_W * _tampil[i]
		if kiri:
			_ctl.draw_rect(Rect2(x0, BAR_Y, jw, 5.0), Color(0.95, 0.35, 0.25, 0.85))
			_ctl.draw_rect(Rect2(x0, BAR_Y, fw, 5.0), w)
			_ctl.draw_rect(Rect2(x0, BAR_Y, fw, 1.5), Color(1, 1, 1, 0.45))
		else:
			_ctl.draw_rect(Rect2(x0 + BAR_W - jw, BAR_Y, jw, 5.0), Color(0.95, 0.35, 0.25, 0.85))
			_ctl.draw_rect(Rect2(x0 + BAR_W - fw, BAR_Y, fw, 5.0), w)
			_ctl.draw_rect(Rect2(x0 + BAR_W - fw, BAR_Y, fw, 1.5), Color(1, 1, 1, 0.45))
	_teks(f, Vector2(0, 17.0), "VS", 9, Color(1, 1, 1), 320.0, HORIZONTAL_ALIGNMENT_CENTER)


## Kartu pembuka: nama kedua pilot masuk dari sisi layar, "VS" di tengah.
func kartu(tahan := 2.0) -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var gelap := ColorRect.new()
	gelap.color = Color(0, 0, 0, 0.0)
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gelap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gelap)
	var lebar := 118.0
	var sisi := [Vector2(-170, 62), Vector2(330, 62)]
	var akhir := [Vector2(8, 62), Vector2(320.0 - 8.0 - lebar, 62)]
	var lab: Array[Label] = []
	for i in 2:
		var l := Bab4Fx.label("%s\n%s" % [NAMA[i], SUB[i]], 8, WARNA[i], "bold")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(lebar, 0)
		l.size = Vector2(lebar, 36)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		l.position = sisi[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		root.add_child(l)
		lab.append(l)
	var vs := Bab4Fx.label("VS", 20, Color(1, 1, 1), "bold")
	vs.size = Vector2(60, 26)
	vs.position = Vector2(130, 66)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.pivot_offset = vs.size * 0.5
	vs.scale = Vector2.ONE * 3.0
	vs.modulate.a = 0.0
	root.add_child(vs)
	var t := create_tween().set_parallel(true)
	t.tween_property(gelap, "color:a", 0.55, 0.3)
	for i in 2:
		t.tween_property(lab[i], "position", akhir[i], 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(vs, "scale", Vector2.ONE, 0.35).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(vs, "modulate:a", 1.0, 0.2).set_delay(0.35)
	await t.finished
	await get_tree().create_timer(tahan).timeout
	if not is_inside_tree():
		return
	var k := create_tween().set_parallel(true)
	k.tween_property(root, "modulate:a", 0.0, 0.5)
	await k.finished
	if is_instance_valid(root):
		root.queue_free()
