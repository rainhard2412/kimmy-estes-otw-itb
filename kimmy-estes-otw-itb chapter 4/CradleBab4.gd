extends BattleArena
## BABAK 4b BAB 4 — ADEGAN 4 (bagian 1): A CRADLE.
##
## Amora tidak langsung muncul: cangkang A-Cradle datang lebih dulu (naskah pemilik:
## "ganti Amora jadi Cradle dulu, Amora baru muncul setelah Cradle kalah").
## Pertarungan = A Cradle apa adanya dari battle-new/ (folder itu tidak diubah).
## Cradle tumbang -> babak AMORA (AmoraBab4) menggantikannya. Tanpa dialog.
##
## Story Mode: Bara tumbang = bangkit di tempat (sama seperti AmoraBab4).

const TOMBOL_CERITA := {
	ArenaInput.ATTACK: [KEY_Z],
	ArenaInput.DASH: [KEY_X],
}
const BANGKIT_HP := 0.85
const BANGKIT_PERISAI := 3.0

var _event_cerita: Array = []
var _musik: AudioStreamPlayer
## Tes: lewati layar persiapan.
var _lewati_persiapan := false
## Sudah pindah ke Amora (tes membaca ini).
var pindah := false


func _ready() -> void:
	GameState.story_mode = true
	waves = ArenaWaves.cradle_test()
	_musik = Bab4Bgm.putar(self, Bab4Bgm.AMORA, -11.0)
	_pasang_tombol_cerita()
	if not _lewati_persiapan:
		await PersiapanPerang.tampilkan(self, "PERTARUNGAN TERAKHIR", "Cangkang A-Cradle menghadang. Jaga benih itu, Bara.")
		if not is_inside_tree():
			return
	await super()
	if _over or not is_inside_tree():
		return
	BabyMode.terapkan_hp(_player)


## BattleArena._process / _unhandled_input memakai _hud, _spawner & _controls, yang
## baru dibuat di BattleArena._ready. Karena _ready di sini menunggu layar persiapan
## DULU sebelum `super()`, Godot sudah memanggil _process selama layar itu terbuka
## (-> "Invalid assignment of property 'score' on a base object of type 'Nil'").
## Lewati semuanya sampai arena benar-benar dibangun. battle-new/ tidak diubah.
func _process(delta: float) -> void:
	if _hud == null or _spawner == null:
		return
	super(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null or _controls == null:
		return
	super(event)


func _exit_tree() -> void:
	_lepas_tombol_cerita()
	super()


## Baby Mode: damage yang masuk ke Bara dikurangi.
func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	super(GameState.player_damage(damage), dir, knockback, pierce)


## Story Mode tidak punya "R untuk main lagi".
func _restart() -> void:
	pass


## Cradle kalah -> Amora muncul menggantikannya. Kalah/menang bawaan arena
## (layar MENANG) tidak dipakai di cerita.
func _end(won: bool) -> void:
	if _over:
		return
	if not won:
		super(won)
		return
	_over = true
	pindah = true
	state = State.WIN   # kontrol Bara mati selama transisi
	_hud.show_hint("")
	_flash_screen(0.8)
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
	var tirai := Bab1Fx.tirai(self, Color(0, 0, 0, 0), 99)
	if _musik != null and is_instance_valid(_musik):
		Bab1Fx.redam(self, _musik, 1.0)
	await Bab1Fx.tween(self, tirai, "color:a", 1.0, 1.0).finished
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.AMORA)


## Normal: kalah & muat ulang. Baby: bangkit di tempat (_revive).
func _on_player_died(actor: ArenaActor) -> void:
	if BabyMode.ulang_gelombang(self):
		return
	super(actor)


## Bara tumbang di Story Mode (Baby): bangkit di tempat (Haikal & Reyhan sudah gugur,
## jadi bukan "Reyhan menolong" seperti di bab lain).
func _revive() -> void:
	state = State.REVIVE
	_flash_screen(0.5)
	_shake(4.0, 0.3)
	await get_tree().create_timer(1.0).timeout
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
	_hud.show_banner("BARA BANGKIT!", 1.2)
	state = State.FIGHT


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
