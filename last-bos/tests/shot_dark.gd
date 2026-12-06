extends SceneTree
## Foto cepat: laser HITAM + tanda bahaya + aura gelap di latar putih (tanpa
## memainkan seluruh pertarungan). Hasil: last-bos/tests/_shots/dark_laser.png
## Jalankan: godot --path . --script res://last-bos/tests/shot_dark.gd

func _initialize() -> void:
	root.size = Vector2i(640, 360)
	var world := Node2D.new()
	root.add_child(world)
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.94, 0.97)
	bg.size = Vector2(2000, 2000)
	bg.position = Vector2(-1000, -1000)
	world.add_child(bg)
	var cam := Camera2D.new()
	cam.position = Vector2(160, 90)
	world.add_child(cam)
	cam.make_current()
	# Tanda bahaya (pita) di lajur kiri, laser penuh di lajur tengah, aura di kanan,
	# pita mendatar (baris) di bawah.
	var mark := LastBossShade.zone_band(300.0, 38.0, Color(0.55, 0.05, 0.35), 1, true)
	mark.rotation = PI * 0.5
	LastBossShade.place(mark, Vector2(60, 90))
	LastBossShade.set_param(mark, "charge", 0.7)
	world.add_child(mark)
	var beam := LastBossShade.laser(300.0, 52.0, 2, true)
	beam.rotation = PI * 0.5
	LastBossShade.place_laser(beam, Vector2(160, -60))
	LastBossShade.set_param(beam, "width", 0.62)
	LastBossShade.set_param(beam, "charge", 1.0)
	world.add_child(beam)
	var row := LastBossShade.laser(260.0, 48.0, 2, true)
	LastBossShade.place_laser(row, Vector2(30, 150))
	LastBossShade.set_param(row, "width", 0.62)
	LastBossShade.set_param(row, "charge", 1.0)
	world.add_child(row)
	var aura := LastBossShade.aura_blast(62.0, 1.0, 2, true)
	LastBossShade.place(aura, Vector2(255, 60))
	LastBossShade.set_param(aura, "progress", 0.45)
	LastBossShade.set_param(aura, "kill_ratio", 0.62)
	world.add_child(aura)
	for i in 20:
		await physics_frame
	var img := root.get_texture().get_image()
	img.save_png("res://last-bos/tests/_shots/dark_laser.png")
	print("selesai ", img.get_size())
	quit()
