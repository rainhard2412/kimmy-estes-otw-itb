extends Node2D
## BABAK 3 BAB 4 — ADEGAN 2: DUEL GUNDAM KAPTEN HAIKAL vs FELIX (versi epik).
##
## Cutscene terkoreografi, ~75 detik di luar dialog:
##   1. Alarm cepat, palka hanggar terbuka. Felix membajak Gundam hitam & melesat
##      ke luar lambung (mengincar kapsul benih). Haikal menyusul. Dialog pembuka.
##      KARTU "KAPTEN HAIKAL VS FELIX" + dua bar HP + label nama di atas tiap
##      Gundam, supaya jelas siapa yang mana.
##   2. RONDE 1 benturan pertama. RONDE 2 tiga lintasan kecepatan tinggi. Dialog.
##      RONDE 3 adu sinar energi di tengah, meledak.
##   3. RONDE 4 (musik klimaks): Felix menyabet bahu Haikal -> TANGAN copot.
##   4. RONDE 5: Haikal melawan dengan satu tangan, lalu sapuan tendangan Felix
##      -> KAKI copot (satu per satu).
##   5. RONDE 6: Felix menembak kapsul benih, Haikal menghalangi dengan tubuhnya.
##      AMORA tiba (tanpa dialog, dia dewa) dan menjatuhkan SUPERNOVA ke Haikal.
##      Felix gentar, lalu KABUR. Sisa Gundam Haikal hanyut menyala-mati.
##   6. Dialog akhir -> KEHANCURAN.
##
## ASET: Gundam Haikal = lembar GundamBaru.png, Gundam Felix = lembar robot hitam
## dari tim (asset/Tak berjudul3_...43044.png); bagian yang copot dibuat dengan
## menghapus piksel dari salinan lembar (lihat GundamRig). Amora & kapal = gambar
## milik tim. Semua efek (sinar, ledakan, supernova, HUD) = kode.

const LEBAR_KAPAL := 270.0
const POS_KAPAL := Vector2(78.0, 126.0)
const POS_PALKA := Vector2(168.0, 132.0)
const POS_KAPSUL := Vector2(52.0, 124.0)
const PUSAT := Vector2(160.0, 90.0)
const WARNA_HAIKAL := Color(1.0, 0.85, 0.4)
const WARNA_FELIX := Color(0.82, 0.5, 1.0)
const JEJAK_HAIKAL := Color(0.65, 0.85, 1.0, 0.45)
const JEJAK_FELIX := Color(0.85, 0.45, 1.0, 0.45)
## Amora (gambar tim 2048 px; pusat badan di (1046,951) -> offset ke pusat kanvas).
const TEX_AMORA := preload("res://asset/LastBoss/idle.png")
const PIVOT_AMORA := Vector2(1046.0, 951.0)
const SKALA_AMORA := 0.05

@onready var _cam: Camera2D = $Camera2D
@onready var _dunia: Node2D = $Dunia
@onready var _fade: ColorRect = $FX/Fade
@onready var _kilat: ColorRect = $FX/Kilat

var _kapal: Sprite2D
var _haikal: GundamRig
var _felix: GundamRig
var _palka: ColorRect
var _palka_cahaya: Sprite2D
var _kapsul: Sprite2D
var _musik: AudioStreamPlayer
var _alarm: AudioStreamPlayer
var _dialog: DialogueBox
var _hud: DuelHud
var _redup: CanvasModulate
var _amora: Sprite2D
var _selesai := false
## Waktu (detik sejak mulai) tangan & kaki Haikal copot, untuk tes urutannya.
var waktu_tangan := -1.0
var waktu_kaki := -1.0
## Detik (sejak scene mulai) saat pertarungan sungguhan dimulai (setelah kartu VS).
var waktu_mulai_duel := -1.0
var _mulai_ms := 0
var hp_haikal := 1.0
var hp_felix := 1.0
## Amora pernah tampil di layar (tes).
var amora_muncul := false
var felix_kabur := false


func _ready() -> void:
	GameState.story_mode = true
	_mulai_ms = Time.get_ticks_msec()
	_fade.color.a = 1.0
	_kilat.color.a = 0.0
	Bab4Fx.angkasa(_dunia, Bab4Fx.TEX_NEBULA_MERAH, Color(0.7, 0.45, 0.5, 0.7))
	_redup = CanvasModulate.new()
	_dunia.add_child(_redup)
	_bangun_kapal()
	_cam.position = PUSAT
	_cam.make_current()
	_dialog = Bab1Fx.dialog(self)
	_hud = DuelHud.new()
	add_child(_hud)
	_main.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	if _hud != null:
		_hud.atur(hp_haikal, hp_felix)


func _detik() -> float:
	return (Time.get_ticks_msec() - _mulai_ms) / 1000.0


# ------------------------------------------------------------------ alur

