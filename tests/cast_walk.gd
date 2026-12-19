extends Node
const CAST:=["player_denim","player_f","hana","mika","ren","daichi","fumi"]
func _ready() -> void:
	Game.flags={}
	Game.look="girl"
	Game.appearance=CharacterPresets.make("player_f").to_dict()
	var world=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(0.8).timeout
	Clock.set_hour(11)
	world._update_time()
	world.overlay.hide()
	world.hud.hide()
	for npc in world.npcs:npc.hide()
	var actors:=[]
	for i in CAST.size():
		var point:=Vector2(216+i*83,388)
		var actor:Actor3Q=world.player if i==1 else Actor3Q.new().setup(CharacterPresets.make(CAST[i]))
		if i!=1:world.ysort.add_child(actor)
		actor.position=point
		actor.busy=true
		actor.spr.face("down")
		actors.append(actor)
	world.cam.position=Vector2(276,-50)
	world.cam.position_smoothing_enabled=false
	world.cam.reset_smoothing()
	await get_tree().create_timer(0.3).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://lineup.png")
	var checks:=0
	for direction in ["down","left","right","up"]:
		for gait in ["idle","walk","jog","sit","interact","wave","phone"]:
			for actor in actors:
				var spr:LayeredSprite=actor.spr
				spr.face(direction)
				spr.play(gait)
				var clip:String=("run" if gait=="jog" else gait)+"_"+direction
				if not spr._motion or not spr._motion.has_animation(clip) or spr._clip!=clip:
					push_error(actor.name+" missing "+clip)
					get_tree().quit(1)
					return
				checks+=1
			await get_tree().process_frame
	print("PASS ",checks," cast clip switches")
	world.queue_free()
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()
