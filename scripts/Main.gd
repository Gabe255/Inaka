extends Node

const Checkpoint := preload("res://scripts/core/StreetCheckpoint.gd")
## Title screen, the current place, the clock, conversations, fades and sound.

var world: Node2D
var ui: CanvasLayer
var fade: ColorRect
var clock: Label
var place: Label
var goal: Label
var box: PanelContainer
var who: Label
var line: Label
var title_ui: Control
var lines := []
var _done := Callable()
var _typing := 0.0
var _busy := false
var music: AudioStreamPlayer
var amb: AudioStreamPlayer
var rain_snd: AudioStreamPlayer
var sfx: AudioStreamPlayer
var steps := []

func _ready() -> void:
	randomize()
	_make_ui()
	_make_audio()
	_show_title()

# ---------------- UI ----------------
func _label(size: int, col := Color(1, 0.97, 0.93)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.2, 0.9))
	l.add_theme_constant_override("outline_size", 7)
	return l

func _panel_style(a := 0.86) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.12, 0.24, a)
	sb.border_color = Color(1, 0.78, 0.86, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

func _make_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _panel_style(0.7))
	top.position = Vector2(18, 16)
	var v := VBoxContainer.new()
	top.add_child(v)
	clock = _label(24)
	place = _label(18, Color(1, 0.8, 0.88))
	v.add_child(clock)
	v.add_child(place)
	ui.add_child(top)
	goal = _label(18, Color(1, 0.95, 0.8))
	goal.position = Vector2(22, 104)
	goal.size = Vector2(700, 30)
	ui.add_child(goal)
	top.name = "Top"
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style())
	box.position = Vector2(140, 580)
	box.custom_minimum_size = Vector2(1064, 150)
	box.size = Vector2(1064, 150)
	var bv := VBoxContainer.new()
	box.add_child(bv)
	who = _label(24, Color(1, 0.72, 0.84))
	line = _label(26)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(1010, 80)
	bv.add_child(who)
	bv.add_child(line)
	box.visible = false
	ui.add_child(box)
	fade = ColorRect.new()
	fade.color = Color(0.05, 0.03, 0.1, 1)
	fade.size = Vector2(1344, 756)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)

func _process(d: float) -> void:
	if clock:
		clock.text = "%s · Day %d   %s%s" % [Game.season(), Game.day, Game.clock_text(), "   · Rain" if Game.raining() else ""]
	if world:
		place.text = Scenes.DATA[world.id]["title"]
		goal.text = "Goal: " + Game.objective()
	if box.visible and _typing < 1.0:
		_typing = minf(1.0, _typing + d * 60.0 / maxf(1.0, line.text.length()))
		line.visible_ratio = _typing
	_audio_tick(d)
	# a very late night ends on its own
	if world and not _busy and Game.hour >= 2.5 and Game.hour < 5.0:
		_pass_out()

func busy() -> bool:
	return _busy or box.visible

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("studio"):
		get_tree().change_scene_to_file("res://scenes/Studio.tscn")
		return
	if not box.visible:
		return
	var press: bool = (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) \
		or e.is_action_pressed("act")
	if press:
		get_viewport().set_input_as_handled()
		if _typing < 1.0:
			_typing = 1.0
			line.visible_ratio = 1.0
		else:
			_next_line()

# ---------------- title ----------------
func _show_title() -> void:
	Game.paused = true
	var bg := TextureRect.new()
	bg.texture = load("res://assets/scenes/home_street/sunset.jpg")
	title_ui = Control.new()
	title_ui.size = Vector2(1344, 756)
	title_ui.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.05, 0.2, 0.35)
	shade.size = Vector2(1344, 756)
	title_ui.add_child(shade)
	var t := _label(96, Color(1, 0.93, 0.96))
	t.text = "INAKA"
	t.add_theme_constant_override("outline_size", 16)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(1344, 120)
	t.position = Vector2(0, 150)
	title_ui.add_child(t)
	var s := _label(28, Color(1, 0.82, 0.9))
	s.text = "a cozy city story"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.size = Vector2(1344, 40)
	s.position = Vector2(0, 262)
	title_ui.add_child(s)
	var q := _label(26)
	q.text = "Who are you?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.size = Vector2(1344, 40)
	q.position = Vector2(0, 390)
	title_ui.add_child(q)
	var i := 0
	for opt in [["boy", "Play as him"], ["girl", "Play as her"]]:
		var b := Button.new()
		b.text = opt[1]
		b.add_theme_font_size_override("font_size", 30)
		b.add_theme_stylebox_override("normal", _panel_style(0.8))
		b.add_theme_stylebox_override("hover", _panel_style(0.95))
		b.add_theme_stylebox_override("pressed", _panel_style(1.0))
		b.size = Vector2(300, 70)
		b.position = Vector2(352 + i * 340, 450)
		var look: String = opt[0]
		b.pressed.connect(func(): _start(look))
		title_ui.add_child(b)
		var f := Figure.new().setup(look)
		f.position = Vector2(502 + i * 340, 640)
		title_ui.add_child(f)
		i += 1
	# new M1 work, reachable from the title (the legacy story above keeps working)
	var j := 0
	for opt in [["Character Studio", "res://scenes/Studio.tscn"], ["Sakura Heights", "res://scenes/Street3Q.tscn"]]:
		var nb := Button.new()
		nb.text = opt[0]
		nb.add_theme_font_size_override("font_size", 20)
		nb.add_theme_stylebox_override("normal", _panel_style(0.55))
		nb.add_theme_stylebox_override("hover", _panel_style(0.85))
		nb.size = Vector2(260, 44)
		nb.position = Vector2(1344 - 280, 20 + j * 54)
		var path: String = opt[1]
		if path.ends_with("Street3Q.tscn"):
			nb.name = "ContinueStreet"
			if Save.exists(0):
				nb.text = "Continue"
				var data := Save.peek(0)
				if Checkpoint.problem(data).is_empty() and data.story.flags.w3q_area == "room102":
					nb.text = "Continue · Room 102"
			nb.pressed.connect(_open_street)
		else:
			nb.pressed.connect(func(): get_tree().change_scene_to_file(path))
		title_ui.add_child(nb)
		j += 1
	ui.add_child(title_ui)
	title_ui.get_node("ContinueStreet").grab_focus()
	ui.move_child(fade, -1)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 1.0)

