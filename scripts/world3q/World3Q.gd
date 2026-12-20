## Three-quarter benchmark world: Sakura Heights street and Room 102.
## Ground = TileMapLayer from a reusable 32px atlas; buildings/props = sprites whose origin is their feet line,
## all inside one y-sorted node with the actors; collision footprints come from world3q.json.
## Night lights live on a separate CanvasLayer that follows the camera so the day/night tint never dims them.
extends Node2D

const ART := "res://assets/world3q/"
const T := 32

const Heights = preload("res://scripts/world3q/Heights.gd")
const Footpaths = preload("res://scripts/world3q/Footpaths.gd")
var paths: Footpaths
var windows: Node2D
var garden: Node
var petals: Array[Sprite2D] = []
var man: Dictionary
var area := "street"
var ground: TileMapLayer
const GameNight = preload("res://scripts/world3q/GameNight.gd")
const Devices = preload("res://scripts/digital/Devices.gd")
var ysort: Node2D
var lights: CanvasLayer
var lights_root: Node2D
var grove: Array[Sprite2D] = []
var reflections: Array[Sprite2D] = []
var shadows: Array[Sprite2D] = []
var foliage := ""
var tint: CanvasModulate
var player: Player3Q
var cam: Camera2D
var interactables: Array = []      # {pos, label, verb, fn, r}
var occluders: Array = []          # Sprite2D
var npcs: Array = []
var hud: CanvasLayer
var overlay := preload("res://scripts/ui/StreetHUD.gd").new()
var prompt: Label
const Porch = preload("res://scripts/ui/Porch.gd")
const Conversation = preload("res://scripts/ui/Conversation.gd")
const SmallTalk = preload("res://scripts/world3q/SmallTalk.gd")
var dialog: Conversation
var dialogue_paused := false
var controls := overlay.actions
var zoom_controls := overlay.zoom
var dialog_lines: Array = []
var toast: Label
var fade: ColorRect
var rain: CPUParticles2D
var puddles: Array = []
var touch_btn: Button
var focus = null
var bounds := Rect2()
var _transit := false
const Cinema = preload("res://scripts/world3q/Cinema.gd")
const Story = preload("res://scripts/world3q/Story.gd")
const Schedules = preload("res://scripts/world3q/Schedules.gd")
const Director = preload("res://scripts/world3q/Director.gd")
var director: Node
var story_check := 0.0
const Chatter = preload("res://scripts/world3q/Chatter.gd")
var chatter: Node2D
var cinema_id := ""
var cinema_clock_paused := false
var cinema_actor: Actor3Q
var cinema_overlay: Control
var cinema_tween: Tween
var cinema_offset := Vector2.ZERO
var pending_spot: Dictionary = {}
const Commerce = preload("res://scripts/world3q/Commerce.gd")
var shop_panel: PanelContainer
var shop_content: VBoxContainer
var wallet_btn: Button
var shop_mode := ""
const Pocket = preload("res://scripts/ui/Pocket.gd")
var from_phone := false
var phone_selection := 0
var scrim: ColorRect
var shop_was_paused := false
const Districts = preload("res://scripts/world3q/Districts.gd")
const Campus = preload("res://scripts/world3q/Campus.gd")
const AREAS := ["street", "room102", "cafe", "danbini", "park", "station", "ramen", "neon", "river", "coast", "country", "shopping", "community", "shrine", "ramen_inside", "arcade_inside", "furniture", "library", "campus", "lecture"]
const OUTDOOR := ["street", "park", "station", "ramen", "neon", "river", "coast", "country", "shopping", "community", "shrine", "campus"]
var journey_active := false
var journey_clock_paused := false
var journey_destination := ""
var journey_minutes := 0
var journey_view: Control
var journey_tween: Tween
const Atmosphere = preload("res://scripts/world3q/Atmosphere.gd")
var ambience: AudioStreamPlayer
var rain_audio: AudioStreamPlayer
var effect_audio: AudioStreamPlayer
var transition_caption: Label
var atmospheric_fx: Node2D
var track_wet_shoes := false
const Life = preload("res://scripts/world3q/Life.gd")
const Home = preload("res://scripts/world3q/Home.gd")
var home_decor: Array[Sprite2D] = []
const Komorebi = preload("res://scripts/ui/Komorebi.gd")
var brew_recipe := 0
var brew_paid := false
var activity_kind := ""
var activity_round := 0
var activity_score := 0
var activity_question: Dictionary = {}
var activity_done := false
var schedule_key := ""
var radio_on := true

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var f := FileAccess.open(ART + "world3q.json", FileAccess.READ)
	man = JSON.parse_string(f.get_as_text())
	_hud()
	_setup_audio()
	var start := "street"
	var at := Heights.ARRIVALS.room102
	if Game.flags.has("w3q_area"):
		start = Game.flags["w3q_area"]
		at = Vector2(Game.flags.get("w3q_x", at.x), Game.flags.get("w3q_y", at.y))
	build(start, at)
	Clock.minute_changed.connect(func(_t): _update_time())
	Game.paused = false
	_check_intro.call_deferred()

# ------------------------------------------------------------------------------------------ building areas
func _clear() -> void:
	paths = null
	windows = null
	garden = null
	petals.clear()
	grove.clear()
	reflections.clear()
	shadows.clear()
	foliage = ""
	pending_spot.clear()
	focus = null
	for c in get_children():
		if c != hud and c != ambience and c != rain_audio and c != effect_audio:
			remove_child(c)
			c.queue_free()
	interactables.clear(); occluders.clear(); npcs.clear(); puddles.clear(); home_decor.clear()
	rain = null

func _camera_height() -> float:
	if area != "campus": return -50.0
	# Frame the clock above the door, then ease back to street framing by the benches.
	var room := get_viewport_rect().size.y / cam.zoom.y
	var lift := clampf(room * 0.32, 50.0, 141.0)
	return lerpf(-lift, -50.0, smoothstep(354.0, 528.0, player.position.y))

func build(id: String, at: Vector2, face := "down") -> void:
	if id not in AREAS:
		id = "street"
		at = Heights.ARRIVALS.room102
	_clear()
	area = id
	tint = CanvasModulate.new(); add_child(tint)
	ground = TileMapLayer.new()
	ground.tile_set = _tileset()
	ground.z_index = -20
	add_child(ground)
	ysort = Node2D.new(); ysort.y_sort_enabled = true; add_child(ysort)
	lights = CanvasLayer.new(); lights.layer = 1; lights.follow_viewport_enabled = true; add_child(lights)
	lights_root = Node2D.new(); lights.add_child(lights_root)
	var addm := CanvasItemMaterial.new(); addm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights_root.material = addm
	match id:
		"campus":
			Campus.quad(self)
			paths = Footpaths.new()
			paths.setup(self, bounds, Vector2(512, 580))
		"lecture": Campus.hall(self)
		"street": _street()
		"room102": _room()
		"cafe": _shop(false)
		"danbini": _shop(true)
		"park": _park()
		"ramen_inside", "arcade_inside", "furniture", "library": _new_interior(id)
		"shopping", "community", "shrine": _new_outdoor(id)
		_: _district(id)
	if id not in OUTDOOR and not paths:
		paths=Footpaths.new()
		paths.setup(self,Rect2(0,0,672,480),Vector2(336,440))
	if id=="station":
		paths = Footpaths.new()
		paths.setup(self,bounds,Vector2(768,420))
	var look := CharacterPresets.player(Game.appearance,Game.look,Game.flags)
	player = Player3Q.new()
	player.setup(look)
	player.position = paths.recover(at) if paths else at
	player.busy = _transit
	ysort.add_child(player)
	player.spr.face(face)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = not Settings.get_v("reduced_motion", false)
	cam.position_smoothing_speed = 10.0
	cam.limit_left = int(bounds.position.x); cam.limit_top = int(bounds.position.y)
	cam.limit_right = int(bounds.end.x); cam.limit_bottom = int(bounds.end.y)
	cam.zoom = Vector2.ONE * clampf(float(Settings.get_v("zoom", 1.75)), 1.0, 2.5)
	if id in OUTDOOR:
		cam.position.y = _camera_height()
		cam.drag_horizontal_enabled = true
		cam.drag_vertical_enabled = true
		cam.drag_left_margin = 0.018
		cam.drag_right_margin = 0.018
		cam.drag_top_margin = 0.018
		cam.drag_bottom_margin = 0.018
		player.add_child(cam)
	else:
		# small rooms: fixed camera framing the whole room, zoomed to fill the screen
		cam.limit_left = -100000; cam.limit_top = -100000; cam.limit_right = 100000; cam.limit_bottom = 100000
		cam.position = bounds.get_center()
		var vs := get_viewport_rect().size
		var z := minf(vs.x / bounds.size.x, vs.y / bounds.size.y)
		cam.zoom = Vector2(z, z)
		cam.position_smoothing_enabled = false
		add_child(cam)
	cam.make_current()
	atmospheric_fx = Atmosphere.new()
	add_child(atmospheric_fx)
	atmospheric_fx.setup(player, bounds, id in OUTDOOR, track_wet_shoes)
	for trace in Story.traces(Game.flags, id):
		var memory_lines: Array = trace[2]
		spot(trace[0], trace[1], "Look", func(): say(memory_lines), 50)
	_world_ignores_taps()
	chatter = Chatter.new()
	add_child(chatter)
	chatter.setup(self)
	track_wet_shoes = false
	cam.reset_smoothing.call_deferred()
	_update_time()
	Game.flags["w3q_area"] = id
	Districts.visit(Game.flags, id)
	Life.journal(Game.flags, Clock.day_index(), id)
	schedule_key = ""
	_sync_people()

func _tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = load(ART + ("sakura_tiles.png" if area == "street" else "tiles.png"))
	src.texture_region_size = Vector2i(T, T)
	var per: int = man.tiles_per_row
	for i in man.tiles.size():
		src.create_tile(Vector2i(i % per, i / per))
	ts.add_source(src, 0)
	return ts

## Scenery made of Controls (backdrops, water) lives in world space; a Control's default mouse
## filter would swallow every tap and touch before _unhandled_input, freezing touch players.
func _world_ignores_taps() -> void:
	for c in find_children("*", "Control", true, false):
		var n: Node = c
		var in_ui := false
		while n and n != self:
			if n is CanvasLayer: in_ui = true; break
			n = n.get_parent()
		if not in_ui: (c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

func tile(name: String) -> Vector2i:
	var i: int = man.tiles.find(name)
	return Vector2i(i % int(man.tiles_per_row), i / int(man.tiles_per_row))

func paint(x0: int, y0: int, x1: int, y1: int, name: String) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			ground.set_cell(Vector2i(x, y), 0, tile(name))

## Place a sprite with its feet at `pos`; add its collision footprint; optional night light layer.
func prop(name: String, pos: Vector2, flip := false) -> Sprite2D:
	var m: Dictionary = man.props[name]
	var s := Sprite2D.new()
	s.texture = load(ART + name + "." + str(m.get("ext", "png")))
	s.centered = false
	s.offset = Vector2(-m.size[0] / 2.0, -m.size[1])
	s.position = pos
	s.flip_h = flip
	ysort.add_child(s)
	var ft: Array = m.foot
	if ft[2] > 0 and ft[3] > 0:
		var body := StaticBody2D.new()
		var col := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(ft[2], ft[3])
		col.shape = r
		col.position = Vector2(ft[0] + ft[2] / 2.0, ft[1] + ft[3] / 2.0)
		body.add_child(col)
		body.position = pos
		add_child(body)
	if m.lit:
		var l := Sprite2D.new()
		l.texture = load(ART + name + "_lit." + str(m.get("ext", "png")))
		l.centered = false
		l.offset = s.offset
		l.position = pos
		l.flip_h = flip
		l.use_parent_material = true
		lights_root.add_child(l)
		s.set_meta("light",l)
	if m.occluder:
		occluders.append(s)
	return s

func decal(name: String, pos: Vector2, z := -10) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ART + name + ".png")
	s.position = pos
	s.z_index = z
	add_child(s)
	return s

func wall(r: Rect2) -> void:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new(); sh.size = r.size
	col.shape = sh; col.position = r.get_center()
	body.add_child(col); add_child(body)

