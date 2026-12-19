extends Node
# Use an isolated empty HOME. Capture PNGs when a display is available.
var failures := 0

func check(ok: bool, title: String) -> void:
	print("PASS " if ok else "FAIL ", title)
	if not ok: failures += 1

func capture(id: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png("user://" + id + ".png") == OK, id)

func _ready() -> void:
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.3).timeout
	await capture("title")
	main.title_ui._choose()
	check(main.title_ui.menu.get_child_count() == 3, "character choices and back")
	main.queue_free()
	await get_tree().process_frame
	Game.flags = {}
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(0.8).timeout
	check(w.cam.zoom.x == 1.75, "closer default")
	check(w.controls.get_child(0).icon != null, "illustrated toolbar")
	check(not w.zoom_controls.visible, "minimal mode hides zoom controls")
	await capture("walk")
	w.zoom_controls.get_child(1).pressed.emit()
	check(w.cam.zoom.x == 2.0, "zoom button")
	Clock.set_hour(7.0)   # Fumi's routine has her on the street in the morning
	w.build("street", Vector2(660,370))
	check(w.cam.zoom.x == 2.0, "zoom retained across map rebuild")
	w._zoom(-0.25)
	await get_tree().create_timer(0.6).timeout
	Clock.paused = false
	var fumi = w.npcs.filter(func(n): return n.name == "fumi")[0]
	w._talk("fumi", fumi)
	await get_tree().process_frame
	check(w.dialog.speaker.text == "Grandma Fumi" and w.dialog.portrait.visible and Clock.paused, "speaker and reading pause")
	check(w.dialog.size.y < 240, "compact dialogue")
	await capture("talk")
	w._next_line()
	w._next_line()
	await get_tree().process_frame
	await capture("reply")
	w.dialog.choices.get_child(1).pressed.emit()
	check(Game.flags.get("fumi_windowsill") == 1 and "Sweet peas" in w.dialog.line.text, "personal reply")
	w._next_line()
	w._talk("fumi", fumi)
	w._next_line()
	w._next_line()
	check("sweet peas" in w.dialog.line.text, "Fumi remembers")
	while w.dialog.visible: w._next_line()
	check(not Clock.paused and not w.player.busy, "talk restores time and movement")
	w._open_shop("pause")
	await get_tree().process_frame
	check(w.shop_panel.visible and Clock.paused, "pause menu")
	await capture("pause")
	w._close_shop()
	check(not Clock.paused and not w.player.busy, "resume")
	w.queue_free()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(failures)
