## Godot 4.3 --headless --script tools/gold_atlas.gd
## Import the isolated pose artwork into the shared 9-column timeline.
extends SceneTree

const DEST := "res://assets/characters/sheets/player_gold"
const X := [0,356,663,958,1255,1619]
const Y := [0,310,625,971]
const PALETTE := [
	"16131e","25212d","342e39","433a44","594c51",
	"372d27","52472e","6b603b","807447","998857",
	"9b5942","ce8053","efa670","ffd29b","ffe4be",
	"8c5219","ce861a","ffb51d","ffda52","ffed99",
	"766a70","a89691","c8b8ab","e9dccc","fff6e9"
]

func _init() -> void:
	var src := Image.load_from_file("res://art_src/gold/poses.png")
	assert(src.get_size() == Vector2i(1619,971))
	var inks := []
	for hex in PALETTE:
		var c := Color.html(hex)
		inks.append(Vector3(c.r,c.g,c.b))
	var sheets := {}
	for part in ["main","head","bottom"]:
		sheets[part] = Image.create(576,384,false,Image.FORMAT_RGBA8)
	for row in 4:
		var y: int = [0,1,1,2][row]
		for i in 5:
			var pose := src.get_region(Rect2i(X[i],Y[y],X[i+1]-X[i],Y[y+1]-Y[y]))
			for py in pose.get_height():
				for px in pose.get_width():
					if pose.get_pixel(px,py).a < 0.55:
						pose.set_pixel(px,py,Color.TRANSPARENT)
			pose = pose.get_region(pose.get_used_rect())
			print(row," ",i," ",pose.get_size())
			var h := 72 if i==4 else 86
			pose.resize(roundi(float(h)*pose.get_width()/pose.get_height()),h,Image.INTERPOLATE_LANCZOS)
			assert(pose.get_width() <= 64)
			if row == 1: pose.flip_x()
			for py in h:
				for px in pose.get_width():
					var c := pose.get_pixel(px,py)
					if c.a < 0.5: continue
					var rgb := Vector3(c.r,c.g,c.b)
					var best := 0
					for k in inks.size():
						if rgb.distance_squared_to(inks[k]) < rgb.distance_squared_to(inks[best]): best = k
					var part := "main"
					if best in range(15,20) and py < h*0.43: part = "head"
					if best in range(5,10) and py >= h*0.60: part = "bottom"
					for col in 9:
						if [0,0,1,2,3,0,4,2,0][col] == i:
							sheets[part].set_pixel(col*64+32-pose.get_width()/2+px,row*96+92-h+py,Color.html(PALETTE[best]))
	for part in sheets:
		var err: int = sheets[part].save_png(DEST+("" if part=="main" else "_"+part)+".png")
		assert(err==OK)
	quit()
