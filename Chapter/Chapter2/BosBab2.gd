extends BossArena
## BABAK 5 BAB 2 — BOS PERTAMA di area team 1 & 5.
##
## Memakai bos yang sudah jadi apa adanya: `bos1-fase1/` (Si Ramah) lalu
## `bos1-fase2/` (Anti-Spiral). Kedua folder itu TIDAK diubah — ini turunan
## `BossArena` yang menambah adegan cerita di awal, di tengah (transisi fase),
## dan di akhir.
##
## Jalannya (naskah):
##   1. POV BARA. Arena sepi, hanya potongan balok berwarna berserakan (sisa
##      team 1 & 5). Bara: "Captain, objek telah ditemukan, menunggu perintah."
##      Haikal: "Felix dan Reyhan akan segera menuju lokasi, jangan mengambil
##      tindakan sendirian."
##   2. Balok-balok berkumpul -> bos BANGKIT dan langsung menyerang Bara; Bara
##      menghindar (dash otomatis).
##   3. Bara: "Captain, objek menyerang saya." Haikal: "Kembali! Kapal kita
##      segera menyusul." Bara: "Tenang saja capt, ini lawan yang mudah
##      bagiku." Haikal: "BARA! Segera kembali, ini perintah." -> Bara malah
##      bertarung (fase 1).
##   4. Fase 1 kalah -> LEDAKAN dari bos; kapal Reyhan datang melindungi Bara
##      sehingga Bara tidak terkena dampaknya -> fase 2.
##   5. Fase 2 kalah -> PENUTUP (dialog di luar angkasa).
##
## Story mode: HP Bara habis tidak game over (Haikal menolong, seperti Bab 1).

const MUSIK := preload("res://asset/Backsound/06_battle_in_space_loop.ogg")
const MUSIK_SEPI := preload("res://asset/Backsound/02_stillness_of_space.ogg")
const TEX_KAPAL := preload("res://asset/pesawat/PesawatSampingAlpha.png")
const DIALOG_SCENE := preload("res://ui/DialogueBox.tscn")

## Tombol cerita Z/X (sama dengan arena Bab 1 & 2).
const TOMBOL_CERITA := {
	ArenaInput.ATTACK: [KEY_Z],
	ArenaInput.DASH: [KEY_X],
}

## HP setelah ditolong Haikal + lama perisainya.
const BANGKIT_HP := 0.85
const BANGKIT_PERISAI := 3.0

## Lebar kapal Reyhan di layar dunia (px) saat datang melindungi Bara.
const LEBAR_KAPAL := 150.0

var _dialog: DialogueBox
var _event_cerita: Array = []
var _sedang_bicara := false
var _musik: AudioStreamPlayer
## Balok-balok sisa yang berserakan sebelum bos bangkit (hanya hiasan).
var _serpihan: Array[Node2D] = []
var _kapal: Node2D
var _sudah_transisi := false


func _ready() -> void:
	GameState.story_mode = true
	_musik = Bab1Fx.putar(self, MUSIK_SEPI, -10.0, true)
	_pasang_tombol_cerita()
	# BossArena._ready memasang Bara, HUD, lalu memanggil _spawn_boss() —
	# di sini _spawn_boss DITUNDA sampai adegan pembuka selesai.
	await super()
	BabyMode.terapkan_hp(_player)


func _exit_tree() -> void:
	_lepas_tombol_cerita()
	super()


## Baby Mode: damage yang masuk ke Bara dikurangi.
func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	super(GameState.player_damage(damage), dir, knockback, pierce)


## Story Mode tidak punya "R untuk main lagi".
func _restart() -> void:
	pass


# ------------------------------------------------------------------ pembuka

## Dipanggil BossArena._ready. Bos belum dimunculkan: adegan pembuka dulu.
func _spawn_boss() -> void:
	_tebar_serpihan()
	_pembuka.call_deferred()


