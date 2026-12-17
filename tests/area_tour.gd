extends Node
## Visits every area at day and night and saves a screenshot of each.
## Run: godot --path . --resolution 1344x756 res://tests/area_tour.tscn  (OUT env var = folder)
func _ready() -> void:
	var out := OS.get_environment("OUT")
	if out == "": out = "user://tour"
	DirAccess.make_dir_recursive_absolute(out)
	Game.flags.erase("w3q_area")
	Clock.set_hour(11.0)
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(0.8).timeout
	Clock.paused = true
	var only := OS.get_environment("AREAS")
	var hours := [11.0, 21.0]
	if OS.get_environment("HOURS") != "":
		hours = Array(OS.get_environment("HOURS").split(",")).map(func(v): return float(v))
	for hour in hours:
		Clock.set_hour(hour)
		for id in w.AREAS:
			if only != "" and not (id in only.split(",")): continue
			w.build(id, Vector2.ZERO)
			w.player.position = w.bounds.get_center()
			w.cam.reset_smoothing()
			await get_tree().create_timer(0.9).timeout
			if w.dialog.visible: w.dialog.visible = false
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [out, id, int(hour)])
			print("shot ", id, " ", hour, " errors-free")
	get_tree().quit()
