extends Bab1Arena
## BABAK 7 — PERTARUNGAN DI SEKITAR KAPAL PERANG.
##
## Lima Batara Kala (3 kapak, 2 panah) dalam 3 gelombang — lihat
## Bab1Waves.ch1_final(). Skill yang dipakai di Bab 1 (naskah: "3 aja"):
##   Z / klik kiri  pukulan dasar   damage kecil, tanpa cooldown
##   K / klik kanan tendangan Bara  damage besar, ada cooldown
##   Shift          perisai Kalpataru  menahan damage + memulihkan HP sedikit
## (ultimate drum tetap bisa dipakai, sesuai pilihan pemilik.)
##
## Momen cerita di tengah pertarungan:
## - Awal gelombang 1: Bara menenangkan diri ("sama seperti di mimpi...").
##   Mimpi pembuka dan pertarungan ini sengaja dibuat mirip, supaya pemain
##   merasakan hal yang sama dengan Bara: "aku pernah di sini."
## - Gelombang 3: Reyhan menembakkan meriam kapal ("BAR, MENYINGKIRLAH!"),
##   layar bergetar, dua musuh habis, Bara tinggal menuntaskan yang terakhir.
##   Biar tidak terasa sendirian.
## - HP Bara habis: TIDAK game over. Haikal: "Bara, mundur, bantuan akan
##   datang!" lalu lanjut dengan HP hampir penuh + perisai sebentar.

const MUSIK := preload("res://asset/Backsound/06_battle_in_space_loop.ogg")

## HP setelah ditolong Haikal (pecahan max HP) dan lama perisai pelindungnya.
const BANGKIT_HP := 0.85
const BANGKIT_PERISAI := 3.0
## Perisai Kalpataru: setiap serangan yang tertahan memulihkan HP sebanyak ini.
const PERISAI_HEAL := 2

var _musik: AudioStreamPlayer


func _siapkan() -> void:
	persiapan_judul = "BERSIAP BERTEMPUR"
	persiapan_sub = "Batara Kala mengepung kapal. Siapkan dirimu, Bara."
	waves = Bab1Waves.ch1_final()
	collect_drops = true   # pertarungan sungguhan: bahan dibawa pulang ke kapal


func _ready() -> void:
	_musik = Bab1Fx.putar(self, MUSIK, -10.0, true)
	super()


func _selesai(_hasil: Dictionary) -> void:
	ShipStory.bab1_selesai = true
	await Bab1Fx.redam(self, _musik, 1.0)
	if not is_inside_tree():
		return
	await Bab1.lanjut(Bab1.PENUTUP)


# ------------------------------------------------------------------ momen cerita

func _on_wave_started(index: int, wave: WaveData) -> void:
	super(index, wave)
	if index == 0:
		await _wait(0.5)
		if _over or not is_inside_tree():
			return
		await _bicara([
			ShipChars.line(ShipChars.BARA, "Sama seperti di mimpi tadi...", {"thought": true}),
			ShipChars.line(ShipChars.BARA, "Fokus, Bara. Mulai dari dasar.", {"thought": true}),
		])


## Meriam Reyhan (menggantikan versi bawaan arena): menunggu sampai musuh
## gelombang terakhir sudah berkumpul, Reyhan berteriak, lalu DUA musuh habis
## sekaligus. Musuh yang paling dekat dengan Bara selalu disisakan, supaya
## Bara sendiri yang menuntaskan pertarungan.
##
## Gelombang 3 adalah gelombang terakhir, jadi momen ini TIDAK boleh hilang:
## kalau saatnya belum pas (Bara sedang ditolong Haikal, pertarungan dijeda,
## musuhnya belum semua muncul), meriamnya menunggu, bukan dibatalkan.
func _cannon_help() -> void:
	cannon_fired = true
	await _wait(4.5)
	if not await _tunggu_saat_meriam():
		return

	await _bicara([ShipChars.line(ShipChars.REYHAN, "BAR, MENYINGKIRLAH!")])
	if _over or not is_inside_tree():
		return
	# Dialog tadi mungkin sempat lama (atau Bara tumbang di tengahnya).
	if not await _tunggu_saat_meriam():
		return

	# Pilih korban: semua kecuali yang paling dekat dengan Bara, maksimal 2.
	var musuh := living_enemies()
	var me := _player.center()
	musuh.sort_custom(func(a, b) -> bool:
		return a.center().distance_to(me) > b.center().distance_to(me))
	var korban := musuh.slice(0, mini(2, musuh.size() - 1))

	_sfx.ult()
	_flash_screen(0.7)
	_shake(10.0, 0.6)
	_hitstop = ArenaConfig.HITSTOP_BIG
	for e: ArenaEnemy in korban:
		var at: Vector2 = e.center()
		ArenaFx.ring(_fx_layer, at, 60.0, Color(1.0, 0.6, 0.25), 0.6)
		ArenaFx.spawn(_fx_layer, ArenaFx.Kind.BOOM, at, Vector2.RIGHT, 1.8)
		var dir: Vector2 = (at - me).normalized() if at.distance_to(me) > 1.0 else Vector2.RIGHT
		_damage_enemy(e, e.hp + 999, dir, ArenaConfig.ULT_KNOCKBACK, ArenaFx.Kind.BOOM)
	await _wait(0.9)
	if _over or not is_inside_tree():
		return
	_hud.show_banner("Tuntaskan yang terakhir!", 1.4 * pace)


