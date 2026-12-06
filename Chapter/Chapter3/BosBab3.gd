extends BossArena
## BABAK 4 BAB 3 — ADEGAN 4: TEKAD BARA & PERTARUNGAN BOS.
##
## Memakai bos yang sudah jadi apa adanya: `bos1-fase1/` (Si Ramah) sebagai
## Batara Kala sementara — bos ke-2 masih dibuat, jadi FASE 2 DIMATIKAN
## (`phase2_enabled = false`, keputusan pemilik). Folder bos tidak diubah;
## ini turunan `BossArena` yang menambah adegan cerita.
##
## Jalannya (naskah):
##   4A SINEMATIK
##     Kapal terdesak di tepi jurang gravitasi asteroid raksasa. Mesin samping
##     MELEDAK. Bara mengamankan pot benih ke kompartemen setelan tempurnya,
##     lalu melangkah ke airlock peluncuran.
##       Bara  : "Kapten, izinkan aku berkorban untuk menebus kesalahanku.
##                Kalian kaburlah!"
##       Haikal: "Jangan, Bara!!"
##     Bara melontarkan WAHANA-nya ke hadapan Batara Kala tanpa menunggu izin.
##   4B PERTARUNGAN (gameplay)
##     Lawan bos ke-1 (fase 1). HP Bara habis tidak game over (Story Mode).
##   AMBANG 15%
##     Begitu bar HP bos menyentuh 15%: raungan ultrasonik, bos menyiapkan
##     laser pemusnah massal yang menargetkan kapal Wijayakusuma, dan KONTROL
##     PEMAIN DINONAKTIFKAN -> lanjut ke Adegan 5 (PENGORBANAN).
##
## Aset: kapal & bos memakai gambar yang sudah ada. Tidak ada gambar baru.

const TEX_KAPAL := preload("res://asset/pesawat/PesawatSampingAlpha.png")
const DIALOG_SCENE := preload("res://ui/DialogueBox.tscn")

## Tombol cerita Z/X (sama dengan arena Bab 1 & 2).
const TOMBOL_CERITA := {
	ArenaInput.ATTACK: [KEY_Z],
	ArenaInput.DASH: [KEY_X],
}

## HP setelah ditolong kru + lama perisainya.
const BANGKIT_HP := 0.85
const BANGKIT_PERISAI := 3.0

## Ambang HP bos yang memicu Adegan 5 (naskah: 15%).
const AMBANG_LASER := 0.15

## Lebar kapal Wijayakusuma di layar dunia (px).
const LEBAR_KAPAL := 190.0

var _dialog: DialogueBox
var _event_cerita: Array = []
var _sedang_bicara := false
var _musik: AudioStreamPlayer
var _kapal: Node2D
var _sudah_laser := false


func _ready() -> void:
	GameState.story_mode = true
	# Bos ke-2 belum ada: fase 2 TIDAK dipakai di Bab 3.
	phase2_enabled = false
	_musik = Bab3Bgm.putar(self, Bab3Bgm.ANJUNGAN, -10.0)
	_pasang_tombol_cerita()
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


# ------------------------------------------------------------------ 4A pembuka

## Dipanggil BossArena._ready. Bos belum dimunculkan: adegan 4A dulu.
func _spawn_boss() -> void:
	_pembuka.call_deferred()


func _pembuka() -> void:
	state = State.INTRO
	paused = true
	_hud.show_banner("", 0.0)
	_hud.show_hint("")
	await _wait_nyata(0.6)

	# Kapal Wijayakusuma terdesak di tepi arena.
	_kapal_masuk()
	await _wait_nyata(0.8)
	if not is_inside_tree():
		return

	# MESIN SAMPING MELEDAK.
	await _mesin_meledak()
	if not is_inside_tree():
		return

	await _bicara([
		Bab3Chars.radio(ShipChars.FELIX, "Mesin samping kita meledak! Kita nggak bisa kabur dari tarikan asteroid ini!"),
		Bab3Chars.radio(ShipChars.REYHAN, "Bar... situasinya jelek banget."),
	])
	if not is_inside_tree():
		return

	# Bara mengamankan pot benih ke kompartemen setelan tempurnya.
	await _amankan_benih()
	if not is_inside_tree():
		return

	await _bicara([
		Bab3Chars.line(ShipChars.BARA, "Benihnya aman di kompartemen setelan.", {"thought": true}),
		_radio_bara("Kapten, izinkan aku berkorban untuk menebus kesalahanku. Kalian kaburlah!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Jangan, Bara!!"),
		Bab3Chars.line(ShipChars.BARA, "Maaf, capt.", {"thought": true}),
	])
	if not is_inside_tree():
		return

	# Bara melontarkan WAHANA-nya ke hadapan Batara Kala tanpa menunggu izin.
	await _lontarkan_wahana()
	if not is_inside_tree():
		return

	# Sebelum bertarung: waktu untuk mengganti senjata (GO TO THE BATTLE).
	await PersiapanPerang.tampilkan(self, "BERSIAP BERTARUNG", "Batara Kala menghadang di depan. Ini tekad Bara.")
	if not is_inside_tree():
		return

	# 4B: bos muncul, pertarungan mulai.
	super._spawn_boss()
	paused = false
	await Bab1Fx.redam(self, _musik, 0.5)
	if not is_inside_tree():
		return
	_musik = Bab3Bgm.putar(self, Bab3Bgm.BOS, -10.0)
	await _wait_nyata(BossHead.ENTER_TIME * 0.5)
	if not is_inside_tree():
		return
	if state == State.INTRO:
		state = State.FIGHT
	_hud.show_banner("BATARA KALA", 1.6 * pace)
	_hud.show_hint("Hanya KEPALANYA yang bisa dilukai. Pecahkan balok ciptaannya, dia lumpuh 10 detik.", 7.0)