func _main() -> void:
	_alarm = Bab4Sfx.ulang(self, Bab4Sfx.ALARM_CEPAT, -9.0)
	await Bab1Fx.tween(self, _fade, "color:a", 0.0, 1.0).finished
	if not is_inside_tree():
		return

	# 1. Palka terbuka, Felix membajak Gundam & melesat keluar.
	await _palka_buka()
	if not is_inside_tree():
		return
	_felix = _buat_gundam(true, POS_PALKA + Vector2(-6, 2), true)
	_felix.modulate.a = 0.0
	_label(_felix, "FELIX", WARNA_FELIX)
	await _felix_melesat()
	if not is_inside_tree():
		return
	_haikal = _buat_gundam(false, POS_PALKA + Vector2(-6, 2), true)
	_haikal.modulate.a = 0.0
	_label(_haikal, "HAIKAL", WARNA_HAIKAL)

	# Dialog pembuka + Haikal menyusul.
	Bab1Fx.redam(self, _alarm, 0.8)
	_musik = Bab4Bgm.putar(self, Bab4Bgm.DUEL, -9.0)
	await _dialog.play([
		Bab4Chars.gundam(ShipChars.HAIKAL, "Bara, Roiyan, kunci anjungan dan amankan Benih Loraspirant! Urusan pengkhianat ini biar aku yang selesaikan di luar!"),
	])
	if not is_inside_tree():
		return
	await _haikal_menyusul()
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab4Chars.gundam(ShipChars.FELIX, "Percuma mengejarku dengan unit rusak itu, Kapten! Kamu tidak akan sanggup menahan seranganku!"),
	])
	if not is_inside_tree():
		return

	# Kartu pembuka + HUD.
	await _hud.kartu(2.2)
	_hud.muncul()
	waktu_mulai_duel = _detik()
	await _tunggu(0.3)

	# 2. Pertarungan.
	await _ronde1_benturan()
	if not is_inside_tree():
		return
	await _ronde2_lintasan()
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab4Chars.gundam(ShipChars.FELIX, "Kamu makin lambat, Kapten. Kapsul itu akan jadi milik Yang Mulia Amora!"),
		Bab4Chars.gundam(ShipChars.HAIKAL, "Selama aku masih bernapas, kamu tidak akan menyentuhnya!"),
	])
	if not is_inside_tree():
		return
	await _ronde2b_pengejaran()
	if not is_inside_tree():
		return
	await _ronde2c_adu_dekat()
	if not is_inside_tree():
		return
	await _ronde3_adu_sinar()
	if not is_inside_tree():
		return
	await _ronde4_tangan_copot()
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab4Chars.gundam(ShipChars.FELIX, "Satu tangan sudah hilang. Menyerahlah, Kapten!"),
		Bab4Chars.gundam(ShipChars.HAIKAL, "Satu tangan... masih cukup untuk menghajarmu."),
	])
	if not is_inside_tree():
		return
	await _ronde5_kaki_copot()
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab4Chars.gundam(ShipChars.HAIKAL, "Tangan dan kakiku boleh hilang... tapi kamu tidak akan lewat!"),
	])
	if not is_inside_tree():
		return
	await _ronde6_amora()
	if not is_inside_tree():
		return

	# 3. Dialog akhir duel.
	await _dialog.play([
		Bab4Chars.line(ShipChars.BARA, "KAPTEN! HAIKAL!"),
		Bab4Chars.radio(ShipChars.HAIKAL, "Jaga... benihnya... Bara... jangan biarkan... Kalpataru... mati..."),
		Bab4Chars.line(Bab4Chars.ROIYAN, "Kapten Haikal... gugur... dan Felix... dia berhasil kabur..."),
	])
	if not is_inside_tree():
		return
	Bab4Story.duel_selesai = true
	await _ke_kehancuran()


func _ke_kehancuran() -> void:
	if _selesai:
		return
	_selesai = true
	if _musik != null:
		Bab1Fx.redam(self, _musik, 1.0)
	_hud.sembunyi(0.5)
	await Bab1Fx.tween(self, _fade, "color:a", 1.0, 1.2).finished
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.KEHANCURAN)


# ------------------------------------------------------------------ pemandangan

func _bangun_kapal() -> void:
	_kapal = Bab4Fx.kapal(_dunia, LEBAR_KAPAL, POS_KAPAL)
	_kapal.modulate = Color(0.62, 0.6, 0.68)
	_kapal.z_index = 0
	var t := create_tween().set_loops()
	t.tween_property(_kapal, "position:y", POS_KAPAL.y - 2.0, 2.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(_kapal, "position:y", POS_KAPAL.y + 2.0, 2.6).set_trans(Tween.TRANS_SINE)
	_palka = ColorRect.new()
	_palka.color = Color(0.02, 0.02, 0.05, 0.95)
	_palka.size = Vector2(0, 7)
	_palka.position = POS_PALKA + Vector2(0, -3)
	_palka.z_index = 1
	_dunia.add_child(_palka)
	_palka_cahaya = Bab4Fx.kilau(_dunia, POS_PALKA + Vector2(-10, 0), 4.0, Color(1.0, 0.45, 0.3, 0.0), 2)
	_kapsul = Bab4Fx.kilau(_dunia, POS_KAPSUL, 22.0, Color(0.4, 1.0, 0.55, 0.8), 2)
	var d := create_tween().set_loops()
	d.tween_property(_kapsul, "modulate:a", 0.35, 0.5).set_trans(Tween.TRANS_SINE)
	d.tween_property(_kapsul, "modulate:a", 0.9, 0.6).set_trans(Tween.TRANS_SINE)


func _buat_gundam(felix: bool, di: Vector2, kanan: bool) -> GundamRig:
	var g := GundamRig.buat(felix)
	g.position = di
	g.z_index = 3
	g.hadap(kanan)
	g.pose(&"fly")
	_dunia.add_child(g)
	return g


## Label nama melayang di atas Gundam (supaya jelas siapa yang mana).
func _label(g: GundamRig, teks: String, warna: Color) -> void:
	var l := Bab4Fx.label(teks, 5, warna, "bold")
	l.name = "Nama"
	l.size = Vector2(60, 8)
	l.position = Vector2(-30, -36)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 20
	g.add_child(l)
	var panah := Polygon2D.new()
	panah.polygon = PackedVector2Array([Vector2(-2.5, -27), Vector2(2.5, -27), Vector2(0, -24)])
	panah.color = warna
	panah.z_index = 20
	panah.name = "Panah"
	g.add_child(panah)


func _label_hilang(g: GundamRig) -> void:
	for n in ["Nama", "Panah"]:
		var x := g.get_node_or_null(n) as CanvasItem
		if x != null:
			create_tween().tween_property(x, "modulate:a", 0.0, 0.5)


func _jejak_warna(g: GundamRig) -> Color:
	return JEJAK_FELIX if g.felix else JEJAK_HAIKAL


# ------------------------------------------------------------------ pembantu gerak & kamera

## Terbang `g` ke `ke` dalam `lama` detik (pose `pose`, menghadap arah gerak).
func _terbang(g: GundamRig, ke: Vector2, lama: float, pose := &"fly",
		trans := Tween.TRANS_EXPO, ease := Tween.EASE_OUT) -> Tween:
	g.hadap(ke.x >= g.position.x)
	g.pose(pose)
	var t := create_tween()
	t.tween_property(g, "position", ke, lama).set_trans(trans).set_ease(ease)
	g.jejak(lama, _jejak_warna(g))
	return t


func _hadapkan(g: GundamRig, ke: Vector2) -> void:
	g.hadap(ke.x >= g.position.x)


func _hp(h: float, f: float, lama := 0.5) -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "hp_haikal", h, lama)
	t.tween_property(self, "hp_felix", f, lama)


func _fokus(titik: Vector2, zoom: float, lama: float) -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_cam, "position", titik, lama).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_cam, "zoom", Vector2.ONE * zoom, lama).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _fokus_lepas(lama := 0.7) -> void:
	_fokus(PUSAT, 1.0, lama)