func spot(pos: Vector2, label: String, verb: String, fn: Callable, r := 46.0) -> void:
	interactables.append({"pos": pos, "label": label, "verb": verb, "fn": fn, "r": r})

# ------------------------------------------------------------------------------------------ the street
func _street() -> void:
	Heights.new().build(self)
	paths = Footpaths.new()
	paths.setup(self, bounds)

func _make_rain() -> void:
	# rain (screen space, bounded amount with a reduced-weather option)
	var rl := CanvasLayer.new(); rl.layer = 2; add_child(rl)
	rain = CPUParticles2D.new()
	rain.amount = 70 if Settings.get_v("reduced_weather", false) else 185
	rain.lifetime = 0.93
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(760, 10)
	rain.position = Vector2(672, -20)
	rain.direction = Vector2(-0.18, 1); rain.spread = 2
	rain.initial_velocity_min = 900; rain.initial_velocity_max = 1100; rain.gravity = Vector2.ZERO
	rain.scale_amount_min = 1; rain.scale_amount_max = 1
	var g := Gradient.new(); g.set_color(0, Color(0.75, 0.82, 1, 0.25)); g.set_color(1, Color(0.75, 0.82, 1, 0.55))
	rain.color_ramp = g
	var rt := GradientTexture2D.new(); rt.width = 2; rt.height = 18
	var rg := Gradient.new(); rg.set_color(0, Color(1, 1, 1, 0)); rg.set_color(1, Color(1, 1, 1, 1)); rt.gradient = rg; rt.fill_to = Vector2(0, 1)
	rain.texture = rt
	rl.add_child(rain)

func _npc(id: String, pos: Vector2, face: String) -> Actor3Q:
	var a := Actor3Q.new().setup(CharacterPresets.make(id))
	a.position = pos
	a.name = id
	ysort.add_child(a)
	a.spr.face(face)
	npcs.append(a)
	return a

# ------------------------------------------------------------------------------------------ room 102
func _room() -> void:
	bounds = Rect2(-24, -8, 496, 484)
	paint(0, 4, 13, 13, "wood_a")
	for y in range(4, 14, 2): paint(0, y, 13, y, "wood_b")
	paint(0, 5, 4, 6, "kitchen_tile")
	paint(6, 13, 8, 13, "doorstep")
	var back := Sprite2D.new(); back.texture = load(ART + "room102_back.png"); back.centered = false
	back.position = Vector2(-16, 0); back.z_index = -15; add_child(back)
	add_child(preload("res://scripts/world3q/ApartmentWindow.gd").new())
	decal("flat_window",Vector2(224,76),-13)
	var glow := Sprite2D.new()
	glow.texture = load(ART+"lane_halo.png")
	glow.position = Vector2(364,112)
	glow.scale = Vector2.ONE*0.75
	glow.use_parent_material = true
	lights_root.add_child(glow)
	var dark := ColorRect.new(); dark.color = Color("#3b3446"); dark.position = Vector2(-600, -600); dark.size = Vector2(1700, 1700); dark.z_index = -40; dark.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(dark)
	_draw_home_decor()
	if Game.flags.get("sill_bouquet",false): _bouquet()
	prop("flat_kitchen",Vector2(78,196))
	prop("flat_shelf",Vector2(306,176))
	prop("writing_desk",Vector2(394,196))
	prop("flat_palm",Vector2(32,426))
	prop("flat_table",Vector2(232,340))
	prop("flat_bed",Vector2(372,424))
	prop("flat_stereo",Vector2(246,182))
	prop("flat_coat",Vector2(414,328))
	var jar:=prop("flat_plums",Vector2(40,138))
	jar.z_index=1
	decal("flat_shoes",Vector2(240,429))
	wall(Rect2(-40, 0, 40, 500)); wall(Rect2(448, 0, 40, 500)); wall(Rect2(0, 120, 448, 36))
	wall(Rect2(0, 432, 188, 40)); wall(Rect2(292, 432, 156, 40))
	# The doormat is an interaction, never a gap out of the playable floor.
	wall(Rect2(188,452,104,40))
	paths=Footpaths.new()
	paths.setup(self,bounds,Vector2(240,410))
	spot(Vector2(240, 430), "Door", "Go outside", _leave_room, 50)
	spot(Vector2(372, 384), "Bed", "Sleep", _sleep)
	spot(Vector2(398, 206), "Laptop", "Open laptop", func(): _open_shop("laptop"))
	spot(Vector2(185, 172), "Window", "Look outside", _window_view, 45)
	spot(Vector2(28, 410), "Houseplant", "Care for plant", func(): _hobby("plant"), 45)
	spot(Vector2(112, 235), "Kitchen counter", "Cook", func(): _start_activity("cook"), 45)
	spot(Vector2(247, 189), "Record player", "Music", func(): _open_shop("music"), 40)
	spot(Vector2(408, 328), "Wardrobe", "Change outfit", _wardrobe, 45)
	spot(Vector2(185, 260), "Apartment", "Decorate", func(): _open_shop("decorate"), 45)
	spot(Vector2(36, 201), "Fumi’s jar", "Pour plum juice", _plum_juice, 36)
	spot(Vector2(78, 206), "Kitchen", "Make tea", func(): Clock.advance(10); say(["You boil water and make tea. Ten quiet minutes."]))
	spot(Vector2(318, 186), "Bookshelf", "Browse", func(): say(["Manga, a city guide with folded corners, and a notebook that's still empty."]))
	if Game.flags.get("daichi_over",false):GameNight.seat(self)
	spot(Vector2(232, 350), "Kotatsu", "Sit", func(): _sit_at(Vector2(232, 356)))


# ------------------------------------------------------------------------------------------ neighborhood expansion

# Additional areas use reusable original art until environment-specific tiles arrive.
func _area_border(w: int, h: int) -> void:
	wall(Rect2(-32, 0, 32, h))
	wall(Rect2(w, 0, 32, h))
	wall(Rect2(0, -32, w, 32))
	wall(Rect2(0, h, w, 32))

func _new_outdoor(id: String) -> void:
	bounds = Rect2(0, 0, 1536, 960)
	paint(0, 0, 47, 29, "grass" if id == "shrine" else "gravel")
	_area_border(1536, 960)
	match id:
		"shopping":
			paint(20, 0, 27, 29, "paver_a")
			paint(0, 12, 47, 18, "paver_b")
			paint(0, 24, 47, 27, "asphalt")
			prop("house", Vector2(300, 320))
			prop("mori_furniture", Vector2(1200, 320))
			prop("cafe", Vector2(310, 690))
			_sign("MORI HOME GOODS", Vector2(1200, 335))
			_sign("BAKERY", Vector2(310, 705))
			spot(Vector2(1300, 350), "Furniture shop", "Enter", func(): go("furniture", Vector2(336, 440), "up"), 65)
			spot(Vector2(310, 725), "Bakery window", "Browse", func(): _open_shop("bakery"), 60)
			_exit_to(Vector2(760, 75), "street", Heights.ARRIVALS.shopping, "up")
			_exit_to(Vector2(1470, 490), "community", Vector2(100, 650), "right")
		"community":
			paint(0, 12, 47, 20, "paver_a")
			paint(21, 0, 26, 29, "paver_b")
			paint(4, 21, 17, 27, "grass_flowers")
			prop("hoshino_library", Vector2(740, 335))
			prop("tree_sakura", Vector2(240, 710))
			prop("tree_sakura", Vector2(1250, 710))
			_sign("University →", Vector2(1400, 451))
			_exit_to(Vector2(1450, 490), "campus", Vector2(512, 575), "up")
			_sign("HOSHINO LIBRARY", Vector2(740, 350))
			spot(Vector2(871, 370), "Library", "Enter", func(): go("library", Vector2(336, 440), "up"), 65)
			spot(Vector2(1180, 560), "Community noticeboard", "Read", func(): say(["Art circle: everyone welcome. No experience needed.","A weekend neighborhood cleanup, with tea afterward."]), 55)
			_exit_to(Vector2(70, 490), "neon", Vector2(1420, 490), "left")
			_exit_to(Vector2(70, 650), "shopping", Vector2(1420, 490), "left")
		"shrine":
			paint(20, 3, 27, 29, "paver_a")
			paint(12, 8, 35, 14, "gravel")
			prop("hilltop_shrine", Vector2(768, 375))
			# Gate is decorative overhead architecture; its footprint must not close the path.
			var gate := prop("torii", Vector2(768, 620))
			gate.modulate = Color("#e5d9d1")
			wall(Rect2(708, 610, 20, 10))
			wall(Rect2(808, 610, 20, 10))
			_sign("HILLTOP SHRINE", Vector2(768, 390))
			for p in [Vector2(250, 260), Vector2(1270, 260), Vector2(380, 760), Vector2(1150, 760)]:
				prop("tree_sakura", p)
			spot(Vector2(768, 420), "Shrine", "Quiet wish", func(): _hobby("wish"), 65)
			spot(Vector2(1020, 500), "Fortune notes", "Read", func(): _hobby("fortune"), 55)
			_exit_to(Vector2(760, 880), "park", Vector2(1380, 140), "down")
	for p in [Vector2(550, 540), Vector2(1050, 540)]:
		prop("bench", p)
		_park_seat(p)
	_make_rain()

func _enter_ramen() -> void:
	if Clock.hour_f() < 11 or Clock.hour_f() >= 22:
		say(["The ramen shop opens at 11 AM and closes at 10 PM."])
		return
	go("ramen_inside", Vector2(336, 440), "up")

func _new_interior(id: String) -> void:
	bounds = Rect2(-24, -24, 720, 520)
	paint(0, 0, 20, 14, "kitchen_tile" if id == "ramen_inside" else "wood_a")
	paint(9, 14, 11, 14, "doorstep")
	_area_border(672, 480)
	wall(Rect2(0, 0, 672, 40))
	var bg := ColorRect.new()
	bg.color = Color("#282433")
	bg.position = Vector2(-800, -800)
	bg.size = Vector2(2300, 2100)
	bg.z_index = -40
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	for x in [128, 384, 640]: prop("low_wall", Vector2(x, 34))
	prop("plant", Vector2(42, 82))
	prop("plant", Vector2(630, 82))
	match id:
		"ramen_inside":
			prop("kitchen", Vector2(510, 125))
			prop("ramen_counter", Vector2(510, 225))
			for p in [Vector2(135, 210), Vector2(300, 290)]:
				prop("kotatsu", p)
				prop("bench", p + Vector2(0, 62))
				_park_seat(p + Vector2(0, 62))
			spot(Vector2(510, 249), "Ramen counter", "Order", func(): _open_shop("ramen"), 55)
			spot(Vector2(410, 142), "Shift board", "Help with orders", func(): _open_shop("work_ramen"), 50)
			_exit_to(Vector2(336, 456), "ramen", Vector2(502, 440), "down")
		"arcade_inside":
			paint(0, 2, 20, 12, "tatami")
			for x in [135, 270, 405]: prop("arcade_cabinet", Vector2(x, 140))
			prop("vending", Vector2(540, 140))
			prop("desk", Vector2(530, 310))
			spot(Vector2(135, 158), "Signal Steps", "Play", func(): _start_activity("arcade"), 55)
			spot(Vector2(270, 158), "ECLIPSE display", "Inspect", func(): _hidden("arcade"), 55)
			spot(Vector2(405, 158), "Music cabinet", "Play", func(): _start_activity("music"), 55)
			spot(Vector2(540, 158), "Vending", "Buy drink", _vend, 55)
			_exit_to(Vector2(336, 456), "neon", Vector2(442, 450), "down")
		"furniture":
			prop("bed", Vector2(150, 180))
			prop("bookshelf", Vector2(325, 155))
			prop("desk", Vector2(530, 170))
			decal("rug", Vector2(170, 315), -12)
			prop("plant", Vector2(350, 300))
			spot(Vector2(530, 195), "Furniture counter", "Browse", func(): _open_shop("furniture_shop"), 65)
			spot(Vector2(170, 345), "Rugs", "Browse", func(): _open_shop("furniture_shop"), 55)
			_exit_to(Vector2(336, 456), "shopping", Vector2(1300, 390), "down")
		"library":
			for x in [130, 300, 470]: prop("bookshelf", Vector2(x, 145))
			prop("library_table", Vector2(540, 310))
			for p in [Vector2(160, 340), Vector2(310, 340)]:
				prop("bench", p)
				_park_seat(p)
			spot(Vector2(130, 166), "Local history", "Read", func(): _hobby("history"), 55)
			spot(Vector2(300, 166), "Fiction shelf", "Read", func(): _hobby("reading"), 55)
			spot(Vector2(470, 166), "Art books", "Read", func(): _hobby("art"), 55)
			_exit_to(Vector2(336, 456), "community", Vector2(871, 405), "down")