func _pembuka() -> void:
	# Selama adegan, dunia beku dan bos belum ada.
	state = State.INTRO
	paused = true
	_hud.show_banner("", 0.0)
	_hud.show_hint("")
	await _wait_nyata(0.6)
	Bab1Fx.teks_tengah(self, "— POV BARA —", Color(0.6, 0.8, 1.0), 9, Vector2(0.5, 0.16), 1.4)
	await _wait_nyata(1.0)

	await _bicara([
		ShipChars.line(ShipChars.BARA, "Balok berwarna... ini yang dibilang pusat?", {"thought": true}),
		_radio_bara("Captain, objek telah ditemukan, menunggu perintah."),
		_radio(ShipChars.HAIKAL, "Felix dan Reyhan akan segera menuju lokasi, jangan mengambil tindakan sendirian."),
	])
	if not is_inside_tree():
		return

	# Sebelum bos bangkit: waktu untuk mengganti senjata (GO TO THE BATTLE).
	await PersiapanPerang.tampilkan(self, "BERSIAP MENGHADAPI OBJEK ITU", "Balok berwarna itu bergetar... sesuatu akan bangkit.")
	if not is_inside_tree():
		return

	# Balok-balok bergetar lalu terbang berkumpul: bos bangkit.
	await _serpihan_berkumpul()
	if not is_inside_tree():
		return
	super._spawn_boss()   # bos muncul (X goyang -> pecah) di BOSS_START
	paused = false
	await _wait_nyata(BossHead.ENTER_TIME * 0.55)
	if not is_inside_tree():
		return

	# Bos langsung menyerang: Bara menghindar (dash otomatis menjauh).
	_serangan_kejutan()
	await _wait_nyata(0.5)
	paused = true
	await _bicara([
		_radio_bara("Captain, objek menyerang saya!"),
		_radio(ShipChars.HAIKAL, "Kembali! Kapal kita segera menyusul."),
		_radio_bara("Tenang saja, Capt. Ini lawan yang mudah bagiku."),
		_radio(ShipChars.HAIKAL, "BARA! Segera kembali, ini perintah!"),
		ShipChars.line(ShipChars.BARA, "Maaf, Capt. Aku bisa sendiri.", {"thought": true}),
	])
	if not is_inside_tree():
		return
	paused = false
	await Bab1Fx.redam(self, _musik, 0.6)
	_musik = Bab1Fx.putar(self, MUSIK, -10.0, true)
	if state == State.INTRO:
		state = State.FIGHT
	_hud.show_banner("BOS: SI RAMAH", 1.6 * pace)
	_hud.show_hint("Hanya KEPALANYA yang bisa dilukai. Pecahkan balok ciptaannya, dia lumpuh 10 detik.", 7.0)


## Balok-balok sisa team 1 & 5 berserakan di sekitar titik bos bangkit.
func _tebar_serpihan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i in 12:
		var shape: StringName = BossArt.BLOCK_SET[i % BossArt.BLOCK_SET.size()]
		var f := BossArt.block_frame(shape)
		var s := Sprite2D.new()
		s.texture = f["tex"]
		s.texture_filter = BossArt.FILTER
		s.scale = Vector2.ONE * float(f["scale"])
		s.rotation = rng.randf_range(-PI, PI)
		s.position = BOSS_START + Vector2(rng.randf_range(-170, 170), rng.randf_range(-40, 150))
		s.modulate = Color(0.75, 0.75, 0.8)
		_actors.add_child(s)
		_serpihan.append(s)


