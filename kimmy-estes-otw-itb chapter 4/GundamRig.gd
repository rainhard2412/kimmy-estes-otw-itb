class_name GundamRig
extends Node2D
## Satu Gundam dari lembar sprite 6 pose (layout sama persis di kedua lembar):
##
##   Haikal : asset/Char/GundamBaru.png (putih-merah)
##   Felix  : asset/Tak berjudul3_20261206143044.png (robot HITAM-merah, dari tim)
##
## Tangan & kaki bisa COPOT satu per satu (cutscene duel). Gambar aslinya cuma
## satu gambar per pose, jadi caranya:
##   1. Tiap pose punya kotak potong (POTONGAN) untuk tangan & kaki.
##   2. Saat bagian putus, dibuat salinan lembar dengan kotak itu DIHAPUS
##      (ImageTexture, di-cache) -> badan tampil tanpa bagian itu.
##   3. Bagian yang putus jadi sprite terpisah (potongan lembar yang sama) yang
##      terbang berputar & memudar, plus asap/percikan dari buntungnya.
## Tidak ada gambar baru: hanya mengiris & menyembunyikan piksel lembar yang ada.
## Murni animasi cutscene, bukan sistem gameplay.

const SHEET_HAIKAL := preload("res://asset/Char/GundamBaru.png")
const SHEET_FELIX := preload("res://asset/Tak berjudul3_20261206143044.png")

const TANGAN := &"tangan"
const KAKI := &"kaki"

## Tinggi pose diam ~459 px. Skala layar 320x180: 0.11 -> ~50 px.
const SKALA_DEFAULT := 0.11
## Titik asal rig = badan, sekian px di atas telapak kaki (px lembar).
const NAIK := 200.0

## Kotak potong (px lembar) per bagian per pose. Tangan hanya ada di pose yang
## lengannya terjulur (punch, power); kaki ada di semua pose yang dipakai duel.
const POTONGAN := {
	&"tangan": {
		&"punch": Rect2i(848, 132, 100, 90),
		&"power": Rect2i(822, 640, 140, 170),
	},
	&"kaki": {
		&"punch": Rect2i(555, 388, 175, 110),
		&"power": Rect2i(518, 905, 150, 107),
		&"kick": Rect2i(1252, 236, 175, 115),
		&"fly": Rect2i(1009, 812, 126, 111),
		&"idle": Rect2i(39, 388, 174, 109),
		&"guard": Rect2i(79, 930, 163, 112),
	},
}

static var _varian := {}

var tubuh: Sprite2D
## Wadah visual (skala & balik kiri-kanan).
var visual: Node2D
var punya_tangan := true
var punya_kaki := true
var pose_sekarang: StringName = &"idle"
var warna_dasar := Color.WHITE
var felix := false
var _sheet: Texture2D
var _skala := SKALA_DEFAULT
var _hadap_kanan := true
var _asap := {}


static func buat(untuk_felix := false, skala := SKALA_DEFAULT) -> GundamRig:
	var r := GundamRig.new()
	r.felix = untuk_felix
	r._sheet = SHEET_FELIX if untuk_felix else SHEET_HAIKAL
	r._skala = skala
	r.name = "GundamFelix" if untuk_felix else "GundamHaikal"
	r._bangun()
	r.pose(&"idle")
	return r


func _bangun() -> void:
	visual = Node2D.new()
	visual.name = "Visual"
	visual.scale = Vector2.ONE * _skala
	add_child(visual)
	tubuh = Sprite2D.new()
	tubuh.name = "Tubuh"
	tubuh.centered = false
	tubuh.region_enabled = true
	tubuh.region_filter_clip_enabled = true
	tubuh.texture_filter = ArenaArt.GUNDAM_FILTER
	visual.add_child(tubuh)


## Lembar dengan bagian bertanda `mask` (1 = tangan, 2 = kaki) DIHAPUS.
static func _tekstur(sheet: Texture2D, mask: int) -> Texture2D:
	if mask == 0:
		return sheet
	var key := "%s|%d" % [sheet.resource_path, mask]
	if _varian.has(key):
		return _varian[key]
	var img := sheet.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for bagian: StringName in POTONGAN:
		var bit := 1 if bagian == TANGAN else 2
		if mask & bit:
			for p: StringName in POTONGAN[bagian]:
				img.fill_rect(POTONGAN[bagian][p], Color(0, 0, 0, 0))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_varian[key] = tex
	return tex