func _bouquet() -> void:
	var flowers := decal("lane_sweet_pea3",Vector2(243,100),-11)
	flowers.scale = Vector2.ONE*0.69

func _draw_home_decor() -> void:
	for sprite in home_decor:
		if is_instance_valid(sprite): sprite.queue_free()
	home_decor.clear()
	for slot in Home.SLOTS:
		var id := Home.equipped(Game.flags, slot)
		if id.is_empty(): continue
		var item: Dictionary = Home.ITEMS[id]
		var sprite := Sprite2D.new()
		sprite.texture = load(ART + item.art + ".png")
		sprite.position = Home.SLOTS[slot]
		sprite.scale = Vector2.ONE * float(item.scale)
		sprite.modulate = Color(item.tint)
		sprite.z_index = -12 if slot == "rug" else 2
		if slot == "rug": add_child(sprite)
		else: ysort.add_child(sprite)
		home_decor.append(sprite)

func _render_home_menu(message: String) -> void:
	var heading := Label.new()
	heading.text = ("Room 102 · Decorate" if shop_mode == "decorate" else "Mori Home Goods") + "  ·  ¥%d" % Commerce.wallet(Game.flags)
	Porch.headline(heading,36)
	shop_content.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 394)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	shop_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	_life_label(rows, message if not message.is_empty() else "Choose a piece. Owned items can be swapped anytime at home.")
	var first: Button = null
	for id in Home.ITEMS:
		var item: Dictionary = Home.ITEMS[id]
		var button: Button
		if shop_mode == "furniture_shop":
			button = _menu_button(rows, item.label + (" · Owned" if Home.owns(Game.flags,id) else " · ¥%d" % item.price), _purchase_decor.bind(id))
			button.disabled = Home.owns(Game.flags,id) or Commerce.wallet(Game.flags) < int(item.price)
		elif Home.owns(Game.flags,id):
			button = _menu_button(rows, item.label + (" · Placed" if Home.equipped(Game.flags,item.slot) == id else " · Place"), _equip_decor.bind(id))
		else: continue
		if first == null and not button.disabled: first = button
	if shop_mode == "decorate":
		_menu_button(rows, "Clear shelf decoration", _clear_shelf)
	var close := _menu_button(shop_content, "Close", _close_shop)
	shop_panel.reset_size()
	if first: first.grab_focus()
	else: close.grab_focus()

func _purchase_decor(id: String) -> void:
	if shop_mode != "furniture_shop": return
	var message := Home.buy(Game.flags,id)
	_refresh_wallet()
	_render_shop(message + _commerce_save_note())

func _equip_decor(id: String) -> void:
	if area != "room102" or shop_mode != "decorate": return
	if Home.equip(Game.flags,id):
		_draw_home_decor()
		_render_shop("Placed." + _commerce_save_note())

func _clear_shelf() -> void:
	if area != "room102": return
	Home.clear_slot(Game.flags,"shelf")
	_draw_home_decor()
	_render_shop("Shelf cleared." + _commerce_save_note())


func _enter_cafe() -> void:
	if Clock.hour_f() < 8.0 or Clock.hour_f() >= 20.0:
		say(["The café is closed. Open 8 AM–8 PM."])
		return
	go("cafe", Vector2(336, 440), "up")

# Uses the existing original tile atlas and props. Store-specific art can replace these later.
func _shop(store: bool) -> void:
	bounds = Rect2(-24, -24, 720, 520) if store else Rect2(-24,-105,720,610)
	paint(0, 0, 20, 14, "wood_a" if not store else "kitchen_tile")
	if not store:
		for y in range(0, 15, 2):
			paint(0, y, 20, y, "wood_b")
	else:
		paint(0, 12, 20, 14, "paver_a")
	paint(9, 14, 11, 14, "doorstep")
	var bg := ColorRect.new()
	bg.color = Color("#282433")
	bg.position = Vector2(-800, -800)
	bg.size = Vector2(2300, 2100)
	bg.z_index = -40
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	if store:
		for x in [128,384,640]: prop("low_wall",Vector2(x,34))
	else:
		decal("komorebi_wall",Vector2(336,-31),-14)
	wall(Rect2(0, -32, 672, 68))
	wall(Rect2(-32, 0, 32, 480))
	wall(Rect2(672, 0, 32, 480))
	wall(Rect2(0, 480, 672, 32))
	prop("plant", Vector2(38, 72))
	prop("plant", Vector2(630, 72))
	if store:
		prop("desk", Vector2(512, 144))
		for x in [135, 270, 405]:
			prop("shop_shelf", Vector2(x, 190))
			prop("shop_shelf", Vector2(x, 330))
		prop("vending", Vector2(605, 260))
		spot(Vector2(135, 208), "Snack shelf", "Browse", func(): _open_shop("snacks"))
		spot(Vector2(270, 348), "Drink shelf", "Browse", func(): _open_shop("drinks"))
		spot(Vector2(512, 166), "Checkout", "Shop", func(): _open_shop("store"))
		spot(Vector2(600, 110), "Shift board", "Stock shelves", func(): _open_shop("work_store"), 45)
		spot(Vector2(336, 456), "Exit", "Go outside", func(): go("street", Heights.ARRIVALS.danbini, "down"), 50)
	else:
		prop("komorebi_bar",Vector2(534,200))
		prop("lane_menu",Vector2(410,104))
		prop("lane_cuttings",Vector2(64,419))
		prop("lane_cuttings",Vector2(594,419))
		for x in [145, 330]:
			decal("rug", Vector2(x, 275), -12)
			prop("komorebi_table", Vector2(x, 266))
			prop("bench", Vector2(x, 310))
		spot(Vector2(510, 218), "Counter", "Order", func(): _open_shop("cafe"))
		spot(Vector2(410, 118), "Shift board", "Help at café", func(): _open_shop("work_cafe"), 45)
		spot(Vector2(145, 328), "Window seat", "Sit", func(): _sit_at(Vector2(145, 323)))
		spot(Vector2(330, 328), "Table seat", "Sit", func(): _sit_at(Vector2(330, 323)))
		spot(Vector2(336, 456), "Exit", "Go outside", func(): go("street", Heights.ARRIVALS.cafe, "down"), 50)

		paths = Footpaths.new()
		paths.setup(self,Rect2(0,0,672,480),Vector2(336,440))

func _park() -> void:
	bounds = Rect2(0, 0, 1536, 960)
	paint(0, 0, 47, 29, "grass")
	for x in range(1, 47, 5):
		for y in range(1, 29, 6):
			paint(x, y, x, y, "grass_flowers")
	# Wide intersecting paths, not a side-scrolling strip.
	paint(0, 13, 47, 17, "paver_a")
	paint(20, 1, 25, 28, "paver_b")
	paint(4, 4, 14, 9, "gravel")
	paint(32, 20, 43, 26, "petals_paver")
	wall(Rect2(-32, 0, 32, 960))
	wall(Rect2(1536, 0, 32, 960))
	wall(Rect2(0, -32, 1536, 32))
	wall(Rect2(0, 960, 1536, 32))
	for p in [Vector2(155, 245), Vector2(425, 285), Vector2(1030, 300), Vector2(1330, 270), Vector2(230, 830), Vector2(1180, 850)]:
		prop("tree_sakura", p)
	for p in [Vector2(380, 395), Vector2(960, 580), Vector2(1110, 790)]:
		prop("bench", p)
		_park_seat(p)
	for p in [Vector2(110, 400), Vector2(690, 380), Vector2(800, 600), Vector2(1430, 570)]:
		prop("lamp", p)
	prop("vending", Vector2(145, 585))
	spot(Vector2(145, 599), "Vending machine", "Get a drink", _vend)
	spot(Vector2(72, 490), "Sakura Heights", "Walk home", func(): go("street", Heights.ARRIVALS.park, "left"), 55)
	spot(Vector2(1470, 490), "Ramen Street", "Walk east", func(): go("ramen", Vector2(70, 490), "right"), 65)
	spot(Vector2(760, 880), "River Walk", "Follow the path", func(): go("river", Vector2(760, 100), "down"), 65)
	spot(Vector2(220, 490), "Bus stop", "Timetable", func(): _open_shop("bus"), 42)
	spot(Vector2(1110, 725), "Blossom garden", "Look", _tree_line)
	spot(Vector2(520, 720), "Picnic lawn", "Have a picnic", func(): _hobby("picnic"), 50)
	spot(Vector2(1370, 620), "Friendly cat", "Say hello", func(): _hobby("cat"), 45)
	spot(Vector2(760, 105), "Park overlook", "Look", func(): _hidden("overlook"))
	spot(Vector2(1410, 100), "Hilltop Shrine", "Follow steps", func(): go("shrine", Vector2(760, 840), "up"), 65)
	_make_rain()

func _park_seat(p: Vector2) -> void:
	spot(p + Vector2(0, 15), "Park bench", "Sit", func(): _sit_at(p + Vector2(0, 14)))



