extends Node
const Cinema = preload("res://scripts/world3q/Cinema.gd")
const Home = preload("res://scripts/world3q/Home.gd")
const Commerce = preload("res://scripts/world3q/Commerce.gd")
var fails := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: fails += 1
func _ready() -> void:
	var state := {"intro_pending":true,"unrelated":7}
	Cinema.complete(state,"arrival")
	Cinema.complete(state,"arrival")
	check(state.cutscenes_seen.size() == 1 and state.met_daichi,"arrival only once")
	Cinema.complete(state,"welcome")
	Cinema.complete(state,"room")
	check(state.met_fumi and state.room_seen and not state.intro_pending,"intro flags")
	check(Home.equipped(state,"rug") == "rug_default","default room")
	check(not Home.equip(state,"rug_rose"),"cannot place unowned decor")
	Home.buy(state,"rug_rose")
	Home.buy(state,"rug_rose")
	check(Commerce.wallet(state) == 2050,"decor charged once")
	check(Home.equip(state,"rug_rose") and Home.equipped(state,"rug") == "rug_rose","decor placement")
	check(state.unrelated == 7,"existing state retained")
	Game.flags = {}
	var world = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	Clock.paused = true
	for id in ["shopping","community","shrine","ramen_inside","arcade_inside","furniture","library"]:
		world.build(id,Vector2(336,440))
		await get_tree().process_frame
		check(world.area == id and world.ground.get_used_cells().size() > 0,"area: "+id)
	world.build("room102",Vector2(240,410))
	world._start_cinema("room")
	check(world.cinema_id == "room" and world.player.busy,"cinema locks movement")
	world._finish_cinema()
	world._finish_cinema()
	check(world.cinema_id.is_empty() and not world.player.busy and Clock.paused,"skip restores state")
	print("HOME AND CINEMA RESULT: ", fails, " failures")
	world.queue_free()
	# Let the audio mixer release stopped streams before engine shutdown.
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if fails else 0)
