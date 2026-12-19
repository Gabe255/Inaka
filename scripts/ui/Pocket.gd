extends RefCounted
const Porch = preload("res://scripts/ui/Porch.gd")
const Devices = preload("res://scripts/digital/Devices.gd")
const ICON := "res://assets/ui/pocket_"
const APPS := [
	["Mochi","messages","messages"], ["Pika","camera","camera"], ["Hibi","photos","photos"],
	["Michi","map","map"], ["Sora","weather","clear"], ["Oto","music","music"],
	["Nikki","journal","journal"], ["Chirpy","feed","feed"], ["YenGo","bag","wallet"],
	["Browser","browser","moon"], ["Devices","device","phone"], ["Games","games","menu"]
]

static func layout(w: Node) -> void:
	var panel: PanelContainer = w.shop_panel
	var mode: String = w.shop_mode
	var phone := mode=="phone"
	var pause := mode=="pause"
	var skin := Porch.surface(Color("#20383e"),Porch.HONEY,20)
	if phone:
		skin = Porch.surface(Color("#273248"),Color("#171625"),42)
		if Devices.data().phone=="samora": skin=Porch.surface(Color("#204346"),Color("#16282d"),18)
		if prefs().dark: skin.bg_color = skin.bg_color.darkened(0.55)
		skin.set_border_width_all(9)
	elif pause:
		skin = Porch.surface(Color("#1c343a"),Porch.HONEY,24)
	skin.shadow_size = 12
	skin.shadow_offset = Vector2(0,8)
	skin.shadow_color = Color("#1e152f59")
	skin.set_content_margin_all(20 if phone else 18)
	panel.add_theme_stylebox_override("panel",skin)
	panel.custom_minimum_size = Vector2(424 if phone else 492 if pause else 600,0)
	var at := Vector2(875,58) if phone else Vector2(66,56) if pause else Vector2(372,62)
	if mode=="seeds": at.y = 164
	Porch.arrive(panel,at,Vector2(28,0) if phone else Vector2(-22,0) if pause else Vector2(0,14))
	panel.reset_size.call_deferred()

static func panorama(rows: Control, title: String, sub: String, height: int) -> void:
	var frame := Control.new()
	frame.custom_minimum_size.y = height
	rows.add_child(frame)
	var art := TextureRect.new()
	art.texture = load(ICON+"hill.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heading := Label.new()
	Porch.headline(heading,47)
	heading.text = title
	heading.position = Vector2(14,8)
	var caption := Label.new()
	caption.text = sub
	caption.add_theme_font_size_override("font_size",18)
	caption.position = Vector2(17,58)
	for label in [heading,caption]:
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("#372c43"))
		frame.add_child(label)

## Phones keep their own launcher state on the world node: "home", "drawer", "shade", "recents".
static func view(w: Node) -> String:
	return str(w.get_meta("pocket_view", "home"))

static func set_view(w: Node, v: String) -> void:
	w.set_meta("pocket_view", v)
	w._render_shop()

static func prefs() -> Dictionary:
	var d: Dictionary = Devices.data()
	if not d.get("prefs") is Dictionary: d["prefs"] = {}
	d.prefs.merge({"dnd": false, "dark": false, "saver": false, "wifi": true})
	if not d.get("recents") is Array: d["recents"] = []
	return d.prefs

static func launch(w: Node, app: String) -> void:
	var recents: Array = Devices.data().get("recents", [])
	recents.erase(app)
	recents.push_front(app)
	Devices.data()["recents"] = recents.slice(0, 6)
	w.set_meta("pocket_view", "home")
	w._open_shop(app)

static func app_info(id: String) -> Array:
	for app in APPS:
		if app[1] == id: return app
	return [id.capitalize(), id, "menu"]

static func _icon_button(w: Node, parent: Control, app: Array, size: Vector2, labelled := true) -> Button:
	var b := Button.new()
	b.text = app[0] if labelled else ""
	b.tooltip_text = app[0]
	b.icon = load(ICON + app[2] + ".png")
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", 34)
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 15)
	Porch.feedback(b)
	parent.add_child(b)
	b.pressed.connect(launch.bind(w, app[1]), CONNECT_DEFERRED)
	return b

static func home(w: Node) -> void:
	prefs()
	if Devices.data().phone == "samora": droid_home(w)
	else: pear_home(w)

