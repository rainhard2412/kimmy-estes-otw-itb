extends Node
## Alat ukur (BUTUH jendela, bukan --headless): menggambar model Tiang Dunia
## untuk arena (battle-new/enemies/TiangDuniaModel.tscn) 1:1, mengukur garis
## serangannya, lalu membandingkan dengan konstanta BEAM_* di TiangRig.gd.
##   godot --path . res://battle-new/tests/MeasureTiang.tscn
## Jalankan lagi setiap kali animasi `attack` pada model diubah.

const ORIGIN := Vector2(1000, 300)   # tempat origin model digambar di viewport uji
const AIM_FROM_ORIGIN := Vector2(0, -15)   # titik putar (%Aim) relatif ke origin model

var _vp: SubViewport
var _fails := 0


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1500, 640)
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var rig: TiangRig = ArenaArt.make_tiang_rig()
	rig.position = ORIGIN
	_vp.add_child(rig)
	var anim: AnimationPlayer = rig.get_node("%Anim")
	anim.stop()
	for i in 4:
		await get_tree().process_frame
	var pivot := ORIGIN + AIM_FROM_ORIGIN   # koordinat Aim (0,0) di viewport

	print("== kubus saat idle (koordinat Aim)")
	for t in [0.0, 2.5, 4.8]:
		var b := await _bbox_at(anim, "idle", t)
		print("   idle t=%.1f  pusat=(%.0f, %.0f)  ukuran=(%d x %d)" % [t,
			b.position.x + b.size.x / 2.0 - pivot.x, b.position.y + b.size.y / 2.0 - pivot.y, b.size.x, b.size.y])

	print("== garis serangan, attack t=0.1 (koordinat Aim)")
	var img := await _image_at(anim, "attack", 0.1)
	var box := _bbox(img)
	var near_x := box.position.x + box.size.x - pivot.x      # ujung dekat = kanan (arah serangan -x)
	var far_x := box.position.x - pivot.x
	var near := _column(img, int(pivot.x + near_x) - 6, pivot.y)
	var far := _column(img, int(pivot.x + far_x) + 6, pivot.y)
	print("   ujung dekat x=%.0f   ujung jauh x=%.0f" % [near_x, far_x])
	print("   dekat: tengah y=%.1f  setengah tebal=%.1f" % [near.x, near.y])
	print("   jauh : tengah y=%.1f  setengah tebal=%.1f" % [far.x, far.y])

	print("== dibandingkan dengan TiangRig.gd (toleransi 4 px)")
	_cmp("BEAM_NEAR", TiangRig.BEAM_NEAR, near_x)
	_cmp("BEAM_FAR", TiangRig.BEAM_FAR, far_x)
	_cmp("BEAM_CENTER_Y", TiangRig.BEAM_CENTER_Y, (near.x + far.x) / 2.0)
	_cmp("BEAM_HALF_NEAR", TiangRig.BEAM_HALF_NEAR, near.y)
	_cmp("BEAM_HALF_FAR", TiangRig.BEAM_HALF_FAR, far.y)
	print("
", "COCOK" if _fails == 0 else "%d konstanta perlu diperbarui di TiangRig.gd" % _fails)
	get_tree().quit(1 if _fails else 0)


func _cmp(name: String, have: float, measured: float) -> void:
	var ok := absf(have - measured) <= 4.0
	if not ok:
		_fails += 1
	print("   %-15s di kode=%7.1f  terukur=%7.1f  %s" % [name, have, measured, "ok" if ok else "<-- PERBARUI"])


func _image_at(anim: AnimationPlayer, name: String, t: float) -> Image:
	anim.play(name)
	anim.seek(t, true)
	anim.pause()
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()


func _bbox_at(anim: AnimationPlayer, name: String, t: float) -> Rect2i:
	return _bbox(await _image_at(anim, name, t))


## (tengah y, setengah tebal) relatif ke pivot pada kolom x.
func _column(img: Image, x: int, pivot_y: float) -> Vector2:
	var lo := 99999
	var hi := -99999
	for y in img.get_height():
		if img.get_pixel(x, y).a > 0.08:
			lo = mini(lo, y)
			hi = maxi(hi, y)
	if hi < lo:
		return Vector2.ZERO
	return Vector2((lo + hi) / 2.0 - pivot_y, (hi - lo + 1) / 2.0)


func _bbox(img: Image) -> Rect2i:
	var minp := Vector2i(img.get_width(), img.get_height())
	var maxp := Vector2i(-1, -1)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.08:
				minp = Vector2i(mini(minp.x, x), mini(minp.y, y))
				maxp = Vector2i(maxi(maxp.x, x), maxi(maxp.y, y))
	if maxp.x < 0:
		return Rect2i()
	return Rect2i(minp, maxp - minp + Vector2i.ONE)
