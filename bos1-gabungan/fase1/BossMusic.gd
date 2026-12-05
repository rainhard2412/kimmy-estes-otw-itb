class_name GBossMusic
extends Node
## BGM bos 1 (CC0, lihat audio/ASSETMUSIC.md). Tiga lagu, ganti dengan crossfade.
##
##     var m := GBossMusic.new(); add_child(m)
##     m.play_track(GBossMusic.Track.FASE1)
##     m.play_track(GBossMusic.Track.FASE2_A, 1.5)
##     m.stop(2.0)

enum Track { FASE1, FASE2_A, FASE2_B }

const FILES := {
	Track.FASE1: "res://bos1-gabungan/audio/bgm/bgm_1_fase1_si-ramah.ogg",
	Track.FASE2_A: "res://bos1-gabungan/audio/bgm/bgm_2_fase2_anti-spiral.ogg",
	Track.FASE2_B: "res://bos1-gabungan/audio/bgm/bgm_3_fase2_bentuk-B_putih.ogg",
}
## Volume BGM (dB). Lebih pelan dari SFX supaya ancang-ancang serangan terdengar.
const VOLUME_DB := -10.0
const SILENT_DB := -60.0

var current: int = -1

var _a := AudioStreamPlayer.new()
var _b := AudioStreamPlayer.new()
var _front: AudioStreamPlayer = null
var _tween: Tween = null


func _ready() -> void:
	for p in [_a, _b]:
		p.bus = &"Master"
		p.volume_db = SILENT_DB
		add_child(p)
	_front = _a


func play_track(track: int, fade := 1.2) -> void:
	if track == current:
		return
	var st: AudioStream = null
	var path: String = FILES.get(track, "")
	if path != "" and ResourceLoader.exists(path):
		st = load(path)
	if st == null:
		push_warning("GBossMusic: file tidak ada: " + path)
		return
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	current = track
	var old := _front
	_front = _b if _front == _a else _a
	_front.stream = st
	_front.volume_db = SILENT_DB
	_front.play()
	_kill_tween()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_front, "volume_db", VOLUME_DB, fade)
	if old.playing:
		_tween.tween_property(old, "volume_db", SILENT_DB, fade)
		_tween.chain().tween_callback(old.stop)


func stop(fade := 1.5) -> void:
	current = -1
	_kill_tween()
	_tween = create_tween().set_parallel(true)
	for p in [_a, _b]:
		if p.playing:
			_tween.tween_property(p, "volume_db", SILENT_DB, fade)
	_tween.chain().tween_callback(func():
		_a.stop()
		_b.stop())


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
