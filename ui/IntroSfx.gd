class_name IntroSfx
extends RefCounted
## Bunyi intro dari file: DIR + <nama>.ogg. File belum ada = fungsinya
## mengembalikan null, dan bunyi itu dilewati (tidak ada error).
##
## Daftar file yang dipakai:
##     splat.ogg                    cat tumpah (variasi dari pitch di Intro.gd)
##     black_hit.ogg                hantaman cat hitam
##     whoosh.ogg                   desir layar putih
##     chime.ogg                    denting logo studio

const DIR := "res://asset/SFX/intro/"


static func _load(name: String) -> AudioStream:
	var path := DIR + name + ".ogg"
	return load(path) if ResourceLoader.exists(path) else null


static func splat() -> AudioStream:
	return _load("splat")


static func black_hit() -> AudioStream:
	return _load("black_hit")


static func whoosh() -> AudioStream:
	return _load("whoosh")


static func chime() -> AudioStream:
	return _load("chime")
