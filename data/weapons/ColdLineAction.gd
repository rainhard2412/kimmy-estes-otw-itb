class_name ColdLineAction
extends WeaponAction
## Cold Line: senjata awal di LMB. Satu tekan = 3 pancaran es yang MEMBUKA
## seperti kipas dari arah bidikan. Tidak ada gimmick lain (belum): tiap
## pancaran terbang lurus, kena satu musuh, lalu habis.
##
## Peluru dipakai dari ArenaProjectile (peluru lurus milik arena), jadi
## tabrakan, asteroid, dan batas arena ikut aturan yang sudah ada.
##
## Semua angka diatur di data/items/cold_line.tres.

## Pancaran es (gambar 104x7 px).
const FROST := preload("res://asset/weapon/cold-line/frost-emit.png")
const SFX_SHOOT := preload("res://asset/weapon/cold-line/arrow-shoot.ogg")

@export var damage := 3
## Jumlah pancaran dalam satu tekan.
@export_range(1, 9, 1) var count := 3
## Lebar kipas (derajat) antara pancaran terluar.
@export_range(0.0, 180.0, 1.0) var spread_degrees := 26.0
## Kecepatan terbang (pixel/detik).
@export var speed := 265.0
## Setengah tebal tabrakan (pixel). Tidak mengubah gambar (lihat `sprite_scale`).
@export var radius := 2.5
@export var knockback := 35.0
## Umur peluru (detik): jarak tempuh = speed x lifetime.
@export var lifetime := 4.0
@export_group("Tampilan")
## Besar gambar pancaran. 0 = otomatis (tinggi gambar = 2 x radius, ~0.7).
@export var sprite_scale := 0.0
## Warna ekor peluru.
@export var trail_color := Color(0.65, 0.95, 1.0)
## Jarak titik keluar dari tengah badan Bara (pixel).
@export var muzzle_offset := 9.0
@export_group("Bunyi")
@export_range(-40.0, 12.0, 0.5) var shoot_volume_db := 0.0
@export_range(0.1, 3.0, 0.01) var shoot_pitch := 1.0
@export_group("")


func start(player: ArenaPlayer, dir: Vector2, _button: String) -> bool:
	if player == null or player.arena == null or not is_instance_valid(player.arena):
		return false
	var arena := player.arena
	var aim := _aim(player, dir)
	if absf(aim.x) > 0.1:
		player.rig.facing_right = aim.x > 0.0
	player.rig.play(&"attack", 1.5)
	# Kipas simetris: 1 pancaran = lurus, 3 = -spread/2, 0, +spread/2.
	var step := spread_degrees / float(count - 1) if count > 1 else 0.0
	var first := -spread_degrees * 0.5
	for i in count:
		var d := aim.rotated(deg_to_rad(first + step * i))
		var muzzle := player.center() + d * muzzle_offset
		var p := ArenaProjectile.fire(arena.projectile_layer(), arena, muzzle, d, speed,
			ArenaProjectile.Team.PLAYER, damage, radius, knockback, FROST)
		p.trail_color = trail_color
		p.max_life = lifetime
		if sprite_scale > 0.0:
			(p.get_child(0) as Sprite2D).scale = Vector2.ONE * sprite_scale   # _ready sudah jalan saat fire()
	ArenaFx.spawn(arena.fx_layer(), ArenaFx.Kind.SHOT, player.center() + aim * muzzle_offset, aim)
	_play_sfx(arena, SFX_SHOOT, shoot_volume_db, shoot_pitch)
	player.attacked.emit(aim)
	return true


## Arah kipas: auto-aim -> musuh terdekat, kalau tidak ada pakai bidikan manual.
func _aim(player: ArenaPlayer, fallback: Vector2) -> Vector2:
	if ArenaInput.auto_aim:
		var target := player.nearest_enemy(ArenaConfig.ATTACK_RANGE)
		if target != null:
			return (target.center() - player.center()).normalized()
	return fallback.normalized() if fallback.length() > 0.01 else Vector2.RIGHT


## Bunyi sekali-pakai (pola sama dengan LanceAction): tiap tembakan punya
## pemutar sendiri, jadi tembakan beruntun tidak saling memotong.
func _play_sfx(arena: BattleArena, stream: AudioStream, volume_db: float, pitch: float) -> void:
	var sp := AudioStreamPlayer.new()
	sp.stream = stream
	sp.volume_db = volume_db
	sp.pitch_scale = maxf(pitch, 0.01)
	arena.fx_layer().add_child(sp)
	sp.finished.connect(sp.queue_free)
	sp.play()