## Tunggu sampai pertarungan benar-benar berjalan dan masih ada minimal 2 musuh
## (semua sudah muncul). false = pertarungan sudah berakhir / momennya hilang.
func _tunggu_saat_meriam(batas := 25.0) -> bool:
	var t := 0.0
	while not _over and is_inside_tree() and t < batas:
		var siap := state == State.FIGHT and not paused and _spawner.pending.is_empty()
		if siap and living_enemies().size() >= 2:
			return true
		# Musuh tinggal satu dan tidak ada lagi yang akan muncul: Bara sudah
		# hampir menuntaskan sendiri, meriamnya tidak perlu lagi.
		if siap and living_enemies().size() <= 1:
			return false
		await _wait(0.2)
		t += 0.2
	return false


## HP habis di mode cerita: Haikal menolong (menggantikan versi bawaan arena).
func _revive() -> void:
	state = State.REVIVE
	_flash_screen(0.5)
	_shake(4.0, 0.3)
	await _bicara([ShipChars.line(ShipChars.HAIKAL, "Bara, mundur! Bantuan segera datang!")])
	if _over or not is_inside_tree() or not is_instance_valid(_player):
		return
	# Dorong musuh di sekitar supaya Bara tidak langsung jatuh lagi.
	for e: ArenaEnemy in living_enemies():
		if e.center().distance_to(_player.center()) < 90.0:
			e.knock += (e.center() - _player.center()).normalized() * 220.0
	_player.dead = false
	_player.state = ArenaPlayer.State.FREE
	_player.hp = maxi(int(round(_player.max_hp * BANGKIT_HP)), 1)
	_player.collision_layer = ArenaActor.LAYER_PLAYER
	_player.collision_mask = ArenaActor.LAYER_SOLID
	_player.grant_invuln(BANGKIT_PERISAI)
	_player.rig.play(&"idle")
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	_perisai_bantuan(BANGKIT_PERISAI)
	_hud.show_banner("HP pulih + perisai!", 1.2 * pace)
	state = State.FIGHT


## Lingkaran perisai tipis di sekeliling Bara selama dia kebal sesudah ditolong.
func _perisai_bantuan(lama: float) -> void:
	var cincin := Node2D.new()
	cincin.z_index = 40
	_player.add_child(cincin)
	cincin.position = _player.center() - _player.global_position
	cincin.draw.connect(func() -> void:
		cincin.draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 28, Color(0.55, 0.9, 1.0, 0.8), 1.5, true)
		cincin.draw_circle(Vector2.ZERO, 15.0, Color(0.55, 0.9, 1.0, 0.12)))
	cincin.queue_redraw()
	var t := create_tween().set_loops(int(lama / 0.5))
	t.tween_property(cincin, "modulate:a", 0.45, 0.25)
	t.tween_property(cincin, "modulate:a", 1.0, 0.25)
	await _wait(lama)
	if is_instance_valid(cincin):
		cincin.queue_free()


## Perisai Kalpataru = menahan + memulihkan sedikit: tiap serangan yang
## ditahan dengan guard memulihkan beberapa HP.
func _hurt_player(damage: int, dir: Vector2, knockback: float, pierce := false) -> void:
	var menahan := is_instance_valid(_player) and _player.guarding and not _player.is_invulnerable()
	super(damage, dir, knockback, pierce)
	if menahan and is_instance_valid(_player) and _player.is_alive():
		_player.heal(PERISAI_HEAL)
		ArenaFx.number(_fx_layer, _player.center() + Vector2(10.0, -18.0),
			"+%d" % PERISAI_HEAL, Color(0.55, 1.0, 0.6))
