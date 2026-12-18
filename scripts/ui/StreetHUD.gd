extends Control
const Porch = preload("res://scripts/ui/Porch.gd")
const INK := Color("#342937")
const GLASS := Color("#203238ef")
const RIM := Color("#f4c885")
var tray := Panel.new()
const ICON := "res://assets/ui/pocket_"
var clock := Label.new()
var date := Label.new()
var weather := TextureRect.new()
var plaque := Panel.new()
var actions := HBoxContainer.new()
var zoom := HBoxContainer.new()
var prompt := Label.new()
var use: Button
var stick := Vector2.ZERO
var stick_id := -1
var centre := Vector2(140,604)
var radius := 88.0
var touch := false
var world: Node
var points := {}
var separation := 0.0
var pinching := false
var home := Button.new()
var location := Label.new()
var mode := "minimal"

func _button(bar: Control, title: String, action: Callable, icon := "") -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(62,62)
	b.tooltip_text = title
	if icon != "":
		b.icon = load(ICON + icon + ".png")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.texture_filter = TEXTURE_FILTER_NEAREST
	else:
		b.text = title
		b.add_theme_font_size_override("font_size",28)
	for state in ["normal","hover","pressed"]:
		var panel := Porch.surface(Porch.PAPER if state=="normal" else Porch.HONEY,INK,23)
		if bar == actions:
			panel = Porch.surface(Porch.PAPER if state=="normal" else Porch.HONEY, Color("#643e39"), 14)
			panel.shadow_size = 0
			panel.shadow_offset = Vector2(0,3)
		panel.set_content_margin_all(2)
		panel.set_border_width_all(3)
		panel.shadow_color = Color("#5b384bc0")
		b.add_theme_stylebox_override(state,panel)
		b.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",INK)
	Porch.feedback(b)
	bar.add_child(b)
	b.pressed.connect(action)
	return b

func setup(w: Node) -> void:
	world = w
	size = Vector2(1344,756)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	var plate := Porch.surface(Color("#fff1d6f5"), Color("#643e39"), 14)
	plate.set_border_width_all(3)
	plate.shadow_color = Color("#291a283e")
	plaque.add_theme_stylebox_override("panel",plate)
	plaque.size = Vector2(228,76)
	plaque.position = Vector2(20,18)
	add_child(plaque)
	plaque.add_child(home)
	home.position = Vector2(0,84)
	home.custom_minimum_size = Vector2(228,54)
	home.focus_mode = FOCUS_NONE
	home.icon = load(ICON+"map.png")
	home.add_theme_constant_override("icon_max_width",34)
	home.add_theme_font_override("font",Porch.DISPLAY)
	home.add_theme_font_size_override("font_size",29)
	for state in ["normal","pressed","hover"]:
		var skin := Porch.surface(Color("#f9b34b") if state=="normal" else Porch.PAPER,Color("#501832"),10)
		skin.set_content_margin_all(5)
		skin.set_border_width_all(3)
		home.add_theme_stylebox_override(state,skin)
		home.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("#411833"))
	home.pressed.connect(func():
		if world.pending_spot.get("home",false):
			world.pending_spot.clear()
			world.player.cancel_route()
		else: world.walk_home())
	plaque.add_child(weather)
	weather.position = Vector2(6,6)
	weather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weather.size = Vector2(64,64)
	tray.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	tray.position = Vector2(1058,18)
	tray.size = Vector2(266,76)
	add_child(tray)
	for label in [clock,date,location]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",INK if label==clock else Color("#824836"))
		label.add_theme_font_size_override("font_size",26 if label==clock else 17)
		plaque.add_child(label)
	Porch.headline(clock,38)
	clock.add_theme_color_override("font_color",INK)
	clock.position = Vector2(80,0)
	date.position = Vector2(81,41)
	location.position = Vector2(0,146)
	location.add_theme_stylebox_override("normal",Porch.surface(Porch.PINE, INK))
	location.add_theme_color_override("font_color",Porch.PAPER)
	for bar in [actions,zoom]:
		bar.add_theme_constant_override("separation",5)
		add_child(bar)
	actions.position = Vector2(1064,25)
	zoom.position = Vector2(1160,118)
	_button(actions,"Camera",w._camera,"camera")
	_button(actions,"Phone",w._open_shop.bind("phone"),"phone")
	_button(actions,"Bag",w._open_shop.bind("bag"),"bag")
	_button(actions,"Menu",w._open_shop.bind("pause"),"menu")
	_button(zoom,"−",w._zoom.bind(-0.25))
	_button(zoom,"+",w._zoom.bind(0.25))
	prompt.add_theme_font_size_override("font_size",19)
	prompt.add_theme_stylebox_override("normal",Porch.surface(Color("#392c30f0"),RIM,13))
	prompt.add_theme_color_override("font_color",Porch.PAPER)
	prompt.mouse_filter = MOUSE_FILTER_STOP
	prompt.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	prompt.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			prompt.accept_event()
			_use())
	add_child(prompt)
	prompt.hide()
	use = _button(self,"A",_use)
	use.add_theme_font_override("font",Porch.DISPLAY)
	use.add_theme_font_size_override("font_size",54)
	use.custom_minimum_size = Vector2(106,106)
	use.position = Vector2(1198,588)
	use.hide()
	radius *= clampf(float(Settings.get_v("touch_size",1.0)),0.72,1.35)
	use.modulate.a = float(Settings.get_v("touch_opacity",0.8))
	visibility_changed.connect(reset)