# ------------------------------------------------------------------------------------------ connected districts
# All layouts use the same world-space foot anchors, tile atlas and actor depth sort.
func _district(id: String) -> void:
	bounds = Rect2(0, 0, 1536, 960)
	paint(0, 0, 47, 29, "grass" if id in ["river", "coast", "country"] else "gravel")
	paint(0, 12, 47, 17, "paver_a")
	paint(21, 3, 26, 26, "paver_b")
	wall(Rect2(-32, 0, 32, 960))
	wall(Rect2(1536, 0, 32, 960))
	wall(Rect2(0, -32, 1536, 32))
	wall(Rect2(0, 960, 1536, 32))
	for p in [Vector2(260, 390), Vector2(760, 390), Vector2(1240, 390), Vector2(380, 700), Vector2(1180, 700)]:
		if id=="station" and p==Vector2(760,390): continue
		prop("lamp", p)
	for p in [Vector2(385, 640), Vector2(1180, 640)]:
		prop("bench", p)
		_park_seat(p)
	match id:
		"station":
			paint(3, 5, 44, 8, "asphalt")
			paint(3, 6, 44, 6, "road_line")
			paint(3, 9, 44, 11, "paver_a")
			wall(Rect2(96, 160, 1344, 128))
			paint(14,10,32,16,"paver_a")
			paint(14,16,32,16,"curb_top")
			prop("lane_lamp",Vector2(539,373))
			prop("lane_bed1",Vector2(690,348))
			prop("lane_bed2",Vector2(952,349))
			prop("lane_cooler",Vector2(602,348))
			prop("bikes",Vector2(499,416))
			prop("lane_camphor",Vector2(470,347))
			prop("lane_blossom",Vector2(1038,381))
			prop("lane_island",Vector2(1008,404))
			petals.append(decal("lane_petals",Vector2(963,417),-12))
			puddles.append(decal("puddle",Vector2(747,474),-9))
			spot(Vector2(602,358),"Vending machine","Buy a drink",_vend)
			var station := prop("minami_station", Vector2(768, 330))
			var signboard := Label.new()
			signboard.position = station.offset+Vector2(110,74)
			signboard.size = Vector2(154,26)
			signboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			signboard.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var enamel := Porch.surface(Color("#29545a"),Color("#352f3b"),2)
			enamel.set_content_margin_all(0)
			enamel.shadow_size = 0
			signboard.add_theme_stylebox_override("normal",enamel)
			Porch.headline(signboard,21)
			signboard.text = "MINAMI STATION"
			station.add_child(signboard)
			prop("house", Vector2(310, 380))
			prop("danbini", Vector2(1210, 380))
			spot(Vector2(845, 350), "Ticket gate", "Train tickets", func(): _open_shop("train"), 65)
			spot(Vector2(300, 560), "Bus shelter", "Timetable", func(): _open_shop("bus"), 60)
			_exit_to(PLAZA_EXIT, "street", Heights.ARRIVALS.station, "right")
		"ramen":
			paint(0, 18, 47, 22, "asphalt")
			prop("ren_ramen", Vector2(440, 380))
			prop("house", Vector2(1120, 380))
			_sign("REN'S RAMEN", Vector2(440, 390))
			prop("vending", Vector2(650, 420))
			prop("aframe", Vector2(520, 445))
			spot(Vector2(502, 410), "Ren’s ramen", "Enter", func(): _enter_ramen(), 60)
			spot(Vector2(1120, 410), "Help wanted", "Kitchen shift", func(): _open_shop("work_ramen"), 60)
			_exit_to(Vector2(70, 490), "park", Vector2(1420, 490), "left")
			_exit_to(Vector2(1470, 490), "neon", Vector2(100, 490), "right")
		"neon":
			paint(0, 18, 47, 22, "asphalt")
			prop("neon_arcade", Vector2(360, 380))
			prop("cafe", Vector2(800, 380))
			prop("house", Vector2(1250, 380))
			_sign("ARCADE • ECLIPSE", Vector2(360, 392))
			_sign("RECORDS & BOOKS", Vector2(800, 392))
			spot(Vector2(442, 415), "Arcade", "Enter", func(): go("arcade_inside", Vector2(336, 440), "up"), 60)
			spot(Vector2(510, 425), "Arcade display", "Look", func(): _hidden("arcade"), 45)
			spot(Vector2(1250, 410), "Karaoke lounge", "Practice melody", func(): _start_activity("music"), 60)
			spot(Vector2(800, 415), "Record shop", "Browse window", func(): say(["A sleeve with a hand-drawn moon. Someone recommends it in a little handwritten note."]), 60)
			_exit_to(Vector2(70, 490), "ramen", Vector2(1420, 490), "left")
			_exit_to(Vector2(1470, 490), "community", Vector2(100, 490), "right")
		"river", "coast":
			var water := ColorRect.new()
			water.color = Color("#446e84") if id == "river" else Color("#507f97")
			water.position = Vector2(0, 730)
			water.size = Vector2(1536, 230)
			water.z_index = -18
			water.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(water)
			for y in range(752, 950, 32):
				var wave := ColorRect.new()
				wave.position = Vector2((y * 7) % 180, y)
				wave.size = Vector2(1350, 2)
				wave.color = Color(0.65, 0.82, 0.83, 0.35)
				wave.z_index = -17
				wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(wave)
			wall(Rect2(0, 730, 1536, 230))
			paint(0, 21, 47, 22, "gravel")
			for p in [Vector2(180, 330), Vector2(520, 270), Vector2(1070, 310), Vector2(1400, 350)]:
				prop("tree_sakura", p)
			spot(Vector2(760, 710), "Waterfront", "Watch the water", func(): _hidden("water"), 55)
			spot(Vector2(1050, 705), "Fishing spot", "Fish", func(): _start_activity("fish"), 50)
			if id == "coast": spot(Vector2(1260, 700), "Shells", "Collect", func(): _hobby("shell"), 45)
			if id == "river":
				_exit_to(Vector2(760, 75), "park", Vector2(760, 840), "up")
			else:
				spot(Vector2(70, 490), "Seaside station", "Return train", func(): _open_shop("train"), 60)
		"country":
			for p in [Vector2(220, 270), Vector2(510, 300), Vector2(1040, 320), Vector2(1320, 290), Vector2(310, 820), Vector2(1270, 830)]:
				prop("tree_sakura", p)
			prop("house", Vector2(780, 345))
			_sign("HOSHINO COUNTRYSIDE", Vector2(780, 360))
			spot(Vector2(780, 395), "Old house mailbox", "Read letter", func(): _hidden("letter"), 55)
			spot(Vector2(70, 490), "Country station", "Return train", func(): _open_shop("train"), 60)
	_make_rain()

func _sign(caption: String, p: Vector2) -> void:
	var l := Label.new()
	l.text = caption
	l.position = p - Vector2(135, 24)
	l.size = Vector2(270, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_outline_color", Color("#211c2e"))
	l.add_theme_constant_override("outline_size", 5)
	l.z_index = 2
	ysort.add_child(l)

func _exit_to(p: Vector2, dest: String, at: Vector2, face: String) -> void:
	spot(p, Districts.title(dest), "Walk", func(): go(dest, at, face), 65)

func _hidden(id: String) -> void:
	var detail: Dictionary = Districts.moment(id, Clock.hour_f(), Clock.season(), Clock.raining())
	if detail.has("memory"):
		Districts.remember(Game.flags, detail.memory)
		_commerce_save_note()
	say(detail.lines)

# ------------------------------------------------------------------------------------------ map, jobs, transit
func _render_neighborhood_menu(message: String) -> void:
	var heading := Label.new()
	heading.text = {"map": "Michi · Neighborhood", "train": "RailGo · Train tickets", "bus": "Bus timetable", "memories": "Memory Lane"}.get(shop_mode, "Optional part-time shift")
	Porch.headline(heading,36)
	shop_content.add_child(heading)
	var summary := Label.new()
	summary.text = message if not message.is_empty() else "You are in %s · ¥%d" % [Districts.title(area), Commerce.wallet(Game.flags)]
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_content.add_child(summary)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 394)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	shop_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var first: Button = null
	if shop_mode == "map":
		if area in ["street","station"]:
			first = _menu_button(rows,"Walk home   ·   Room 102",walk_home)
			_life_label(rows,"Leave Minami Station to the right. Follow the lane to the green door under the balcony. Steer to cancel.")
		elif area not in OUTDOOR:
			first = _menu_button(rows,"Walk outside",walk_home)
			_life_label(rows,"The door is at the bottom of the room.")
		elif area in ["country","coast"]:
			_life_label(rows,"Take the return train on the left to Minami Station. Open Michi there to walk home.")
		else:
			_life_label(rows,"Home   ·   Room 102, Sakura Heights. Open Michi in Sakura Heights to walk to the green door.")
		for id in AREAS:
			var l := Label.new()
			var visited: Array = Game.flags.get("districts_visited", [])
			l.text = ("%s · " % ("Here" if id == area else "Visited" if id in visited else "Explore")) + Districts.title(id)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rows.add_child(l)
		var note := Label.new()
		note.text = "Station — Sakura Heights — Park — Ramen — Neon\nPark — River Walk / Shrine\nSakura Heights — Shopping Lane — Community — Neon / University\nTrain: Station ↔ Coast / Countryside"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(note)
		var memories := _menu_button(rows, "Memory Lane", func(): _open_shop("memories"))
		if not first: first = memories
	elif shop_mode == "memories":
		var entries: Array = Game.flags.get("hidden_memories", [])
		if entries.is_empty():
			var l := Label.new()
			l.text = "Some days leave a little memory."
			rows.add_child(l)
		for id in entries:
			var l := Label.new()
			l.text = Districts.memory_name(id)
			rows.add_child(l)
	elif shop_mode in ["train", "bus"]:
		for route in Districts.routes(area, shop_mode):
			var fare := Districts.effective_fare(Game.flags, area, route)
			var label := "%s · ¥%d · %d min" % [Districts.title(route.to), fare, route.minutes]
			if fare == 0 and int(route.fare) > 0: label += " · courtesy return"
			var btn := _menu_button(rows, label, _board.bind(route))
			btn.disabled = Commerce.wallet(Game.flags) < fare
			if first == null and not btn.disabled: first = btn
	else:
		var job: Dictionary = Districts.JOBS.get(shop_mode, {})
		if not job.is_empty():
			first = _menu_button(rows, "%s · %d min · +¥%d" % [job.label, job.minutes, job.pay], _begin_work.bind(shop_mode))
			first.disabled = not Districts.can_work(Game.flags, shop_mode, Clock.day_index(), Clock.hour_f())
			var simple := _menu_button(rows, "Simple shift (skip activity)", _work_shift.bind(shop_mode))
			simple.disabled = first.disabled
			if shop_mode=="work_cafe":
				_life_label(rows,"Practice at the counter   /   No pay or time limit")
				for recipe in Komorebi.RECIPES.size():
					var practice := _menu_button(rows,Komorebi.RECIPES[recipe],_practice.bind(recipe))
					if first.disabled: first = practice
			var l := Label.new()
			l.text = "Optional. No penalty for skipping. One paid shift per location per day."
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rows.add_child(l)
	var close := _menu_button(shop_content, "Close", _close_shop)
	shop_panel.reset_size()
	if first and not first.disabled: first.grab_focus()
	else: close.grab_focus()

