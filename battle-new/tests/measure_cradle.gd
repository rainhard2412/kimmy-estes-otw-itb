extends SceneTree
## one-off measurement of A Cradle sprite frames. delete after.
func _init():
	for f in ["a-cradle-charlotte 256", "a-cradle-hand", "a-cradle-arm"]:
		var img = Image.load_from_file(ProjectSettings.globalize_path("res://asset/a-cradle/%s.png" % f))
		img.convert(Image.FORMAT_RGBA8)
		var w = img.get_width(); var h = img.get_height()
		for half in [0, 1]:
			var y0 = half * h/2; var y1 = (half+1)*h/2
			var minx=w; var maxx=-1; var miny=h; var maxy=-1
			for y in range(y0,y1):
				for x in range(w):
					if img.get_pixel(x,y).a > 0.3:
						minx=mini(minx,x); maxx=maxi(maxx,x); miny=mini(miny,y); maxy=maxi(maxy,y)
			print("%s frame%d: box x %d..%d  rel-y %d..%d  size %dx%d" % [f, half, minx, maxx, miny-y0, maxy-y0, maxx-minx+1, maxy-miny+1])
	quit()