func _open_street(confirmed := false) -> void:
	if Save.exists(0):
		var reason := Checkpoint.problem(Save.peek(0))
		if not reason.is_empty():
			_save_notice(reason)
			return
		if not confirmed and Save.needs_recovery(0):
			var prompt := ConfirmationDialog.new()
			prompt.title = "Recover your game?"
			prompt.dialog_text = "The latest save is damaged. Continue from the previous checkpoint?"
			prompt.ok_button_text = "Use backup"
			title_ui.add_child(prompt)
			prompt.confirmed.connect(_open_street.bind(true))
			prompt.visibility_changed.connect(func():
				if not prompt.visible: prompt.queue_free())
			prompt.popup_centered()
			return
		if Save.load_slot(0, confirmed).is_empty():
			_save_notice(Save.last_error)
			return
	if not Game.pending_look.is_empty():
		Game.appearance = Game.pending_look
		Game.pending_look = {}
	if get_tree().change_scene_to_file("res://scenes/Street3Q.tscn") != OK:
		_save_notice("Couldn't open Sakura Heights.")


func _save_notice(message: String) -> void:
	var notice := AcceptDialog.new()
	notice.title = "Sakura Heights"
	notice.dialog_text = message
	title_ui.add_child(notice)
	notice.visibility_changed.connect(func():
		if not notice.visible: notice.queue_free())
	notice.popup_centered()


func _start(look: String) -> void:
	Game.look = look
	sfx_play("blip")
	_busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.8)
	tw.tween_callback(func():
		title_ui.queue_free()
		_load_place("station", 820)
		Game.paused = false
		_busy = false
		var t2 := create_tween()
		t2.tween_property(fade, "color:a", 0.0, 1.2)
		t2.tween_callback(func(): say([
			"Spring. New city. New start.",
			"Grandma's old friend owns an apartment near here: Sakura Heights.",
			"Walk with the arrow keys or A and D, or just tap where you want to go. Press E or tap things to use them.",
		])))

# ---------------- places ----------------
func _load_place(id: String, x: float) -> void:
	if world:
		world.queue_free()
	world = preload("res://scripts/World.gd").new()
	add_child(world)
	move_child(world, 0)
	world.setup(id, x, self)
	_set_ambience()

func go(id: String, x: float) -> void:
	if _busy:
		return
	_busy = true
	sfx_play("door" if Scenes.DATA[id]["indoor"] or Scenes.DATA[world.id]["indoor"] else "step")
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func():
		_load_place(id, x)
		var t2 := create_tween()
		t2.tween_property(fade, "color:a", 0.0, 0.45)
		t2.tween_callback(func(): _busy = false; _on_arrive(id)))

func _on_arrive(id: String) -> void:
	if id == "room" and not Game.flags.get("room_seen", false):
		Game.flags["room_seen"] = true
		say(["So this is it. Small, but the window's huge.", "The bed's already made. Grandma Fumi must have done it."])

# ---------------- talking ----------------
func say(ls: Array, done := Callable()) -> void:
	lines = ls.duplicate()
	_done = done
	box.visible = true
	_next_line()

func _next_line() -> void:
	if lines.is_empty():
		box.visible = false
		if _done.is_valid():
			var c := _done
			_done = Callable()
			c.call()
		return
	var s: String = lines.pop_front()
	var i := s.find(": ")
	if i > 0 and i < 16:
		who.text = s.substr(0, i)
		line.text = s.substr(i + 2)
	else:
		who.text = ""
		line.text = s
	_typing = 0.0
	line.visible_ratio = 0.0
	sfx_play("blip")

