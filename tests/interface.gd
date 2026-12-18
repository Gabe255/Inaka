extends Node
var failures := 0

func check(ok: bool, title: String) -> void:
	print("PASS " if ok else "FAIL ", title)
	if not ok: failures += 1

func capture(id: String) -> void:
	await get_tree().create_timer(0.36).timeout
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png("user://"+id+".png")==OK,id)

func _ready() -> void:
	Game.flags = {}
	Clock.total_minutes = 620
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(0.72).timeout
	Clock.paused = false
	w._open_shop("phone")
	await capture("phone")
	var grid = w.shop_content.find_child("Apps",true,false)
	check(grid!=null and grid.get_child_count()>=9 and grid.get_child(0).has_focus(),"phone grid and focus")
	if grid:
		grid.get_child(0).pressed.emit()
		await capture("messages")
		check(w.shop_mode=="messages","open Mochi")
		var event := InputEventAction.new()
		event.action = "cancel"
		event.pressed = true
		w._unhandled_input(event)
		check(w.shop_mode=="phone" and Clock.paused,"back to phone")
	w._close_shop()
	check(not Clock.paused and not w.player.busy,"phone restores walking")
	for panel in ["pause","phone","messages","weather","journal","music","feed","photos","bag","cafe","map","seeds"]:
		w._open_shop(panel)
		await get_tree().create_timer(0.27).timeout
		# The headless dummy renderer reports inflated font heights.
		if DisplayServer.get_name()=="headless": continue
		check(w.shop_panel.position.y>=0 and w.shop_panel.get_global_rect().end.y<=756 and w.shop_panel.get_global_rect().end.x<=1344,"fits "+panel)
		w._close_shop()
	w._close_shop()
	w._open_shop("photos")
	Game.flags.photo_memories = []
	await w._photo_memory()
	if DisplayServer.get_name()=="headless":
		check(Game.flags.photo_memories.is_empty(),"no false photo on capture failure")
	else:
		await w._photo_memory()
		var album: Array = Game.flags.photo_memories
		check(album.size()==2 and album[0].file!=album[1].file and FileAccess.file_exists(album[1].file),"distinct local pictures")
		await capture("album")
	w.queue_free()
	await get_tree().create_timer(0.45).timeout
	get_tree().quit(failures)
