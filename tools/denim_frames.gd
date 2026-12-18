## Run after the editor imports denim.png.
extends SceneTree
const DIR := "res://assets/characters/denim/"
const FACING := ["down","left","right","up"]
const CLIPS := {"idle":[0,4,2],"walk":[4,6,10],"run":[10,6,12],"sit":[16,1,1],"phone":[17,1,1],"wave":[18,1,1],"interact":[19,1,1]}

func _init() -> void:
	var tex := load(DIR+"denim.png") as Texture2D
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in 4:
		for action in CLIPS:
			var clip := str(action)+"_"+str(FACING[row])
			var params: Array = CLIPS[action]
			frames.add_animation(clip)
			frames.set_animation_speed(clip,params[2])
			frames.set_animation_loop(clip,params[1]>1)
			for i in params[1]:
				var tile := AtlasTexture.new()
				tile.atlas=tex
				tile.region=Rect2((params[0]+i)*64,row*96,64,96)
				tile.filter_clip=true
				frames.add_frame(clip,tile)
	var err := ResourceSaver.save(frames,DIR+"denim.tres")
	assert(err==OK)
	var saved := ResourceLoader.load(DIR+"denim.tres","SpriteFrames",ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
	var img := tex.get_image()
	var total := 0
	for clip in saved.get_animation_names():
		for i in saved.get_frame_count(clip):
			var tile := saved.get_frame_texture(clip,i) as AtlasTexture
			var part := img.get_region(tile.region)
			var box := part.get_used_rect()
			assert(part.get_size()==Vector2i(64,96) and box.end.y in range(88,93))
			assert(box.position.x>0 and box.end.x<64 and box.position.y>0)
			for y in 96:
				for x in 64:
					assert(part.get_pixel(x,y).a in [0.0,1.0])
			total+=1
	assert(total==80 and saved.get_animation_names().size()==28)
	print("Validated 80 cells across 28 clips")
	quit()
