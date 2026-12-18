## Run after importing stride_atlas.gd's PNGs in the editor.
extends SceneTree
const DIR := "res://assets/characters/stride/"
const FACING := ["down","left","right","up"]

func _init() -> void:
	for part in ["main","head","bottom"]:
		var motion := load(DIR+part+".png") as Texture2D
		var suffix: String = "" if part=="main" else "_"+part
		var legacy := load("res://assets/characters/sheets/player_gold"+suffix+".png") as Texture2D
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for row in 4:
			add(frames,motion,row,"idle",0,4,2.0)
			add(frames,motion,row,"walk",4,6,10.0)
			add(frames,motion,row,"run",10,6,12.0)
			add(frames,legacy,row,"sit",6,1,1.0)
			add(frames,legacy,row,"interact",7,2,6.0)
		var err := ResourceSaver.save(frames,DIR+part+".tres")
		assert(err==OK)
	quit()

func add(frames: SpriteFrames, tex: Texture2D, row: int, action: String, start: int, count: int, fps: float) -> void:
	var clip: String = action+"_"+FACING[row]
	frames.add_animation(clip)
	frames.set_animation_loop(clip,action!="interact")
	frames.set_animation_speed(clip,fps)
	for col in range(start,start+count):
		var frame := AtlasTexture.new()
		frame.atlas = tex
		frame.region = Rect2(col*64,row*96,64,96)
		frame.filter_clip = true
		frames.add_frame(clip,frame)
