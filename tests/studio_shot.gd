extends SceneTree
## Renders the Studio with each preset plus a sheet of every preset in 4 directions. Screens -> scratchpad/inaka/
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/inaka/"
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	await process_frame
	var st = load("res://scenes/Studio.tscn").instantiate()
	root.add_child(st)
	for k in 6: await process_frame
	await _shot("studio_player_m")
	st.preset_btn.select(2); st.preset_btn.item_selected.emit(2)
	st._turn(1)
	for k in 4: await process_frame
	await _shot("studio_hana_left")
	st.queue_free()
	# cast lineup: 7 presets x 4 directions at 2x, plus walk frames
	var bg := ColorRect.new(); bg.color = Color("#a8c3a0"); bg.size = Vector2(1344, 756); root.add_child(bg)
	var ids := CharacterPresets.ids()
	for i in ids.size():
		for d in 4:
			var s := LayeredSprite.new()
			root.add_child(s)
			s.set_appearance(CharacterPresets.make(ids[i]))
			s.face(["down", "left", "right", "up"][d])
			s.play("idle")
			s.scale = Vector2(2, 2)
			s.position = Vector2(80 + i * 182 + (d % 2) * 80, 230 + (d / 2) * 220)
			s.set_process(false)
	for k in 3: await process_frame
	await _shot("cast_lineup")
	quit()
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + n + ".png")
	print("shot ", n)