var last_prompt := ""
func show_prompt() -> void:
	if prompt.visible and last_prompt == prompt.text: return
	last_prompt = prompt.text
	prompt.reset_size()
	prompt.show()
	Porch.arrive(prompt,Vector2(roundf(672-prompt.size.x/2),666),Vector2(0,9))

func _use() -> void:
	if world.focus: world._use(world.focus)

func refresh() -> void:
	clock.text = Clock.clock_text()
	date.text = "%s %d   ·   Y%d" % [Clock.season(),Clock.day_of_season(),Clock.year()]
	var kind := Clock.weather_now()
	if kind == "light_rain": kind = "rain"
	if kind == "clear" and (Clock.hour_i()<6 or Clock.hour_i()>=19): kind = "moon"
	weather.texture = load(ICON + kind + ".png")
	weather.tooltip_text = Clock.weather_now().capitalize()
	location.text = world.Districts.title(world.area) + "   ·   ¥%d" % world.Commerce.wallet(Game.flags)

func update_mode(outdoors: bool) -> void:
	mode = Settings.get_v("hud_mode","minimal")
	plaque.visible = mode != "ambient"
	location.visible = mode == "full"
	home.visible = world.area in ["station","street"] or world.area not in world.OUTDOOR
	if home.visible:
		var dx:float = (world.PLAZA_EXIT.x if world.area=="station" else world.Heights.DOORS.room102.x)-world.player.position.x
		var title := "Room 102"
		if world.pending_spot.get("home",false): title="Stop walking"
		elif world.area not in world.OUTDOOR: title="Go outside"
		elif absf(dx)>50: title="Room 102  >" if dx>0 else "<  Room 102"
		else: title="Room 102"
		if home.text!=title: home.text=title
	zoom.visible = outdoors and mode == "full"
	for i in 3: actions.get_child(i).visible = mode=="full" or (mode=="minimal" and i==1)
	actions.position.x = 1255 if mode=="ambient" else 1190 if mode=="minimal" else 1064
	tray.size.x = 76 if mode=="ambient" else 266
	tray.position.x = 1324 - tray.size.x
	var active := Settings.device=="touch" or stick_id>=0
	if touch != active:
		touch = active
		queue_redraw()
	use.visible = touch and world.focus != null

func reset() -> void:
	stick_id = -1
	stick = Vector2.ZERO
	points.clear()
	pinching = false
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: reset()

func _draw() -> void:
	if not touch: return
	var opacity := float(Settings.get_v("touch_opacity",0.8))
	draw_circle(centre,radius,Color(0.10,0.16,0.2,0.38*opacity))
	draw_arc(centre,radius,0,TAU,48,Color(1,0.94,0.78,0.7*opacity),4)
	draw_circle(centre+stick*radius*0.67,radius*0.39,Color(1,0.91,0.69,opacity))

# Track world taps on release so a second finger can turn a tap into a pinch.
# UI events are left to Godot; only take a finger after an unhandled press.
func start_touch(e: InputEventScreenTouch) -> void:
	if e.position.distance_to(centre)<radius*1.35 and stick_id<0:
		stick_id = e.index
		stick = ((e.position-centre)/radius).limit_length()
		world.player.cancel_route()
		world.pending_spot.clear()
		queue_redraw()
	else:
		points[e.index] = e.position
		if points.size()==2:
			pinching = true
			separation = points.values()[0].distance_to(points.values()[1])
	get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	if e.index == stick_id:
		if e is InputEventScreenDrag:
			stick = ((e.position-centre)/radius).limit_length()
		elif not e.pressed:
			stick_id = -1
			stick = Vector2.ZERO
		queue_redraw()
	elif points.has(e.index):
		if e is InputEventScreenDrag and pinching and points.size()==2:
			points[e.index] = e.position
			var gap: float = points.values()[0].distance_to(points.values()[1])
			if absf(gap-separation)>45 and world.area in world.OUTDOOR:
				world._zoom(0.25 if gap>separation else -0.25)
				separation = gap
		elif e is InputEventScreenTouch and not e.pressed:
			var tapped: bool = not e.canceled and not pinching and points[e.index].distance_to(e.position)<26
			points.erase(e.index)
			if points.is_empty(): pinching = false
			if tapped: world._tap(e.position)
	else: return
	get_viewport().set_input_as_handled()
