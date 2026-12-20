extends Node
const CAST:=["player_denim","player_f","hana","mika","ren","daichi","fumi"]
func _ready() -> void:
	Game.flags={}
	Game.look="girl"
	Game.appearance=CharacterPresets.make("player_f").to_dict()
	var world=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(0.8).timeout
	if not await check_visits(world):
		get_tree().quit(1)
		return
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
	Clock.total_minutes = 18 * 60 + 29
	world.build("cafe", Vector2(336, 380))
	var fumi = world.ysort.get_node_or_null("fumi")
	Clock.advance(1)
	world._sync_people()
	if not fumi or not fumi.has_meta("leaving"):
		push_error("Fumi did not leave at 18:30")
		get_tree().quit(1)
		return
	print("PASS Fumi leaves at 18:30")
	world.queue_free()
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()

# Exercise the normal schedule, scene builder and renderer before the clip lineup.
func check_visits(world) -> bool:
	for visit in [
		["hana", "campus", 9, Vector2(520, 326)],
		["daichi", "lecture", 9, Vector2(336, 370)],
		["ren", "ramen_inside", 14, Vector2(336, 370)],
		["mika", "library", 14, Vector2(336, 370)],
		["fumi", "street", 14, Vector2(620, 385)],
	]:
		Clock.total_minutes = visit[2] * 60
		world.build(visit[1], visit[3])
		await get_tree().create_timer(0.45).timeout
		var actor = world.ysort.get_node_or_null(visit[0])
		if not actor or not actor in world.npcs or not actor.spr._motion:
			push_error("Missing scheduled sprite for " + visit[0])
			return false
		var sprite: Sprite2D = actor.spr._layers[0].sprite
		var frame := sprite.texture as AtlasTexture
		if not sprite.is_visible_in_tree() or not frame or frame.atlas.resource_path != "res://assets/characters/cast/" + visit[0] + ".png":
			push_error("Wrong texture for " + visit[0])
			return false
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://visit_" + visit[0] + ".png")
		print("PASS scheduled ", visit[0], " in ", visit[1])
	return true