func _menu_button(parent: Control, caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(callback)
	Porch.feedback(b)
	parent.add_child(b)
	return b

func _work_shift(id: String) -> void:
	if shop_mode != id or not shop_panel.visible: return
	if not Districts.can_work(Game.flags, id, Clock.day_index(), Clock.hour_f()): return
	var job: Dictionary = Districts.JOBS[id]
	Districts.complete_work(Game.flags, id, Clock.day_index())
	Clock.advance(int(job.minutes))
	_refresh_wallet()
	_render_shop("Shift complete. Earned ¥%d." % job.pay + _commerce_save_note())

func _board(route: Dictionary) -> void:
	if journey_active or not shop_panel.visible or shop_mode not in ["train", "bus"]: return
	if not Districts.routes(area, shop_mode).has(route): return
	if not Districts.pay_fare(Game.flags, route, area): return
	var vehicle := shop_mode
	_close_shop()
	_refresh_wallet()
	journey_active = true
	journey_clock_paused = Clock.paused
	Clock.paused = true
	journey_destination = route.to
	journey_minutes = int(route.minutes)
	player.busy = true
	player.cancel_route()
	prompt.hide()
	touch_btn.hide()
	# An optional moving-window view; skip immediately, no required artificial wait.
	journey_view = Control.new()
	journey_view.size = Vector2(1344, 756)
	hud.add_child(journey_view)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#211e30")
	backdrop.size = Vector2(1344, 756)
	journey_view.add_child(backdrop)
	var window := Control.new()
	window.position = Vector2(142, 120)
	window.size = Vector2(1060, 400)
	window.clip_contents = true
	journey_view.add_child(window)
	var sky := ColorRect.new()
	sky.color = Color("#7b91aa") if Clock.hour_f() < 19 else Color("#343b63")
	sky.size = window.size
	window.add_child(sky)
	var scenery := Control.new()
	window.add_child(scenery)
	for i in range(8):
		var hill := ColorRect.new()
		hill.color = Color("#536e68") if i % 2 == 0 else Color("#657b71")
		hill.position = Vector2(i * 280, 160 + (i % 3) * 26)
		hill.size = Vector2(285, 240)
		scenery.add_child(hill)
		var tree := ColorRect.new()
		tree.color = Color("#334e49")
		tree.position = Vector2(i * 280 + 80, 210)
		tree.size = Vector2(30, 190)
		scenery.add_child(tree)
	# Carriage seat and the player's actual current outfit, rather than a generic loading icon.
	var seat := ColorRect.new()
	seat.color = Color("#584b69")
	seat.position = Vector2(470, 505)
	seat.size = Vector2(300, 100)
	journey_view.add_child(seat)
	var passenger := LayeredSprite.new()
	passenger.set_appearance(player.spr.appearance)
	passenger.position = Vector2(620, 590)
	passenger.scale = Vector2(2, 2)
	journey_view.add_child(passenger)
	passenger.face("down")
	passenger.play("sit")
	var weather_line := Label.new()
	weather_line.text = "Rain on the window" if Clock.raining() else ("Last light on the rooftops" if Clock.hour_f() >= 16 and Clock.hour_f() < 20 else "Watch the neighborhood pass by")
	weather_line.position = Vector2(142, 625)
	weather_line.add_theme_font_size_override("font_size", 18)
	journey_view.add_child(weather_line)
	if Clock.raining():
		for i in range(20):
			var drop := ColorRect.new()
			drop.color = Color(0.8, 0.88, 1.0, 0.32)
			drop.position = Vector2((i * 113) % 1040, (i * 67) % 370)
			drop.size = Vector2(2, 23)
			drop.rotation = -0.2
			window.add_child(drop)
	_sound("bell")
	var headline := Label.new()
	headline.text = "%s to %s · %d game minutes" % [vehicle.capitalize(), Districts.title(journey_destination), journey_minutes]
	headline.position = Vector2(142, 54)
	headline.add_theme_font_size_override("font_size", 28)
	journey_view.add_child(headline)
	var skip := Button.new()
	skip.text = "Arrive now"
	skip.position = Vector2(1050, 610)
	skip.custom_minimum_size = Vector2(180, 56)
	skip.pressed.connect(_finish_journey)
	journey_view.add_child(skip)
	skip.grab_focus()
	journey_tween = create_tween()
	if Settings.get_v("reduced_motion", false):
		journey_tween.tween_callback(_finish_journey)
	else:
		journey_tween.tween_property(scenery, "position:x", -1100.0, 5.0)
		journey_tween.tween_callback(_finish_journey)

func _finish_journey() -> void:
	if not journey_active: return
	journey_active = false
	if journey_tween and journey_tween.is_valid(): journey_tween.kill()
	if is_instance_valid(journey_view):
		journey_view.hide()
		journey_view.queue_free()
	if Game.flags.get("moving_day_train",false):
		Game.flags.erase("moving_day_train")
		Game.flags["walk_with_daichi"] = true
		Clock.paused = journey_clock_paused
		player.busy = false
		_sound("bell")
		_check_intro()
		return
	Clock.advance(journey_minutes)
	Clock.paused = journey_clock_paused
	Districts.remember(Game.flags, "ticket_" + journey_destination)
	var arrival := Vector2(100, 490)
	if journey_destination == "park": arrival = Vector2(220, 530)
	elif journey_destination == "station": arrival = Vector2(768, 420)
	go(journey_destination, arrival, "down")


# ------------------------------------------------------------------------------------------ actions
func go(id: String, at: Vector2, face := "down", continue_home := false) -> void:
	if _transit or journey_active or not cinema_id.is_empty() or id not in AREAS: return
	_transit = true
	if toast_tween and toast_tween.is_valid(): toast_tween.kill()
	toast.modulate.a = 0.0
	track_wet_shoes = area in OUTDOOR and id not in OUTDOOR and Clock.raining()
	pending_spot.clear()
	player.cancel_route()
	player.velocity = Vector2.ZERO
	player.busy = true
	prompt.hide()
	touch_btn.hide()
	transition_caption.text = Districts.title(id)
	transition_caption.modulate.a = 0.0
	transition_caption.show()
	if (area in OUTDOOR) != (id in OUTDOOR): _sound("door")
	var duration := 0.08 if Settings.get_v("reduced_motion", false) else 0.22
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, duration)
	tw.parallel().tween_property(transition_caption, "modulate:a", 1.0, duration)
	tw.tween_callback(func():
		build(id, at, face)
		Game.flags["w3q_x"] = player.position.x; Game.flags["w3q_y"] = player.position.y
		if Game.moving_day_return.is_empty() and not Save.save(0): toast_msg("Could not autosave. Your session is still active."))
	tw.tween_property(fade, "color:a", 0.0, duration)
	tw.parallel().tween_property(transition_caption, "modulate:a", 0.0, duration)
	tw.tween_callback(func():
		transition_caption.hide()
		_transit = false
		if is_instance_valid(player): player.busy = false
		_check_intro()
		if continue_home: walk_home())



# ------------------------------------------------------------------------------------------ in-world cinematics
func _opening_ride() -> void:
	journey_active = true
	journey_clock_paused = Clock.paused
	Clock.paused = true
	player.busy = true
	overlay.hide()
	var ride := preload("res://scripts/ui/MinamiLocal.gd").new()
	journey_view = ride
	hud.add_child(ride)
	ride.setup(player.spr.appearance,_finish_journey)
	journey_tween = create_tween()
	journey_tween.tween_interval(9)
	journey_tween.tween_callback(_finish_journey)

func _check_intro() -> void:
	if journey_active: return
	if not Game.flags.get("intro_pending", false) or _transit or not cinema_id.is_empty(): return
	if area == "station" and not Cinema.seen(Game.flags,"arrival"):
		if Game.flags.get("moving_day_train",false):
			_opening_ride()
			return
		var daichi := _npc("daichi", player.global_position + Vector2(80, 18), "left")
		_start_cinema("arrival", daichi)
	elif area == "street" and not Cinema.seen(Game.flags,"welcome"):
		# Welcome is delivered when the player reaches Fumi, not from across the map.
		for n in npcs:
			if n.name == "fumi":
				if player.global_position.distance_to(n.global_position) < 140:
					_start_cinema("welcome", n)
				return
	elif area == "room102" and not Cinema.seen(Game.flags,"room"):
		_start_cinema("room")

func _start_cinema(id: String, actor: Actor3Q = null) -> void:
	if _transit or journey_active or not cinema_id.is_empty() or dialog.visible or shop_panel.visible: return
	if Cinema.seen(Game.flags,id) or not Cinema.SCENES.has(id): return
	cinema_id = id
	cinema_actor = actor
	cinema_clock_paused = Clock.paused
	Clock.paused = true
	player.cancel_route()
	player.velocity = Vector2.ZERO
	player.busy = true
	if player.sitting: player.sit(false)
	player.spr.play("idle")
	prompt.hide()
	touch_btn.hide()
	cinema_offset = cam.offset
	if is_instance_valid(actor):
		actor.busy = true
		actor.target = null
		actor.spr.face(LayeredSprite.dir_from_vector(player.global_position - actor.global_position))
		player.spr.face(LayeredSprite.dir_from_vector(actor.global_position - player.global_position))
	cinema_overlay = Control.new()
	cinema_overlay.size = Vector2(1344, 756)
	cinema_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cinema_overlay)
	for y in [0, 706]:
		var bar := ColorRect.new()
		bar.position = Vector2(0,y)
		bar.size = Vector2(1344,50)
		bar.color = Color("#211d2c")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cinema_overlay.add_child(bar)
	var skip := Button.new()
	skip.text = "Skip scene · B / Esc"
	skip.position = Vector2(1100,7)
	skip.custom_minimum_size = Vector2(225,36)
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(_finish_cinema)
	cinema_overlay.add_child(skip)
	var caption := Label.new()
	caption.text = Cinema.SCENES[id].title
	caption.position = Vector2(24,12)
	caption.add_theme_font_size_override("font_size",22)
	cinema_overlay.add_child(caption)
	if not Settings.get_v("reduced_motion", false):
		var shift := Vector2(0,-35)
		if is_instance_valid(actor): shift = (actor.global_position-player.global_position)*0.35 + Vector2(0,-35)
		cinema_tween = create_tween()
		cinema_tween.tween_property(cam,"offset",cinema_offset+shift,0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		cinema_tween.tween_callback(_cinema_dialogue)
	else:
		_cinema_dialogue()

func _cinema_dialogue() -> void:
	if cinema_id.is_empty(): return
	say(Cinema.SCENES[cinema_id].lines, _finish_cinema)

func _finish_cinema() -> void:
	if cinema_id.is_empty(): return
	var id := cinema_id
	cinema_id = ""
	if cinema_tween and cinema_tween.is_valid(): cinema_tween.kill()
	dialog_lines.clear()
	_on_done = null
	dialog.hide()
	if is_instance_valid(cinema_overlay):
		cinema_overlay.hide()
		cinema_overlay.queue_free()
	cam.offset = cinema_offset
	Clock.paused = cinema_clock_paused
	if is_instance_valid(cinema_actor):
		cinema_actor.busy = false
		if id == "arrival":
			npcs.erase(cinema_actor)
			cinema_actor.queue_free()
	cinema_actor = null
	player.busy = false
	Cinema.complete(Game.flags,id)
	if not Game.moving_day_return.is_empty():
		if id=="welcome":
			go("room102",Vector2(240,410),"up")
			return
		if id=="room":
			Game.restore_after_replay()
			_transit=true
			get_tree().reload_current_scene.call_deferred()
			return
	if id=="arrival" and Game.flags.get("walk_with_daichi",false):
		Game.flags.erase("walk_with_daichi")
		go("street",Vector2(651,362),"right")
		return
	_commerce_save_note()


func _indoor_exit() -> Dictionary:
	if area in OUTDOOR:return {}
	for it in interactables:
		if it.label in ["Door","Exit"] or it.pos==Vector2(336,456):return it
	return {}

func _step_outside() -> void:
	var door:=_indoor_exit()
	if door.is_empty():return
	_close_shop()
	_use(door)

func _leave_room() -> void:
	if area!="room102":return
	if shop_panel.visible:_close_shop()
	Game.flags.erase("daichi_over")
	go("street",Heights.ARRIVALS.room102,"down")

func _plum_juice() -> void:
	var first:=not Game.flags.has("plum_day")
	Game.flags.plum_day=Clock.day_index()
	Clock.advance(3)
	var line:="The ice shifts in the glass. Rain ticks against the kitchen window." if Clock.raining() else "A plum bumps against the side of the jar. The last sip is always the sweetest."
	if first:line="Under the lid there’s a folded note. “One spoonful of syrup, plenty of cold water. Keep the jar. — Fumi”"
	say([line+_commerce_save_note()])

func _window_view() -> void:
	var text := "Laundry moves gently in the breeze. Someone is walking home."
	if Clock.raining(): text = "Rain trickles down the glass. The windows across the street glow warmly."
	elif Clock.hour_f() >= 20 or Clock.hour_f() < 5: text = "A few lit windows, the distant hum of a train. The neighborhood is winding down."
	elif Clock.hour_f() >= 16.5: text = "Warm sunset light falls across the floor."
	say([text])

func _setup_audio() -> void:
	ambience = AudioStreamPlayer.new()
	ambience.stream = load("res://assets/music/lofi.ogg")
	ambience.volume_db = -22
	add_child(ambience)
	ambience.finished.connect(func(): ambience.play())
	ambience.play()
	radio_on=Game.flags.get("music_enabled",true)
	ambience.stream_paused=not radio_on
	rain_audio = AudioStreamPlayer.new()
	rain_audio.stream = load("res://assets/sfx/rain.wav")
	add_child(rain_audio)
	rain_audio.finished.connect(func():
		if Clock.raining(): rain_audio.play())
	effect_audio = AudioStreamPlayer.new()
	add_child(effect_audio)

func _update_ambience() -> void:
	if not is_instance_valid(ambience): return
	var master := float(Settings.get_v("vol_master", 1.0))
	ambience.volume_db = linear_to_db(maxf(0.0001, master * float(Settings.get_v("vol_music", 0.8)) * 0.22))
	rain_audio.volume_db = linear_to_db(maxf(0.0001, master * float(Settings.get_v("vol_ambience", 0.8)) * (0.35 if area in OUTDOOR else 0.08)))
	if Clock.raining() and not rain_audio.playing: rain_audio.play()
	elif not Clock.raining() and rain_audio.playing: rain_audio.stop()

func _sound(id: String) -> void:
	if not is_instance_valid(effect_audio): return
	effect_audio.stream = load("res://assets/sfx/" + id + ".wav")
	effect_audio.volume_db = linear_to_db(maxf(0.0001, float(Settings.get_v("vol_master", 1.0)) * float(Settings.get_v("vol_ui", 0.8)) * 0.3))
	effect_audio.play()

func _vend() -> void:
	_open_shop("vending")

func _tree_line() -> void:
	var lines := {"Spring": "Petals drift onto your shoulders. Some stick to your bag.", "Summer": "Thick green leaves. Cicadas somewhere above.",
		"Autumn": "The leaves are turning copper. A few crunch underfoot.", "Winter": "Bare branches with tiny buds already waiting."}
	say([lines.get(Clock.season(), "")])

func _sit_at(p: Vector2) -> void:
	player.cancel_route()
	player.global_position = p
	player.spr.face("down")
	player.sit(true)
	toast_msg("Move to stand up")

func _sleep() -> void:
	if _transit or journey_active: return
	_transit = true
	player.cancel_route()
	player.velocity = Vector2.ZERO
	player.busy = true
	prompt.hide()
	touch_btn.hide()
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func():
		if Game.flags.get("daichi_over",false):
			Game.flags.erase("daichi_over")
			for guest in npcs.duplicate():
				if guest.name=="daichi":
					npcs.erase(guest)
					guest.queue_free()
			interactables=interactables.filter(func(p):return p.label!="Daichi")
		Clock.sleep_until(7.0)
		_commerce_save_note()
		_update_time())
	tw.tween_interval(0.6)
	tw.tween_property(fade, "color:a", 0.0, 0.8)
	tw.tween_callback(func():
		_transit = false
		say(["Morning. %s." % Clock.date_text()]))

