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
	check(s.look.get_item("sheet")=="sheet_player_denim","Studio opens on playable male")
	s.preset_btn.select(0)
	s.preset_btn.item_selected.emit(0)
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
	Game.flags = {"w3q_area":"street","keepsake":42}
	Game.appearance = CharacterPresets.make("player_gold").to_dict()
	check(Save.save(0),"legacy save")
	Game.flags = {}
	s.look = CharacterPresets.make("player_stride")
	s.look.colors.head = "#ff9372"
	s._use()
	Game.appearance = {}
	check(Save.load_slot(0)=="ok" and Game.flags.get("keepsake")==42 and Game.appearance.colors.head=="#ff9372","title Studio survives Continue without resetting progress")
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	check(w.player.spr._motion!=null and w.player.spr.appearance.color("head")==Color("#ff9372"),"loaded actor uses tinted Stride")
	w.queue_free()
	for old in ["player_gold","player_m","player_stride"]:
		var previous := CharacterPresets.make(old).to_dict()
		check(CharacterPresets.player(previous,"boy",{}).get_item("sheet")=="sheet_player_denim","old default displays Denim")
		check(CharacterPresets.player(previous,"boy",{"studio_selected":true}).get_item("sheet")=="sheet_"+old,"explicit legacy choice retained")
	check(CharacterPresets.player({},"girl",{}).get_item("sheet")=="sheet_player_f","female fallback intact")
	s.queue_free()
	await get_tree().create_timer(0.6).timeout
	await get_tree().process_frame
	get_tree().quit(failures)
