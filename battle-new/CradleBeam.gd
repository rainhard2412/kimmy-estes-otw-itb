class_name CradleBeam
extends Node2D
## Sinar attack_2 A Cradle: bintang yang MEMANJANG dari ujung kuku ke arah Bara
## dan terus menembus sampai keluar layar. Ini HITSCAN: kena-tidaknya dihitung
## SEKALI saat ditembak (lihat `hits()`), bukan peluru yang terbang. Node ini
## hanya visual: muncul penuh, lalu memudar selama CRADLE_BEAM_LINGER detik dan
## tidak melukai apa pun selama memudar.
##
## Gambarnya tiga lapis supaya "yang tampak = yang melukai":
##   1) PITA selebar 2 x CRADLE_BEAM_HALF_WIDTH (persis daerah bahaya),
##   2) garis inti terang di tengah pita,
##   3) gambar bintang (cradle-star.png) DIREGANGKAN sepanjang sinar, dipotong
##      separuh kanannya saja supaya bagian TERANG bintang tepat di ujung kuku
##      dan seratnya memanjang ke depan (kalau gambar utuh yang diregangkan,
##      inti terangnya jatuh di tengah sinar dan separuh pangkalnya kosong).

## Panjang sinar (px). Cukup panjang untuk selalu keluar arena dari titik mana pun.
const LENGTH := 1400.0
## Warna sinar, diambil dari gambar bintang (kuning hangat).
const BEAM_COLOR := Color(1.0, 0.93, 0.55)

var _sprite := Sprite2D.new()
var _half_width := 12.0
var _life := 0.15


## Tampilkan sinar dari `from` ke arah `dir` (dunia), lalu pudar sendiri.
static func spawn(parent: Node, from: Vector2, dir: Vector2, half_width: float, life: float) -> CradleBeam:
	var b := CradleBeam.new()
	b.position = from
	b.rotation = dir.angle()
	b._half_width = half_width
	b._life = maxf(life, 0.01)
	b.z_index = 9
	parent.add_child(b)
	return b


## Apakah lingkaran (pusat `world_pos`, radius `r`) terkena sinar dari `from`
## ke arah `dir`? Sinar = setengah-garis (mulai di `from`, tanpa ujung jauh),
## pita selebar `half_width`. `grace` dikurangi dari jangkauan (menguntungkan
## pemain). Statis & murni supaya bisa diuji tanpa arena.
static func hits(from: Vector2, dir: Vector2, half_width: float, world_pos: Vector2, r: float, grace := 0.0) -> bool:
	var d := dir.normalized()
	if d.length_squared() < 0.0001:
		return false
	var rel := world_pos - from
	var along := rel.dot(d)
	var reach := maxf(half_width + r - grace, 0.0)
	if along < -reach:
		return false   # di belakang pangkal sinar
	var side := absf(rel.cross(d))
	return side <= reach


func _ready() -> void:
	var tex := ArenaArt.cradle_star_texture()
	# Separuh KANAN bintang: inti terangnya ada di tepi kiri potongan, jadi saat
	# diregangkan intinya duduk tepat di ujung kuku.
	var half := AtlasTexture.new()
	half.atlas = tex
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	half.region = Rect2(tw * 0.5, 0.0, tw * 0.5, th)
	half.filter_clip = true
	_sprite.texture = half
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.centered = false
	_sprite.scale = Vector2(LENGTH / maxf(tw * 0.5, 1.0), (_half_width * 2.0) / maxf(th, 1.0))
	_sprite.offset = Vector2(0.0, -th * 0.5)
	add_child(_sprite)
	modulate = Color(1.6, 1.6, 1.6, 1.0)   # menyala terang di detik tembak
	var t := create_tween()
	t.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), _life)
	t.tween_callback(queue_free)


func _draw() -> void:
	# Pita bahaya: lebarnya PERSIS 2 x half_width, jadi pemain bisa melihat
	# daerah yang melukai. Digambar di ruang lokal (+x = arah sinar).
	var h := _half_width
	draw_rect(Rect2(0.0, -h, LENGTH, h * 2.0), Color(BEAM_COLOR.r, BEAM_COLOR.g, BEAM_COLOR.b, 0.30))
	# Inti terang di tengah.
	draw_rect(Rect2(0.0, -h * 0.35, LENGTH, h * 0.7), Color(BEAM_COLOR.r, BEAM_COLOR.g, BEAM_COLOR.b, 0.65))
	draw_line(Vector2.ZERO, Vector2(LENGTH, 0.0), Color(1, 1, 1, 0.9), maxf(h * 0.25, 1.0))