func _talk(id: String, who: Actor3Q) -> void:
	if id == "fumi" and Game.flags.get("intro_pending", false) and not Cinema.seen(Game.flags,"welcome"):
		_start_cinema("welcome",who)
		return
	who.busy = true
	if id=="fumi" and Game.flags.has("plum_day") and not Game.flags.get("plum_recipe",false):
		Game.flags.plum_recipe=true
		say(["Fumi: You found the plum syrup! Did I remember to put instructions on the lid?",
			"Fumi: Daichi drank it straight once. Said his eyebrows hurt." + _commerce_save_note()],func():who.busy=false)
		return
	who.spr.face(LayeredSprite.dir_from_vector(player.global_position - who.global_position))
	player.spr.face(LayeredSprite.dir_from_vector(who.global_position - player.global_position))
	if Campus.conversation(self, id, who): return
	if id == "ren" and area == "park" and Clock.hour_f() >= 22.0 and not Cinema.seen(Game.flags,"night_music"):
		_start_cinema("night_music", who)
		return
	var lines := SmallTalk.visit(id, Clock.raining())
	if id=="daichi" and Game.flags.get("kept_sign",false) and not Game.flags.get("sign_recalled",false):
		lines = ["Daichi: You actually kept that soggy sign?", "Daichi: Hang on. I spent ages doing the back. Did you turn it over?", "Daichi: …Okay, it just says ‘this way up’."]
		Game.flags.sign_recalled = true
	if id == "fumi":
		var reply := int(Game.flags.get("fumi_windowsill", -1))
		if not Game.flags.has("fumi_windowsill"):
			lines.append({"question": "Fumi: What would you grow there?"})
		elif reply >= 0 and reply < SmallTalk.SILL.size() and not Game.flags.get("fumi_recalled", false):
			lines.append("Fumi: " + SmallTalk.SILL[reply][2])
			Game.flags["fumi_recalled"] = true
		elif Game.flags.get("latest_plant","") in ["mint","sweet_pea","tomato"]:
			lines.append("Fumi: " + {"mint":"I could smell that mint all the way up the stairs.","sweet_pea":"Those sweet peas of yours have found the railing. Clever little things.","tomato":"I’ve washed my biggest salad bowl. Just in case."}[Game.flags.latest_plant])
	say(lines, func(): who.busy = false)

# ------------------------------------------------------------------------------------------ per frame
func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player): return
	if area in OUTDOOR:
		for n in npcs:
			if n.has_meta("patrol") and not n.busy:
				var pts: Array = n.get_meta("patrol")
				if n.target == null:
					if area=="street":
						var delay := float(n.get_meta("rest",4.0))-delta
						n.set_meta("rest",delay if delay>0 else 5.0)
						if delay>0 or Clock.paused: continue
					var i: int = n.get_meta("pi", 0)
					n.set_meta("pi", (i + 1) % pts.size())
					n.target = pts[i]
		for it in interactables:
			if it.has("actor"): it.pos = it.actor.global_position
	overlay.visible = not (_transit or journey_active or dialog.visible or shop_panel.visible or not cinema_id.is_empty())
	if overlay.visible:
		overlay.update_mode(area in OUTDOOR)
	player.analog = overlay.stick if overlay.visible else Vector2.ZERO
	if area in OUTDOOR and cinema_id.is_empty() and not Settings.get_v("reduced_motion",false):
		var lead := player.velocity.limit_length(118) * 0.095
		cam.position = cam.position.lerp(Vector2(0,_camera_height())+lead,1.0-exp(-4*delta))
	if _transit or journey_active or not cinema_id.is_empty(): return
	if shop_panel.visible or taking_photo: return
	if not dialog.visible: _sync_people()
	for n in npcs.duplicate():
		if is_instance_valid(n) and n.has_meta("leaving") and n.target == null: _remove_person(n)
	_story_tick(delta)
	if not pending_spot.is_empty() and not dialog.visible:
		if player.analog.length() > 0.1 or Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.1:
			pending_spot.clear()
		elif player.global_position.distance_to(pending_spot.pos) < pending_spot.r:
			var selected := pending_spot.duplicate()
			pending_spot.clear()
			_use(selected)
			if _transit or shop_panel.visible or journey_active: return
		elif player.target == null or Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.1:
			pending_spot.clear()
	# occlusion: a tall prop in front of the player fades so you never lose your character
	var pr := Rect2(player.global_position + Vector2(-16, -80), Vector2(32, 80))
	for s in occluders:
		var sz: Vector2 = s.texture.get_size()
		var r := Rect2(s.global_position + s.offset, sz)
		var hide: bool = r.intersects(pr) and player.global_position.y < s.global_position.y
		if not hide and s.modulate.a == 1.0: continue
		s.modulate.a = move_toward(s.modulate.a, 0.32 if hide else 1.0, delta * 5.0)
		if s.has_meta("light"): s.get_meta("light").modulate.a = s.modulate.a
	# nearest interactable in front of the player
	focus = null
	var best := 1e9
	if not dialog.visible and not player.sitting:
		var fwd: Vector2 = {"down": Vector2(0, 1), "up": Vector2(0, -1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[player.spr.dir]
		for it in interactables:
			var d: Vector2 = it.pos - player.global_position
			var dist := d.length() - maxf(0.0, d.normalized().dot(fwd)) * 14.0
			if d.length() < it.r and dist < best:
				best = dist; focus = it
	if focus:
		prompt.text = "%s   %s" % [_key("interact"), focus.verb]
		if focus.verb in ["Enter","Talk","Walk south","Look","Read"]: prompt.text += "  ·  " + focus.label
		overlay.show_prompt()
	else:
		prompt.visible = false

	if area in OUTDOOR and overlay.visible and Input.is_action_just_pressed("zoom_in"): _zoom(0.25)
	if area in OUTDOOR and overlay.visible and Input.is_action_just_pressed("zoom_out"): _zoom(-0.25)

func _zoom(d: float) -> void:
	var z := clampf(cam.zoom.x + d, 1.0, 2.5)
	cam.zoom = Vector2(z, z)
	Settings.set_v("zoom", z)

func _key(action: String) -> String:
	match Settings.device:
		"pad": return "Ⓐ"
		"touch": return "Tap"
	return "[E]"

func _unhandled_input(e: InputEvent) -> void:
	if taking_photo or _transit or player == null: return
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if not cinema_id.is_empty():
		if e.is_action_pressed("cancel"):
			_finish_cinema()
			get_viewport().set_input_as_handled()
		elif dialog.visible and (e.is_action_pressed("interact") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)):
			_next_line()
			get_viewport().set_input_as_handled()
		return
	if journey_active:
		if e.is_action_pressed("cancel") or e.is_action_pressed("interact"):
			_finish_journey()
			get_viewport().set_input_as_handled()
		return
	if shop_panel.visible:
		if e.is_action_pressed("cancel"):
			if shop_content.has_node("Computer"): shop_content.get_node("Computer").back()
			elif from_phone and shop_mode!="phone": _open_shop("phone")
			else: _close_shop()
			get_viewport().set_input_as_handled()
		return
	if dialog.visible:
		if dialog.choices.visible:
			if e.is_action_pressed("cancel"): _next_line()
			elif e.is_action_pressed("interact"):
				var button := get_viewport().gui_get_focus_owner()
				if button and button.get_parent() == dialog.choices: _reply_to_fumi(button.get_index())
			return
		if e.is_action_pressed("interact") or e.is_action_pressed("cancel") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			_next_line(); get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("phone"):
		_open_shop("phone")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("inventory"):
		_open_shop("bag")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("interact") and focus:
		_use(focus); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("cancel") and player.sitting:
		player.sit(false)
	elif e.is_action_pressed("pause") or e.is_action_pressed("cancel"):
		_open_shop("pause")
		get_viewport().set_input_as_handled()
	elif area in OUTDOOR and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom(0.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.25)
	elif e is InputEventScreenTouch and e.pressed:
		overlay.start_touch(e)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		_tap(e.position)
		get_viewport().set_input_as_handled()

func _tap(screen: Vector2) -> void:
	if not overlay.visible or _transit or shop_panel.visible or dialog.visible or not cinema_id.is_empty(): return
	var wp: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen
	pending_spot.clear()
	if player.sitting: player.sit(false)
	var best := 52.0
	var chosen := {}
	for it in interactables:
		var d := wp.distance_to(it.pos + Vector2(0,-36))
		if d < best:
			best = d
			chosen = it
	if chosen.is_empty(): navigate(wp)
	elif player.global_position.distance_to(chosen.pos) < chosen.r: _use(chosen)
	else:
		pending_spot = chosen.duplicate()
		navigate(chosen.pos, chosen.r)

const PLAZA_EXIT := Vector2(1470,490)

func walk_home() -> void:
	if (area in OUTDOOR and area not in ["station","street"]) or _transit or journey_active or dialog.visible or not cinema_id.is_empty(): return
	if shop_panel.visible:
		if shop_mode!="map": return
		_close_shop()
	if player.sitting: player.sit(false)
	if area not in OUTDOOR:
		var door:=_indoor_exit()
		if door.is_empty():return
		if player.position.distance_to(door.pos)<door.r:
			_use(door)
		else:
			pending_spot=door.duplicate()
			pending_spot.home=true
			navigate(door.pos,door.r)
		return
	var at_station := area=="station"
	var goal:Vector2 = PLAZA_EXIT if at_station else Heights.DOORS.room102
	var reach := 65 if at_station else 46
	var arrive := func():
		if at_station: go("street",Heights.ARRIVALS.station,"right",true)
		else: go("room102",Vector2(240,410),"up")
	if player.position.distance_to(goal)<reach:
		arrive.call()
		return
	pending_spot={"pos":goal,"r":reach,"fn":arrive,"home":true}
	navigate(goal,reach)

func _camera() -> void:
	_open_shop("photos")

func navigate(goal: Vector2, reach := 0.0) -> void:
	player.cancel_route()
	if paths:
		var waypoints := paths.route(player.position,goal,reach)
		if waypoints.is_empty():
			pending_spot.clear()
			toast_msg("There’s no clear path there.")
			return
		player.follow(waypoints)
	else:
		player.target = goal + Vector2.DOWN * minf(reach,24)

func _use(it: Dictionary) -> void:
	if _transit or journey_active or not cinema_id.is_empty() or dialog.visible or shop_panel.visible: return
	pending_spot.clear()
	player.cancel_route()
	it.fn.call()

# ------------------------------------------------------------------------------------------ time of day
func _update_time() -> void:
	if Game.flags.has("devices"):
		Devices.refresh_room(self)
		var parcel := Devices.arrived()
		if toast and not parcel.is_empty() and not parcel.get("notified",false) and not shop_panel.visible:
			parcel.notified=true
			toast_msg("Your parcel is by the door in Room 102.")
	if tint == null: return
	var h := Clock.hour_f()
	var day := Color(1, 1, 1)
	var dusk := Color(1.0, 0.8, 0.78)
	var night := Color(0.38, 0.4, 0.66)
	var c: Color
	if h < 5: c = night
	elif h < 7: c = night.lerp(day, (h - 5) / 2.0)
	elif h < 16.5: c = day
	elif h < 18.5: c = day.lerp(dusk, (h - 16.5) / 2.0)
	elif h < 20: c = dusk.lerp(night, (h - 18.5) / 1.5)
	else: c = night
	var wet := Clock.raining() and area in OUTDOOR
	if wet: c = c * Color(0.82, 0.86, 0.95)
	if area not in OUTDOOR: c = c.lerp(Color(1, 0.95, 0.88), 0.55)   # warm lamp light indoors
	tint.color = c
	var n := clampf((1.0 - c.v) / 0.45, 0.0, 1.0) if area in OUTDOOR else clampf((1.0 - c.v) / 0.3, 0.0, 1.0)
	if area == "street":
		n = smoothstep(16.9,19.5,h) if h>=12 else 1.0-smoothstep(5.0,7.0,h)
	if lights_root: lights_root.modulate.a = n
	if area == "street":
		windows.update_hour(h)
		garden.refresh()
		if foliage != Clock.season():
			foliage = Clock.season()
			for drift in petals: drift.visible = foliage == "Spring"
			for tree in grove:
				var variant := "camphor"
				if foliage == "Winter": variant = "snow"
				elif foliage == "Autumn": variant = "maple"
				elif foliage == "Spring" and tree.get_meta("cherry"): variant = "blossom"
				tree.texture = load(ART+"lane_"+variant+".png")
		for shadow in shadows:
			shadow.offset.x = clampf((12.0-h)*6,-35,35)
			shadow.modulate.a = 0.5 if wet or n>0.3 else 1.0
		for strip in reflections:
			strip.visible = wet
			strip.modulate.a = 0.4+n*0.6
	if rain: rain.emitting = wet
	_update_ambience()
	for p in puddles: p.visible = wet or Clock.forecast(Clock.day_index()).get("rain", false)
	overlay.refresh()

# ------------------------------------------------------------------------------------------ HUD
func _hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	hud.add_child(overlay)
	overlay.setup(self)
	wallet_btn = controls.get_child(2)
	touch_btn = overlay.use
	prompt = overlay.prompt
	dialog = Conversation.new()
	dialog.replied.connect(_reply_to_fumi)
	dialog.visible = false
	hud.add_child(dialog)
	toast = Label.new(); toast.position = Vector2(0, 80); toast.size = Vector2(1344, 30)
	toast.theme = Porch.theme()
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast.add_theme_font_size_override("font_size", 18)
	toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2)); toast.add_theme_constant_override("outline_size", 6)
	toast.modulate.a = 0; hud.add_child(toast)
	_make_shop_panel()
	fade = ColorRect.new(); fade.color = Color(0.06, 0.05, 0.12, 1.0); fade.size = Vector2(1344, 756); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)
	transition_caption = Label.new()
	transition_caption.position = Vector2(0, 334)
	transition_caption.size = Vector2(1344, 90)
	transition_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transition_caption.add_theme_font_size_override("font_size", 32)
	transition_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(transition_caption)
	transition_caption.hide()
	create_tween().tween_property(fade, "color:a", 0.0, 0.5)


