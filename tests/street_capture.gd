extends Node

func _ready() -> void:
	Game.flags = {}
	var world = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(world)
	Clock.paused = true
	for shot in [["day", 11, 583], ["sunset", 18, 1200], ["night", 21, 583], ["rain", 14, 1600]]:
		Clock.total_minutes = shot[1] * 60
		for _day in 365:
			if Clock.raining() == (shot[0] == "rain"): break
			Clock.total_minutes += 1440
		assert(Clock.raining() == (shot[0] == "rain"))
		world.build("street", Vector2(shot[2], 370))
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		var err := get_viewport().get_texture().get_image().save_png("user://%s.png" % shot[0])
		assert(err == OK)
	world.queue_free()
	# Let the audio mixer release stopped streams before engine shutdown.
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()
