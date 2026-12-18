extends Node
var failures := 0

func check(ok: bool,label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures += 1

func shot(id: String) -> void:
	await get_tree().create_timer(0.35).timeout
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png("user://"+id+".png")==OK,id)

func _ready() -> void:
	var s = load("res://scenes/Studio.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var menu: OptionButton = s.outfit_btn
	var bad := CharacterCatalog.sheets().duplicate(true)
	bad.pivot = [48.0,88.0]
	bad.anims.walk = [10.0]
	var errors := CharacterCatalog.validate_hd(bad,{"items":[{"id":"bad","files":{"main":"res://assets/ui/pocket_map.png"}}]})
	check(errors.size()==3,"reject wrong foot, animation and atlas dimensions")
	menu.item_selected.emit(1)
	check(s.look.get_item("outer")=="hd_outer_zip_hoodie","street layers compatible")
	menu.item_selected.emit(2)
	check(s.look.get_item("top")=="hd_top_tee" and s.look.get_item("bottom")=="hd_bottom_baggy" and s.look.get_item("outer")=="","second outfit keeps shirt and pants")
	check(s.has_method("_compare"),"street comparison available")
	if s.has_method("_compare"):
		await shot("studio")
		s._compare()
		await shot("weekend")
		s._save_look()
		menu.item_selected.emit(1)
		await shot("street")
		s._load_look()
		check(s.look.get_item("outer")=="" and s.look.family()=="hd","load weekend")
		for i in 4:
			s._turn(1)
			s.spr.play("walk")
			for part in s.spr._layers:
				check(part.sprite.frame==s.spr.current_frame() and part.sprite.offset==Vector2(-48,-92),"shared foot pivot and frame")
		var hana := CharacterPresets.ids().find("hana")
		s.preset_btn.select(hana)
		s.preset_btn.item_selected.emit(hana)
		s._save_look()
		s.preset_btn.select(0)
		s.preset_btn.item_selected.emit(0)
		s._load_look()
		menu.item_selected.emit(2)
		check(not s.look.uses_sheet() and s.look.get_item("hair")=="hair_long" and s.look.get_item("outer")=="outer_jacket","edit reloaded Hana without losing identity")
	var gold := CharacterPresets.ids().find("player_gold")
	s.preset_btn.select(gold)
	s.preset_btn.item_selected.emit(gold)
	s._color("head",1)
	s._color("bottom",1)
	s._save_look()
	s._load_look()
	check(s.look.get_item("sheet")=="sheet_player_gold" and s.look.color("head")==Color("#ff9372") and s.look.color("bottom")==Color("#b3d6ff"),"save both accents without losing compact sheet")
	await shot("gold")
	s.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
