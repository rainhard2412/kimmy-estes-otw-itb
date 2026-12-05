class_name ArenaSfx
extends Node
## Bunyi arena dari file: ARENA_SFX_DIR + <nama>.ogg (nama = kunci di NAMES).
## File belum ada = bunyi itu diam saja.
##
## Pakai:
##     var sfx := ArenaSfx.new()
##     add_child(sfx)
##     sfx.hit()         sfx.drum_perfect()      sfx.ult()
##
## File dimuat sekali di _ready lalu dipakai ulang.

const ARENA_SFX_DIR := "res://asset/SFX/arena/"
const NAMES := [
	"shot", "hit", "slash", "guard", "hurt", "dash", "death", "spawn", "ult",
	"tick", "drum_perfect", "drum_good", "drum_miss", "wave", "win", "lose",
]
## Berapa pemutar audio disiapkan. Bunyi ke-9 yang bersamaan akan menimpa yang tertua.
const VOICES := 10

var volume_db := -6.0

var _bank := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)
	for n: String in NAMES:
		var path := ARENA_SFX_DIR + n + ".ogg"
		if ResourceLoader.exists(path):
			_bank[n] = load(path)


# ------------------------------------------------------------------ pemakaian

func play(name: String, pitch := 1.0, volume_offset := 0.0) -> void:
	var stream: Variant = _bank.get(name)
	if not (stream is AudioStream) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = volume_db + volume_offset
	p.play()


func shot() -> void: play("shot", randf_range(0.94, 1.08))
func hit() -> void: play("hit", randf_range(0.92, 1.1))
func slash() -> void: play("slash", randf_range(0.95, 1.06))
func guard() -> void: play("guard", randf_range(0.95, 1.05))
func hurt() -> void: play("hurt", randf_range(0.95, 1.05))
func dash() -> void: play("dash", randf_range(0.97, 1.05), -3.0)
func death() -> void: play("death", randf_range(0.9, 1.1))
func spawn() -> void: play("spawn", randf_range(0.95, 1.08), -4.0)
func ult() -> void: play("ult")
func tick() -> void: play("tick", 1.0, -12.0)
func drum_perfect() -> void: play("drum_perfect")
func drum_good() -> void: play("drum_good", 1.0, -2.0)
func drum_miss() -> void: play("drum_miss", 1.0, -4.0)
func wave_start() -> void: play("wave")
func win() -> void: play("win")
func lose() -> void: play("lose")