## Slow-motion `skala` selama `lama` detik NYATA (timer mengabaikan time_scale).
func _slowmo(skala: float, lama: float) -> void:
	Engine.time_scale = skala
	await get_tree().create_timer(lama, true, false, true).timeout
	Engine.time_scale = 1.0


## Benturan: percikan, cincin, kilatan, goyang, bunyi.
func _adu(titik: Vector2, kuat := 1.0) -> void:
	Bab4Sfx.main(self, Bab4Sfx.MECHA_HANTAM, -2.0, randf_range(0.9, 1.1))
	Bab4Sfx.main(self, Bab4Sfx.BERADU, -5.0, randf_range(0.9, 1.15))
	ArenaFx.spawn(_dunia, ArenaFx.Kind.HIT, titik, Vector2.RIGHT, 1.8 * kuat)
	ArenaFx.ring(_dunia, titik, 18.0 * kuat, Color(1.0, 0.9, 0.7), 0.35)
	Bab4Fx.pecahan(self, _dunia, titik, int(14 * kuat), Color(1.0, 0.85, 0.5), 110.0, 8)
	Bab4Fx.kedip(self, _kilat, 0.25 * kuat, 0.02, 0.18)
	Bab4Fx.goyang(self, _cam, 3.5 * kuat, 0.3)


## Garis tebasan energi melengkung dari `a` ke `b`.
func _tebas(a: Vector2, b: Vector2, warna: Color, lebar := 2.5) -> void:
	var l := Line2D.new()
	l.width = lebar
	l.default_color = warna
	l.z_index = 6
	var tengah := (a + b) * 0.5 + (b - a).orthogonal().normalized() * 12.0
	for i in 9:
		var u := float(i) / 8.0
		l.add_point(a.lerp(tengah, u).lerp(tengah.lerp(b, u), u))
	_dunia.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 0.0, 0.45)
	t.tween_callback(l.queue_free)


func _depan(g: GundamRig, jarak := 24.0) -> Vector2:
	return g.position + Vector2(jarak if g.menghadap_kanan() else -jarak, -6.0)


# ------------------------------------------------------------------ bagian 1: pembukaan

func _palka_buka() -> void:
	Bab4Sfx.main(self, Bab4Sfx.PALKA, -3.0)
	Bab4Fx.goyang(self, _cam, 2.0, 0.8)
	var t := create_tween().set_parallel(true)
	t.tween_property(_palka, "size:x", 24.0, 1.1).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(_palka_cahaya, "modulate:a", 0.85, 1.1)
	t.tween_property(_palka_cahaya, "scale", Vector2.ONE * (34.0 / 128.0), 1.1)
	await t.finished
	await _tunggu(0.3)


func _felix_melesat() -> void:
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER_BERAT, -3.0)
	_felix.modulate = Color.WHITE
	var t := _terbang(_felix, Vector2(232.0, 76.0), 0.8)
	await t.finished
	if not is_inside_tree():
		return
	_felix.hadap(false)
	_felix.pose(&"idle")


func _haikal_menyusul() -> void:
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER_BERAT, -3.0)
	_haikal.modulate = Color.WHITE
	var t := _terbang(_haikal, Vector2(112.0, 84.0), 0.9)
	await t.finished
	if not is_inside_tree():
		return
	_haikal.pose(&"idle")


# ------------------------------------------------------------------ RONDE 1: benturan pertama

