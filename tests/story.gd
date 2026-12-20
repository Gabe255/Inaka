extends Node
## Season 1 end to end: daily routines, a story message played with real input, then every
## episode in order (each beat picked by place and time, then skipped, which must still keep
## everything it changes), Fumi's canonical passing, her letter, the places that remember.
const Story = preload("res://scripts/world3q/Story.gd")
const Schedules = preload("res://scripts/world3q/Schedules.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func at(day: int, hour: float) -> void:
	Clock.total_minutes = day * 1440 + int(hour * 60)

func press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	e = InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)
	await get_tree().process_frame

func _ready() -> void:
	Clock.seed = 1247
	at(0, 7.0)
	Game.flags = {"w3q_area": "street", "w3q_x": 583, "w3q_y": 380}
	for id in ["arrival", "welcome", "room"]: preload("res://scripts/world3q/Cinema.gd").complete(Game.flags, id)
	Game.appearance = CharacterPresets.make("player_stride").to_dict()
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(1.0).timeout
	var names: Array = w.npcs.map(func(n): return str(n.name))
	check("fumi" in names and "daichi" in names, "7am: Fumi and Daichi are out on the street (%s)" % str(names))
	check(Story.pick(Game.flags, "street", 0, 7.0, false) == "", "no story texts at 7am on day 1")
	# Routine change while you watch: Daichi leaves for class through his door.
	var daichi = w.npcs.filter(func(n): return n.name == "daichi")[0]
	at(0, 8.1)
	w.schedule_key = "street:7:false"
	w._sync_people()
	check(daichi.has_meta("leaving") and daichi.target == Schedules.exit_for("daichi", "street"), "Daichi heads for his door at 8")
	check(w.interactables.filter(func(it): return it.get("actor") == daichi).is_empty(), "you can't start talking to someone who's leaving")
	await get_tree().create_timer(10.0).timeout
	check(not is_instance_valid(daichi) or not daichi in w.npcs, "he's gone after walking off")
	check(Schedules.now("mika", 0, 23.0, false, Game.flags).get("area", "") == "danbini", "Mika works nights at the Danbini")
	check(Schedules.now("ren", 1, 15.0, false, Game.flags).get("doing", "").contains("day off"), "Ren's ramen shop is closed on Tuesdays")
	check(Schedules.now("hana", 5, 12.0, false, Game.flags).get("area", "") == "park", "Hana sketches in the park on weekends")

	# ------------------------------------------------ Episode 1's first message, played for real
	at(0, 19.0)
	w.story_check = 0.0
	w._story_tick(0.1)
	check(w.cinema_id == "story:ep1_text", "the first story message starts in the evening")
	await get_tree().process_frame
	await get_tree().process_frame
	check(w.player.busy and not w.overlay.visible, "the player is held during the scene (busy=%s overlay=%s)" % [w.player.busy, w.overlay.visible])
	var steps := 0
	while not w.cinema_id.is_empty() and steps < 120:
		await get_tree().create_timer(0.35).timeout
		await press("interact")
		steps += 1
	check(w.cinema_id.is_empty() and not w.player.busy, "the scene returns control (%d presses)" % steps)
	var texts: Array = Game.flags.get("story_messages", [])
	check(texts.size() == 2 and str(texts[1].text).contains("vegetables"), "both messages stay in the history")
	check(Story.done(Game.flags, "ep1_text"), "beat recorded")
	await get_tree().create_timer(3.5).timeout

	# ------------------------------------------------ the whole season, in order
	var day := 0
	var played := ["ep1_text"]
	for guard in 200:
		var i := Story.current(Game.flags)
		if i >= Story.EPISODES.size(): break
		var ep: Dictionary = Story.EPISODES[i]
		var next := ""
		for b in ep.beats:
			if not Story.done(Game.flags, b):
				var d: Dictionary = Story.BEATS[b]
				if d.has("after") and not Story.done(Game.flags, d.after): continue
				if d.has("also") and not Story.done(Game.flags, d.also): continue
				next = b
				break
		var d: Dictionary = Story.BEATS[next]
		var hour := float(d.hours[0]) + 0.5
		var area: String = d.area if d.area != "*" else "street"
		var picked := ""
		for tries in 12:
			at(day, hour)
			Game.flags.erase("story_today")
			picked = Story.pick(Game.flags, area, day, hour, Clock.raining())
			if picked == next: break
			day += 1
		check(picked == next, "Ep %d: %s becomes available in %s at %.1fh (day %d)" % [ep.n, next, area, hour, day + 1])
		if picked != next: break
		if w.area != area:
			w.build(area, w.player.global_position if area == w.area else Vector2(336, 400) if area in ["cafe", "danbini", "ramen_inside", "arcade_inside", "library", "room102"] else Vector2(760, 640))
			await get_tree().create_timer(0.4).timeout
		w.start_story(next)
		await get_tree().create_timer(0.3).timeout
		check(w.cinema_id == "story:" + next, "%s plays" % next)
		w.director.skip_all()
		await get_tree().process_frame
		check(Story.done(Game.flags, next) and w.cinema_id.is_empty() and not w.player.busy, "%s ends cleanly when skipped" % next)
		played.append(next)
	check(Game.flags.get("season1_complete", false), "Season 1 completes (%d beats)" % played.size())
	check(Game.flags.get("fumi_passed", false), "Fumi's passing is canonical")
	check(Game.flags.get("letters", []).any(func(l): return l.id == "fumi_letter" and str(l.text).contains("second one")), "Fumi's letter is kept")
	var mem: Array = Game.flags.get("hidden_memories", [])
	check(mem.has("fireworks_river") and mem.has("fumi_letter") and mem.has("until_tomorrow"), "memories reach Memory Lane")
	check(Game.flags.get("photo_memories", []).filter(func(p): return p.get("story", "") != "").size() >= 3, "story photos join the album")
	check(Story.progress_text(Game.flags).contains("complete"), "phone shows the season finished")

	# ------------------------------------------------ after: the world remembers
	at(day + 1, 9.0)
	check(Schedules.now("fumi", day + 1, 9.0, false, Game.flags).is_empty(), "Fumi no longer appears in any routine")
	w.build("street", Vector2(700, 420))
	await get_tree().create_timer(0.5).timeout
	check(w.npcs.filter(func(n): return n.name == "fumi").is_empty(), "her porch is empty")
	check(w.interactables.any(func(it): return it.label == "Fumi's porch"), "you can still look at Fumi's porch")
	w.build("room102", Vector2(240, 410))
	await get_tree().create_timer(0.5).timeout
	check(w.interactables.any(func(it): return it.label == "Fumi's letter"), "her letter can be read again in Room 102")
	var rows := VBoxContainer.new()
	add_child(rows)
	preload("res://scripts/ui/Pocket.gd").messages(w, rows)
	var found := false
	for c in rows.find_children("*", "Label", true, false):
		if (c as Label).text.contains("it's Fumi"): found = true
	check(found, "Daichi's message is still in your phone's history")
	for stream in w.find_children("*", "AudioStreamPlayer", true, false):
		stream.stop()
	await get_tree().create_timer(0.5).timeout
	rows.queue_free()
	w.queue_free()
	await get_tree().create_timer(0.5).timeout
	print("RESULT story ", failures, " failures")
	get_tree().quit(failures)