func _mask() -> int:
	return (0 if punya_tangan else 1) | (0 if punya_kaki else 2)


## Ganti pose: &"idle" &"punch" &"kick" &"guard" &"power" &"fly".
## Tanpa tangan: pose yang lengannya tak bisa dipotong (idle, guard) dialihkan
## ke `punch` supaya bagian yang hilang benar-benar terlihat hilang.
func pose(nama: StringName) -> void:
	if not ArenaArt.GUNDAM_REGIONS.has(nama):
		nama = &"idle"
	if not punya_tangan and (nama == &"idle" or nama == &"guard"):
		nama = &"punch"
	pose_sekarang = nama
	var rect: Rect2 = ArenaArt.GUNDAM_REGIONS[nama]
	var pivot: Vector2 = ArenaArt.GUNDAM_PIVOTS[nama] - Vector2(0.0, NAIK)
	tubuh.texture = _tekstur(_sheet, _mask())
	tubuh.region_rect = rect
	tubuh.offset = -pivot


func hadap(kanan: bool) -> void:
	_hadap_kanan = kanan
	visual.scale = Vector2(_skala if kanan else -_skala, _skala)


func menghadap_kanan() -> bool:
	return _hadap_kanan


## Kotak potong `bagian` pada pose sekarang (pose tanpa kotak -> pose punch).
func _kotak(bagian: StringName) -> Rect2i:
	var daftar: Dictionary = POTONGAN[bagian]
	return daftar[pose_sekarang] if daftar.has(pose_sekarang) else daftar[&"punch"]


## Titik buntung `bagian` (koordinat dunia): sisi dalam kotak potong.
func titik_putus(bagian: StringName) -> Vector2:
	var p := pose_sekarang if POTONGAN[bagian].has(pose_sekarang) else &"punch"
	var r: Rect2i = POTONGAN[bagian][p]
	var rect: Rect2 = ArenaArt.GUNDAM_REGIONS[p]
	var pivot: Vector2 = ArenaArt.GUNDAM_PIVOTS[p] - Vector2(0.0, NAIK)
	var titik := Vector2(r.position) + (Vector2(0.0, r.size.y * 0.5) if bagian == TANGAN else Vector2(r.size.x * 0.5, 0.0))
	return visual.to_global(titik - rect.position - pivot)


## Titik dada (koordinat dunia).
func titik_dada() -> Vector2:
	var k := _skala / SKALA_DEFAULT
	return global_position + Vector2((2.0 if _hadap_kanan else -2.0), -11.5) * k


func punya(bagian: StringName) -> bool:
	return punya_tangan if bagian == TANGAN else punya_kaki


