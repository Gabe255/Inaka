extends Node

var failures := 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
	else:
		print("PASS ", label)


func _ready() -> void:
	var restart := "--restart" in OS.get_cmdline_user_args()
	if Save.exists(0) and not restart:
		push_error("Requires a disposable empty profile.")
		get_tree().quit(1)
		return
	# Keep the driver alive while the real title changes scenes.
	var driver := Node.new()
	get_tree().root.add_child.call_deferred(driver)
	await get_tree().process_frame
	get_tree().current_scene = driver
	if restart:
		if Save.peek(0).get("story", {}).get("flags", {}).get("resume_fixture") != "test":
			get_tree().quit(1)
			return
		get_tree().change_scene_to_file("res://scenes/Main.tscn")
		await get_tree().create_timer(0.6).timeout
		get_tree().current_scene.title_ui.get_node("ContinueStreet").pressed.emit()
		await get_tree().create_timer(0.6).timeout
		check(get_tree().current_scene.area == "room102" and Game.flags.get("memory") == "first rain", "Room 102 after process restart")
		get_tree().quit(1 if failures else 0)
		return
	Game.flags = {"resume_fixture":"test", "w3q_area":"room102", "w3q_x":-500, "w3q_y":"bad", "memory":"first rain"}
	Game.appearance = CharacterPresets.make("player_f").to_dict()
	Clock.set_hour(15)
	check(Save.save(0) and Save.save(0), "create checkpoint and backup")
	var file := FileAccess.open(Save.path(0), FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	Game.flags = {}
	Game.appearance = {}
	Clock.set_hour(7)
	check(Save.needs_recovery(0) and Save.load_slot(0, false) == "", "refuse unconfirmed recovery")
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
	await get_tree().create_timer(0.6).timeout
	var main = get_tree().current_scene
	var button: Button = main.title_ui.get_node("ContinueStreet")
	check(button.text.contains("102"), "title identifies room")
	button.pressed.emit()
	var prompt: ConfirmationDialog = main.title_ui.get_child(-1)
	prompt.get_cancel_button().pressed.emit()
	await get_tree().process_frame
	check(Game.flags.is_empty() and Save.needs_recovery(0), "cancel leaves save and state alone")
	button.pressed.emit()
	prompt = main.title_ui.get_child(-1)
	prompt.get_ok_button().pressed.emit()
	await get_tree().create_timer(0.7).timeout
	var world = get_tree().current_scene
	check(world.area == "room102" and world.player.position.distance_to(Vector2(240,410)) < 3, "safe room spawn")
	check(Game.flags.get("memory") == "first rain" and int(Clock.hour_f()) == 15, "memory and time")
	check(Game.appearance.items.sheet == "sheet_player_f", "outfit")
	Input.action_press("move_down")
	await get_tree().create_timer(1.0).timeout
	Input.action_release("move_down")
	check(world.player.position.y < 432 and world.focus.label == "Door", "door holds player in interaction range")
	world._use(world.focus)
	await get_tree().create_timer(0.9).timeout
	check(world.area == "street" and not Save.needs_recovery(0), "exit writes new checkpoint")
	Game.flags.clear()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
	await get_tree().create_timer(0.6).timeout
	get_tree().current_scene.title_ui.get_node("ContinueStreet").pressed.emit()
	await get_tree().create_timer(0.6).timeout
	check(get_tree().current_scene.area == "street" and Game.flags.get("memory") == "first rain", "ordinary Continue")
	var street = get_tree().current_scene
	street.go("room102", Vector2(240, 410), "up")
	await get_tree().create_timer(0.9).timeout
	check(Save.peek(0).story.flags.w3q_area == "room102", "room saved before shutdown")
	print("RESUME failures ", failures)
	get_tree().quit(1 if failures else 0)
