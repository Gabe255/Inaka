extends Node
# Run with: godot --headless --path . res://tests/neighborhood_expansion.tscn
var failures := 0
func check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value: failures += 1

func _ready() -> void:
	Game.flags.erase("w3q_area")
	Clock.set_hour(10.0)
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().process_frame
	Clock.paused = true
	await get_tree().create_timer(0.6).timeout
	check(w.area == "street", "street loads")
	for entry in [["Room 102", 583, 350], ["Café Komorebi", 1289, 254], ["Dan-Bini", 2072, 926]]:
		w.player.position = Vector2(entry[1], entry[2])
		w.player.spr.face("up")
		await get_tree().physics_frame
		await get_tree().process_frame
		await get_tree().process_frame
		check(w.focus != null and w.focus.label == entry[0], "approach " + entry[0])
		check(not w.player.test_move(w.player.global_transform, Vector2(0,-12)), "clear doorstep " + entry[0])
		check(w.player.test_move(w.player.global_transform, Vector2(0,-40)), "solid facade " + entry[0])
	_use_label(w, "Room 102")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "room102", "enter Room 102")
	w.build("street", Vector2(1289,254), "up")
	_use_label(w, "Café Komorebi")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "cafe", "cafe enters during opening hours")
	check(w.player.global_position.distance_to(Vector2(336, 440)) < 5, "cafe spawn")
	check(not w.player.busy and not w._transit, "transition releases movement")
	check(w.npcs.size() == 1 and w.npcs[0].name == "hana", "Hana inside cafe")
	_use_label(w, "Counter")
	check(w.shop_panel.visible and w.shop_mode == "cafe", "cafe menu opens")
	Game.flags["wallet_yen"] = 2500
	Game.flags["inventory_items"] = {}
	w._buy("drip")
	check(Game.flags.wallet_yen == 2220 and Game.flags.inventory_items.get("drip", 0) == 1, "cafe purchase updates state")
	w._close_shop()
	w._open_shop("bag")
	w._consume("drip")
	check(Game.flags.inventory_items.get("drip", 0) == 0, "bag consumption removes item")
	w._close_shop()
	_use_label(w, "Exit")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "street", "cafe returns to street")
	Clock.set_hour(22.0)
	w._enter_cafe()
	check(w.area == "street" and w.dialog.visible, "cafe closed after 20:00")
	while w.dialog.visible:
		w._next_line()
	_use_label(w, "Dan-Bini")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "danbini", "store enters at night")
	check(w.npcs.size() == 1 and w.npcs[0].name == "mika", "Mika night shift")
	_use_label(w, "Exit")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "street", "store returns to street")
	_use_label(w, "Hoshino Park")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "park" and w.ground.get_used_cells().size() == 1440, "park has two-dimensional tilemap")
	check(w.rain != null, "park has weather particles")
	_use_label(w, "Sakura Heights")
	await get_tree().create_timer(0.75).timeout
	check(w.area == "street", "park returns to street")
	w.build("invalid_area", Vector2.ZERO)
	check(w.area == "street", "invalid saved area falls back")
	print("Neighborhood result: ", failures, " failures")
	w.queue_free()
	# Let the audio mixer release stopped streams before engine shutdown.
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(1 if failures else 0)

func _use_label(w: Node, label: String) -> void:
	for it in w.interactables:
		if it.label == label:
			w._use(it)
			return
	check(false, "missing interaction " + label)
