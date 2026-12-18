## Run from the project root with Godot 4.3 --headless --script tools/denim_atlas.gd
extends SceneTree

const DEST := "res://assets/characters/denim/"
const PALETTE := [
	"14121d","25232c","38363e","494652",
	"19233e","243459","35496c",
	"354764","536d89","7995af",
	"a9b1c0","d9e0e8","fffaf0",
	"b97759","e9a977","ffd09d","edae20","ffdf52"
]
var inks: Array[Vector3] = []

func _init() -> void:
	for hex in PALETTE:
		var c := Color.html(hex)
		inks.append(Vector3(c.r,c.g,c.b))
	var atlas := Image.create(1280,384,false,Image.FORMAT_RGBA8)
	var hashes := {}
	for file in ["movement","poses"]:
		var im := Image.load_from_file("res://art_src/denim/"+file+".png")
		var mask := BitMap.new()
		mask.create_from_image_alpha(im,0.60)
		var cols := 8 if file=="movement" else 4
		var cells := {}
		for poly in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,im.get_size()),0.1):
			var box := Rect2i(poly[0],Vector2i.ZERO)
			for point in poly: box = box.expand(point)
			if box.size.y<82: continue
			var center := box.get_center()
			var index := center.y*cols/im.get_height()*cols + center.x*cols/im.get_width()
			assert(not cells.has(index),"Joined or split silhouette")
			cells[index] = box
		assert(cells.size()==cols*cols)
		for n in cols*cols:
			var row := n/16 if cols==8 else n/4
			var col := n%16 if cols==8 else 16+n%4
			# Group each foot contact with its passing and recovery poses.
			var source := n
			if row in [1,2] and col in range(4,16):
				source = row*16+[4,8,5,6,9,7,11,13,12,14,10,15][col-4]
			var sprite := im.get_region(cells[source])
			var h := 86
			if col==16: h=81
			if col>=10 and col<16:
				h=clampi(roundi(sprite.get_height()*86.0/float([177,171,170,172][row])),78,86)
			var width := roundi(h*float(sprite.get_width())/sprite.get_height())
			assert(width<64)
			sprite.resize(width,h,Image.INTERPOLATE_NEAREST)
			# The front and back drawings repeat the same leading shoe.
			# Reverse only the denim and shoes, leaving the bag and hair fixed.
			if row in [0,3] and col in [7,8,9,13,14,15]:
				var seam := roundi(h*0.73)
				var legs := sprite.get_region(Rect2i(0,seam,width,h-seam))
				legs.flip_x()
				sprite.blit_rect(legs,Rect2i(Vector2i.ZERO,legs.get_size()),Vector2i(0,seam))
			var lift := mini(4,86-h) if col<16 else 0
			var x0 := 32-width/2
			if col==19: x0 = [8,2,2,7][row]
			if col==18: x0 = [5,4,12,5][row]
			assert(x0+width<=64)
			var frame := Image.create(64,96,false,Image.FORMAT_RGBA8)
			for y in h:
				for x in width:
					var c := sprite.get_pixel(x,y)
					if c.a<0.60: continue
					var rgb := Vector3(c.r,c.g,c.b)
					var best := 0
					for i in inks.size():
						if rgb.distance_squared_to(inks[i])<rgb.distance_squared_to(inks[best]): best=i
					frame.set_pixel(x0+x,92-h-lift+y,Color.html(PALETTE[best]))
			var key := hash(frame.get_data())
			assert(not hashes.has(key),"Duplicate cell")
			hashes[key]=Vector2i(col,row)
			atlas.blit_rect(frame,Rect2i(0,0,64,96),Vector2i(col*64,row*96))
	print(hashes.size()," distinct cells")
	var err := atlas.save_png(DEST+"denim.png")
	assert(err==OK)
	quit()
