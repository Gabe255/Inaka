extends SceneTree
# Normalize the authored sheet to the shared Denim pivot. Right mirrors left.
func _init() -> void:
	var source:=Image.load_from_file("res://art_src/scarf/source.png")
	var atlas:=Image.create(1280,384,false,Image.FORMAT_RGBA8)
	var ys:=[0,216,426,635,837,1037,1254]
	for facing in 4:
		var row:int=[0,1,1,2][facing]
		# Idle holds, blink, six walk and six run drawings, sit, phone, wave, reach.
		var poses:=[0,0,1,0,2,3,4,5,6,7,8,9,10,11,12,13,14,15,15,15]
		for col in poses.size():
			var pose:int=poses[col]
			var y:=row+3*(pose/8)
			var xs:Array=[0,179,330,485,641,797,954,1113,1254] if y<3 else [0,165,319,473,626,776,927,1090,1254]
			var x:=pose%8
			var cell:=source.get_region(Rect2i(xs[x],ys[y],xs[x+1]-xs[x],ys[y+1]-ys[y]))
			for j in cell.get_height():
				for i in cell.get_width():
					if cell.get_pixel(i,j).a<0.78:cell.set_pixel(i,j,Color.TRANSPARENT)
			var part:=cell.get_region(cell.get_used_rect())
			var h:=70 if col==16 else 84
			var width:=roundi(float(part.get_width())*h/part.get_height())
			part.resize(width,h,Image.INTERPOLATE_LANCZOS)
			for j in h:
				for i in width:
					var c:=part.get_pixel(i,j)
					c.a=1 if c.a>=0.55 else 0
					part.set_pixel(i,j,c)
			if facing==2:part.flip_x()
			atlas.blit_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),Vector2i(64*col+32-width/2,96*facing+92-h))
	var err:=atlas.save_png("res://assets/characters/cast/player_f.png")
	quit(err)
