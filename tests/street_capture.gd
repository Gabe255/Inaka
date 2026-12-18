extends Node

func _ready() -> void:
	Game.flags = {}
	Game.appearance = CharacterPresets.make("player_denim").to_dict()
	var world = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(world)
	Clock.paused = true
	for shot in [["overview", 11, 1280, 320], ["pond",10,-190,1184], ["morning", 8, 955, 966], ["day", 11, 583, 370], ["sunset", 18, 1250, 284], ["night", 21, 608, 380], ["wetnight",20,946,386], ["rain", 14, 2050, 944]]:
		Clock.total_minutes = shot[1] * 60
		for _day in 365:
			if Clock.raining() == (shot[0] in ["rain","wetnight"]): break
			Clock.total_minutes += 1440
		assert(Clock.raining() == (shot[0] in ["rain","wetnight"]))
		world.build("street", Vector2(shot[2], shot[3]))
		if shot[0] == "overview": world.cam.zoom = Vector2.ONE * 0.35
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		var err := get_viewport().get_texture().get_image().save_png("user://%s.png" % shot[0])
		assert(err == OK)
	world.queue_free()
	# Let the audio mixer release stopped streams before engine shutdown.
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()
