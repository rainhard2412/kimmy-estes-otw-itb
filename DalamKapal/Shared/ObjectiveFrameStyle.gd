extends StyleBox
## Bingkai kotak TUJUAN dari gambar resolusi tinggi (asset/UI/ObjectiveFrame.png).
##
## StyleBoxTexture biasa menggambar tepi 9-patch seukuran pikselnya (96 px panah
## = 96 px layar, padahal layar game cuma 320 px). Di sini gambar diperkecil
## seragam mengikuti tinggi kotak, lalu hanya bagian tengahnya yang melar ke
## samping. Hasilnya: panah kiri/kanan selalu utuh & tajam, teks sepanjang apa
## pun tetap muat.

## Gambar bingkai (diisi oleh ShipCutscene).
var texture: Texture2D
## Lebar bagian kiri & kanan gambar yang tidak boleh melar (px gambar):
## panah + sisi miring badan kotak.
var tepi := 96.0


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if texture == null or rect.size.y <= 0.0:
		return
	var tex_size := texture.get_size()
	var s := rect.size.y / tex_size.y
	# Lebar dalam satuan piksel gambar; minimal dua tepi supaya tidak terlipat.
	var lebar := maxf(rect.size.x / s, tepi * 2.0)
	RenderingServer.canvas_item_add_set_transform(to_canvas_item,
		Transform2D(0.0, Vector2(s, s), 0.0, rect.position))
	RenderingServer.canvas_item_add_nine_patch(to_canvas_item,
		Rect2(Vector2.ZERO, Vector2(lebar, tex_size.y)),
		Rect2(Vector2.ZERO, tex_size), texture.get_rid(),
		Vector2(tepi, 0.0), Vector2(tepi, 0.0))
	RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D.IDENTITY)
