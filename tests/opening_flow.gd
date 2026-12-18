extends Node
## Regression: the whole opening the way a new player does it (train, Daichi, Fumi, Room 102),
## advanced only with the interact button, then free movement inside Room 102 and back out.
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
		# Tap the dialogue / the A button area the way a phone player does.
		var pos := Vector2(672, 420) if (w.dialog.visible or not w.cinema_id.is_empty() or w.journey_active) else Vector2(1251, 641)
		touch_at(pos, true); await get_tree().process_frame; touch_at(pos, false)
		await get_tree().create_timer(0.15).timeout
		return
	var e := InputEventAction.new(); e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new(); r.action = action; r.pressed = false
	Input.parse_input_event(r)
	await get_tree().create_timer(0.15).timeout

func state() -> String:
	return "area=%s busy=%s transit=%s cinema=%s dialog=%s shop=%s journey=%s fade=%.2f" % [w.area, w.player.busy, w._transit,
		w.cinema_id, w.dialog.visible, w.shop_panel.visible, w.journey_active, w.fade.color.a]

func press_until(cond: Callable, tries := 60) -> bool:
	for i in tries:
		if cond.call(): return true
		await tap("interact")
		await get_tree().create_timer(0.2).timeout
	return cond.call()

func can_move() -> bool:
	var start: Vector2 = w.player.global_position
	if touch:
		var c: Vector2 = w.overlay.centre
		for d in [Vector2(0, -60), Vector2(-60, 0), Vector2(60, 0), Vector2(0, 60)]:
			touch_at(c, true, 1); await get_tree().process_frame
			var g := InputEventScreenDrag.new(); g.index = 1; g.position = c + d; Input.parse_input_event(g)
			await get_tree().create_timer(0.35).timeout
			touch_at(c + d, false, 1); await get_tree().process_frame
			if w.player.global_position.distance_to(start) > 6.0: return true
		print("   stuck (touch): ", state(), " stick_id=", w.overlay.stick_id, " overlay=", w.overlay.visible)
		return false
	for dir in ["move_up", "move_left", "move_right", "move_down"]:
		Input.action_press(dir)
		await get_tree().create_timer(0.35).timeout
		Input.action_release(dir)
		await get_tree().process_frame
		if w.player.global_position.distance_to(start) > 6.0: return true
	print("   stuck: ", state())
	return false

func _ready() -> void:
	# Same setup as the title screen's "Play as him" on a fresh save.
	if touch: Settings.device = "touch"
	Clock.seed = 1247
	Game.flags = {"intro_pending": true, "moving_day_train": true, "w3q_area": "station", "w3q_x": 768.0, "w3q_y": 420.0}
	Game.appearance = CharacterPresets.make("player_stride").to_dict()
	w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(1.0).timeout
	check(await press_until(func(): return w.area == "street" and w.cinema_id.is_empty() and not w._transit and not w.dialog.visible, 120),
		"train, Daichi and the walk to Sakura Heights clear with interact (%s)" % state())
	check(await can_move(), "free on the street after the arrival")
	for n in w.npcs:
		if n.name == "fumi": w.player.global_position = n.global_position + Vector2(0, 60)
	await get_tree().create_timer(0.6).timeout
	check(await press_until(func(): return Cinema.seen(Game.flags, "welcome") and w.cinema_id.is_empty() and not w.dialog.visible),
		"Fumi's welcome clears (%s)" % state())
	check(await can_move(), "free after Fumi")
	w.player.global_position = w.Heights.DOORS.room102
	await get_tree().create_timer(0.4).timeout
	await tap("interact")
	await get_tree().create_timer(1.2).timeout
	check(w.area == "room102", "door into Room 102 (%s)" % state())
	for c in w.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(Vector2(672, 420)):
			print("   blocker: ", c.get_path(), " ", c.get_class(), " filter=", c.mouse_filter, " rect=", c.get_global_rect())
	check(await press_until(func(): return w.cinema_id.is_empty() and not w.dialog.visible and not w._transit),
		"Room 102 introduction clears (%s)" % state())
	check(await can_move(), "can walk in Room 102 (%s)" % state())
	check(w.fade.color.a < 0.05, "screen not left faded")
	print("OPENING RESULT: %d failures" % failures)
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(failures)
