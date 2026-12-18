extends SceneTree
func _init():
	for item in ["residence","writing_desk","parcel"]:
		var image := Image.load_from_file("res://art_src/heights/"+item+".png")
		var mask := BitMap.new()
		mask.create_from_image_alpha(image,0.65)
		var box := Rect2i()
		for poly in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,image.get_size()),1):
			if poly.size()<12: continue
			for vertex in poly:
				if box.size==Vector2i.ZERO: box=Rect2i(vertex,Vector2i.ONE)
				else: box=box.expand(vertex)
		var sprite := image.get_region(box)
		var size := Vector2i(480,360) if item=="residence" else Vector2i(110,96)
		if item=="parcel": size=Vector2i(46,42)
		sprite.resize(size.x/2,size.y/2,Image.INTERPOLATE_LANCZOS)
		sprite.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		for y in size.y:
			for x in size.x:
				var c := sprite.get_pixel(x,y)
				c = c.lerp(Color(0.28,0.27,0.32,c.a),0.12)
				for channel in 3: c[channel] = snappedf(c[channel],1.0/20)
				c.a=1.0 if c.a>=0.6 else 0.0
				sprite.set_pixel(x,y,c)
		var err := sprite.save_png("res://assets/world3q/"+item+".png")
		assert(err==OK)
	var lamps := Image.load_from_file("res://assets/world3q/heights_flats_lit.png")
	var lit := Image.create(480,360,false,Image.FORMAT_RGBA8)
	for i in 3:
		lit.blit_rect(lamps,Rect2i(44+140*i,236,36,42),Vector2i(46+140*i,236))
	for x in [161,299]:
		lit.blit_rect(lamps,Rect2i(14,224,18,30),Vector2i(x-9,228))
	var error := lit.save_png("res://assets/world3q/residence_lit.png")
	assert(error==OK)
	quit()
