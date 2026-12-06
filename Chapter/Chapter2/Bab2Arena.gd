class_name Bab2Arena
extends BattleArena
## Arena pertarungan versi CERITA Bab 2.
##
## Isinya sama persis dengan Bab1Arena (tombol Z/X khas naskah, kotak dialog di
## atas arena, UI pertarungan gaya arena bos) — tapi dibuat terpisah supaya
## `Chapter/Chapter1/` tidak perlu disentuh sama sekali saat angka atau rasa
## Bab 2 diubah. `battle-new/` juga tidak diubah: ini turunan `BattleArena`.
##
## Turunan mengisi `waves` di `_siapkan()` dan melanjutkan cerita di `_selesai()`.

const DIALOG_SCENE := preload("res://ui/DialogueBox.tscn")

## Tombol tambahan khas naskah (Z menyerang, X menghindar), dipasang sementara
## ke InputMap lalu dicabut lagi, jadi pengaturan tombol pemain tidak tersentuh.
const TOMBOL_CERITA := {
	ArenaInput.ATTACK: [KEY_Z],
	ArenaInput.DASH: [KEY_X],
}

var _dialog: DialogueBox
var _event_cerita: Array = []
## Diisi turunan di _siapkan(): kalau tidak kosong, tampil layar PERSIAPAN dulu.
var persiapan_judul := ""
var persiapan_sub := ""
var sedang_persiapan := false
var _hud_baru: ArenaHudBaru
var _sedang_bicara := false


func _ready() -> void:
	_siapkan()
	super()
	_pasang_tombol_cerita()
	_hud_baru = ArenaHudBaru.new()
	_hud_baru.arena = self
	_hud_baru.endless = _panel_gelombang_endless()
	_ui.add_child(_hud_baru)
	GameFont.pasang(_hud)
	GameFont.pasang(_controls)
	# Baby Mode: HP Bara ditebalkan (damage diurus _hurt_player di bawah).
	BabyMode.terapkan_hp(_player)
	if persiapan_judul != "":
		_persiapan.call_deferred()
	var hasil: Dictionary = await battle_finished
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	await _selesai(hasil)


func _exit_tree() -> void:
	_lepas_tombol_cerita()
	super()


# ------------------------------------------------------------------ persiapan

func _persiapan() -> void:
	if _over or not is_inside_tree():
		return
	sedang_persiapan = true
	var jeda := paused
	paused = true
	await PersiapanPerang.tampilkan(self, persiapan_judul, persiapan_sub)
	sedang_persiapan = false
	if _over or not is_inside_tree():
		return
	paused = jeda


# ------------------------------------------------------------------ kesulitan & input

## Baby Mode: damage yang masuk ke Bara dikurangi (lihat GameState).
func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	super(GameState.player_damage(damage), dir, knockback, pierce)


## Normal: mati = ulang gelombang itu. Baby: bangkit di tempat (BattleArena._revive).
func _on_player_died(actor: ArenaActor) -> void:
	if BabyMode.ulang_gelombang(self):
		return
	super(actor)


## Story Mode tidak punya "R untuk main lagi".
func _restart() -> void:
	pass


# ------------------------------------------------------------------ diisi turunan

## Dipanggil sebelum arena membaca `waves`. Isi `waves` di sini.
func _siapkan() -> void:
	pass


## Dipanggil setelah pertarungan selesai (menang atau kalah).
func _selesai(_hasil: Dictionary) -> void:
	pass


## true = panel gelombang menulis "Gelombang 7" tanpa total (pertarungan yang
## gelombangnya disambung terus).
func _panel_gelombang_endless() -> bool:
	return false


# ------------------------------------------------------------------ dialog di atas arena

## Mainkan beberapa baris dialog di atas arena; dunia dibekukan supaya pemain
## benar-benar membaca. Dua baris yang datang hampir bersamaan diantrekan.
func _bicara(baris: Array) -> void:
	if baris.is_empty():
		return
	while _sedang_bicara:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_sedang_bicara = true
	var jeda_sebelumnya := paused
	paused = true
	if _dialog == null or not is_instance_valid(_dialog):
		_dialog = DIALOG_SCENE.instantiate()
		_dialog.layer = 30
		add_child(_dialog)
		GameFont.pasang_dialog(_dialog)
	await _dialog.play(baris)
	_sedang_bicara = false
	if not is_inside_tree():
		return
	paused = jeda_sebelumnya


## Kotak dialog radio (tanpa potret): suara dari kapal, Bara di dalam WAHANA.
func _radio(siapa: StringName, teks: String) -> Dictionary:
	var d := ShipChars.line(siapa, teks)
	d["portrait"] = null
	d["name"] = "%s (radio)" % ShipChars.nama(siapa)
	return d


# ------------------------------------------------------------------ layar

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


func _gelap(lama := 0.8) -> void:
	var tirai := _tirai(Color(0, 0, 0, 0))
	var t := create_tween()
	t.tween_property(tirai, "color:a", 1.0, lama)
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
