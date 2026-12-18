extends Node
## Use --fixed-fps 30 for a repeatable gameplay reel on a graphical display.
var failures := 0
var capture := DisplayServer.get_name()!="headless"
var frame := 0
var player: Player3Q
var seen := {}
var world
var recording := false

func check(value: bool, label: String) -> void:
	if not value: failures+=1
	print("PASS " if value else "FAIL ",label)

func _process(_delta: float) -> void:
	if not recording: return
	var key := player.spr._clip
	var index := player.spr.current_frame()
	seen[key+str(index)]=true
	if capture:
		await RenderingServer.frame_post_draw
		var view := get_viewport().get_texture().get_image()
		var err := view.save_jpg("user://reel/%04d.jpg"%frame,0.95)
		assert(err==OK)
		frame+=1

func _ready() -> void:
	if capture: DirAccess.make_dir_recursive_absolute("user://reel")
	Game.flags = {}
	Game.appearance = CharacterPresets.make("player_gold").to_dict()
	check(Save.save(0) and Save.load_slot(0)=="ok","continue from older male save")
	world = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(world)
	Clock.total_minutes = 660
	Clock.paused = true
	await get_tree().create_timer(0.4).timeout
	player = world.player
	world.cam.zoom = Vector2.ONE*2
	check(world.ysort.y_sort_enabled and player.get_parent()==world.ysort,"sorted at foot collider")
	check(player.spr.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"nearest sampling")
	var hashes := {}
	for dir in ["down","left","right","up"]:
		for act in ["idle","walk","run"]:
			var clip: String = act+"_"+dir
			var count := 4 if act=="idle" else 6
			var valid := true
			for layer in player.spr._layers:
				valid = valid and layer.frames.get_frame_count(clip)==count and layer.sprite.offset==Vector2(-32,-92)
			for i in count:
				var t: AtlasTexture = player.spr._motion.get_frame_texture(clip,i)
				var img := t.atlas.get_image().get_region(t.region)
				var box := img.get_used_rect()
				valid = valid and img.get_size()==Vector2i(64,96) and box.end.y<=92 and box.end.y>=88 and box.position.x>0 and box.end.x<64
				hashes[hash(img.get_data())]=true
			check(valid,clip+" layers and bounds")
	check(hashes.size()==64,"64 distinct main textures")
	var starts := {"down":Vector2(1090,360),"left":Vector2(1460,608),"right":Vector2(860,608),"up":Vector2(1090,690)}
	for dir in starts:
		player.position=starts[dir]
		player.spr.face(dir)
		world.cam.reset_smoothing()
		await get_tree().create_timer(0.25).timeout
		var center: Vector2 = world.cam.get_screen_center_position()
		recording=true
		await get_tree().create_timer(2.1).timeout
		Input.action_press("move_"+dir)
		await get_tree().create_timer(0.84).timeout
		check(player.spr._clip=="walk_"+dir,"walk "+dir)
		Input.action_press("jog")
		await get_tree().create_timer(0.68).timeout
		check(player.spr._clip=="run_"+dir,"run "+dir)
		Input.action_release("jog")
		Input.action_release("move_"+dir)
		await get_tree().create_timer(0.35).timeout
		check(player.spr._clip=="idle_"+dir and player.velocity.is_zero_approx(),"stop "+dir)
		check(center.distance_to(world.cam.get_screen_center_position())>80 and world.cam.zoom==Vector2.ONE*2,"camera follows "+dir)
		recording=false
	print("Observed poses ",seen.size())
	if capture: check(seen.size()==64,"full motion reel")
	player.position=Vector2(1180,267)
	Input.action_press("move_up")
	await get_tree().create_timer(0.6).timeout
	Input.action_release("move_up")
	check(player.position.y>224 and player.position.y<244 and player.spr.anim=="idle","café blocks movement and stops steps")
	player.position=Vector2(936,816)
	await get_tree().create_timer(0.6).timeout
	var faded := false
	for prop in world.occluders:
		if prop.position==world.Heights.TREE and prop.modulate.a<0.6: faded=true
	check(faded,"tree fades behind canopy")
	player.position=Vector2(1090,610)
	var touch := InputEventScreenTouch.new()
	touch.index=2
	touch.position=world.overlay.centre+Vector2.RIGHT*world.overlay.radius*0.6
	touch.pressed=true
	world.overlay.start_touch(touch)
	await get_tree().create_timer(0.35).timeout
	check(player.spr._clip=="walk_right","partial virtual stick")
	touch.pressed=false
	world.overlay._input(touch)
	await get_tree().create_timer(0.25).timeout
	check(player.velocity.is_zero_approx(),"stick released")
	var pad := InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_DPAD_RIGHT
	pad.pressed=true
	Input.parse_input_event(pad)
	await get_tree().create_timer(0.35).timeout
	check(player.spr._clip=="walk_right","controller D-pad")
	pad.pressed=false
	Input.parse_input_event(pad)
	await get_tree().create_timer(0.25).timeout
	player.spr.play("walk")
	player.spr.travel(30,Actor3Q.WALK)
	var step := player.spr.current_frame()
	player.spr.face("up")
	player.spr.play("jog")
	check(step>0 and step==player.spr.current_frame(),"turn and change gait without restarting stride")
	player.sit(true)
	check(player.spr._clip=="sit_up","seat fallback")
	player.sit(false)
	player.do_interact()
	check(player.spr._clip=="interact_up","interaction fallback")
	world.queue_free()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(failures)
