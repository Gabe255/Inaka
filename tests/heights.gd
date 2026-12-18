extends Node

var failures := 0

func check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value: failures += 1

func _ready() -> void:
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().physics_frame
	Clock.paused = true
	check(w.bounds.size == Vector2(3840,2560), "expanded district")
	var lights = w.windows
	for sample in [[12.0,0],[18.0,2],[20.0,6],[0.75,2],[3.0,0]]:
		lights.update_hour(sample[0])
		var lit := 0
		for pane in lights.get_children():
			if pane.modulate.a>0.5: lit+=1
		check(lit==sample[1],"apartment windows at "+str(sample[0]))
	var valid := true
	for cell in w.ground.get_used_cells():
		if w.ground.get_cell_tile_data(cell) == null: valid = false
	check(valid, "all painted tiles exist")
	check(w.get("paths") != null, "navigation grid")
	if w.get("paths") != null:
		for it in w.interactables:
			var path = w.paths.route(Vector2(583,352), it.pos, it.r)
			check(not path.is_empty() and path[-1].distance_to(it.pos) < it.r, "reachable " + it.label)
		check(w.paths.route(Vector2(583,352), Vector2(580,260)).is_empty(), "no route into apartment")
		w.build("street", Vector2(583,294))
		await get_tree().physics_frame
		check(not w.player.test_move(w.player.global_transform, Vector2.ZERO, null, 0.08, true), "recover saved position in wall")
		w.player.position = Vector2(583,352)
		w.navigate(Vector2(550,-180))
		check(w.player.target != null, "navigate behind flats")
		Input.action_press("move_right")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("move_right")
		check(w.player.target == null and w.player.route.is_empty(), "manual input cancels entire route")
	w.queue_free()
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(failures)
