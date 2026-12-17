extends Node
const Districts = preload("res://scripts/world3q/Districts.gd")
const Commerce = preload("res://scripts/world3q/Commerce.gd")
var fails := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: fails += 1
func _ready() -> void:
	var state := {"unrelated": true}
	Districts.visit(state, "station")
	Districts.visit(state, "station")
	check(state.districts_visited.size() == 1, "visit recorded once")
	var route: Dictionary = Districts.routes("station", "train")[0]
	check(Districts.pay_fare(state, route) and Commerce.wallet(state) == 2280, "train fare")
	check(Districts.routes("coast", "train")[0].to == "station", "return train")
	check(Districts.routes("park", "bus")[0].to == "station", "return bus")
	state.wallet_yen = 0
	check(not Districts.pay_fare(state, route) and state.wallet_yen == 0, "unaffordable outbound fare")
	check(Districts.pay_fare(state, Districts.routes("coast", "train")[0], "coast"), "courtesy return if stranded")
	check(Districts.can_work(state, "work_cafe", 0, 9.0), "open shift")
	check(not Districts.can_work(state, "work_cafe", 0, 19.5), "shift ends before closing")
	Districts.complete_work(state, "work_cafe", 0)
	Districts.complete_work(state, "work_cafe", 0)
	check(state.wallet_yen == 420, "shift paid once")
	check(Districts.can_work(state, "work_cafe", 1, 9.0), "next day shift")
	check(not Districts.moment("overlook", 12.0, "Spring", false).has("memory"), "ordinary overlook")
	check(Districts.moment("overlook", 17.0, "Spring", false).memory == "sunset", "sunset memory")
	Districts.remember(state, "sunset")
	Districts.remember(state, "sunset")
	check(state.hidden_memories.size() == 1 and state.unrelated, "unique memory preserves state")
	Game.flags = {}
	Clock.set_hour(10)
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().process_frame
	Clock.paused = true
	for id in ["station", "ramen", "neon", "river", "coast", "country"]:
		w.build(id, Vector2(100,490))
		await get_tree().process_frame
		check(w.area == id and w.ground.get_used_cells().size() == 1440, "district loads: " + id)
		check(is_instance_valid(w.atmospheric_fx), "atmosphere attached")
	w.build("station", Vector2(768,420))
	w._open_shop("train")
	var start := Clock.total_minutes
	w._board(route)
	check(w.journey_active, "train preview opens")
	w._finish_journey()
	w._finish_journey()
	await get_tree().create_timer(0.9).timeout
	check(w.area == "coast" and not w._transit and not w.player.busy, "skip arrives and releases controls")
	check(Clock.total_minutes == start + 30 and Commerce.wallet(Game.flags) == 2280, "fare and time applied once")
	check(not w.transition_caption.visible, "transition caption dismissed")
	check("ticket_coast" in Game.flags.hidden_memories, "travel souvenir")
	print("DISTRICT RESULT: ", fails, " failures")
	w.queue_free()
	# Let the audio mixer release stopped streams before engine shutdown.
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if fails else 0)
