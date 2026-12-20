extends Node
var w
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1

func use(label: String) -> void:
	for item in w.interactables:
		if item.label != label: continue
		if w.paths and w.player.position.distance_to(item.pos) > item.r:
			var route = w.paths.route(w.player.position, item.pos, item.r - 4)
			check(not route.is_empty(), "path to " + label)
			if not route.is_empty(): w.player.position = route[-1]
		else:
			w.player.position = item.pos + Vector2(0, 10)
		w._use(item)
		return
	check(false, "missing " + label)

func close() -> void:
	for i in 10:
		if not w.dialog.visible: break
		w._next_line()

func wait_scene() -> void:
	await get_tree().create_timer(0.85).timeout

func shot(id: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://" + id + ".png")

func _ready() -> void:
	if Save.exists(0):
		get_tree().quit(1)
		return
	Game.flags = {}
	Clock.total_minutes = 540
	w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await wait_scene()
	w.build("community", Vector2(1410, 490))
	use("University Courtyard")
	await wait_scene()
	check(w.area == "campus" and not w.player.busy, "arrive from library")
	check(w.ground.get_used_cells_by_id(1).size() == 704, "complete courtyard atlas")
	for label in ["Park bench", "Class notices", "A bike basket", "The empty seat", "Lecture Hall B"]:
		check(w.interactables.any(func(it): return it.label == label), "present " + label)
		for item in w.interactables:
			if item.label == label:
				check(not w.paths.route(w.player.position, item.pos, item.r-4).is_empty(), "courtyard entry to " + label)
	await shot("garden")
	w.player.position = Vector2(520, 352)
	w.cam.position.y = w._camera_height()
	w.cam.reset_smoothing()
	await wait_scene()
	await shot("quad")
	var face = w.ysort.find_child("HallClock", true, false)
	check(face != null and face.minute == Clock.minute_of_day(), "campus clock reads local time")
	var morning := Clock.minute_of_day()
	Clock.set_hour(20.5)
	w._update_time()
	await get_tree().process_frame
	await get_tree().process_frame
	check(face != null and face.minute == 1230, "clock follows evening time jump")
	await shot("quad_evening")
	Clock.set_hour(morning / 60.0)
	w._update_time()
	w.build("campus", Vector2(520,352))
	await wait_scene()
	use("Hana")
	check(w.dialog.visible and w.npcs[0].spr.anim == "wave", "Hana greets player")
	close()
	check(Game.flags.get("campus_hana",false) and not w.player.busy, "release control")
	use("A bike basket")
	close()
	use("Lecture Hall B")
	await wait_scene()
	check(w.area == "lecture", "hall door")
	check(not w.has_node("Postcard_bike"), "empty window before sharing")
	await shot("hall")
	for item in w.interactables:
		if item.label == "Lecture seat":
			check(not w.paths.route(w.player.position, item.pos, item.r-4).is_empty(), "reach chair from aisle")
	use("Lecture seat")
	check(w.player.sitting and w.player.spr.dir == "up", "sit facing the board")
	await wait_scene()
	await shot("seated")
	Input.action_press("move_right")
	await get_tree().create_timer(0.2).timeout
	Input.action_release("move_right")
	check(not w.player.sitting, "stand on movement")
	use("Window desk")
	close()
	check(Game.flags.get("campus_card","") == "bike", "finish postcard")
	use("University Courtyard")
	await wait_scene()
	use("Hana")
	close()
	check(Game.flags.get("shown_bike",false), "show Hana")
	use("Lecture Hall B")
	await wait_scene()
	check(w.has_node("Postcard_bike") and not w.has_node("Postcard_bench"), "only shared postcard displayed")
	await shot("exhibit")
	use("University Courtyard")
	await wait_scene()
	use("The empty seat")
	close()
	check(Game.flags.get("campus_study","") == "bench", "alternative subject")
	use("Community District")
	await wait_scene()
	check(w.area == "community", "return to city")
	Clock.set_hour(12)
	w.build("campus", Vector2(512,440))
	use("Mika")
	close()
	check(Game.flags.get("campus_mika",false), "noon lecture directions")
	w.build("cafe",Vector2(336,400))
	use("Hana")
	close()
	check(Game.flags.get("recalled_bike",false), "cafe callback")
	Game.flags = {}
	check(Save.load_slot(0) == "ok" and Game.flags.get("recalled_bike",false) and Game.flags.hidden_memories.count("postcard_bike")==1, "saved once")
	w.queue_free()
	await wait_scene()
	print("CAMPUS failures ", failures)
	get_tree().quit(1 if failures else 0)
