extends Node
## Both phone operating systems: every launcher view renders, apps launch through the launcher,
## toggles persist in the device record, recents track launches, and back/home work.
const Pocket = preload("res://scripts/ui/Pocket.gd")
const Devices = preload("res://scripts/digital/Devices.gd")
var failures := 0
var w
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func shot(name: String) -> void:
	await get_tree().create_timer(0.35).timeout
	if DisplayServer.get_name() == "headless" or OS.get_environment("SHOTS") == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/" + name + ".png")

func texts() -> String:
	var t := ""
	for c in w.shop_content.find_children("*", "", true, false):
		if c is Label or c is Button: t += c.text + "|"
	return t

func press(label: String) -> bool:
	for b in w.shop_content.find_children("*", "Button", true, false):
		if label in b.text or label == b.tooltip_text:
			b.pressed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			return true
	print("   no button ", label, " in ", texts())
	return false

func _ready() -> void:
	Clock.seed = 1247
	Game.flags = {"w3q_area": "room102", "w3q_x": 240, "w3q_y": 300}
	for id in ["arrival", "welcome", "room"]: preload("res://scripts/world3q/Cinema.gd").complete(Game.flags, id)
	Game.appearance = CharacterPresets.make("player_stride").to_dict()
	w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(0.8).timeout
	# PearOS
	w._open_shop("phone")
	await shot("pear_home")
	check("Control Centre" in texts() and "Memory Lane" in texts(), "PearOS home: widgets, grid, dock, Control Centre")
	check(await press("Control Centre"), "open Control Centre")
	await shot("pear_control")
	check("Low power" in texts(), "Control Centre tiles")
	check(await press("Dark mode"), "toggle dark mode")
	check(Pocket.prefs().dark, "dark mode saved in the device record")
	check(await press("Done"), "back to home")
	check(await press("Browser"), "dock launches Browser")
	await get_tree().create_timer(0.3).timeout
	check(w.shop_mode == "browser", "browser opened from PearOS (%s)" % w.shop_mode)
	w._close_shop()
	# DroidOS
	var d: Dictionary = Devices.data()
	if not "samora" in d.owned: d.owned.append("samora")
	d.phone = "samora"
	Pocket.prefs().dark = false
	w._open_shop("phone")
	await shot("droid_home")
	check("Search the web" in texts() and "All apps" in texts() and "Quick settings" in texts(), "DroidOS home: glance, search, favourites")
	check(await press("All apps"), "open app drawer")
	await shot("droid_drawer")
	check("Nikki" in texts() and "YenGo" in texts(), "drawer lists every app")
	check(await press("Back"), "back closes the drawer")
	check(Pocket.view(w) == "home", "back returns home")
	check(await press("Quick settings"), "open quick settings")
	await shot("droid_shade")
	check(await press("Do not"), "toggle do not disturb")
	check(Pocket.prefs().dnd, "DND saved")
	check(await press("Home"), "home button")
	check(await press("Weather"), "launch weather from the favourites")
	await get_tree().create_timer(0.3).timeout
	check(w.shop_mode == "weather", "weather opened from DroidOS (%s)" % w.shop_mode)
	w._close_shop()
	w._open_shop("phone")
	check(await press("Recents"), "recents button")
	await shot("droid_recents")
	check(Devices.data().recents.size() >= 2 and Devices.data().recents[0] == "weather", "recents track launches, newest first")
	check(await press("Back") and await press("Back"), "back twice puts the phone away")
	check(not w.shop_panel.visible and not w.player.busy, "phone closed, free to move")
	print("PHONES RESULT: %d failures" % failures)
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(failures)
