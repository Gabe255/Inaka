extends SceneTree
# The source atlas has equal square cells. Keep only fully covered pixel clusters.
func _init() -> void:
	var atlas := Image.load_from_file("res://art_src/heights/apartment.png")
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world3q/world3q.json"))
	var names:=["kitchen","shelf","bed","table","palm","stereo","plums","coat","shoes"]
	for i in names.size():
		var key:String="flat_"+names[i]
		var dimensions:Array=manifest.props[key].size
		var sprite:=atlas.get_region(Rect2i(i%3*418,i/3*418,418,418))
		for y in 418:
			for x in 418:
				if sprite.get_pixel(x,y).a<0.7:sprite.set_pixel(x,y,Color.TRANSPARENT)
		sprite=sprite.get_region(sprite.get_used_rect())
		sprite.resize(int(dimensions[0])/2,int(dimensions[1])/2,Image.INTERPOLATE_LANCZOS)
		for y in sprite.get_height():
			for x in sprite.get_width():
				var c:=sprite.get_pixel(x,y)
				c.a=1 if c.a>0.55 else 0
				for k in 3:c[k]=snappedf(c[k],0.05)
				sprite.set_pixel(x,y,c)
		sprite.resize(dimensions[0],dimensions[1],Image.INTERPOLATE_NEAREST)
		var err:=sprite.save_png("res://assets/world3q/"+key+".png")
		assert(err==OK)
	var wall:=Image.load_from_file("res://art_src/heights/window.png")
	wall.convert(Image.FORMAT_RGBA8)
	wall.resize(224,76,Image.INTERPOLATE_LANCZOS)
	for x in range(70,154):
		for y in range(15,61):
			var c:=wall.get_pixel(x,y)
			if c.b>c.r+0.2 and c.b>c.g+0.08:wall.set_pixel(x,y,Color.TRANSPARENT)
	wall.resize(448,152,Image.INTERPOLATE_NEAREST)
	var error:=wall.save_png("res://assets/world3q/flat_window.png")
	assert(error==OK)
	var review:=Image.load_from_file("res://art_src/heights/review.png")
	review.resize(384,256,Image.INTERPOLATE_LANCZOS)
	var result:=review.save_png("res://assets/ui/retro_pocket.png")
	assert(result==OK)
	quit()