# ------------------------------------------------------------------------------------------ local commerce

func _render_life_menu(message: String) -> void:
	var heading := Label.new()
	heading.text = Life.MENUS[shop_mode]
	Porch.headline(heading,36)
	shop_content.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 394)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	shop_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var first: Button = null
	if not message.is_empty(): _life_label(rows, message)
	match shop_mode:
		"messages":
			if area=="room102":
				if Game.flags.get("daichi_over",false):
					first=_menu_button(rows,"Play a round with Daichi",_open_shop.bind("paper"))
				else:
					first=_menu_button(rows,"Invite Daichi over for a game",GameNight.invite.bind(self))
			Pocket.messages(self,rows)
			var hello:=_menu_button(rows,"Send a hello to the group",_send_hello)
			if not first:first=hello
		"weather":
			_life_label(rows, "Now: " + Clock.weather_now().capitalize())
			for i in range(3):
				var forecast: Dictionary = Clock.forecast(Clock.day_index() + i)
				_life_label(rows, ["Today","Tomorrow","Day after tomorrow"][i] + " · " + str(forecast.kind).replace("_"," ").capitalize())
		"journal":
			for entry in Life.entries(Game.flags, "daily_journal"):
				_life_label(rows, "Day %d · %s" % [int(entry.day) + 1, Districts.title(entry.area)])
		"photos":
			first = _menu_button(rows, "Pika   /   Take a photo", _photo_memory)
			var album := Life.entries(Game.flags,"photo_memories")
			if album.is_empty(): _life_label(rows,"Your photos will appear here, on this device.")
			else:
				photo_index = posmod(photo_index,album.size())
				var entry: Dictionary = album[photo_index]
				_life_label(rows,"%s    /    Day %d    %s    %s    %s" % [Districts.title(entry.area),int(entry.day)+1,entry.get("time",""),entry.get("season",""),str(entry.weather).capitalize()])
				var path: String = entry.get("file","")
				if path.begins_with("user://photos/") and path==path.simplify_path() and FileAccess.file_exists(path):
					var img := Image.load_from_file(path)
					if img and not img.is_empty():
						var photo := TextureRect.new()
						photo.texture = ImageTexture.create_from_image(img)
						photo.custom_minimum_size = Vector2(320,202)
						photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
						photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
						rows.add_child(photo)
				if album.size()>1:
					var nav := HBoxContainer.new()
					rows.add_child(nav)
					for step in [-1,1]:
						var btn := _menu_button(nav,"Earlier" if step<0 else "Later",_browse_photo.bind(step))
						btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		"music":
			_life_label(rows, "Neighborhood lo-fi · Original soundtrack")
			first = _menu_button(rows, "Pause music" if radio_on else "Play music", _toggle_music)
		"feed":
			for line in Life.feed(Clock.day_index(), Clock.season()): _life_label(rows, line)
		"activity":
			if activity_done:
				_life_label(rows, "Finished! %d / 3 matching choices." % activity_score)
				first = _menu_button(rows, "Finish activity", _finish_activity)
			else:
				_life_label(rows, "Round %d of 3 · No timer, no penalty" % (activity_round + 1))
				_life_label(rows, activity_question.get("prompt", ""))
				for opt in activity_question.get("options", []):
					var b := _menu_button(rows, str(opt), _answer_activity.bind(str(opt)))
					if first == null: first = b
	var close := _menu_button(shop_content, "Close", _close_shop)
	if shop_mode != "phone" and shop_mode != "activity":
		_menu_button(shop_content, "Back to phone", func(): _open_shop("phone"))
	shop_panel.reset_size()
	if first: first.grab_focus()
	else: close.grab_focus()

func _life_label(parent: Control, value: String) -> void:
	var l := Label.new()
	l.text = value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)

func _send_hello() -> void:
	var day := Clock.day_index()
	if int(Game.flags.get("hello_day", -1)) == day:
		_render_shop("You already said hello today. The chat is quiet for now.")
		return
	Game.flags["hello_day"] = day
	_render_shop("Daichi: THERE YOU ARE. Hana: Hope you have a lovely day!" + _commerce_save_note())

var taking_photo := false
func _photo_memory() -> void:
	if taking_photo or shop_mode != "photos": return
	if DisplayServer.get_name() == "headless":
		_render_shop("The camera needs a display.")
		return
	taking_photo = true
	var paused := Clock.paused
	Clock.paused = true
	hud.hide()
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	hud.show()
	Clock.paused = paused
	taking_photo = false
	var album := Life.entries(Game.flags,"photo_memories")
	var dir := "user://photos/"
	var n := album.size()
	var base := dir + "%d_%s_" % [Clock.day_index(),area]
	while FileAccess.file_exists(base+str(n)+".png"): n += 1
	var path := base+str(n)+".png"
	if not picture or picture.is_empty() or DirAccess.make_dir_recursive_absolute(dir)!=OK or picture.save_png(path)!=OK:
		_render_shop("Couldn’t save the picture. Check available storage.")
		return
	album.append({"area":area,"day":Clock.day_index(),"season":Clock.season(),"time":Clock.clock_text(),
		"weather":Clock.weather_now(),"file":path})
	Game.flags.photo_memories = album
	photo_index = album.size()-1
	_render_shop("Saved to Hibi." + _commerce_save_note())

var photo_index := -1
func _browse_photo(step: int) -> void:
	photo_index += step
	_render_shop()

func set_music_enabled(enabled:bool) -> void:
	radio_on=enabled
	Game.flags.music_enabled=enabled
	ambience.stream_paused=not enabled

func _toggle_music() -> void:
	set_music_enabled(not radio_on)
	_commerce_save_note()
	_render_shop()

func _hobby(id: String) -> void:
	var message := Life.hobby(Game.flags, id, Clock.day_index())
	Clock.advance(5)
	_commerce_save_note()
	say([message])

func _practice(recipe: int) -> void:
	if area!="cafe" or shop_mode!="work_cafe" or recipe<0 or recipe>=Komorebi.RECIPES.size(): return
	brew_paid = false
	brew_recipe = recipe
	_open_shop("brew")

func _begin_work(id: String) -> void:
	if not Districts.can_work(Game.flags, id, Clock.day_index(), Clock.hour_f()): return
	if id=="work_cafe":
		if area!="cafe" or shop_mode!=id: return
		brew_paid = true
		brew_recipe = Clock.day_index()%Komorebi.RECIPES.size()
		_open_shop("brew")
		return
	_start_activity(id)

func _start_activity(id: String) -> void:
	if _transit or journey_active or dialog.visible: return
	activity_kind = id
	activity_round = 0
	activity_score = 0
	activity_done = false
	activity_question = Life.question(id, 0, Clock.day_index())
	_open_shop("activity")

func _answer_activity(answer: String) -> void:
	if shop_mode != "activity" or activity_done: return
	if answer == activity_question.get("answer", ""): activity_score += 1
	activity_round += 1
	activity_done = activity_round >= 3
	if not activity_done: activity_question = Life.question(activity_kind, activity_round, Clock.day_index())
	_render_shop()

func _finish_activity() -> void:
	if shop_mode != "activity" or not activity_done: return
	var id := activity_kind
	_close_shop()
	if Districts.JOBS.has(id):
		if Districts.can_work(Game.flags, id, Clock.day_index(), Clock.hour_f()):
			Districts.complete_work(Game.flags, id, Clock.day_index())
			Clock.advance(int(Districts.JOBS[id].minutes))
			_refresh_wallet()
			say(["Nice work. Earned ¥%d." % Districts.JOBS[id].pay + _commerce_save_note()])
		else: say(["The shift is no longer available. Try again another time."])
	else:
		Life.record_activity(Game.flags, id, activity_score)
		Clock.advance(15)
		say(["A little time well spent." + _commerce_save_note()])

func _sync_people() -> void:
	if not cinema_id.is_empty(): return
	var key := "%s:%d:%s" % [area, floori(Clock.total_minutes / 30.0), Clock.raining()]
	if key == schedule_key: return
	var arriving := schedule_key.begins_with(area + ":")
	schedule_key = key
	var want := Schedules.present(area, Clock.day_index(), Clock.hour_f(), Clock.raining(), Game.flags)
	for id in Schedules.CAST:
		var existing: Actor3Q = null
		for n in npcs:
			if is_instance_valid(n) and n.name == id and not n.has_meta("leaving"): existing = n
		if want.has(id) and existing == null:
			_place_person(id, want[id], arriving)
		elif not want.has(id) and existing != null:
			_send_off(existing, not arriving)

## Someone arrives for their routine; mid-visit they walk in through the door.
func _place_person(id: String, row: Dictionary, walk_in: bool) -> void:
	var pos: Vector2 = row.pos
	var door := Schedules.exit_for(id, area)
	var person := _npc(id, door if walk_in and door != Vector2.ZERO else pos, str(row.face))
	person.collision_layer = 2
	person.collision_mask = 1
	person.set_meta("doing", row.doing)
	spot(pos, Schedules.NAMES.get(id, id.capitalize()), "Talk", func(): _talk(id, person), 56)
	interactables.back().actor = person
	if row.has("patrol"): person.set_meta("patrol", row.patrol)
	if walk_in and door != Vector2.ZERO: person.target = pos

