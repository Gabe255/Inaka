extends Node
## Scene test (autoloads on): walks the player, checks collision and y-sort, takes screenshots day/night/rain/room.
const OUT := "user://street/"
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c: fails += 1
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Game.flags.erase("w3q_area")
	Game.flags["story_off"] = true   # this suite measures movement, not story scenes
	Clock.set_hour(7.0)  # Fumi and Daichi are both out on the street at 7 (Schedules.gd)
	Clock.paused = true
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await _frames(40)
	var p: Player3Q = w.player
	p.global_position = Vector2(1180, 269)
	await _frames(30)
	await _shot("street_day")
	# walk right for 1s
	var x0 := p.global_position.x
	Input.action_press("move_right"); await _secs(1.0); Input.action_release("move_right")
	ok(p.global_position.x - x0 > 80.0, "walks right (%.0f px)" % (p.global_position.x - x0))
	ok(p.spr.dir == "right", "faces right while walking")
	# diagonal speed is normalized
	var a := p.global_position
	Input.action_press("move_down"); Input.action_press("move_left"); await _secs(0.8)
	Input.action_release("move_down"); Input.action_release("move_left")
	var d := p.global_position - a
	ok(d.length() < 118.0 * 0.8 + 6.0, "diagonal not faster than walking (%.0f px)" % d.length())
	# can't walk into the café wall
	p.global_position = Vector2(1180, 267)
	Input.action_press("move_up"); await _secs(1.2); Input.action_release("move_up")
	ok(p.global_position.y > 224.0 and p.global_position.y < 244.0, "stopped by the building front (y=%.0f)" % p.global_position.y)
	# smooth stop: still moving a frame after release, stopped soon after
	p.global_position = Vector2(1300, 600)
	Input.action_press("move_left"); await _secs(0.5); Input.action_release("move_left")
	await _frames(2); var v1 := p.velocity.length()
	await _secs(0.4)
	ok(v1 > 5.0 and p.velocity.length() < 1.0, "eases to a stop (%.0f then %.1f)" % [v1, p.velocity.length()])
	# y-sort / occlusion: behind the tree it fades
	p.global_position = Vector2(936, 816)
	await _secs(0.6)
	var tree: Sprite2D = null
	for s in w.occluders: if s.position == w.Heights.TREE: tree = s
	ok(tree != null and tree.modulate.a < 0.6, "tree fades when you're behind it")
	await _shot("street_tree_occlusion")
	# interaction prompt at the vending machine
	p.global_position = Vector2(905, 372); p.spr.face("up")
	await _frames(4)
	ok(w.focus != null and w.focus.label == "Vending machine", "vending machine prompt shows")
	w._use(w.focus); await _frames(3)
	ok(w.shop_panel.visible, "vending opens shop")
	await _shot("street_vending")
	w._close_shop(); await _frames(2)
	# talk to Daichi: closeness grows once per new conversation only
	var h0: int = Game.hearts.get("daichi", 0)
	p.global_position = w.npcs.filter(func(n): return n.name=="daichi")[0].position + Vector2(0,28); p.spr.face("up"); await _frames(4)
	ok(w.focus != null and w.focus.label == "Daichi", "Daichi can be talked to")
	w._use(w.focus); await _frames(2)
	while w.dialog.visible: w._next_line(); await _frames(1)
	ok(Game.hearts.get("daichi", 0) > h0, "a new chat with Daichi counts once")
	# night + rain
	Clock.set_hour(21.5); Clock.from_dict(Clock.to_dict())
	w._update_time(); await _frames(3)
	p.global_position = Vector2(1250, 420); await _secs(0.5)
	await _shot("street_night")
	# room 102
	w.go("room102", Vector2(240, 410), "up"); await _secs(1.0)
	ok(w.area == "room102", "door leads into room 102")
	Clock.set_hour(21.5); w._update_time(); await _frames(3)
	await _shot("room102_night")
	p = w.player
	p.global_position = Vector2(372, 380); p.spr.face("up"); await _frames(4)
	ok(w.focus != null and w.focus.label == "Bed", "bed prompt")
	var day0 := Clock.day_index()
	w._use(w.focus); await _secs(2.5)
	ok(Clock.day_index() == day0 + 1 and absf(Clock.hour_f() - 7.0) < 0.1, "sleeping goes to 7:00 next day")
	while w.dialog.visible: w._next_line(); await _frames(1)
	await _shot("room102_morning")
	w.queue_free()
	await _secs(0.5)
	print("STREET RESULT %d failed" % fails)
	get_tree().quit(1 if fails else 0)
func _frames(n: int) -> void:
	for k in n: await get_tree().process_frame
func _secs(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
	print("shot ", n)