## Serpihan bergetar, lalu melesat ke titik bos & lenyap (bos bangkit dari situ).
func _serpihan_berkumpul() -> void:
	_shake(3.0, 1.0)
	for s in _serpihan:
		var asal := s.position
		var t := create_tween().set_loops(4)
		t.tween_property(s, "position", asal + Vector2(1.5, 0), 0.05)
		t.tween_property(s, "position", asal - Vector2(1.5, 0), 0.05)
	await _wait_nyata(0.5)
	_sfx.wave_start()
	for s in _serpihan:
		var t := create_tween().set_parallel(true)
		t.tween_property(s, "position", BOSS_START, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_property(s, "rotation", s.rotation + TAU, 0.55)
		t.tween_property(s, "modulate", Color(1, 1, 1, 0), 0.55).set_delay(0.3)
	await _wait_nyata(0.6)
	_flash_screen(0.6)
	_shake(5.0, 0.4)
	for s in _serpihan:
		if is_instance_valid(s):
			s.queue_free()
	_serpihan.clear()


## Kilatan serangan dari bos ke arah Bara, dan Bara menghindar (dash otomatis).
func _serangan_kejutan() -> void:
	if not is_instance_valid(_player) or boss == null:
		return
	var dari := boss.global_position
	var ke := _player.center()
	BossFx.shock(_fx_layer, ke, 40.0, Color(1.0, 0.4, 0.3))
	ArenaFx.spawn(_fx_layer, ArenaFx.Kind.SLASH, ke, (ke - dari).normalized(), 1.6)
	_shake(4.0, 0.3)
	# Menghindar menyamping (tegak lurus arah serangan).
	var samping := (ke - dari).normalized().orthogonal()
	_player.grant_invuln(0.8)
	_player.velocity = samping * ArenaConfig.DASH_SPEED
	if _player.try_dash():
		_sfx.dash()
	ArenaFx.number(_fx_layer, _player.center() + Vector2(0, -20), "MENGHINDAR!", Color(0.6, 0.9, 1.0))


# ------------------------------------------------------------------ transisi fase: kapal Reyhan

## Fase 1 kalah: ledakan dari bos, kapal Reyhan melindungi Bara, baru fase 2.
## Menggantikan BossArena._begin_phase2 (yang dipanggil setelah 1.4 detik).
func _begin_phase2() -> void:
	if _sudah_transisi:
		return
	_sudah_transisi = true
	paused = true
	state = State.INTRO
	var pusat := boss.global_position if boss != null and is_instance_valid(boss) else BOSS_START
	_hud.show_hint("")

	# Bos mengumpulkan sisa tenaga: cincin menyusut + layar menggelap sedikit.
	for i in 3:
		ArenaFx.ring(_fx_layer, pusat, 90.0 - i * 25.0, Color(1.0, 0.35, 0.35), 0.5)
		_sfx.tick()
		await _wait_nyata(0.35)
	if not is_inside_tree():
		return

	# Kapal Reyhan datang dari samping, berhenti di antara bos & Bara.
	await _kapal_datang(pusat)
	if not is_inside_tree():
		return

	# LEDAKAN. Bara terlindung di balik kapal.
	_sfx.ult()
	_flash_screen(1.0)
	_shake(14.0, 0.9)
	for i in 5:
		ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM,
			pusat + Vector2(randf_range(-40, 40), randf_range(-30, 30)), Vector2.RIGHT, 3.2)
	BossFx.shock(_fx_layer, pusat, 260.0, Color(1.0, 0.55, 0.3))
	_perisai_kapal()
	await _wait_nyata(1.2)
	if not is_inside_tree():
		return

	await _bicara([
		_radio(ShipChars.REYHAN, "BAR! Kamu nggak apa-apa?! Untung aku keburu!"),
		ShipChars.line(ShipChars.BARA, "Han... makasih, ya.", {"thought": true}),
		_radio(ShipChars.REYHAN, "Kapalnya kena lagi, nih. Sana, perbaiki cepat!"),
	])
	if not is_inside_tree():
		return
	await _kapal_mundur()
	paused = false
	state = State.FIGHT
	super._begin_phase2()


