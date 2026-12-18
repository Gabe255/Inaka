extends Node
var failures := 0

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func shot(id: String) -> void:
	await get_tree().create_timer(0.65).timeout
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png("user://"+id+".png")
	check(err==OK,id)

func _ready() -> void:
	Clock.seed=1247
	Game.flags={"intro_pending":true,"moving_day_train":true,"w3q_area":"station","w3q_x":768,"w3q_y":420}
	Game.appearance=CharacterPresets.make("player_stride").to_dict()
	var w=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await shot("train")
	check(w.journey_active and Clock.raining() and Clock.paused,"rainy ride")
	w._finish_journey()
	w._finish_journey()
	await shot("station")
	check(w.cinema_id=="arrival" and not w.journey_active,"Daichi after skip")
	w._finish_cinema()
	await get_tree().create_timer(0.75).timeout
	await shot("welcome")
	check(w.area=="street" and w.cinema_id=="welcome","arrive with Daichi at Fumi")
	w._finish_cinema()
	await shot("street")
	check(not w.player.busy and Game.flags.get("met_fumi",false),"free to explore")
	w.go("room102",Vector2(240,410),"up")
	await get_tree().create_timer(0.8).timeout
	check(w.cinema_id=="room","room introduction")
	w._finish_cinema()
	w._check_intro()
	check(w.cinema_id=="" and not w.player.busy and not Game.flags.intro_pending,"no repeated introduction")
	w.queue_free()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(failures)
