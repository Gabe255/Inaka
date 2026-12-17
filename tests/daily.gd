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
	Game.flags = {"old_save": 42}
	Clock.total_minutes = 600
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().process_frame
	Clock.paused = true
	check(w.get("garden") != null,"courtyard pots present")
	if w.get("garden"):
		for i in 3:
			w.garden.tend(i)
			w.garden.tend(i)
			check(w.shop_mode=="seeds","soil ready")
			w.garden.plant(i,["mint","sweet_pea","tomato"][i])
			w.garden.tend(i)
		Clock.advance(1440)
		check(w.garden.plot(0).stage==1,"a watered day advances one stage")
		w.build("room102",Vector2(240,410))
		Clock.advance(60*1440)
		w.build("street",Vector2(580,385))
		check(w.garden.plot(0).stage==3,"rain catches up off screen")
		await get_tree().create_timer(0.7).timeout
		await capture("garden")
		w.garden.tend(0)
		w.garden.tend(0)
		check(w.Commerce.count(Game.flags,"mint")==1 and Game.flags.old_save==42,"harvest once")
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(failures)