## Someone's routine takes them elsewhere: they head for the door, then they're gone.
func _send_off(person: Actor3Q, instant: bool) -> void:
	interactables = interactables.filter(func(it): return it.get("actor") != person)
	var door := Schedules.exit_for(str(person.name), area)
	if instant or door == Vector2.ZERO:
		_remove_person(person)
		return
	person.set_meta("leaving", true)
	if person.has_meta("patrol"): person.remove_meta("patrol")
	person.busy = false
	person.target = door
	var ref: WeakRef = weakref(person)
	get_tree().create_timer(9.0).timeout.connect(func():
		var still = ref.get_ref()
		if still: _remove_person(still))

func _remove_person(person: Actor3Q) -> void:
	if not is_instance_valid(person): return
	npcs.erase(person)
	interactables = interactables.filter(func(it): return it.get("actor") != person)
	person.queue_free()

func _story_tick(delta: float) -> void:
	story_check -= delta
	if story_check > 0: return
	story_check = 0.75
	if _transit or journey_active or not cinema_id.is_empty() or dialog.visible or shop_panel.visible or taking_photo: return
	if not activity_kind.is_empty() or player.busy or player.sitting or Game.flags.get("intro_pending", false) or Game.flags.get("story_off", false): return
	var beat := Story.pick(Game.flags, area, Clock.day_index(), Clock.hour_f(), Clock.raining())
	if beat != "": start_story(beat)

## Plays a story beat through the cinematic director; the save is updated when it ends.
func start_story(beat: String) -> void:
	if not cinema_id.is_empty(): return
	var d := Director.new()
	add_child(d)
	director = d
	d.play(self, beat, Story.seq(beat), func():
		Story.mark(Game.flags, beat, Clock.day_index())
		schedule_key = ""
		_commerce_save_note()
		var ref: WeakRef = weakref(d)
		get_tree().create_timer(3.0).timeout.connect(func():
			var still = ref.get_ref()
			if still: still.queue_free()))


func _return_title() -> void:
	if _transit or journey_active or dialog.visible or shop_panel.visible: return
	var note := _commerce_save_note()
	if not note.is_empty():
		toast_msg("Save failed. Try again before leaving.")
		return
	get_tree().change_scene_to_file.call_deferred("res://scenes/Main.tscn")

func _wardrobe() -> void:
	if not _commerce_save_note().is_empty():
		say(["Could not save your position. Try again."])
		return
	Game.set_meta("studio_return", true)
	get_tree().change_scene_to_file.call_deferred("res://scenes/Studio.tscn")

func _refresh_wallet() -> void:
	if wallet_btn:
		wallet_btn.tooltip_text = "Bag   ·   ¥%d" % Commerce.wallet(Game.flags)
		overlay.refresh()

func _make_shop_panel() -> void:
	scrim = ColorRect.new()
	scrim.color = Color("#16142d69")
	scrim.size = Vector2(1344,756)
	scrim.hide()
	hud.add_child(scrim)
	shop_panel = PanelContainer.new()
	shop_panel.minimum_size_changed.connect(shop_panel.reset_size)
	shop_panel.theme = Porch.theme()
	shop_panel.position = Vector2(372, 100)
	shop_panel.custom_minimum_size = Vector2(600, 0)
	shop_content = VBoxContainer.new()
	shop_content.add_theme_constant_override("separation", 6)
	shop_panel.add_child(shop_content)
	hud.add_child(shop_panel)
	shop_panel.hide()

func _open_shop(mode: String) -> void:
	if _transit or journey_active or not cinema_id.is_empty() or dialog.visible or player == null: return
	player.cancel_route()
	player.velocity = Vector2.ZERO
	player.busy = true
	if not player.sitting:
		player.spr.play("phone" if (mode=="phone" or shop_mode=="phone" or from_phone) and player.spr.appearance.get_item("sheet")=="sheet_player_denim" else "idle")
	pending_spot.clear()
	prompt.hide()
	touch_btn.hide()
	if not shop_panel.visible:
		shop_was_paused = Clock.paused
		if mode == "pause" or Settings.get_v("pause_in_menus", true): Clock.paused = true
	if shop_content.has_node("Computer") and shop_panel.visible:_commerce_save_note()
	if shop_mode=="phone" and mode!="phone":
		from_phone = true
		var app := get_viewport().gui_get_focus_owner()
		if app and app.get_parent().name=="Apps": phone_selection = app.get_index()
	if mode == "phone" and shop_mode != "phone" and not from_phone: set_meta("pocket_view", "home")
	shop_mode = "photos" if mode=="camera" else mode
	scrim.show()
	overlay.hide()
	shop_panel.show()
	_render_shop()

func _pause_menu() -> void:
	Pocket.panorama(shop_content,Districts.title(area),Clock.clock_text()+"    /    "+Clock.date_text(),122)
	if area not in OUTDOOR:
		_menu_button(shop_content,"Step outside",_step_outside)
	if area in OUTDOOR:
		var row := HBoxContainer.new()
		shop_content.add_child(row)
		for step in [-0.25,0.25]:
			var adjust := _menu_button(row, "Zoom out" if step < 0 else "Zoom in", _zoom.bind(step))
			adjust.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for caption in ["Resume", "HUD", "Day length", "Motion", "Save", "Save and return to title"]:
		var button := Button.new()
		button.text = caption
		button.custom_minimum_size.y = 48
		Porch.feedback(button)
		shop_content.add_child(button)
		match caption:
			"Resume":
				button.pressed.connect(_close_shop)
				button.grab_focus()
			"HUD":
				button.text = "HUD   ·   " + str(Settings.get_v("hud_mode")).capitalize()
				button.pressed.connect(func():
					var modes := ["minimal","full","ambient"]
					var next: String = modes[(modes.find(Settings.get_v("hud_mode"))+1)%3]
					Settings.set_v("hud_mode",next)
					button.text = "HUD   ·   " + next.capitalize())
			"Day length":
				button.text = "Day length   ·   " + ("Relaxed" if Clock.hour_seconds >= 90 else "Normal")
				button.pressed.connect(func():
					Settings.set_v("day_length", 45.0 if Clock.hour_seconds >= 90 else 90.0)
					button.text = "Day length   ·   " + ("Relaxed" if Clock.hour_seconds >= 90 else "Normal"))
			"Motion":
				button.text = "Reduced motion   ·   " + ("On" if Settings.get_v("reduced_motion") else "Off")
				button.pressed.connect(func():
					var reduced := not bool(Settings.get_v("reduced_motion"))
					Settings.set_v("reduced_motion", reduced)
					cam.position_smoothing_enabled = area in OUTDOOR and not reduced
					if reduced and area in OUTDOOR: cam.position = Vector2(0,-50)
					button.text = "Reduced motion   ·   " + ("On" if reduced else "Off"))
			"Save":
				button.pressed.connect(func():
					button.text = "Saved on this device" if _commerce_save_note().is_empty() else "Save failed. Try again.")
			_:
				button.pressed.connect(func():
					_close_shop()
					_return_title())

func _render_shop(message := "") -> void:
	for child in shop_content.get_children():
		shop_content.remove_child(child)
		child.queue_free()
	Pocket.layout(self)
	if shop_mode in ["laptop","browser","device","games"]:
		var computer := preload("res://scripts/ui/Laptop.gd").new()
		shop_content.add_child(computer)
		computer.setup(self,{"laptop":"desktop","browser":"home","device":"devices","games":"games"}[shop_mode])
		return
	if shop_mode=="paper":
		GameNight.render(self,message)
		return
	if shop_mode=="brew":
		Clock.paused = true
		var counter := Komorebi.new()
		shop_content.add_child(counter)
		counter.setup(self,brew_recipe,brew_paid)
		return
	if shop_mode == "phone":
		Pocket.home(self)
		return
	if shop_mode == "seeds":
		garden.seeds()
		return
	if shop_mode == "pause":
		_pause_menu()
		return
	if shop_mode in ["decorate", "furniture_shop"]:
		_render_home_menu(message)
		return
	if shop_mode in Life.MENUS:
		_render_life_menu(message)
		return
	if shop_mode in ["map", "train", "bus", "work_cafe", "work_store", "work_ramen", "memories"]:
		_render_neighborhood_menu(message)
		return
	var heading := Label.new()
	heading.text = "%s    ·    ¥%d" % [Commerce.title(shop_mode), Commerce.wallet(Game.flags)]
	Porch.headline(heading,36)
	shop_content.add_child(heading)
	var status := Label.new()
	status.text = message if not message.is_empty() else ("What looks good?" if shop_mode != "bag" else "Packed for today.")
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_content.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 374)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	shop_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var first: Button = null
	var items: Array = Commerce.stock(shop_mode, Clock.season(), Clock.hour_f()) if shop_mode != "bag" else Commerce.owned(Game.flags)
	if items.is_empty():
		var empty := Label.new()
		empty.text = "Nothing in your bag yet."
		rows.add_child(empty)
	for entry in items:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 46)
		var id: String = entry
		var info: Dictionary = Commerce.ITEMS[id]
		if shop_mode == "bag":
			button.text = "%s  ×%d  ·  Use" % [info.name, Commerce.count(Game.flags, id)]
			button.pressed.connect(_consume.bind(id))
		else:
			button.text = "%s  ·  ¥%d" % [info.name, info.price]
			button.disabled = not Commerce.can_buy(Game.flags, id)
			button.pressed.connect(_buy.bind(id))
		rows.add_child(button)
		if first == null and not button.disabled: first = button
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(_close_shop)
	shop_content.add_child(close)
	shop_panel.reset_size()
	if first: first.grab_focus()
	else: close.grab_focus()

func _buy(id: String) -> void:
	if not shop_panel.visible or shop_mode == "bag": return
	if id not in Commerce.stock(shop_mode, Clock.season(), Clock.hour_f()): return
	var result: String = Commerce.buy(Game.flags, id)
	_refresh_wallet()
	_render_shop(result + _commerce_save_note())

func _consume(id: String) -> void:
	if not shop_panel.visible or shop_mode != "bag": return
	var decorate: bool = id=="sweet_pea" and area=="room102" and not Game.flags.get("sill_bouquet",false)
	var result: String = Commerce.consume(Game.flags, id)
	if decorate and Game.flags.get("sill_bouquet",false): _bouquet()
	_refresh_wallet()
	_render_shop(result + _commerce_save_note())

func _commerce_save_note() -> String:
	Game.flags["w3q_area"] = area
	Game.flags["w3q_x"] = player.global_position.x
	Game.flags["w3q_y"] = player.global_position.y
	return "" if Save.save(0) else " (Autosave failed; changes remain in memory.)"

func _close_shop() -> void:
	if shop_content.has_node("Computer"): _commerce_save_note()
	from_phone = false
	scrim.hide()
	shop_panel.hide()
	shop_mode = ""
	activity_kind = ""
	Clock.paused = shop_was_paused
	if is_instance_valid(player):
		player.busy = false
		if player.spr.anim=="phone": player.spr.play("idle")

var _on_done = null
func say(lines: Array, done = null) -> void:
	if not dialog.visible: dialogue_paused = Clock.paused
	Clock.paused = true
	dialog_lines = lines.duplicate()
	_on_done = done
	player.busy = true
	dialog.visible = true
	_next_line()

func _reply_to_fumi(index: int) -> void:
	if not dialog.choices.visible or index < 0 or index >= SmallTalk.SILL.size(): return
	Game.flags["fumi_windowsill"] = index
	dialog_lines.push_front("Fumi: " + SmallTalk.SILL[index][1])
	_next_line()

func _next_line() -> void:
	if dialog_lines.is_empty():
		dialog.choices.hide()
		dialog.visible = false
		Clock.paused = dialogue_paused
		if player: player.busy = false
		var callback = _on_done
		_on_done = null
		if callback: callback.call()
		return
	var entry = dialog_lines.pop_front()
	if entry is Dictionary:
		dialog.present(entry.question, false, [SmallTalk.SILL[0][0], SmallTalk.SILL[1][0]])
	else:
		dialog.present(entry, dialog_lines.is_empty())

var toast_tween: Tween
func toast_msg(t: String) -> void:
	toast.text = t
	if toast_tween and toast_tween.is_valid(): toast_tween.kill()
	var tw := create_tween()
	toast_tween = tw
	tw.tween_property(toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)
