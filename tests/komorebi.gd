extends Node
# Use an isolated empty HOME. Capture PNGs when a display is available.
var failures := 0

func check(ok: bool, title: String) -> void:
	print("PASS " if ok else "FAIL ", title)
	if not ok: failures += 1

func capture(id: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png("user://" + id + ".png") == OK, id)

func _ready() -> void:
	Game.flags = {"inventory_items":{"mint":1}}
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	Clock.total_minutes = 600
	w.build("cafe",Vector2(410,130))
	Clock.paused = false
	await get_tree().create_timer(0.65).timeout
	await capture("inside")
	for spot in w.interactables:
		var route = w.paths.route(Vector2(336,440),spot.pos,spot.r)
		check(not route.is_empty() and route[-1].distance_to(spot.pos)<spot.r,"route to "+spot.label)
	w._open_shop("work_cafe")
	w._begin_work("work_cafe")
	check(w.shop_mode=="brew","café shift opens the counter")
	if w.shop_mode=="brew":
		var station = w.shop_content.get_child(0)
		station.advance(1.5)
		check(station.fill==0,"cup must be under spout")
		await get_tree().create_timer(0.35).timeout
		station.place(270)
		station.advance(0.6)
		await capture("pour")
		check(station.fill>0,"pour into aligned cup")
		station.advance(1.0)
		station.place(474)
		station.advance(1.0)
		station.place(66)
		station.advance(1.0)
		check(station.fill==3,"all three manual pours")
		station.serve()
		station.serve()
		check(w.Commerce.wallet(Game.flags)==2920 and Clock.total_minutes==660,"exactly one shift payment")
		w._begin_work("work_cafe")
		check(w.shop_mode=="work_cafe","second shift blocked")
		w._close_shop()
		check(not Clock.paused,"releases clock")
		for recipe in 3:
			w._open_shop("work_cafe")
			w._practice(recipe)
			station = w.shop_content.get_child(0)
			if recipe==2: station.mint.button_pressed = true
			station.assist()
			await get_tree().create_timer(0.28).timeout
			await capture("recipe"+str(recipe))
			station.serve()
			check(w.Commerce.wallet(Game.flags)==2920,"practice unpaid")
			w._close_shop()
		check(w.Commerce.count(Game.flags,"mint")==0 and w.Commerce.count(Game.flags,"mint_tea")==1,"one garden mint makes one tea")
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(failures)
