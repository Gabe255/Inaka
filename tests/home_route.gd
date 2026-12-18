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
	Game.flags={"w3q_area":"station","w3q_x":768,"w3q_y":420}
	Game.appearance=CharacterPresets.make("player_denim").to_dict()
	var w=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await shot("station")
	check(w.area=="station" and w.overlay.home.is_visible_in_tree(),"route offered on arrival")
	w.overlay.home.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	check(absf(w.player.velocity.length()-88.0)<1 and w.player.spr.anim=="walk","relaxed walk")
	Input.action_press("move_left")
	await get_tree().create_timer(0.2).timeout
	Input.action_release("move_left")
	check(w.pending_spot.is_empty() and w.player.target==null,"manual override")
	w._open_shop("map")
	await shot("directions")
	var button=get_viewport().gui_get_focus_owner()
	check(button is Button and button.text.contains("Room 102"),"map focuses home")
	button.pressed.emit()
	for i in 300:
		await get_tree().create_timer(0.1).timeout
		if w.area=="room102" and not w._transit:break
	print(w.area," ",w.player.position," ",w.player.target)
	check(w.area=="room102" and not w.player.busy,"station exit to apartment")
	w.queue_free()
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(failures)
