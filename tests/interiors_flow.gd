extends Node
## Regression: entering, using, leaving and re-entering every interior with real input events
## (interact / cancel / movement), the way a player does it. Guards against the indoor softlock.
const Cinema = preload("res://scripts/world3q/Cinema.gd")
var failures := 0
var w

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

var touch := OS.get_environment("TOUCH") == "1"

func touch_at(pos: Vector2, pressed: bool, idx := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = idx; e.position = pos; e.pressed = pressed
	Input.parse_input_event(e)

func tap(action: String) -> void:
	if touch and action == "interact":
		var pos := Vector2(672, 420) if (w.dialog.visible or not w.cinema_id.is_empty()) else Vector2(1251, 641)
		touch_at(pos, true); await get_tree().process_frame; touch_at(pos, false)
		await get_tree().create_timer(0.15).timeout
		return
	var e := InputEventAction.new(); e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new(); r.action = action; r.pressed = false
	Input.parse_input_event(r)
	await get_tree().create_timer(0.12).timeout

func state() -> String:
	return "area=%s busy=%s transit=%s cinema=%s dialog=%s shop=%s journey=%s sitting=%s" % [w.area, w.player.busy, w._transit,
		w.cinema_id, w.dialog.visible, w.shop_panel.visible, w.journey_active, w.player.sitting]

func settle() -> void:
	for i in 40:
		if not w._transit: break
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.3).timeout

## Advance any dialogue or scene with the interact button only (no direct calls).
func clear_with_interact() -> void:
	for i in 40:
		if w.cinema_id.is_empty() and not w.dialog.visible: return
		await tap("interact")
		await get_tree().create_timer(0.1).timeout

func can_move(label: String) -> bool:
	var start: Vector2 = w.player.global_position
	var moved := false
	if touch:
		var c: Vector2 = w.overlay.centre
		for d in [Vector2(0, -60), Vector2(-60, 0), Vector2(60, 0), Vector2(0, 60)]:
			touch_at(c, true, 1); await get_tree().process_frame
			var g := InputEventScreenDrag.new(); g.index = 1; g.position = c + d; Input.parse_input_event(g)
			await get_tree().create_timer(0.35).timeout
			touch_at(c + d, false, 1); await get_tree().process_frame
			if w.player.global_position.distance_to(start) > 6.0: moved = true; break
		if not moved: print("   stuck (touch) in ", label, ": ", state())
		return moved
	for dir in ["move_up", "move_left", "move_right", "move_down"]:
		Input.action_press(dir)
		await get_tree().create_timer(0.35).timeout
		Input.action_release(dir)
		await get_tree().process_frame
		if w.player.global_position.distance_to(start) > 6.0: moved = true; break
	if not moved: print("   stuck in ", label, ": ", state())
	return moved

func use_exit() -> bool:
	for it in w.interactables:
		if it.verb in ["Go outside", "Leave", "Walk"] or it.label == "Exit" or it.label == "Door":
			w.player.global_position = it.pos
			await get_tree().create_timer(0.25).timeout
			await tap("interact")
			await settle()
			return true
	return false

func _ready() -> void:
	if touch: Settings.device = "touch"
	Clock.seed = 1247
	Game.flags = {"intro_pending": true, "w3q_area": "street", "w3q_x": 583, "w3q_y": 380, "story_off": true}
	for id in ["arrival", "welcome"]: Cinema.complete(Game.flags, id)
	Game.flags["met_fumi"] = true
	Game.appearance = CharacterPresets.make("player_stride").to_dict()
	w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await settle()
	# First entry to Room 102 plays the introduction; finish it with the interact button.
	w.player.global_position = w.Heights.DOORS.room102
	await get_tree().create_timer(0.3).timeout
	await tap("interact")
	await settle()
	check(w.area == "room102", "door takes you home (%s)" % state())
	await get_tree().create_timer(0.8).timeout
	await clear_with_interact()
	check(w.cinema_id.is_empty() and not w.dialog.visible, "room introduction closes with interact")
	check(await can_move("room102 first visit"), "can walk in Room 102 after the introduction")
	check(await use_exit(), "Room 102 has an exit")
	check(w.area == "street" and await can_move("street after room"), "back outside and moving")
	# Every interior: enter, interact with something, walk, leave, re-enter.
	for id in ["room102", "cafe", "danbini", "ramen_inside", "arcade_inside", "furniture", "library"]:
		for visit in 2:
			w.go(id, Vector2(336, 440) if id != "room102" else Vector2(240, 410), "up")
			await settle()
			await clear_with_interact()
			check(w.area == id and await can_move("%s visit %d" % [id, visit + 1]), "%s visit %d: can move" % [id, visit + 1])
			check(await use_exit(), "%s visit %d: exit works (%s)" % [id, visit + 1, state()])
			check(w.area != id and not w.player.busy, "%s visit %d: left (%s)" % [id, visit + 1, state()])
	# Saving and continuing inside an interior.
	w.go("room102", Vector2(240, 410), "up")
	await settle()
	check(Save.save(0), "save inside Room 102")
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	check(Save.load_slot(0) != "", "load that save")
	w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await settle()
	await clear_with_interact()
	check(w.area == "room102" and await can_move("room102 after continue"), "continue inside Room 102 and move")
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	print("INTERIORS RESULT: %d failures" % failures)
	get_tree().quit(failures)
