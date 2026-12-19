extends Node
## Automated checks with real assertions. Run:
##   godot --path . res://tests/runner.tscn          (prints PASS/FAIL per check, exits 1 on any failure)
## Each suite is a method named test_*; suites may be async.
var fails := 0
var passes := 0
var _suite := ""

func ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
		print("FAIL [%s] %s" % [_suite, what])

func eq(a, b, what: String) -> void:
	ok(a == b, "%s (got %s, want %s)" % [what, str(a), str(b)])

func _ready() -> void:
	var only := OS.get_environment("ONLY")
	for m in get_method_list():
		var n: String = m["name"]
		if n.begins_with("test_") and (only == "" or only in n):
			_suite = n
			var before := fails
			await call(n)
			print(("PASS " if fails == before else "FAILED ") + n)
	print("RESULT %d passed, %d failed" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------------------------------------
func test_clock_midnight() -> void:
	Clock.total_minutes = 0
	Clock.set_hour(23.5)
	var days := [0]
	var cb := func(_d): days[0] += 1
	Clock.day_changed.connect(cb)
	Clock.advance(60)      # 23:30 -> 00:30
	eq(days[0], 1, "one day_changed when crossing midnight")
	eq(Game.day, 2, "day is 2 after midnight")
	eq(Clock.hour_i(), 0, "hour wraps to 0")
	Clock.advance(60 * 24 * 3)
	eq(days[0], 4, "three more days fire three signals")
	Clock.day_changed.disconnect(cb)

func test_sleep_rollover() -> void:
	Clock.total_minutes = 0
	Clock.set_hour(1.0)           # 1 AM day 1
	Game.sleep_until(8.0)
	eq(Game.day, 1, "sleeping 1 AM -> 8 AM stays on the same date")
	eq(Clock.hour_i(), 8, "woke at 8")
	Clock.set_hour(23.0)
	Game.sleep_until(8.0)
	eq(Game.day, 2, "sleeping 11 PM -> 8 AM is the next day, exactly once")
	Game.sleep_until(8.0)          # already 8:00 -> means tomorrow
	eq(Game.day, 3, "sleeping at 8 AM until 8 AM is a full day")

func test_legacy_hour_setter() -> void:
	Clock.total_minutes = 0
	Clock.set_hour(22.0)
	Game.hour += 3.0               # bath at 10 PM + 3 h -> 1 AM next day
	eq(Game.day, 2, "advancing past midnight through Game.hour moves the date")
	eq(Clock.hour_i(), 1, "and the hour")

func test_seasons() -> void:
	Clock.total_minutes = 0
	eq(Clock.season(), "Spring", "starts in spring")
	Clock.advance(Clock.MIN_PER_DAY * 7)
	eq(Clock.season(), "Summer", "7 days later is summer")
	Clock.advance(Clock.MIN_PER_DAY * 21)
	eq(Clock.season(), "Spring", "four seasons later is spring again")
	eq(Clock.year(), 2, "and year 2")

func test_weather_deterministic() -> void:
	Clock.seed = 99
	var a := []
	for d in 40: a.append(Clock.forecast(d))
	var b := []
	for d in 40: b.append(Clock.forecast(d))
	eq(a, b, "same seed gives the same forecast")
	var kinds := {}
	for f in a: kinds[f["kind"]] = true
	ok(kinds.size() >= 3, "forecast has variety over 40 days: %s" % str(kinds.keys()))
	# snow only in winter
	for d in 40:
		var f: Dictionary = a[d]
		if f["kind"] == "snow":
			eq(int(d / 7) % 4, 3, "snow only in winter (day %d)" % d)

func test_no_talk_grind() -> void:
	Game.hearts = {}
	Game.seen = {}
	Game.flags.erase("met_mika")
	Talk.lines_for("mika")
	eq(Game.hearts.get("mika", 0), 1, "first meeting is a shared moment")
	for i in 30:
		Talk.lines_for("mika")
	ok(Game.hearts.get("mika", 0) <= 1 + Talk.AGAIN["mika"].size(), "talking 30 times can't grind past the number of distinct chats")

func test_fumi_persists() -> void:
	Game.flags["met_fumi"] = true
	Clock.set_hour(9.0)
	ok(Scenes.people_in("home_street").any(func(p): return p["id"] == "fumi"), "Fumi sweeps Sakura Heights in the morning after the intro")
	Clock.set_hour(16.0)
	ok(Scenes.people_in("ramen_street").any(func(p): return p["id"] == "fumi"), "Fumi is at the bathhouse in the afternoon")

func test_seasonal_lines() -> void:
	var spot: Dictionary = Scenes.DATA["home_street"]["spots"].filter(func(s): return s["prompt"] == "Cherry tree")[0]
	Clock.total_minutes = 0
	ok("spring" in str(Scenes.spot_lines(spot)), "spring text in spring")
	Clock.advance(Clock.MIN_PER_DAY * 21)
	ok(not "spring" in str(Scenes.spot_lines(spot)), "no spring text in winter")

func test_save_roundtrip_and_recovery() -> void:
	var slot := 3
	for p in [Save.path(slot), Save.path(slot) + ".bak"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	Clock.total_minutes = 5000
	Game.flags = {"met_fumi": true}
	Game.hearts = {"hana": 2}
	ok(Save.save(slot), "first save writes")
	Clock.total_minutes = 7000
	ok(Save.save(slot), "second save writes (first becomes the backup)")
	ok(FileAccess.file_exists(Save.path(slot) + ".bak"), "backup kept")
	Clock.total_minutes = 0
	Game.flags = {}
	eq(Save.load_slot(slot), "ok", "loads")
	eq(Clock.total_minutes, 7000, "clock restored")
	eq(Game.flags.get("met_fumi"), true, "flags restored")
	# damage the main file: load falls back to the backup and nothing is deleted
	var f := FileAccess.open(Save.path(slot), FileAccess.WRITE); f.store_string("{broken"); f.close()
	eq(Save.load_slot(slot), "recovered", "damaged save recovers from backup")
	eq(Clock.total_minutes, 5000, "backup's clock")
	ok(FileAccess.file_exists(Save.path(slot)), "damaged file not deleted")
	# unknown sections from newer builds survive a re-save
	var d := Save.peek(slot)
	d["future_feature"] = {"x": 1}
	f = FileAccess.open(Save.path(slot), FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
	Save.load_slot(slot)
	Save.save(slot)
	eq(Save.peek(slot).get("future_feature", {}).get("x"), 1, "unknown section preserved")

func test_input_actions() -> void:
	for a in Settings.ACTIONS:
		ok(InputMap.has_action(a), "action %s exists" % a)
	var ev := InputEventJoypadButton.new(); ev.button_index = JOY_BUTTON_A; ev.pressed = true
	ok(InputMap.action_has_event("interact", ev), "pad A interacts")
	var k := InputEventKey.new(); k.physical_keycode = KEY_W
	ok(InputMap.action_has_event("move_up", k), "W moves up")


func test_character_catalog_valid() -> void:
	var p := CharacterCatalog.validate()
	eq(p, [], "catalog validator finds no problems")
	ok(CharacterCatalog.data().items.size() >= 40, "catalog has 40+ items")
	for s in CharacterCatalog.required():
		ok(not CharacterCatalog.items_for(s).is_empty(), "required slot %s has items" % s)


func test_character_presets_and_layers() -> void:
	for id in CharacterPresets.ids():
		if id == "player_m_hd": continue
		ok(CharacterPresets.make(id).uses_sheet(), "%s uses the director's sheet" % id)
		var a := CharacterPresets.make_layered(id)
		for s in CharacterCatalog.required():
			ok(a.get_item(s) != "", "%s has required %s" % [id, s])
		for s in a.items:
			ok(CharacterCatalog.has(a.get_item(s)), "%s item %s exists" % [id, a.get_item(s)])
	var hana := CharacterPresets.make_layered("hana")
	eq(hana.get_item("bottom"), "", "pinafore excludes a separate bottom")
	var spr := LayeredSprite.new()
	add_child(spr)
	spr.set_appearance(CharacterPresets.make_layered("player_m"))
	ok(spr.layer_count() >= 10, "player_m builds 10+ layers (%d)" % spr.layer_count())
	spr.face("up"); spr.play("walk")
	spr._t = 0.0; spr._apply_frame()
	eq(spr.current_frame(), 3 * 10 + 3, "walking up starts at row 3, column 3")
	# every layer shares the one clock
	var frames := {}
	for l in spr._layers: frames[l.sprite.frame] = true
	eq(frames.size(), 1, "all layers on the same frame")
	# draw order: hair front above body when facing down, backpack above body when facing up
	spr.face("down")
	var z := {}
	for l in spr._layers: z["%s/%s" % [l.slot, l.part]] = l.sprite.z_index
	ok(z["hair/front"] > z["body/main"], "front hair over body (down)")
	ok(z["back_item/main"] < z["body/main"], "backpack behind body (down)")
	spr.face("up")
	for l in spr._layers: z["%s/%s" % [l.slot, l.part]] = l.sprite.z_index
	ok(z["back_item/main"] > z["outer/main"], "backpack over jacket (up)")
	eq(LayeredSprite.dir_from_vector(Vector2(1, 1)), "right", "diagonal down-right faces right")
	eq(LayeredSprite.dir_from_vector(Vector2(0.3, -1)), "up", "mostly-up faces up")
	spr.queue_free()


func test_hd_layers() -> void:
	var a := CharacterPresets.make_hd()
	eq(a.family(), "hd", "mix & match look uses the hand-drawn set")
	var spr := LayeredSprite.new(); add_child(spr)
	spr.set_appearance(a)
	eq(spr.layer_count(), 7, "7 hand-drawn layers")
	var body_tex := ""
	for l in spr._layers: if l.slot == "body": body_tex = l.sprite.texture.resource_path
	ok(body_tex.ends_with("_nolegs.png"), "pants hide the body's legs")
	spr.face("down"); spr.play("walk"); spr._t = 0.0; spr._apply_frame()
	eq(spr.current_frame(), 2, "hd layers use the 9-column sheet frames")
	var z := {}
	for l in spr._layers: z[l.slot] = l.sprite.z_index
	ok(z["outer"] > z["top"] and z["top"] > z["body"] and z["hair"] > z["outer"], "body < tee < hoodie < hair")
	a.items.erase("outer"); spr.set_appearance(a)
	eq(spr.layer_count(), 6, "taking the hoodie off removes one layer")
	var mixed := CharacterPresets.make_hd(); mixed.items["bottom"] = "bottom_cargo"; mixed.fill_required()
	ok(not mixed.items.has("bottom"), "code-drawn pieces never mix into the hand-drawn set")
	ok(CharacterAppearance.from_dict(CharacterPresets.make_hd().to_dict()).family() == "hd", "mix & match look saves and loads")
	spr.queue_free()


func test_cast_sheets() -> void:
	for id in CharacterPresets.ids():
		if id == "player_m_hd": continue
		var it := CharacterCatalog.item("sheet_" + id)
		ok(not it.is_empty(), "sheet for %s in manifest" % id)
		var t: Texture2D = CharacterCatalog.texture("sheet_" + id, "main")
		eq(Vector2i(t.get_size()), Vector2i(96 * 9, 96 * 4), "%s sheet is 9x4 frames of 96" % id)
		# every frame has a character in it, feet near the baseline
		var img := t.get_image()
		for row in 4:
			for col in 9:
				var used := img.get_region(Rect2i(col * 96, row * 96, 96, 96)).get_used_rect()
				ok(used.size.y > 40 and used.end.y >= 88 and used.end.y <= 96, "%s r%d c%d has a sprite on the baseline (%s)" % [id, row, col, used])
	var spr := LayeredSprite.new(); add_child(spr)
	spr.set_appearance(CharacterPresets.make("hana"))
	eq(spr.layer_count(), 1, "sheet look is one layer")
	spr.face("left"); spr.play("walk"); spr._t = 0.0; spr._apply_frame()
	eq(spr.current_frame(), 1 * 9 + 2, "walk left starts at row 1, column 2")
	var d := CharacterAppearance.from_dict(CharacterPresets.make("ren").to_dict())
	eq(d.get_item("sheet"), "sheet_ren", "sheet look survives save/load")
	spr.queue_free()


func test_appearance_persistence() -> void:
	var a := CharacterPresets.make_layered("daichi")
	var d := a.to_dict()
	var b := CharacterAppearance.from_dict(JSON.parse_string(JSON.stringify(d)))
	eq(b.items, a.items, "appearance items round-trip through JSON")
	eq(b.colors, a.colors, "appearance colors round-trip")
	var bad := CharacterAppearance.from_dict({"v": 1, "items": {"hair": "hair_does_not_exist", "top": "shoes_boots", "nope": "x"}, "colors": {"hair": "not a color"}})
	ok(bad.get_item("hair") != "hair_does_not_exist" and CharacterCatalog.has(bad.get_item("hair")), "unknown hair id falls back safely")
	ok(bad.get_item("top") != "shoes_boots", "item in the wrong slot is rejected")
	ok(not bad.items.has("nope") and not bad.colors.has("hair"), "unknown slot and bad color dropped")
	var sp := LayeredSprite.new()
	add_child(sp)
	var ghost := CharacterAppearance.new(); ghost.items = {"hair": "missing_hair_xyz"}
	sp.appearance = ghost; sp._build()
	var miss := false
	for l in sp._layers: miss = miss or l.missing
	ok(miss, "missing asset shows a marked placeholder layer")
	sp.queue_free()
	Game.appearance = a.to_dict()
	ok(Save.save(3), "save with appearance")
	Game.appearance = {}
	Save.load_slot(3)
	eq(Game.appearance.get("items", {}), a.items, "appearance restored from save")


func test_save_safety() -> void:
	var p := Save.path(2)
	ok(Save.save(2), "create fixture")
	var data := Save.peek(2)
	data.story.next_episode = {"id": "spring"}
	data.clock.calendar_notes = ["festival"]
	_write_fixture(p, data)
	eq(Save.load_slot(2), "ok", "read extended version one")
	ok(Save.save(2), "resave extended fields")
	eq(Save.peek(2).story.next_episode.id, "spring", "story extensions survive")
	eq(Save.peek(2).clock.calendar_notes, ["festival"], "clock extensions survive")
	var good := FileAccess.get_file_as_string(p + ".bak")
	data.story.flags = []
	_write_fixture(p, data)
	eq(Save.load_slot(2), "recovered", "invalid provider type uses backup")
	ok(Save.save(2), "repair primary")
	eq(FileAccess.get_file_as_string(p + ".bak"), good, "retain verified backup")
	var original := FileAccess.get_file_as_string(p)
	var block := p + ".bak.next"
	eq(DirAccess.make_dir_absolute(block), OK, "block staging path")
	ok(not Save.save(2) and not Save.last_error.is_empty(), "report backup failure")
	eq(FileAccess.get_file_as_string(p), original, "failed rotation leaves primary")
	eq(FileAccess.get_file_as_string(p + ".bak"), good, "failed rotation leaves backup")
	eq(DirAccess.remove_absolute(block), OK, "release staging path")
	ok(Save.save(2) and Save.last_error.is_empty(), "retry after failure")
	_write_fixture(p, {"version": Save.VERSION + 1})
	eq(Save.load_slot(2), "", "reject future schema")
	ok(not Save.save(2), "protect future slot")
	eq(Save.peek(2).version, Save.VERSION + 1, "future data untouched")
	_write_fixture(p, JSON.parse_string(original))


func _write_fixture(p: String, data: Dictionary) -> void:
	var file := FileAccess.open(p, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
