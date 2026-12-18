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
	Game.flags={"w3q_area":"room102","w3q_x":240,"w3q_y":930}
	Clock.total_minutes=640
	var w=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await shot("morning")
	check(w.player.position.y<452,"recover save below door")
	for it in w.interactables:
		check(not w.paths.route(w.player.position,it.pos,it.r).is_empty(),"route to "+it.label)
	w.player.position=Vector2(240,410)
	Input.action_press("move_down")
	await get_tree().create_timer(1.1).timeout
	Input.action_release("move_down")
	check(w.player.position.y<452 and w.focus and w.focus.label=="Door","can't walk off the threshold")
	w.player.position=Vector2(232,228)
	Clock.set_hour(21)
	w._update_time()
	await shot("evening")
	w.overlay.home.pressed.emit()
	await get_tree().create_timer(5).timeout
	check(w.area=="street" and not w.player.busy,"exit around table")
	w.build("room102",Vector2(240,410))
	w._plum_juice()
	w._next_line()
	check(Game.flags.has("plum_day") and not w.player.busy,"kitchen memory releases player")
	w._open_shop("messages")
	get_viewport().gui_get_focus_owner().pressed.emit()
	while w.dialog.visible:w._next_line()
	check(w.ysort.has_node("daichi"),"invited friend present")
	await shot("visit")
	w._open_shop("paper")
	for i in [0,8,6,7]:
		w.GameNight.turn(w,i)
		await get_tree().process_frame
		await get_tree().process_frame
	check(w.GameNight.board().result.begins_with("You win"),"win a game against Daichi")
	await shot("notebook")
	w._close_shop()
	w._open_shop("pause")
	w._step_outside()
	await get_tree().create_timer(0.8).timeout
	check(w.area=="street" and not w.shop_panel.visible and not w.player.busy,"pause exit")
	for id in w.AREAS:
		if id in w.OUTDOOR:continue
		w.build(id,Vector2(3000,2000))
		var exit:Dictionary=w._indoor_exit()
		check(not exit.is_empty() and not w.paths.route(w.player.position,exit.pos,exit.r).is_empty(),"recover and leave "+id)
	w.queue_free()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(failures)
