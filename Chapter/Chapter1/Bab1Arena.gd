class_name Bab1Arena
extends BattleArena
## Arena pertarungan versi CERITA Bab 1.
##
## `battle-new/` tidak diubah sama sekali: ini turunan `BattleArena` yang
## menambah tiga hal yang hanya dibutuhkan cerita —
##   1. tombol tambahan ala naskah (Z menyerang, X menghindar) yang dipasang
##      sementara ke InputMap dan dilepas lagi saat keluar, jadi pengaturan
##      tombol pemain di `user://battle_new_controls.cfg` tidak tersentuh;
##   2. kotak dialog di atas arena, untuk satu-dua baris di tengah pertarungan;
##   3. layar kedip & gelap untuk pindah babak.
##
## Turunan mengisi `waves` di `_siapkan()` (dipanggil sebelum arena menyiapkan
## gelombang) dan melanjutkan cerita di `_selesai(hasil)`.

const DIALOG_SCENE := preload("res://ui/DialogueBox.tscn")

## Tombol tambahan khusus cerita: naskah memakai Z untuk menyerang. Dipasang
## sebagai event TAMBAHAN di InputMap (bukan mengganti binding pemain), lalu
## dicabut lagi di _exit_tree.
const TOMBOL_CERITA := {
	ArenaInput.ATTACK: [KEY_Z],
	ArenaInput.DASH: [KEY_X],
}

var _dialog: DialogueBox
var _event_cerita: Array = []
## UI pertarungan gaya arena bos (tabung HP/mana, potret Bara, slot berbingkai).
var _hud_baru: ArenaHudBaru
## true selama satu `_bicara` masih berjalan. Dua baris cerita bisa datang
## hampir bersamaan (mis. Bara tumbang persis saat meriam Reyhan menyapa), dan
## memanggil DialogueBox.play() dua kali sekaligus membuat `await` yang pertama
## tidak pernah selesai — jadi yang kedua menunggu antrean, tidak menyela.
var _sedang_bicara := false


func _ready() -> void:
	_siapkan()
	super()
	_pasang_tombol_cerita()
	# UI pertarungan: tampilan arena bos dipakai di semua pertarungan Bab 1.
	# HUD lama (_hud) tetap hidup — arena menulis banner/petunjuk/kilau slot ke
	# sana — tapi disembunyikan, dan HUD ini yang menggambar datanya.
	_hud_baru = ArenaHudBaru.new()
	_hud_baru.arena = self
	_ui.add_child(_hud_baru)
	# Poppins untuk teks HUD & panel kontrol (battle-new/ tidak diubah).
	Bab1Font.pasang(_hud)
	Bab1Font.pasang(_controls)
	var hasil: Dictionary = await battle_finished
	# Biarkan layar hasil terbaca sebentak sebelum pindah babak.
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	await _selesai(hasil)


func _exit_tree() -> void:
	_lepas_tombol_cerita()
	super()


# ------------------------------------------------------------------ diisi turunan

## Dipanggil sebelum arena membaca `waves`. Isi `waves` di sini.
func _siapkan() -> void:
	pass


## Dipanggil setelah pertarungan selesai (menang atau kalah).
func _selesai(_hasil: Dictionary) -> void:
	pass


# ------------------------------------------------------------------ dialog di atas arena

## Mainkan beberapa baris dialog di atas arena, dunia dibekukan dulu supaya
## pemain benar-benar membaca. Arena memakai `paused`, bukan Engine.time_scale,
## jadi kotak dialog tetap bisa diketik dan ditekan.
func _bicara(baris: Array) -> void:
	if baris.is_empty():
		return
	# Antre di belakang dialog yang masih berjalan.
	while _sedang_bicara:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_sedang_bicara = true
	var jeda_sebelumnya := paused
	paused = true
	if _dialog == null or not is_instance_valid(_dialog):
		_dialog = DIALOG_SCENE.instantiate()
		# Di atas HUD arena, supaya tidak ketutup bar HP / banner.
		_dialog.layer = 30
		add_child(_dialog)
		Bab1Font.pasang_dialog(_dialog)
	await _dialog.play(baris)
	_sedang_bicara = false
	if not is_inside_tree():
		return
	paused = jeda_sebelumnya


# ------------------------------------------------------------------ layar

## Layar penuh satu warna, di atas segalanya. Bebaskan node-nya untuk menghapus.
func _tirai(warna: Color) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = warna
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	return rect


## Kedipan layar seperti kesadaran yang timbul-tenggelam: beberapa kejapan
## putih-hitam yang makin rapat, lalu gelap total. Dipakai menutup mimpi.
func _kedip_lalu_gelap() -> void:
	var tirai := _tirai(Color(1, 1, 1, 0))
	for i in 4:
		var naik := 0.07 - i * 0.012
		tirai.color = Color(1, 1, 1, 0)
		await _tween_warna(tirai, Color(1, 1, 1, 0.9), naik)
		await _tween_warna(tirai, Color(0.02, 0.02, 0.04, 0.75), naik * 1.6)
		await get_tree().create_timer(0.08).timeout
		if not is_inside_tree():
			return
	await _tween_warna(tirai, Color(0, 0, 0, 1), 0.5)


func _tween_warna(rect: ColorRect, ke: Color, lama: float) -> void:
	var t := create_tween()
	t.tween_property(rect, "color", ke, lama)
	await t.finished


# ------------------------------------------------------------------ tombol cerita

func _pasang_tombol_cerita() -> void:
	for action: StringName in TOMBOL_CERITA:
		if not InputMap.has_action(action):
			continue
		for kode: int in TOMBOL_CERITA[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = kode
			if InputMap.action_has_event(action, ev):
				continue
			InputMap.action_add_event(action, ev)
			_event_cerita.append({"action": action, "event": ev})


func _lepas_tombol_cerita() -> void:
	for d: Dictionary in _event_cerita:
		var action: StringName = d["action"]
		if InputMap.has_action(action):
			InputMap.action_erase_event(action, d["event"])
	_event_cerita.clear()
