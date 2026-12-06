extends LastBossArena
## BABAK 5 BAB 4 — ADEGAN 4: PERTARUNGAN TERAKHIR MELAWAN AMORA (BARA vs AMORA).
##
## Turunan dari last-bos/LastBossArena (Amora) — folder last-bos/ & battle-new/
## TIDAK diubah. Seluruh pertarungan dipakai APA ADANYA, termasuk fase 3 buatan
## tim (AmoraDefeat.gd):
##   FASE 1 & 2  Bara melawan Amora (serangan area, proyektil gelap, teleportasi,
##               lubang hitam, petir, super nova ...). Amora MARAH di HP < 40%.
##   FASE 3      HP Amora habis BUKAN berarti menang: Amora berubah wujud
##               (dewa), video "Amora masuk V3", lalu Bara KABUR di dimensi putih.
##               Selama kabur serangan Bara dimatikan — pemain hanya bisa
##               menghindar di lorong berlajur. Habis itu layar memutih.
##   Setelah layar putih -> PORTAL (Adegan 5).
##
## Amora adalah dewa: TIDAK ADA dialog di adegan ini (juga tak ada dialog Amora
## di tempat lain di Bab 4).
##
## Story Mode: Bara tumbang = bangkit di tempat, tanpa panel PILIH MODE.

const POS_KAPAL := Vector2(176.0, 478.0)
const LEBAR_KAPAL := 230.0
const TOMBOL_CERITA := {
	ArenaInput.ATTACK: [KEY_Z],
	ArenaInput.DASH: [KEY_X],
}
## HP setelah bangkit di tempat (mode cerita).
const BANGKIT_HP := 0.85
const BANGKIT_PERISAI := 3.0

var _event_cerita: Array = []
var _musik: AudioStreamPlayer
## Tes: lewati layar persiapan.
var _lewati_persiapan := false
var _kapal: Sprite2D
## Fase 3 (Amora berubah wujud) sudah dimulai.
var berubah := false
## Sudah pindah ke Adegan 5 (tes membaca ini).
var pindah := false


func _ready() -> void:
	GameState.story_mode = true
	# Story Mode: tidak ada panel PILIH MODE. Baby = bangkit di tempat;
	# Normal = ulang pertarungan dari awal.
	ask_defeat_mode = false
	defeat_mode = DefeatMode.RESPAWN if GameState.is_baby() else DefeatMode.RESTART
	_musik = Bab4Bgm.putar(self, Bab4Bgm.AMORA, -11.0)
	_pasang_tombol_cerita()
	defeat_started.connect(_amora_berubah, CONNECT_ONE_SHOT)
	# Sebelum bos muncul: waktu mengganti senjata (GO TO THE BATTLE). Dunia belum
	# dibangun, jadi tidak ada yang bisa menyerang selama layar ini terbuka.
	if not _lewati_persiapan:
		await PersiapanPerang.tampilkan(self, "PERTARUNGAN TERAKHIR", "Amora, penguasa para Batara Kala. Jaga benih itu, Bara.")
		if not is_inside_tree():
			return
	await super()
	if _over or not is_inside_tree():
		return
	BabyMode.terapkan_hp(_player)
	_pasang_kapal()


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


## Kapal Wijayakusuma di latar arena (gambar milik pemilik, tanpa aset baru).
func _pasang_kapal() -> void:
	_kapal = Bab4Fx.kapal(_world, LEBAR_KAPAL, POS_KAPAL)
	_kapal.modulate = Color(0.7, 0.68, 0.76)
	_kapal.z_index = -3
	_kapal.rotation = -0.08


## Baby Mode: damage yang masuk ke Bara dikurangi.
func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	super(GameState.player_damage(damage), dir, knockback, pierce)


## Story Mode tidak punya "R untuk main lagi".
func _restart() -> void:
	pass


# ------------------------------------------------------------------ Amora berubah wujud

## HP Amora habis -> fase 3 (sinematik + Bara kabur) dimulai. Kapal di latar
## dipudarkan supaya dimensi putih bersih; musik diredam (video punya bunyi sendiri).
func _amora_berubah() -> void:
	berubah = true
	Bab4Story.segel_terlepas = true
	if _kapal != null and is_instance_valid(_kapal):
		var t := _kapal.create_tween()
		t.tween_property(_kapal, "modulate:a", 0.0, 1.5)
	if _musik != null and is_instance_valid(_musik):
		Bab1Fx.redam(self, _musik, 2.0)
		_musik = null


## Dipanggil LastBossArena saat sinematik fase 3 selesai (layar sudah putih).
## Bukan layar MENANG: cerita lanjut ke Adegan 5.
func _end(won: bool) -> void:
	if _over:
		return
	if not won:
		super(won)
		return
	_over = true
	pindah = true
	clear_blind()
	release_player()
	_hud.show_hint("")
	# Putih -> hitam pelan, lalu portal.
	var tirai := Bab1Fx.tirai(self, Color(0, 0, 0, 0), 99)
	await Bab1Fx.tween(self, tirai, "color:a", 1.0, 1.0).finished
	if not is_inside_tree():
		return
	await Bab4.lanjut(Bab4.PORTAL)


# ------------------------------------------------------------------ tumbang

## Bara tumbang di Story Mode: bangkit di tempat.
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
