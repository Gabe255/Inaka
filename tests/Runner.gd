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
