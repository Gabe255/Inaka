extends SceneTree
## Source rectangles avoid the irregular gutters in the transparent art sheet.
const CUTS := {
	"book":[25,12,390,383,84,84],
	"case":[444,15,370,380,84,84],
	"chair":[905,20,280,377,46,68],
	"board":[2,441,446,353,182,138],
	"easel":[490,397,260,428,82,152],
	"desk":[770,414,484,410,124,106],
	"shelf":[39,819,323,435,114,168],
	"leaf":[403,841,393,412,80,86],
	"cart":[841,839,380,415,72,78],
}

func _init() -> void:
	var source := Image.load_from_file("res://art_src/hall/studio.png")
	for key in CUTS:
		var c: Array = CUTS[key]
		var part := source.get_region(Rect2i(c[0],c[1],c[2],c[3]))
		for y in part.get_height():
			for x in part.get_width():
				if part.get_pixel(x,y).a < 0.72: part.set_pixel(x,y,Color.TRANSPARENT)
		part = part.get_region(part.get_used_rect())
		part.resize(c[4]/2,c[5]/2,Image.INTERPOLATE_LANCZOS)
		for y in part.get_height():
			for x in part.get_width():
				var ink := part.get_pixel(x,y)
				ink.a = 1 if ink.a > 0.48 else 0
				part.set_pixel(x,y,ink)
		part.resize(c[4],c[5],Image.INTERPOLATE_NEAREST)
		var err := part.save_png("res://assets/world3q/hall_" + key + ".png")
		if err != OK:
			quit(err)
			return
	quit()
