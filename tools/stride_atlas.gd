## Godot 4.3 --headless --script tools/stride_atlas.gd
## Process the transparent eight-column EDIT. Never feed a labelled board here.
extends SceneTree
const DEST := "res://assets/characters/stride/"
const COLORS := preload("res://tools/gold_atlas.gd").PALETTE
const CELL := Vector2i(64,96)
const ANCHOR := Vector2i(32,92)
# Reorder contacts and passing positions. Swap left/right contacts so both
# profiles have a tucked stride. Each source cell is consumed exactly once.
const ORDER := [
	[0,1,2,3, 4,5,9,6,7,8, 12,11,10,15,14,13],
	[0,1,2,3, 5,4,9,6,8,7, 13,12,10,15,14,11],
	[0,1,2,3, 5,4,6,9,7,8, 12,11,10,14,15,13],
	[0,1,2,3, 4,5,9,6,8,7, 11,13,10,14,15,12]
]
var inks: Array[Vector3] = []

func _init() -> void:
	var source := Image.load_from_file("res://art_src/gold/stride_edit.png")
	assert(source.get_size()==Vector2i(1024,1536))
	for hex in COLORS:
		var c := Color.html(hex)
		inks.append(Vector3(c.r,c.g,c.b))
	var layers := {}
	for part in ["main","head","bottom","all"]:
		layers[part] = Image.create(1024,384,false,Image.FORMAT_RGBA8)
	var seen := {}
	var sources := {}
	for n in 64:
		var index: int = n/16*16+ORDER[n/16][n%16]
		var opposite := {27:45,45:27,31:44,44:31,30:43,43:30}
		var swapped := opposite.has(index)
		if swapped: index = opposite[index]
		assert(not sources.has(index))
		sources[index]=true
		var pose := source.get_region(Rect2i(index%8*128,index/8*192,128,192))
		if swapped: pose.flip_x()
		# Discard the translucent matte before measuring the footprint.
		for y in 192:
			for x in 128:
				var c := pose.get_pixel(x,y)
				c.a = 1.0 if c.a >= 0.7 else 0.0
				pose.set_pixel(x,y,c)
		var box := pose.get_used_rect()
		assert(box.size.y in range(130,150) and box.size.x in range(72,92), "Inspect pose %d" % n)
		pose = pose.get_region(box)
		var col := n%16
		var row := n/16
		# Normalize standing/walking crowns without stretching either axis.
		var scale: float = 86.0/[146.0,144.0,145.0,142.0][row]
		if col<10: scale = (85.0 if col in [6,9] else 86.0)/box.size.y
		var size := Vector2i((Vector2(box.size)*scale).round())
		pose.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
		var lift := 0
		if col>=10: lift = clampi(84-size.y,0,4)
		# Only reverse the lower body for repeated forward contacts. Keep hair
		# and asymmetric accessories fixed.
		if n in [7,8,9,14,15,56,57,60,61,62]:
			var legs := pose.get_region(Rect2i(0,56,size.x,size.y-56))
			legs.flip_x()
			pose.blit_rect(legs,Rect2i(Vector2i.ZERO,legs.get_size()),Vector2i(0,56))
		var origin := Vector2i(col,row)*CELL+ANCHOR-Vector2i(size.x/2,size.y+lift)
		for y in size.y:
			for x in size.x:
				var c := pose.get_pixel(x,y)
				if c.a<0.5: continue
				var rgb := Vector3(c.r,c.g,c.b)
				var k := 0
				for i in inks.size():
					if rgb.distance_squared_to(inks[i]) < rgb.distance_squared_to(inks[k]): k=i
				var part := "main"
				if k>=15 and k<20 and y<size.y*0.45: part="head"
				if k>=5 and k<10 and y>=size.y*0.6: part="bottom"
				var at := origin+Vector2i(x,y)
				layers[part].set_pixelv(at,Color.html(COLORS[k]))
				layers.all.set_pixelv(at,Color.html(COLORS[k]))
		var frame: Image = layers.all.get_region(Rect2i(Vector2i(col,row)*CELL,CELL))
		var mask := BitMap.new()
		mask.create_from_image_alpha(frame)
		var shapes := mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,CELL),0.1)
		assert(shapes.size()==1,"Disconnected pixels in %d" % n)
		var key := hash(frame.get_data())
		assert(not seen.has(key),"Duplicate pose %d" % n)
		seen[key]=n
	for part in layers:
		var path: String = "res://docs/stride/atlas.png" if part=="all" else DEST+part+".png"
		var err: int = layers[part].save_png(path)
		assert(err==OK)
	print("Imported ",seen.size()," unique cells")
	quit()