## `bagian` (TANGAN / KAKI) hancur meledak & terlepas. Potongannya terbang berputar
## di `dunia` lalu memudar; buntungnya terus berasap. Mengembalikan titik putus
## (dunia). Memutus bagian yang sudah putus tidak melakukan apa-apa.
func putus(bagian: StringName, dunia: Node) -> Vector2:
	if not punya(bagian):
		return titik_putus(bagian)
	# Pastikan pose sekarang punya kotak potong untuk bagian ini.
	if not POTONGAN[bagian].has(pose_sekarang):
		pose(&"punch")
	var r: Rect2i = _kotak(bagian)
	var rect: Rect2 = ArenaArt.GUNDAM_REGIONS[pose_sekarang]
	var pivot: Vector2 = ArenaArt.GUNDAM_PIVOTS[pose_sekarang] - Vector2(0.0, NAIK)
	var titik := titik_putus(bagian)
	# Potongan terbang: wadah di pusat kotak, sprite di dalamnya.
	var pusat_lokal := Vector2(r.position) + Vector2(r.size) * 0.5 - rect.position - pivot
	var wadah := Node2D.new()
	wadah.global_transform = visual.global_transform
	wadah.global_position = visual.to_global(pusat_lokal)
	wadah.z_index = z_index + 2
	var s := Sprite2D.new()
	s.texture = tubuh.texture
	s.centered = false
	s.region_enabled = true
	s.region_filter_clip_enabled = true
	s.region_rect = Rect2(r)
	s.offset = -Vector2(r.size) * 0.5
	s.texture_filter = ArenaArt.GUNDAM_FILTER
	s.modulate = modulate
	wadah.add_child(s)
	var asap := CPUParticles2D.new()
	asap.amount = 10
	asap.lifetime = 0.8
	asap.gravity = Vector2.ZERO
	asap.spread = 180.0
	asap.initial_velocity_min = 3.0
	asap.initial_velocity_max = 12.0
	asap.scale_amount_min = 0.8
	asap.scale_amount_max = 1.8
	asap.color = Color(0.3, 0.28, 0.3, 0.7)
	wadah.add_child(asap)
	dunia.add_child(wadah)
	var arah := Vector2(1.0 if _hadap_kanan else -1.0, -0.4)
	if bagian == KAKI:
		arah = Vector2(-0.3 if _hadap_kanan else 0.3, 1.0)
	arah = arah.normalized()
	var t := wadah.create_tween().set_parallel(true)
	t.tween_property(wadah, "global_position", wadah.global_position + arah * 80.0 + Vector2(0, 14), 1.8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(wadah, "rotation", (6.0 if arah.x >= 0.0 else -6.0), 1.8)
	t.tween_property(wadah, "modulate:a", 0.0, 0.7).set_delay(1.3)
	t.chain().tween_callback(wadah.queue_free)
	# Bagian hilang dari badan.
	if bagian == TANGAN:
		punya_tangan = false
	else:
		punya_kaki = false
	pose(pose_sekarang)
	_pasang_asap(bagian)
	return titik


## Asap & percikan terus-menerus dari buntung.
func _pasang_asap(bagian: StringName) -> void:
	var a := CPUParticles2D.new()
	a.name = "Asap_" + String(bagian)
	a.amount = 14
	a.lifetime = 1.2
	a.direction = Vector2(0, -1)
	a.spread = 35.0
	a.gravity = Vector2(0, -6)
	a.initial_velocity_min = 4.0
	a.initial_velocity_max = 12.0
	a.scale_amount_min = 0.8
	a.scale_amount_max = 2.0
	a.color = Color(0.25, 0.24, 0.27, 0.7)
	a.z_index = 2
	add_child(a)
	a.global_position = titik_putus(bagian)
	a.emitting = true
	_asap[bagian] = a


func _process(_delta: float) -> void:
	for b: StringName in _asap:
		var a: CPUParticles2D = _asap[b]
		if is_instance_valid(a):
			a.global_position = titik_putus(b)


## Kilatan terang sesaat (kena pukul).
func kilat(warna := Color(2.4, 2.4, 2.4), lama := 0.14) -> void:
	modulate = warna
	create_tween().tween_property(self, "modulate", warna_dasar, lama)


## Salinan buram sprite yang memudar (jejak kecepatan). Salinan ini ikut
## memotong region lembar (ArenaFx.afterimage tidak, jadi tak dipakai).
func bayangan(dunia: Node, warna: Color, hidup := 0.25) -> void:
	if not is_inside_tree():
		return
	var g := Sprite2D.new()
	g.texture = tubuh.texture
	g.centered = false
	g.region_enabled = true
	g.region_filter_clip_enabled = true
	g.region_rect = tubuh.region_rect
	g.offset = tubuh.offset
	g.texture_filter = tubuh.texture_filter
	g.modulate = warna
	g.z_index = z_index - 1
	dunia.add_child(g)
	g.global_transform = tubuh.global_transform
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, hidup)
	t.tween_callback(g.queue_free)


## Jejak bayangan selama `lama` detik (panggil tanpa await).
func jejak(lama: float, warna := Color(0.6, 0.8, 1.0, 0.4)) -> void:
	var langkah := int(lama / 0.05)
	for i in langkah:
		if not is_inside_tree():
			return
		bayangan(get_parent(), warna)
		await get_tree().create_timer(0.05).timeout


## Kokpit hancur: badan menggelap & mati. Hanya efek warna.
func padamkan(lama := 1.2) -> void:
	warna_dasar = Color(0.28, 0.26, 0.3)
	create_tween().tween_property(self, "modulate", warna_dasar, lama)
	for b: StringName in _asap:
		if is_instance_valid(_asap[b]):
			(_asap[b] as CPUParticles2D).color = Color(0.1, 0.1, 0.12, 0.85)