# ------------------------------------------------------------------ bagian 4A

## Kapal Wijayakusuma melayang di tepi arena, miring & berasap.
func _kapal_masuk() -> void:
	_kapal = Node2D.new()
	_kapal.z_index = 28
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = TEX_KAPAL
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * (LEBAR_KAPAL / float(TEX_KAPAL.get_width()))
	_kapal.add_child(s)
	_kapal.rotation = -0.12
	_kapal.position = Vector2(ArenaConfig.ARENA_SIZE.x * 0.22, 96.0)
	_actors.add_child(_kapal)
	# Melayang pelan.
	var t := create_tween().set_loops()
	t.tween_property(_kapal, "position:y", _kapal.position.y - 4.0, 2.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(_kapal, "position:y", _kapal.position.y + 4.0, 2.4).set_trans(Tween.TRANS_SINE)


## Mesin samping meledak: kilatan, guncangan, asap tebal dari lambung.
func _mesin_meledak() -> void:
	if not is_instance_valid(_kapal):
		return
	var di: Vector2 = _kapal.position + Vector2(LEBAR_KAPAL * 0.3, 6.0)
	Bab3Sfx.main(self, Bab3Sfx.LEDAKAN, -5.0)
	_flash_screen(0.85)
	_shake(11.0, 0.8)
	for i in 4:
		ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM,
			di + Vector2(randf_range(-18, 18), randf_range(-12, 12)), Vector2.RIGHT, 2.6)
	BossFx.shock(_fx_layer, di, 150.0, Color(1.0, 0.6, 0.3))
	# Asap tebal terus-menerus dari mesin yang jebol.
	var asap := CPUParticles2D.new()
	asap.position = di
	asap.z_index = 29
	asap.amount = 26
	asap.lifetime = 2.8
	asap.direction = Vector2(0.3, -1)
	asap.spread = 24.0
	asap.gravity = Vector2(10, -14)
	asap.initial_velocity_min = 8.0
	asap.initial_velocity_max = 22.0
	asap.scale_amount_min = 1.0
	asap.scale_amount_max = 3.0
	asap.color = Color(0.4, 0.38, 0.42, 0.5)
	_actors.add_child(asap)
	await _wait_nyata(1.1)


## Bara mengamankan pot benih ke kompartemen setelan tempurnya.
func _amankan_benih() -> void:
	if not is_instance_valid(_player):
		return
	var di: Vector2 = _player.center()
	ArenaFx.number(_fx_layer, di + Vector2(0, -26), "BENIH DIAMANKAN", Color(0.5, 1.0, 0.6))
	# Cahaya hijau benih meredup masuk ke setelan.
	var cahaya := Node2D.new()
	cahaya.position = di
	cahaya.z_index = 40
	_fx_layer.add_child(cahaya)
	var r := 16.0
	cahaya.draw.connect(func() -> void:
		cahaya.draw_circle(Vector2.ZERO, r, Color(0.4, 1.0, 0.55, 0.5))
		cahaya.draw_arc(Vector2.ZERO, r, 0.0, TAU, 26, Color(0.7, 1.0, 0.8, 0.9), 1.5, true))
	cahaya.queue_redraw()
	var t := create_tween()
	t.tween_property(cahaya, "scale", Vector2.ONE * 0.1, 0.9).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(cahaya, "modulate:a", 0.0, 0.9)
	t.tween_callback(cahaya.queue_free)
	_sfx.tick()
	await _wait_nyata(1.0)


## Bara melontarkan WAHANA-nya ke hadapan Batara Kala (dash ke depan).
func _lontarkan_wahana() -> void:
	if not is_instance_valid(_player):
		return
	Bab1Fx.teks_tengah(self, "WAHANA MELUNCUR!", Color(0.6, 0.85, 1.0), 11, Vector2(0.5, 0.3), 1.0)
	_sfx.dash()
	_shake(5.0, 0.4)
	var dari: Vector2 = _player.position
	var ke := Vector2(BOSS_START.x, BOSS_START.y + 150.0)
	var t := create_tween()
	t.tween_property(_player, "position", ke, 0.75).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# Jejak dorongan di sepanjang lintasan.
	for i in 5:
		ArenaFx.spawn(_fx_layer, ArenaFx.Kind.SLASH,
			dari.lerp(ke, float(i) / 5.0), (ke - dari).normalized(), 1.1)
	await t.finished
	if not is_inside_tree():
		return
	_player.velocity = Vector2.ZERO
	await _wait_nyata(0.3)