# ---------------------------------------------------------------- PearOS Mobile (PearPhone)
# Big clock over the wallpaper, two widgets, a 4-wide icon grid, a frosted dock, and a
# Control Centre that drops down over everything.
const PEAR_DOCK := ["camera", "browser", "music"]

static func pear_home(w: Node) -> void:
	var rows: Control = w.shop_content
	var p := prefs()
	if view(w) == "control":
		_pear_control(w, rows, p)
		return
	panorama(rows, Clock.clock_text(), "PearOS    " + Clock.date_text(), 108)
	var widgets := HBoxContainer.new()
	widgets.add_theme_constant_override("separation", 8)
	rows.add_child(widgets)
	var weather := Button.new()
	weather.text = "%s\n%s" % [Clock.weather_now().capitalize().replace("_", " "), Clock.season()]
	weather.icon = load(ICON + _weather_icon() + ".png")
	weather.custom_minimum_size = Vector2(186, 70)
	weather.tooltip_text = "Weather"
	weather.add_theme_font_size_override("font_size", 16)
	weather.pressed.connect(launch.bind(w, "weather"), CONNECT_DEFERRED)
	widgets.add_child(weather)
	var cal := Button.new()
	cal.text = "%s %d\nYear %d" % [Clock.season(), Clock.day_of_season(), Clock.year()]
	cal.custom_minimum_size = Vector2(186, 70)
	cal.add_theme_font_size_override("font_size", 16)
	cal.pressed.connect(launch.bind(w, "journal"), CONNECT_DEFERRED)
	widgets.add_child(cal)
	var grid := GridContainer.new()
	grid.name = "Apps"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	rows.add_child(grid)
	for app in APPS:
		if app[1] in PEAR_DOCK: continue
		var b := _icon_button(w, grid, app, Vector2(92, 74))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var dock := HBoxContainer.new()
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 10)
	var dock_bg := PanelContainer.new()
	dock_bg.add_theme_stylebox_override("panel", Porch.surface(Color("#ffffff30"), Color("#ffffff50"), 22))
	rows.add_child(dock_bg)
	dock_bg.add_child(dock)
	for id in PEAR_DOCK:
		var b := _icon_button(w, dock, app_info(id), Vector2(72, 58), false)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	rows.add_child(bottom)
	w._menu_button(bottom, "Control Centre", set_view.bind(w, "control")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w._menu_button(bottom, "Memory Lane", w._open_shop.bind("memories")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w._menu_button(rows, "Put away", w._close_shop)
	var focus: Control = grid.get_child(clampi(w.phone_selection, 0, grid.get_child_count() - 1))
	focus.grab_focus()

static func _pear_control(w: Node, rows: Control, p: Dictionary) -> void:
	panorama(rows, "Control Centre", Clock.clock_text() + "   ·   " + ("Wi-Fi on" if p.wifi else "Wi-Fi off"), 90)
	var tiles := GridContainer.new()
	tiles.columns = 2
	tiles.add_theme_constant_override("h_separation", 8)
	tiles.add_theme_constant_override("v_separation", 8)
	rows.add_child(tiles)
	var first: Button = null
	for t in [["wifi", "Wi-Fi"], ["dnd", "Focus · Do Not Disturb"], ["dark", "Dark mode"], ["saver", "Low power"]]:
		var b := _toggle(w, tiles, p, t[0], t[1])
		if first == null: first = b
	var music := Button.new()
	music.text = ("❚❚  Pause radio" if w.radio_on else "▶  Play radio")
	music.custom_minimum_size = Vector2(0, 56)
	music.pressed.connect(w._toggle_music)
	rows.add_child(music)
	w._menu_button(rows, "Done", set_view.bind(w, "home"))
	if first: first.grab_focus()

# ---------------------------------------------------------------- DroidOS (Samora One-style)
# Status bar, a glanceable widget and search bar, five favourites, an alphabetical app drawer
# with search, a quick-settings shade, and a back / home / recents navigation bar.
const DROID_FAVOURITES := ["messages", "camera", "browser", "map", "photos"]

static func droid_home(w: Node) -> void:
	var rows: Control = w.shop_content
	var p := prefs()
	var status := HBoxContainer.new()
	rows.add_child(status)
	var t := Label.new(); t.text = Clock.clock_text(); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icons := Label.new(); icons.text = ("◒ " if p.dnd else "") + ("▲ " if p.wifi else "△ ") + ("▮▮▮▯" if not p.saver else "▮▯▯▯ LP")
	for l in [t, icons]:
		l.add_theme_font_size_override("font_size", 16); status.add_child(l)
	var first: Control = null
	match view(w):
		"drawer": first = _droid_drawer(w, rows)
		"shade": first = _droid_shade(w, rows, p)
		"recents": first = _droid_recents(w, rows)
		_:
			var glance := Button.new()
			glance.text = "%s   ·   %s\n%s %d" % [Clock.clock_text(), Clock.weather_now().capitalize().replace("_", " "), Clock.season(), Clock.day_of_season()]
			glance.icon = load(ICON + _weather_icon() + ".png")
			glance.alignment = HORIZONTAL_ALIGNMENT_LEFT
			glance.tooltip_text = "Weather"
			glance.custom_minimum_size = Vector2(0, 92)
			glance.add_theme_font_size_override("font_size", 20)
			glance.pressed.connect(launch.bind(w, "weather"), CONNECT_DEFERRED)
			rows.add_child(glance)
			var search := Button.new()
			search.text = "🔍   Search the web"
			search.alignment = HORIZONTAL_ALIGNMENT_LEFT
			search.custom_minimum_size = Vector2(0, 50)
			search.add_theme_stylebox_override("normal", Porch.surface(Color("#e9f1ee"), Color("#9cb7ae"), 25))
			search.add_theme_color_override("font_color", Porch.PINE)
			search.pressed.connect(launch.bind(w, "browser"), CONNECT_DEFERRED)
			rows.add_child(search)
			var spacer := Control.new(); spacer.custom_minimum_size.y = 40; rows.add_child(spacer)
			var favs := HBoxContainer.new()
			favs.name = "Apps"
			favs.alignment = BoxContainer.ALIGNMENT_CENTER
			favs.add_theme_constant_override("separation", 4)
			rows.add_child(favs)
			for id in DROID_FAVOURITES:
				var b := _icon_button(w, favs, app_info(id), Vector2(74, 74))
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
				b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
				if first == null: first = b
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			rows.add_child(row)
			w._menu_button(row, "▴  All apps", set_view.bind(w, "drawer")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			w._menu_button(row, "▾  Quick settings", set_view.bind(w, "shade")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 30)
	rows.add_child(nav)
	for n in [["◁", "back"], ["○", "home"], ["▢", "recents"]]:
		var b := Button.new()
		b.text = n[0]
		b.tooltip_text = n[1].capitalize()
		b.custom_minimum_size = Vector2(80, 46)
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(_droid_nav.bind(w, n[1]), CONNECT_DEFERRED)
		nav.add_child(b)
	if first: first.grab_focus()

static func _droid_nav(w: Node, button: String) -> void:
	match button:
		"back":
			if view(w) != "home": set_view(w, "home")
			else: w._close_shop()
		"home": set_view(w, "home")
		"recents": set_view(w, "recents")

static func _droid_drawer(w: Node, rows: Control) -> Control:
	var filter := LineEdit.new()
	filter.placeholder_text = "Search apps"
	filter.text = str(w.get_meta("pocket_filter", ""))
	filter.custom_minimum_size = Vector2(0, 44)
	rows.add_child(filter)
	var grid := GridContainer.new()
	grid.name = "Apps"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	rows.add_child(grid)
	var sorted := APPS.duplicate()
	sorted.sort_custom(func(a, b): return str(a[0]).to_lower() < str(b[0]).to_lower())
	var first: Control = null
	for app in sorted:
		if not filter.text.is_empty() and not filter.text.to_lower() in str(app[0]).to_lower(): continue
		var b := _icon_button(w, grid, app, Vector2(180, 50))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		if first == null: first = b
	filter.text_submitted.connect(func(text): w.set_meta("pocket_filter", text); w._render_shop())
	return first if first else filter

static func _droid_shade(w: Node, rows: Control, p: Dictionary) -> Control:
	var head := Label.new()
	head.text = "%s   ·   %s" % [Clock.clock_text(), Clock.date_text()]
	head.add_theme_font_size_override("font_size", 20)
	rows.add_child(head)
	var tiles := GridContainer.new()
	tiles.columns = 3
	tiles.add_theme_constant_override("h_separation", 6)
	tiles.add_theme_constant_override("v_separation", 6)
	rows.add_child(tiles)
	var first: Button = null
	for t in [["wifi", "Wi-Fi"], ["dnd", "Do not\ndisturb"], ["dark", "Dark\nmode"], ["saver", "Power\nsaving"]]:
		var b := _toggle(w, tiles, p, t[0], t[1], Vector2(120, 70))
		if first == null: first = b
	var music := Button.new()
	music.text = "Radio\n" + ("on" if w.radio_on else "off")
	music.custom_minimum_size = Vector2(120, 70)
	music.pressed.connect(w._toggle_music)
	tiles.add_child(music)
	var bright := HSlider.new()
	bright.min_value = 0.4; bright.max_value = 1.0; bright.step = 0.05
	bright.value = float(p.get("brightness", 1.0))
	bright.custom_minimum_size = Vector2(0, 30)
	bright.value_changed.connect(func(v): p["brightness"] = v)
	rows.add_child(bright)
	return first

static func _droid_recents(w: Node, rows: Control) -> Control:
	var head := Label.new()
	head.text = "Recent apps"
	head.add_theme_font_size_override("font_size", 22)
	rows.add_child(head)
	var first: Control = null
	for id in Devices.data().get("recents", []):
		var b := _icon_button(w, rows, app_info(id), Vector2(0, 58))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if first == null: first = b
	if first == null:
		var none := Label.new(); none.text = "No recent apps."; rows.add_child(none)
		var back := Button.new(); back.text = "Home"; back.pressed.connect(set_view.bind(w, "home")); rows.add_child(back)
		first = back
	else:
		var clear := Button.new(); clear.text = "Close all"
		clear.pressed.connect(func(): Devices.data()["recents"] = []; w._render_shop())
		rows.add_child(clear)
	return first

static func _toggle(w: Node, parent: Control, p: Dictionary, key: String, title: String, size := Vector2(186, 62)) -> Button:
	var b := Button.new()
	b.text = title + ("\n● on" if p[key] else "\n○ off")
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func(): p[key] = not bool(p[key]); w._render_shop(), CONNECT_DEFERRED)
	parent.add_child(b)
	return b

static func _weather_icon() -> String:
	var kind := Clock.weather_now()
	if kind == "light_rain": kind = "rain"
	if kind == "clear" and (Clock.hour_i() < 6 or Clock.hour_i() >= 19): kind = "moon"
	return kind if ResourceLoader.exists(ICON + kind + ".png") else "clear"

static func messages(w: Node, rows: Control) -> void:
	var messages:Array=w.Life.messages(Clock.day_index(),Clock.raining())
	if Game.flags.has("last_game_night"):messages.push_front("Daichi: The notebook’s still on your table, right? I want a rematch.")
	var shared:Array=Devices.data().shared
	if not shared.is_empty():messages.push_front(shared[0].reply)
	# Story messages stay in the history, newest first, so old conversations can be found again.
	var story: Array = Game.flags.get("story_messages", [])
	for i in range(maxi(0, story.size() - 14), story.size()):
		var m: Dictionary = story[i]
		var where := "" if str(m.get("thread", m.from)) == str(m.from) else "   · " + str(m.thread)
		messages.push_front("%s: %s%s   · Day %d" % [m.from, m.text, where, int(m.day) + 1])
	var chapter := Label.new()
	chapter.text = preload("res://scripts/world3q/Story.gd").progress_text(Game.flags)
	chapter.modulate.a = 0.7
	rows.add_child(chapter)
	for text in messages:
		var person: String = text.get_slice(": ",0)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",12)
		rows.add_child(line)
		var portrait := TextureRect.new()
		var head := AtlasTexture.new()
		var cast_art := "res://assets/characters/cast/%s.png" % person.to_lower()
		head.atlas = load(cast_art if ResourceLoader.exists(cast_art) else "res://assets/characters/sheets/%s.png" % person.to_lower())
		head.region = Rect2(8,2,48,48) if ResourceLoader.exists(cast_art) else Rect2(24,0,48,48)
		portrait.texture = head
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.custom_minimum_size = Vector2(60,60)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(portrait)
		var bubble := Label.new()
		bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bubble.add_theme_stylebox_override("normal",Porch.surface(Color("#f7e7cd"),Color("#cfb597"),16))
		bubble.add_theme_color_override("font_color",Porch.PINE)
		bubble.add_theme_font_size_override("font_size",17)
		bubble.text = text
		line.add_child(bubble)
