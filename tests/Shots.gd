extends Node
## Plays through the opening and screenshots every place at day, sunset and night.
var main
var out := "/tmp/claude-0/s/501492526652/scratchpad/inaka/"

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("SHOT ", n)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await wait(1.5)
	await shot("00_title")
	main._start("girl")
	await wait(3.5)
	await shot("01_station_intro")
	while main.box.visible:
		main._next_line(); await wait(0.05)
	for place in ["station", "home_street", "ramen_street", "neon_street", "shrine", "cafe", "room"]:
		for h in [12.0, 17.8, 22.0]:
			Game.hour = h
			Game.rain_from = 21.0 if place == "ramen_street" else 99.0
			Game.rain_to = 23.0
			main._load_place(place, 640)
			main.world.player.walking = true
			await wait(0.6)
			await shot("%s_%02d" % [place, int(h)])
	# opening: talk to Fumi
	Game.hour = 17.8
	main._load_place("home_street", 560)
	await wait(0.5)
	main.world._use({"person": "fumi", "x": 590})
	await wait(1.2)
	await shot("fumi_talk")
	while main.box.visible:
		main._next_line(); await wait(0.05)
	await wait(1.0)
	print("FLAGS ", Game.flags, " HEARTS ", Game.hearts)
	main.action("sleep")
	await wait(5.0)
	await shot("morning")
	print("DAY ", Game.day, " HOUR ", Game.hour, " OBJ ", Game.objective())
	print("TEST DONE")
	get_tree().quit()