# ------------------------------------------------------------------ ambang 15%

func _process(delta: float) -> void:
	super(delta)
	# Begitu HP bos menyentuh 15%: Adegan 5.
	if _sudah_laser or _over or boss == null or not is_instance_valid(boss):
		return
	if boss.phase == BossHead.Phase.ENTER or boss.phase == BossHead.Phase.SPLIT:
		return
	if boss.is_alive() and boss.hp_ratio() <= AMBANG_LASER:
		_sudah_laser = true
		_laser_pemusnah.call_deferred()


## Bos meraung ultrasonik & menyiapkan laser pemusnah massal ke arah kapal.
## Kontrol pemain dinonaktifkan, lalu lanjut ke Adegan 5.
func _laser_pemusnah() -> void:
	# Bos tidak boleh mati di tengah adegan ini.
	if boss != null and is_instance_valid(boss):
		boss.grant_invuln(60.0)
	paused = true
	state = State.INTRO   # kontrol mati (BattleArena hanya menerima input di FIGHT)
	_hud.show_hint("")
	_hud.show_banner("RAUNGAN!", 1.6 * pace)
	Bab3Sfx.main(self, Bab3Sfx.RAUNGAN, -4.0)
	_flash_screen(0.5)
	_shake(9.0, 1.2)
	await _wait_nyata(1.4)
	if not is_inside_tree():
		return

	await _bicara([
		Bab3Chars.radio(ShipChars.FELIX, "Dia ngumpulin energi! Itu... itu laser pemusnah!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Sasarannya KAPAL! Semua bersiap!"),
	])
	if not is_inside_tree():
		return

	# Bos mengisi daya: cincin menyusut + dengung naik.
	Bab3Sfx.main(self, Bab3Sfx.REAKTOR, -6.0)
	var pusat: Vector2 = boss.global_position if boss != null and is_instance_valid(boss) else BOSS_START
	for i in 3:
		ArenaFx.ring(_fx_layer, pusat, 120.0 - i * 32.0, Color(1.0, 0.35, 0.35), 0.55)
		_sfx.tick()
		await _wait_nyata(0.4)
		if not is_inside_tree():
			return

	# Garis bidik merah dari bos ke kapal.
	await _garis_bidik(pusat)
	if not is_inside_tree():
		return

	await _bicara([
		_radio_bara("Kapten, MINGGIR! Dia ngincer kapal!"),
		Bab3Chars.radio(ShipChars.HAIKAL, "Mesin kita mati, Bar! Kita nggak bisa gerak!"),
	])
	if not is_inside_tree():
		return

	# Adegan 5.
	await Bab1Fx.redam(self, _musik, 0.8)
	if not is_inside_tree():
		return
	await Bab3.lanjut(Bab3.PENGORBANAN)


## Garis bidik laser dari bos ke kapal Wijayakusuma.
func _garis_bidik(dari: Vector2) -> void:
	var ke: Vector2 = _kapal.position if is_instance_valid(_kapal) else Vector2(100.0, 96.0)
	var garis := Node2D.new()
	garis.z_index = 45
	_fx_layer.add_child(garis)
	var lebar := 2.0
	garis.draw.connect(func() -> void:
		garis.draw_line(dari, ke, Color(1.0, 0.25, 0.2, 0.75), lebar * 3.0)
		garis.draw_line(dari, ke, Color(1.0, 0.85, 0.8, 0.95), lebar))
	garis.queue_redraw()
	# Berkedip makin cepat (bunyi bip ikut).
	for i in 5:
		Bab3Sfx.main(self, Bab3Sfx.BIP, -14.0, 1.0 + float(i) * 0.08)
		garis.visible = false
		await _wait_nyata(0.1)
		if not is_inside_tree():
			return
		garis.visible = true
		await _wait_nyata(maxf(0.3 - float(i) * 0.05, 0.08))
		if not is_inside_tree():
			return
	if is_instance_valid(garis):
		garis.queue_free()


# ------------------------------------------------------------------ akhir

## Bos mati sebelum ambang 15% (mis. satu serangan besar): tetap ke Adegan 5,
## supaya cerita tidak pernah melompati pengorbanan Reyhan.
func _on_boss_died(actor: ArenaActor) -> void:
	if _sudah_laser:
		return
	_sudah_laser = true
	await _laser_pemusnah()


## HP Bara habis di mode cerita: kru menolong (tidak game over).
func _revive() -> void:
	state = State.REVIVE
	_flash_screen(0.5)
	_shake(4.0, 0.3)
	await _bicara([Bab3Chars.radio(ShipChars.HAIKAL, "BARA! Bertahan! Jangan mati di sana!")])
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


func _radio_bara(teks: String) -> Dictionary:
	return Bab3Chars.line(ShipChars.BARA, teks)


## Tunggu waktu nyata (tidak berhenti saat `paused`).
func _wait_nyata(detik: float) -> void:
	await get_tree().create_timer(detik).timeout


# ------------------------------------------------------------------ tombol cerita

func _pasang_tombol_cerita() -> void:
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
	ArenaInput.release()