func _kapal_datang(pusat: Vector2) -> void:
	_kapal = Node2D.new()
	_kapal.z_index = 30
	var s := Sprite2D.new()
	s.texture = TEX_KAPAL
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * (LEBAR_KAPAL / float(TEX_KAPAL.get_width()))
	_kapal.add_child(s)
	_actors.add_child(_kapal)
	var bara := _player.center() if is_instance_valid(_player) else pusat + Vector2(0, 120)
	var berhenti := pusat.lerp(bara, 0.55)
	_kapal.position = berhenti + Vector2(-ArenaConfig.ARENA_SIZE.x, -10.0)
	_hud.show_banner("REYHAN DATANG!", 1.4 * pace)
	var t := create_tween()
	t.tween_property(_kapal, "position", berhenti, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await t.finished
	_shake(3.0, 0.3)


## Gelembung pelindung tipis di sisi kapal yang menghadap ledakan.
func _perisai_kapal() -> void:
	if not is_instance_valid(_kapal):
		return
	if is_instance_valid(_player):
		_player.grant_invuln(2.5)
	var kubah := Node2D.new()
	_kapal.add_child(kubah)
	kubah.draw.connect(func() -> void:
		kubah.draw_arc(Vector2(0, 4), LEBAR_KAPAL * 0.55, PI * 1.05, PI * 1.95, 32,
			Color(0.55, 0.9, 1.0, 0.85), 2.0, true))
	kubah.queue_redraw()
	var t := create_tween()
	t.tween_property(kubah, "modulate:a", 0.0, 1.6).set_delay(0.6)
	t.tween_callback(kubah.queue_free)


func _kapal_mundur() -> void:
	if not is_instance_valid(_kapal):
		return
	var t := create_tween()
	t.tween_property(_kapal, "position", _kapal.position + Vector2(ArenaConfig.ARENA_SIZE.x, -40.0), 1.0) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	if is_instance_valid(_kapal):
		_kapal.queue_free()


# ------------------------------------------------------------------ akhir

func _on_boss2_died(actor: ArenaActor) -> void:
	await super(actor)


func _end(won: bool) -> void:
	if _over:
		return
	super(won)
	if not won:
		return
	Bab2Story.bos_kalah = true
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree():
		return
	await Bab1Fx.redam(self, _musik, 0.8)
	if not is_inside_tree():
		return
	await Bab2.lanjut(Bab2.PENUTUP)


## HP habis di mode cerita: Haikal menolong (tidak game over).
func _revive() -> void:
	state = State.REVIVE
	_flash_screen(0.5)
	_shake(4.0, 0.3)
	await _bicara([_radio(ShipChars.HAIKAL, "BARA! Bertahan, kami hampir sampai!")])
	if _over or not is_inside_tree() or not is_instance_valid(_player):
		return
	_player.dead = false
	_player.state = ArenaPlayer.State.FREE
	_player.hp = maxi(int(round(_player.max_hp * BANGKIT_HP)), 1)
	_player.collision_layer = ArenaActor.LAYER_PLAYER
	_player.collision_mask = ArenaActor.LAYER_SOLID
	_player.grant_invuln(BANGKIT_PERISAI)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	_hud.show_banner("HP pulih + perisai!", 1.2 * pace)
	state = State.FIGHT


# ------------------------------------------------------------------ dialog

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
		Bab1Font.pasang_dialog(_dialog)
	await _dialog.play(baris)
	_sedang_bicara = false
	if not is_inside_tree():
		return
	paused = jeda_sebelumnya


func _radio(siapa: StringName, teks: String) -> Dictionary:
	var d := ShipChars.line(siapa, teks)
	d["portrait"] = null
	d["name"] = "%s (radio)" % ShipChars.nama(siapa)
	return d


func _radio_bara(teks: String) -> Dictionary:
	return ShipChars.line(ShipChars.BARA, teks)


## Tunggu waktu nyata (tidak berhenti saat `paused`, beda dengan BattleArena._wait).
func _wait_nyata(detik: float) -> void:
	await get_tree().create_timer(detik).timeout


# ------------------------------------------------------------------ tombol cerita

func _pasang_tombol_cerita() -> void:
	# Tombol cerita dipasang SEBELUM BossArena._ready, jadi action "rt_" mungkin
	# belum ada: install di sini, dan release-nya dipasangkan di _lepas (hitungan
	# pemakai di ArenaInput tetap seimbang).
	ArenaInput.install()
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
	ArenaInput.release()   # pasangan install() di _pasang_tombol_cerita