func talk(pid: String) -> void:
	var first: bool = not Game.flags.get("met_" + pid, false)
	var ls := Talk.lines_for(pid)
	if pid == "fumi" and first:
		say(ls, func(): world.remove_person("fumi"))
	else:
		say(ls)

# ---------------- things to do ----------------
func action(what: String) -> void:
	match what:
		"drink":
			sfx_play("can")
			say([["Ka-chunk. A warm can of milk tea. Perfect.", "Ka-chunk. Canned coffee. The official drink of the night.", "You get a peach soda. It's pink. It's perfect."][randi() % 3]])
		"store":
			say(["The store is warm and way too bright. Someone is restocking the onigiri.",
				"You grab a melon bread for tomorrow morning."])
		"ramen":
			if Scenes.people_in("ramen_street").any(func(p): return p["id"] == "ren"):
				talk("ren")
			else:
				say(["A sign hangs on the curtain: OPEN 5 PM – 1 AM."])
		"bath":
			if Game.hour >= 15.0 and Game.hour < 23.5:
				say(["You soak in the hot bath until your fingers go wrinkly.", "Grandma Fumi waves from the front desk."], func(): Game.hour += 0.75)
			else:
				say(["The bathhouse is closed. A sign says: OPEN 3 PM – 11:30 PM."])
		"pray":
			sfx_play("bell")
			say(["You toss a coin, ring the bell, and clap twice.", "You pull a fortune: " + Talk.FORTUNES[randi() % Talk.FORTUNES.size()]])
		"window":
			if Game.hour >= 19.0 or Game.hour < 5.0:
				say(["The city glows. A train hums somewhere far off.", "Some windows are still lit. Everyone's got their own little story going."])
			else:
				say(["Rooftops, power lines and a whole lot of sky.", "You could get used to this view."])
		"sleep":
			if Game.hour >= 18.0 or Game.hour < 5.0 or not Game.flags.get("slept_first", false) and Game.flags.get("met_fumi", false):
				_sleep(8.0, ["You fall asleep listening to the city."])
			else:
				say(["You're not tired yet. Go see the neighborhood."])

func _sleep(wake: float, ls: Array) -> void:
	_busy = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.2)
	tw.tween_callback(func():
		Game.flags["slept_first"] = true
		Game.sleep_until(wake)
		_load_place("room", 300)
		var t2 := create_tween()
		t2.tween_interval(0.8)
		t2.tween_property(fade, "color:a", 0.0, 1.2)
		t2.tween_callback(func():
			_busy = false
			say(ls + ["%s · Day %d. Good morning." % [Game.season(), Game.day]])))

func _pass_out() -> void:
	_sleep(10.0, ["You stayed out way too late and crashed the second you got home.", "It's almost noon."])

# ---------------- sound ----------------
func _player(path: String, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = vol
	add_child(p)
	return p

func _make_audio() -> void:
	music = _player("res://assets/music/lofi.ogg", -9.0)
	music.play()
	amb = _player("res://assets/sfx/night_city.ogg", -40.0)
	amb.play()
	rain_snd = _player("res://assets/sfx/rain.wav", -60.0)
	rain_snd.play()
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	var bus := AudioServer.get_bus_index("Muffle")
	if bus < 0:
		bus = AudioServer.get_bus_count()
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, "Muffle")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 800
		AudioServer.add_bus_effect(bus, lp)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	rain_snd.bus = "Muffle"

func _set_ambience() -> void:
	var indoor: bool = Scenes.DATA[world.id]["indoor"]
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Muffle"), 0, indoor)

func _audio_tick(d: float) -> void:
	if not world:
		return
	var indoor: bool = Scenes.DATA[world.id]["indoor"]
	var night := Game.blend().z
	var amb_target := (-16.0 + night * 4.0) if not indoor else -32.0
	amb.volume_db = move_toward(amb.volume_db, amb_target, d * 12.0)
	var rain_target := -60.0
	if Game.raining():
		rain_target = -16.0 if indoor else -6.0
	rain_snd.volume_db = move_toward(rain_snd.volume_db, rain_target, d * 14.0)
	music.volume_db = move_toward(music.volume_db, -12.0 if indoor else -9.0, d * 6.0)

func sfx_play(name: String) -> void:
	var path := "res://assets/sfx/%s.wav" % name
	if not ResourceLoader.exists(path):
		return
	sfx.stream = load(path)
	sfx.volume_db = -8.0 if name != "blip" else -16.0
	sfx.pitch_scale = randf_range(0.95, 1.05)
	sfx.play()

func step_sound() -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/sfx/step.wav")
	p.volume_db = -20.0
	p.pitch_scale = randf_range(0.85, 1.15)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