func _ronde1_benturan() -> void:
	_fokus(PUSAT + Vector2(8, -4), 1.12, 0.8)
	# Haikal menerjang, Felix menangkis (guard) lalu membalas dengan tendangan.
	await _tunggu(0.3)
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -6.0)
	_hadapkan(_haikal, _felix.position)
	_haikal.pose(&"fly")
	var t := _terbang(_haikal, Vector2(196.0, 76.0), 0.28, &"fly", Tween.TRANS_EXPO)
	_felix.pose(&"guard")
	await t.finished
	_haikal.pose(&"punch")
	_adu(Vector2(210.0, 74.0), 1.2)
	_felix.kilat()
	_hp(0.96, 0.9, 0.3)
	# Felix terdorong, membalas.
	var m := create_tween()
	m.tween_property(_felix, "position", Vector2(250.0, 66.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _tunggu(0.45)
	if not is_inside_tree():
		return
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -6.0, 1.1)
	_hadapkan(_felix, _haikal.position)
	var t2 := _terbang(_felix, Vector2(176.0, 80.0), 0.24, &"kick", Tween.TRANS_EXPO)
	_haikal.pose(&"guard")
	await t2.finished
	_adu(Vector2(166.0, 80.0), 1.2)
	_haikal.kilat()
	_hp(0.88, 0.9, 0.3)
	var m2 := create_tween()
	m2.tween_property(_haikal, "position", Vector2(112.0, 90.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _tunggu(0.55)


# ------------------------------------------------------------------ RONDE 2: tiga lintasan cepat

func _ronde2_lintasan() -> void:
	_fokus_lepas(0.5)
	var tinggi := [52.0, 96.0, 70.0]
	for i in 3:
		var y: float = tinggi[i]
		# Dua Gundam saling meluncur lurus, bersilangan di tengah.
		Bab4Sfx.main(self, Bab4Sfx.THRUSTER_BERAT, -7.0, 0.9 + i * 0.15)
		var kiri := Vector2(70.0, y)
		var kanan := Vector2(270.0, y + (14.0 if i % 2 == 0 else -14.0))
		_haikal.position = kiri
		_felix.position = kanan
		_hadapkan(_haikal, kanan)
		_hadapkan(_felix, kiri)
		var ta := _terbang(_haikal, kanan, 0.5, &"fly", Tween.TRANS_QUART, Tween.EASE_IN_OUT)
		var tb := _terbang(_felix, kiri, 0.5, &"fly", Tween.TRANS_QUART, Tween.EASE_IN_OUT)
		await _tunggu(0.25)
		# Papasan di tengah: bunga api & tebasan bersilang.
		var pt := Vector2(160.0, y + 3.0)
		_tebas(pt + Vector2(-26, 8), pt + Vector2(26, -8), Color(0.7, 0.9, 1.0, 0.95))
		_tebas(pt + Vector2(26, 8), pt + Vector2(-26, -8), Color(0.9, 0.5, 1.0, 0.95))
		_adu(pt, 1.0 + i * 0.25)
		await tb.finished
		if not is_inside_tree():
			return
		# Salah satu kena: bergantian.
		var kena_h := i != 1
		if kena_h:
			_haikal.kilat()
		else:
			_felix.kilat()
		_haikal.pose(&"idle")
		_felix.pose(&"idle")
		_hp(0.88 - 0.07 * (i + 1) * (1.0 if kena_h else 0.4), 0.9 - 0.06 * (i + 1) * (0.5 if kena_h else 1.3), 0.3)
		await _tunggu(0.3)
	# Kembali ke posisi berhadapan.
	var a := create_tween().set_parallel(true)
	a.tween_property(_haikal, "position", Vector2(112.0, 84.0), 0.5).set_trans(Tween.TRANS_QUAD)
	a.tween_property(_felix, "position", Vector2(228.0, 74.0), 0.5).set_trans(Tween.TRANS_QUAD)
	_hadapkan(_haikal, _felix.position)
	_hadapkan(_felix, _haikal.position)
	await a.finished


# ------------------------------------------------------------------ RONDE 2b: pengejaran & tembak-menembak

## Peluru energi kecil dari `dari` ke `ke` (garis pendek yang melesat). Kena = true.
func _tembak(dari: Vector2, ke: Vector2, warna: Color, kena: bool) -> void:
	Bab4Sfx.main_pendek(self, Bab4Sfx.BEAM_TEMBAK, 0.5, -12.0, randf_range(1.2, 1.5))
	var l := Line2D.new()
	l.width = 2.0
	l.default_color = warna
	l.z_index = 6
	l.add_point(Vector2.ZERO)
	l.add_point(Vector2(-9.0, 0.0).rotated((ke - dari).angle()))
	l.position = dari
	_dunia.add_child(l)
	var t := create_tween()
	t.tween_property(l, "position", ke, 0.22)
	await t.finished
	l.queue_free()
	if kena:
		_adu(ke, 0.8)
	else:
		ArenaFx.ring(_dunia, ke, 8.0, warna, 0.25)


## Felix lari memutari kapal, Haikal mengejar sambil menembak; Felix balas menembak
## sambil berkelit. Berakhir dengan Haikal menangkap & menghantamnya.
func _ronde2b_pengejaran() -> void:
	_fokus_lepas(0.4)
	var jalur := [Vector2(238.0, 52.0), Vector2(196.0, 112.0), Vector2(120.0, 62.0), Vector2(262.0, 96.0), Vector2(176.0, 44.0), Vector2(84.0, 108.0), Vector2(246.0, 70.0)]
	_haikal.position = Vector2(100.0, 98.0)
	for i in jalur.size():
		var tujuan: Vector2 = jalur[i]
		Bab4Sfx.main(self, Bab4Sfx.THRUSTER_BERAT, -9.0, 1.0 + i * 0.08)
		# Felix kabur ke titik berikutnya; Haikal membuntuti sedikit tertinggal.
		var tf := _terbang(_felix, tujuan, 0.55, &"fly", Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		await _tunggu(0.12)
		var tha := _terbang(_haikal, tujuan.lerp(_haikal.position, 0.45), 0.55, &"fly", Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		await _tunggu(0.18)
		# Haikal menembak (meleset/kena); sesekali Felix menoleh & menembak balik.
		var kena := i % 2 == 1
		_tembak(_depan(_haikal, 14.0), _felix.position, Color(0.55, 0.85, 1.0), kena)
		if kena:
			_felix.kilat()
			_hp(hp_haikal, hp_felix - 0.04, 0.2)
		if i % 2 == 0:
			await _tunggu(0.15)
			_tembak(_depan(_felix, 14.0), _haikal.position + Vector2(0, -4), Color(0.9, 0.45, 1.0), i == 2)
			if i == 2:
				_haikal.kilat()
				_hp(hp_haikal - 0.04, hp_felix, 0.2)
		await tf.finished
		await tha.finished
		if not is_inside_tree():
			return
	# Haikal menangkap Felix: hantaman tubuh ke tubuh, lalu keduanya saling dorong.
	_fokus(_felix.position, 1.3, 0.4)
	var tt := _terbang(_haikal, _felix.position + Vector2(-22.0, 2.0), 0.22, &"punch", Tween.TRANS_EXPO)
	await tt.finished
	_adu(_felix.position + Vector2(-10.0, 0.0), 1.5)
	_felix.kilat()
	_hp(hp_haikal, hp_felix - 0.06, 0.3)
	_felix.pose(&"punch")
	await _tunggu(0.18)
	_adu(_haikal.position + Vector2(10.0, 0.0), 1.4)
	_haikal.kilat()
	_hp(hp_haikal - 0.04, hp_felix, 0.3)
	await _slowmo(0.45, 0.5)
	_haikal.pose(&"idle")
	_felix.pose(&"idle")
	var r := create_tween().set_parallel(true)
	r.tween_property(_haikal, "position", Vector2(112.0, 84.0), 0.6).set_trans(Tween.TRANS_QUAD)
	r.tween_property(_felix, "position", Vector2(228.0, 74.0), 0.6).set_trans(Tween.TRANS_QUAD)
	_hadapkan(_haikal, Vector2(228.0, 74.0))
	_hadapkan(_felix, Vector2(112.0, 84.0))
	await r.finished
	_fokus_lepas(0.5)
	await _tunggu(0.3)


# ------------------------------------------------------------------ RONDE 2c: adu jarak dekat

## Delapan pertukaran jarak dekat bergantian serang/tangkis. Kamera dekat, kecepatan
## naik tiap pertukaran, dua pertukaran terakhir saling kunci (adu kekuatan).
func _ronde2c_adu_dekat() -> void:
	_fokus(PUSAT + Vector2(6.0, -2.0), 1.3, 0.5)
	var pusat := Vector2(166.0, 80.0)
	for i in 8:
		var h_serang := i % 2 == 0
		var pen: GundamRig = _haikal if h_serang else _felix
		var bel: GundamRig = _felix if h_serang else _haikal
		var cepat := maxf(0.26 - i * 0.02, 0.14)
		# Bertukar sisi supaya tak monoton: serang dari atas / bawah / depan.
		var daftar_sudut: Array[Vector2] = [Vector2(-26, -14), Vector2(26, 12), Vector2(-24, 10), Vector2(26, -12), Vector2(-20, -8), Vector2(24, 8), Vector2(-22, 0), Vector2(22, 0)]
		var sudut: Vector2 = daftar_sudut[i]
		var asal: Vector2 = pusat + sudut * 1.8 * (-1.0 if not h_serang else 1.0)
		pen.position = asal
		bel.position = pusat + Vector2(sudut.x * -0.5, sudut.y * -0.4)
		_hadapkan(pen, bel.position)
		_hadapkan(bel, pen.position)
		Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -8.0, 1.0 + i * 0.07)
		bel.pose(&"guard")
		var t := _terbang(pen, bel.position + sudut * 0.4, cepat, &"kick" if i % 3 == 1 else &"punch", Tween.TRANS_EXPO)
		await t.finished
		if not is_inside_tree():
			return
		var titik := bel.position.lerp(pen.position, 0.5)
		_tebas(titik + Vector2(-14, 10), titik + Vector2(14, -10), Color(1.0, 0.95, 0.8, 0.95))
		if i < 6:
			_adu(titik, 1.0 + i * 0.1)
			# Yang bertahan menahan sebagian: damage kecil, bergantian.
			if i % 3 == 2:
				bel.kilat()
				_hp(hp_haikal - (0.0 if h_serang else 0.03), hp_felix - (0.03 if h_serang else 0.0), 0.2)
			await _tunggu(0.28)
			# Pihak bertahan membalas cepat.
			bel.pose(&"punch")
			Bab4Sfx.main(self, Bab4Sfx.BERADU, -7.0, 1.2)
			ArenaFx.spawn(_dunia, ArenaFx.Kind.SLASH, titik, (pen.position - bel.position).normalized(), 1.0)
		else:
			# Saling kunci: dorong adu kekuatan, getar, percikan terus-menerus.
			Bab4Sfx.main(self, Bab4Sfx.MECHA_HANTAM, -2.0, 0.8)
			_adu(titik, 1.5)
			var kunci := Bab4Sfx.ulang(self, Bab4Sfx.BEAM_ADU, -11.0)
			for k in 9:
				pen.position += Vector2(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8))
				bel.position += Vector2(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8))
				Bab4Fx.pecahan(self, _dunia, titik, 3, Color(1.0, 0.9, 0.6), 70.0, 9)
				Bab4Fx.goyang(self, _cam, 2.0, 0.1)
				await _tunggu(0.09)
			Bab1Fx.redam(self, kunci, 0.2)
			_hp(hp_haikal - 0.03, hp_felix - 0.03, 0.2)
			var pisah := create_tween().set_parallel(true)
			pisah.tween_property(pen, "position", pen.position + sudut.normalized() * 28.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			pisah.tween_property(bel, "position", bel.position - sudut.normalized() * 28.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await pisah.finished
		pen.pose(&"idle")
		bel.pose(&"idle")
		await _tunggu(0.12)
	var kembali := create_tween().set_parallel(true)
	kembali.tween_property(_haikal, "position", Vector2(112.0, 84.0), 0.5).set_trans(Tween.TRANS_QUAD)
	kembali.tween_property(_felix, "position", Vector2(228.0, 74.0), 0.5).set_trans(Tween.TRANS_QUAD)
	_hadapkan(_haikal, Vector2(228.0, 74.0))
	_hadapkan(_felix, Vector2(112.0, 84.0))
	await kembali.finished
	_fokus_lepas(0.5)
	await _tunggu(0.3)


# ------------------------------------------------------------------ RONDE 3: adu sinar

func _buat_sinar(warna: Color) -> Dictionary:
	var luar := Line2D.new()
	luar.default_color = Color(warna.r, warna.g, warna.b, 0.55)
	luar.z_index = 5
	luar.add_point(Vector2.ZERO)
	luar.add_point(Vector2.ZERO)
	var dalam := Line2D.new()
	dalam.default_color = Color(1, 1, 1, 0.95)
	dalam.z_index = 6
	dalam.add_point(Vector2.ZERO)
	dalam.add_point(Vector2.ZERO)
	_dunia.add_child(luar)
	_dunia.add_child(dalam)
	return {"luar": luar, "dalam": dalam}


func _atur_sinar(s: Dictionary, a: Vector2, b: Vector2, lebar: float) -> void:
	for k in ["luar", "dalam"]:
		var l: Line2D = s[k]
		l.set_point_position(0, a)
		l.set_point_position(1, b)
		l.width = lebar * (1.0 if k == "luar" else 0.35)


func _ronde3_adu_sinar() -> void:
	_fokus(PUSAT + Vector2(0, -4), 1.2, 0.8)
	_haikal.pose(&"power")
	_felix.pose(&"power")
	Bab4Sfx.main(self, Bab4Sfx.MERIAM_ISI, -4.0)
	# Dua Gundam mengisi energi.
	var ih := Bab4Fx.kilau(_dunia, _depan(_haikal, 20.0), 10.0, Color(0.5, 0.85, 1.0, 0.95), 7)
	var iff := Bab4Fx.kilau(_dunia, _depan(_felix, 20.0), 10.0, Color(0.9, 0.4, 1.0, 0.95), 7)
	var ti := create_tween().set_parallel(true)
	ti.tween_property(ih, "scale", ih.scale * 2.6, 0.9).set_trans(Tween.TRANS_QUAD)
	ti.tween_property(iff, "scale", iff.scale * 2.6, 0.9).set_trans(Tween.TRANS_QUAD)
	await ti.finished
	if not is_inside_tree():
		return
	ih.queue_free()
	iff.queue_free()
	# Sinar saling bertabrakan.
	Bab4Sfx.main_pendek(self, Bab4Sfx.BEAM_TEMBAK, 1.6, -2.0)
	var adu := Bab4Sfx.ulang(self, Bab4Sfx.BEAM_ADU, -7.0)
	var sh := _buat_sinar(Color(0.45, 0.8, 1.0))
	var sf := _buat_sinar(Color(0.85, 0.35, 1.0))
	var titik := Bab4Fx.kilau(_dunia, PUSAT, 26.0, Color(1.0, 0.95, 0.9, 0.95), 8)
	var a := _depan(_haikal, 22.0)
	var b := _depan(_felix, 22.0)
	# Titik temu bergeser: Felix menekan, Haikal menahan, lalu seimbang & meledak.
	var posisi := [0.5]
	var lebar := [3.0]
	var terus := [true]
	var perbarui := func() -> void:
		var m: Vector2 = a.lerp(b, posisi[0])
		_atur_sinar(sh, a, m, lebar[0])
		_atur_sinar(sf, b, m, lebar[0])
		titik.position = m
	perbarui.call()
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		posisi[0] = v
		lebar[0] = 3.0 + (1.0 - absf(v - 0.5) * 2.0) * 2.0
		perbarui.call(), 0.5, 0.28, 0.9)
	tw.tween_method(func(v: float) -> void:
		posisi[0] = v
		lebar[0] = 4.0
		perbarui.call(), 0.28, 0.7, 1.1)
	tw.tween_method(func(v: float) -> void:
		posisi[0] = v
		lebar[0] = 5.5
		perbarui.call(), 0.7, 0.5, 0.6)
	# Selama adu: percikan, kamera bergetar, titik temu berdenyut.
	var siklus := 0.0
	var pecah := Bab4Fx.pecahan
	while tw.is_running() and is_inside_tree():
		titik.scale = Vector2.ONE * (26.0 / 128.0) * (1.0 + 0.35 * sin(siklus * 28.0))
		siklus += get_process_delta_time()
		if int(siklus * 12.0) != int((siklus - get_process_delta_time()) * 12.0):
			pecah.call(self, _dunia, titik.position, 4, Color(1.0, 0.9, 0.6), 90.0, 9)
			Bab4Fx.goyang(self, _cam, 2.5, 0.12)
		await get_tree().process_frame
	if not is_inside_tree():
		return
	# Ledakan: sinar meledak, keduanya terpental.
	Bab4Sfx.main(self, Bab4Sfx.LEDAKAN_EPIK, -2.0)
	Bab1Fx.redam(self, adu, 0.4)
	var pusat: Vector2 = titik.position
	Bab4Fx.ledakan(self, _dunia, pusat, 1.6)
	Bab4Fx.kedip(self, _kilat, 0.9, 0.02, 0.5)
	Bab4Fx.goyang(self, _cam, 9.0, 0.7)
	for s in [sh, sf]:
		(s["luar"] as Line2D).queue_free()
		(s["dalam"] as Line2D).queue_free()
	titik.queue_free()
	_hp(0.74, 0.7, 0.3)
	var m := create_tween().set_parallel(true)
	m.tween_property(_haikal, "position", Vector2(88.0, 96.0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	m.tween_property(_felix, "position", Vector2(250.0, 60.0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	m.tween_property(_haikal, "rotation", -0.3, 0.5)
	m.tween_property(_felix, "rotation", 0.3, 0.5)
	await _slowmo(0.4, 0.5)
	await m.finished
	var r := create_tween().set_parallel(true)
	r.tween_property(_haikal, "rotation", 0.0, 0.4)
	r.tween_property(_felix, "rotation", 0.0, 0.4)
	_haikal.pose(&"idle")
	_felix.pose(&"idle")
	_fokus_lepas(0.6)
	await _tunggu(0.5)


# ------------------------------------------------------------------ RONDE 4: tangan copot

func _ronde4_tangan_copot() -> void:
	# Musik berganti ke klimaks tragis.
	_musik = await Bab4Bgm.ganti(self, _musik, Bab4Bgm.DUEL_KLIMAKS, -8.0, 0.9)
	if not is_inside_tree():
		return
	# Haikal menyerang duluan, lelah; Felix memakai kesempatan.
	_hadapkan(_haikal, _felix.position)
	var t := _terbang(_haikal, Vector2(190.0, 78.0), 0.4, &"fly", Tween.TRANS_QUAD)
	await t.finished
	_haikal.pose(&"punch")
	# Felix mengelak ke atas lalu mengisi tebasan energi.
	_hadapkan(_felix, _haikal.position)
	Bab4Sfx.main(self, Bab4Sfx.RISER, -8.0)
	Bab4Sfx.main(self, Bab4Sfx.MERIAM_ISI, -8.0, 1.25)
	var e := _terbang(_felix, Vector2(214.0, 44.0), 0.3, &"fly")
	await e.finished
	_felix.pose(&"power")
	var isi := Bab4Fx.kilau(_dunia, _depan(_felix, 20.0), 12.0, Color(0.9, 0.4, 1.0, 0.95), 7)
	var ti := create_tween()
	ti.tween_property(isi, "scale", isi.scale * 2.4, 0.6)
	_fokus(_haikal.position.lerp(_felix.position, 0.5), 1.35, 0.6)
	await ti.finished
	if not is_inside_tree():
		return
	isi.queue_free()

	# Felix menyambar ke bawah menyabet bahu Haikal.
	Bab4Sfx.main_pendek(self, Bab4Sfx.TEBASAN, 1.0, -1.0)
	var dari := _felix.position
	var ke := _haikal.position + Vector2(18.0, -8.0)
	_felix.hadap(false)
	var s := _terbang(_felix, ke, 0.16, &"power", Tween.TRANS_EXPO)
	_tebas(dari, ke + Vector2(-16, 14), Color(1.0, 0.6, 1.0, 1.0), 4.0)
	await s.finished
	if not is_inside_tree():
		return
	# TANGAN COPOT.
	Bab4Sfx.main_pendek(self, Bab4Sfx.DENTUM, 1.6, -3.0)
	Bab4Sfx.main_pendek(self, Bab4Sfx.LOGAM_PATAH, 1.4, -1.0)
	Bab4Sfx.main(self, Bab4Sfx.LENGAN_LEDAK, -2.0)
	_haikal.pose(&"punch")
	var titik := _haikal.putus(GundamRig.TANGAN, _dunia)
	waktu_tangan = _detik()
	Bab4Fx.ledakan(self, _dunia, titik, 1.0)
	Bab4Fx.kedip(self, _kilat, 0.6, 0.02, 0.4, Color(1, 0.85, 0.7))
	ArenaFx.number(_dunia, _haikal.position + Vector2(0, -22), "TANGAN HANCUR", Color(1.0, 0.5, 0.35), true)
	_hp(0.5, 0.66, 0.25)
	Bab4Fx.goyang(self, _cam, 9.0, 0.7)
	_slowmo(0.3, 0.55)
	var d := create_tween().set_parallel(true)
	d.tween_property(_haikal, "position", Vector2(98.0, 94.0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	d.tween_property(_haikal, "rotation", -0.4, 0.4)
	d.tween_property(_felix, "position", Vector2(206.0, 62.0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await d.finished
	if not is_inside_tree():
		return
	create_tween().tween_property(_haikal, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_felix.pose(&"idle")
	_fokus_lepas(0.8)
	await _tunggu(0.5)


# ------------------------------------------------------------------ RONDE 5: kaki copot

func _ronde5_kaki_copot() -> void:
	# Haikal melawan dengan satu tangan: dua pukulan balasan yang kena.
	for i in 2:
		_hadapkan(_haikal, _felix.position)
		Bab4Sfx.main(self, Bab4Sfx.THRUSTER, -5.0, 1.0 + i * 0.1)
		var tujuan := Vector2(182.0 + i * 8.0, 70.0 + i * 10.0)
		var t := _terbang(_haikal, tujuan, 0.3, &"punch", Tween.TRANS_EXPO)
		_felix.position = _felix.position.move_toward(tujuan + Vector2(34.0, 0.0), 40.0)
		_hadapkan(_felix, tujuan)
		await t.finished
		_haikal.pose(&"punch")
		_adu(_depan(_haikal, 22.0), 1.3)
		_felix.kilat()
		_hp(hp_haikal, hp_felix - 0.07, 0.25)
		var m := create_tween()
		m.tween_property(_felix, "position", _felix.position + Vector2(30.0, -12.0 + i * 24.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await _tunggu(0.35)
		if not is_inside_tree():
			return
	# Felix berbalik, membalas dengan sapuan tendangan ke kaki Haikal.
	Bab4Sfx.main(self, Bab4Sfx.RISER, -9.0, 1.2)
	_fokus(_haikal.position + Vector2(24, 4), 1.4, 0.5)
	_hadapkan(_felix, _haikal.position)
	var geser := _terbang(_felix, Vector2(_haikal.position.x + 30.0, _haikal.position.y + 8.0), 0.25, &"kick", Tween.TRANS_EXPO)
	await geser.finished
	if not is_inside_tree():
		return
	_haikal.pose(&"punch")
	Bab4Sfx.main_pendek(self, Bab4Sfx.TEBASAN, 1.0, -1.0, 0.85)
	_tebas(_felix.position + Vector2(8, 14), _haikal.position + Vector2(-20, 20), Color(1.0, 0.55, 1.0, 1.0), 4.0)
	await _tunggu(0.12)
	# KAKI COPOT.
	Bab4Sfx.main_pendek(self, Bab4Sfx.DENTUM, 1.8, -3.0, 0.8)
	Bab4Sfx.main_pendek(self, Bab4Sfx.LOGAM_PATAH, 1.4, -1.0, 0.85)
	var titik := _haikal.putus(GundamRig.KAKI, _dunia)
	waktu_kaki = _detik()
	Bab4Fx.ledakan(self, _dunia, titik, 1.1)
	Bab4Fx.kedip(self, _kilat, 0.7, 0.02, 0.5, Color(1, 0.8, 0.6))
	ArenaFx.number(_dunia, _haikal.position + Vector2(0, -22), "KAKI HANCUR", Color(1.0, 0.5, 0.35), true)
	_hp(0.22, hp_felix, 0.3)
	Bab4Fx.goyang(self, _cam, 11.0, 0.9)
	_slowmo(0.28, 0.6)
	# Haikal berputar lunglai.
	var jatuh := create_tween().set_parallel(true)
	jatuh.tween_property(_haikal, "position", Vector2(96.0, 102.0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jatuh.tween_property(_haikal, "rotation", 0.7, 0.9)
	await jatuh.finished
	if not is_inside_tree():
		return
	create_tween().tween_property(_haikal, "rotation", 0.1, 0.6).set_trans(Tween.TRANS_SINE)
	_fokus_lepas(0.8)
	await _tunggu(0.4)


# ------------------------------------------------------------------ RONDE 6: Amora & supernova

func _bangun_amora() -> void:
	_amora = Sprite2D.new()
	_amora.texture = TEX_AMORA
	_amora.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_amora.offset = Vector2(1024.0, 1024.0) - PIVOT_AMORA
	_amora.scale = Vector2.ONE * SKALA_AMORA
	_amora.position = Vector2(240.0, 42.0)
	_amora.z_index = 9
	_amora.modulate = Color(1.0, 0.95, 0.9, 0.0)
	_dunia.add_child(_amora)


func _ronde6_amora() -> void:
	# Felix membidik kapsul benih; Haikal menghalangi dengan tubuhnya.
	_hud.atur(hp_haikal, hp_felix)
	_hadapkan(_felix, POS_KAPSUL)
	var t := _terbang(_felix, Vector2(150.0, 100.0), 0.5, &"fly")
	await t.finished
	if not is_inside_tree():
		return
	_felix.hadap(false)
	_felix.pose(&"power")
	Bab4Sfx.main(self, Bab4Sfx.MERIAM_ISI, -4.0)
	var isi := Bab4Fx.kilau(_dunia, _depan(_felix, 20.0), 12.0, Color(0.9, 0.4, 1.0, 0.95), 7)
	create_tween().tween_property(isi, "scale", isi.scale * 2.6, 0.9)
	# Kapsul berkedip merah bahaya.
	var warn := create_tween().set_loops(5)
	warn.tween_property(_kapsul, "modulate", Color(1.0, 0.3, 0.3, 1.0), 0.08)
	warn.tween_property(_kapsul, "modulate", Color(0.4, 1.0, 0.55, 0.9), 0.08)
	# Haikal memacu pendorong, menyeret badannya ke depan sinar.
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER_BERAT, -4.0, 0.8)
	_haikal.hadap(false)
	var ha := _terbang(_haikal, Vector2(118.0, 100.0), 0.8, &"punch", Tween.TRANS_CUBIC)
	_fokus(Vector2(130.0, 96.0), 1.25, 0.9)
	await ha.finished
	if not is_inside_tree():
		return
	# Sinar Felix menghantam Haikal yang menghadang.
	Bab4Sfx.main_pendek(self, Bab4Sfx.BEAM_TEMBAK, 1.4, -2.0)
	var s := _buat_sinar(Color(0.85, 0.35, 1.0))
	isi.queue_free()
	_atur_sinar(s, _depan(_felix, 20.0), _haikal.position + Vector2(10.0, -8.0), 6.0)
	_adu(_haikal.position, 1.6)
	_haikal.kilat()
	_hp(0.1, hp_felix, 0.4)
	await _tunggu(0.6)
	for k in ["luar", "dalam"]:
		(s[k] as Line2D).queue_free()
	if not is_inside_tree():
		return

	# --- AMORA tiba. Dunia meredup, riser naik.
	Bab1Fx.redam(self, _musik, 1.2)
	Bab4Sfx.main(self, Bab4Sfx.WARP_MASUK, -2.0)
	Bab4Sfx.main(self, Bab4Sfx.RISER, -4.0)
	_bangun_amora()
	amora_muncul = true
	_label_hilang(_haikal)
	_label_hilang(_felix)
	var dim := create_tween().set_parallel(true)
	dim.tween_property(_redup, "color", Color(0.35, 0.33, 0.45), 1.2)
	dim.tween_property(_amora, "modulate:a", 1.0, 1.4)
	dim.tween_property(_amora, "scale", Vector2.ONE * SKALA_AMORA * 1.7, 2.2).set_trans(Tween.TRANS_QUAD)
	_fokus(Vector2(190.0, 70.0), 1.1, 1.4)
	# Felix gentar & mundur.
	_hadapkan(_felix, _amora.position)
	_felix.pose(&"idle")
	var mundur := create_tween()
	mundur.tween_property(_felix, "position", Vector2(192.0, 104.0), 1.2).set_trans(Tween.TRANS_QUAD)
	await _tunggu(0.8)
	if not is_inside_tree():
		return
	await _dialog.play([
		Bab4Chars.gundam(ShipChars.FELIX, "Yang Mulia Amora...!"),
	])
	if not is_inside_tree():
		return

	# --- SUPERNOVA: Amora mengangkat tangan, cahaya terkumpul, pilar menjatuhi Haikal.
	await _supernova()


func _supernova() -> void:
	var sasaran := _haikal.position
	Bab4Sfx.main_pendek(self, Bab4Sfx.SUPERNOVA_ISI, 4.2, -1.0, 1.0, 0.0, 0.6)
	# Cahaya terkumpul di atas Amora, membesar.
	var bola := Bab4Fx.kilau(_dunia, _amora.position + Vector2(-6.0, -34.0), 14.0, Color(1.0, 0.95, 0.8, 0.0), 12)
	var tc := create_tween().set_parallel(true)
	tc.tween_property(bola, "modulate:a", 1.0, 0.5)
	tc.tween_property(bola, "scale", bola.scale * 6.0, 2.2).set_trans(Tween.TRANS_QUAD)
	# Bidikan: cincin menyempit di sekitar Haikal.
	var bidik := Node2D.new()
	bidik.position = sasaran
	bidik.z_index = 11
	_dunia.add_child(bidik)
	var radius := [40.0]
	bidik.draw.connect(func() -> void:
		bidik.draw_arc(Vector2.ZERO, radius[0], 0.0, TAU, 40, Color(1.0, 0.5, 0.4, 0.95), 1.5, true)
		bidik.draw_arc(Vector2.ZERO, radius[0] * 0.5, 0.0, TAU, 32, Color(1.0, 0.8, 0.6, 0.8), 1.0, true))
	var tb := create_tween()
	tb.tween_method(func(v: float) -> void:
		radius[0] = v
		bidik.queue_redraw(), 40.0, 8.0, 2.0)
	Bab4Fx.goyang(self, _cam, 2.5, 2.2)
	await _tunggu(2.0)
	if not is_inside_tree():
		return

	# Pilar jatuh.
	Bab4Sfx.main_pendek(self, Bab4Sfx.SUPERNOVA_LEDAK, 4.5, 0.0, 1.0, 0.0, 1.2)
	var pilar := ColorRect.new()
	pilar.color = Color(1.0, 0.97, 0.9, 0.95)
	pilar.size = Vector2(8.0, 260.0)
	pilar.position = Vector2(sasaran.x - 4.0, sasaran.y - 260.0)
	pilar.z_index = 14
	_dunia.add_child(pilar)
	var tp := create_tween().set_parallel(true)
	tp.tween_property(pilar, "size:x", 90.0, 0.35).set_trans(Tween.TRANS_EXPO)
	tp.tween_property(pilar, "position:x", sasaran.x - 45.0, 0.35).set_trans(Tween.TRANS_EXPO)
	# Putih menelan layar.
	var putih := Bab4Fx.kilau(_dunia, sasaran, 40.0, Color(1, 1, 1, 1.0), 15)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(putih, "scale", Vector2.ONE * 9.0, 0.7).set_trans(Tween.TRANS_EXPO)
	Bab4Fx.kedip(self, _kilat, 1.0, 0.12, 1.4)
	Bab4Fx.goyang(self, _cam, 16.0, 1.6)
	bola.queue_free()
	bidik.queue_free()
	await _tunggu(0.5)
	if not is_inside_tree():
		return
	# Di balik putih: Haikal menjadi bangkai gelap yang berasap; Amora lenyap.
	_haikal.padamkan(0.2)
	_haikal.pose(&"punch")
	_haikal.rotation = 0.8
	_haikal.position = sasaran + Vector2(-4.0, 6.0)
	_amora.modulate.a = 0.0
	_redup.color = Color.WHITE
	pilar.queue_free()
	_hp(0.0, hp_felix, 0.3)
	Bab4Fx.pecahan(self, _dunia, sasaran, 30, Color(1.0, 0.9, 0.7), 180.0, 16)
	await _tunggu(1.2)
	putih.queue_free()
	if not is_inside_tree():
		return
	_fokus_lepas(1.0)
	await _tunggu(0.6)

	# --- Felix KABUR.
	felix_kabur = true
	_hadapkan(_felix, Vector2(340.0, -20.0))
	Bab4Sfx.main(self, Bab4Sfx.THRUSTER_BERAT, -2.0, 1.2)
	var kabur := _terbang(_felix, Vector2(360.0, -30.0), 1.2, &"fly", Tween.TRANS_EXPO, Tween.EASE_IN)
	await kabur.finished
	_felix.visible = false
	# Bangkai Haikal hanyut pelan.
	var hanyut := create_tween().set_parallel(true)
	hanyut.tween_property(_haikal, "position", _haikal.position + Vector2(-18.0, 10.0), 5.0).set_trans(Tween.TRANS_SINE)
	hanyut.tween_property(_haikal, "rotation", 1.1, 5.0)
	Bab4Sfx.potong(self, Bab4Sfx.RADIO, 0.8, -14.0)
	await _tunggu(1.6)


func _tunggu(detik: float) -> void:
	await get_tree().create_timer(detik).timeout
