## Three-quarter benchmark world: Sakura Heights street and Room 102.
## Ground = TileMapLayer from a reusable 32px atlas; buildings/props = sprites whose origin is their feet line,
## all inside one y-sorted node with the actors; collision footprints come from world3q.json.
## Night lights live on a separate CanvasLayer that follows the camera so the day/night tint never dims them.
extends Node2D

const ART := "res://assets/world3q/"
const T := 32

var man: Dictionary
var area := "street"
var ground: TileMapLayer
var ysort: Node2D
var lights: CanvasLayer
var lights_root: Node2D
var distant_windows: Sprite2D
var tint: CanvasModulate
var player: Player3Q
var cam: Camera2D
var interactables: Array = []      # {pos, label, verb, fn, r}
var occluders: Array = []          # Sprite2D
var npcs: Array = []
var hud: CanvasLayer
var clock_lbl: Label
var prompt: Label
const Porch = preload("res://scripts/ui/Porch.gd")
const Conversation = preload("res://scripts/ui/Conversation.gd")
const SmallTalk = preload("res://scripts/world3q/SmallTalk.gd")
var dialog: Conversation
var dialogue_paused := false
var controls := HBoxContainer.new()
var zoom_controls := HBoxContainer.new()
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
var shop_was_paused := false
const Districts = preload("res://scripts/world3q/Districts.gd")
const AREAS := ["street", "room102", "cafe", "danbini", "park", "station", "ramen", "neon", "river", "coast", "country", "shopping", "community", "shrine", "ramen_inside", "arcade_inside", "furniture", "library"]
const OUTDOOR := ["street", "park", "station", "ramen", "neon", "river", "coast", "country", "shopping", "community", "shrine"]
var journey_active := false
var journey_clock_paused := false
var journey_destination := ""
var journey_minutes := 0
var journey_view: Control
var journey_tween: Tween
const Atmosphere = preload("res://scripts/world3q/Atmosphere.gd")
const Details = preload("res://scripts/world3q/Details.gd")
var ambience: AudioStreamPlayer
var rain_audio: AudioStreamPlayer
var effect_audio: AudioStreamPlayer
var transition_caption: Label
var atmospheric_fx: Node2D
var track_wet_shoes := false
const Life = preload("res://scripts/world3q/Life.gd")
const Home = preload("res://scripts/world3q/Home.gd")
var home_decor: Array[Sprite2D] = []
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
	var at := Vector2(583, 352)
	if Game.flags.has("w3q_area"):
		start = Game.flags["w3q_area"]
		at = Vector2(Game.flags.get("w3q_x", at.x), Game.flags.get("w3q_y", at.y))
	build(start, at)
	Clock.minute_changed.connect(func(_t): _update_time())
	Game.paused = false
	_check_intro.call_deferred()

# ------------------------------------------------------------------------------------------ building areas
func _clear() -> void:
	pending_spot.clear()
	focus = null
	for c in get_children():
		if c != hud and c != ambience and c != rain_audio and c != effect_audio:
			remove_child(c)
			c.queue_free()
	interactables.clear(); occluders.clear(); npcs.clear(); puddles.clear(); home_decor.clear()
	rain = null

func build(id: String, at: Vector2, face := "down") -> void:
	if id not in AREAS:
		id = "street"
		at = Vector2(583, 352)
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
		"street": _street()
		"room102": _room()
		"cafe": _shop(false)
		"danbini": _shop(true)
		"park": _park()
		"ramen_inside", "arcade_inside", "furniture", "library": _new_interior(id)
		"shopping", "community", "shrine": _new_outdoor(id)
		_: _district(id)
	var look := CharacterAppearance.from_dict(Game.appearance) if not Game.appearance.is_empty() else CharacterPresets.make("player_f" if Game.look == "girl" else "player_m")
	player = Player3Q.new()
	player.setup(look)
	player.position = at
	player.busy = _transit
	ysort.add_child(player)
	player.spr.face(face)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = not Settings.get_v("reduced_motion", false)
	cam.position_smoothing_speed = 7.0
	cam.limit_left = int(bounds.position.x); cam.limit_top = int(bounds.position.y)
	cam.limit_right = int(bounds.end.x); cam.limit_bottom = int(bounds.end.y)
	cam.zoom = Vector2.ONE * clampf(float(Settings.get_v("zoom", 1.75)), 1.0, 2.5)
	if id in OUTDOOR:
		cam.position.y = -50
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
	var details := Details.new()
	add_child(details)
	details.setup(self, id, id in OUTDOOR)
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

func tile(name: String) -> Vector2i:
	var i: int = man.tiles.find(name)
	return Vector2i(i % int(man.tiles_per_row), i / int(man.tiles_per_row))

func paint(x0: int, y0: int, x1: int, y1: int, name: String) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			ground.set_cell(Vector2i(x, y), 0, tile(name))

## Place a sprite with its feet at `pos`; add its collision footprint; optional night light layer.
## Older art replaced by the full-resolution Sakura Heights versions (same size and footprint).
const ART_ALIAS := {"tree_sakura": "heights_cherry"}

func prop(name: String, pos: Vector2, flip := false) -> Sprite2D:
	name = ART_ALIAS.get(name, name)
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
	if m.occluder:
		occluders.append(s)
	_ground_shadow(name, pos, m)
	if name == "lamp":
		var pool := Sprite2D.new()
		pool.texture = _banded_ellipse(Vector2i(232, 92), Color(1.0, 0.78, 0.46), [0.34, 0.22, 0.12])
		pool.position = pos + Vector2(0, -2)
		lights_root.add_child(pool)
	return s

const NO_SHADOW := ["puddle", "rug", "skyline", "room102_back"]
var _ellipse_cache := {}

## Stepped (pixel-art) ellipse: concentric bands of decreasing alpha, no smooth gradient.
func _banded_ellipse(size: Vector2i, col: Color, alphas: Array) -> ImageTexture:
	var key := "%s|%s|%s" % [size, col, alphas]
	if _ellipse_cache.has(key): return _ellipse_cache[key]
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var c := Vector2(size) / 2.0
	for y in size.y:
		for x in size.x:
			var d := Vector2((x + 0.5 - c.x) / c.x, (y + 0.5 - c.y) / c.y).length()
			if d >= 1.0: continue
			var band := mini(int(d * alphas.size()), alphas.size() - 1)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, float(alphas[band])))
	var tex := ImageTexture.create_from_image(img)
	_ellipse_cache[key] = tex
	return tex

## Soft contact shadow under anything that stands on the ground.
func _ground_shadow(name: String, pos: Vector2, m: Dictionary) -> void:
	if name in NO_SHADOW: return
	var w: float = m.size[0]
	var building: bool = m.size[1] > 200 and w > 250
	var sw := int(clampf(w * (0.96 if building else 0.7), 18, 520))
	var sh := 14 if building else int(clampf(w * 0.16, 6, 22))
	var sd := Sprite2D.new()
	sd.texture = _banded_ellipse(Vector2i(sw, sh), Color(0.12, 0.09, 0.16), [0.30, 0.20, 0.10])
	sd.position = pos + Vector2(0, -1)
	sd.z_index = -15
	add_child(sd)

func decal(name: String, pos: Vector2, z := -10) -> Sprite2D:
	var m: Dictionary = man.props[name]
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
	var W := 2560
	bounds = Rect2(0, -140, W, 1000)
	# ground rows (32px): back lots, upper sidewalk, curb, road, curb, lower sidewalk, garden strip
	paint(0, -5, 79, 9, "grass")
	# Individual front yards and alleys, rather than a continuous uniform back lot.
	paint(10, 4, 27, 9, "paver_b")
	paint(30, 4, 43, 9, "paver_a")
	paint(46, 4, 61, 9, "paver_b")
	paint(65, 4, 75, 9, "grass")
	paint(0, 10, 79, 12, "paver_a")
	for x in range(0, 80, 3): paint(x, 11, x, 11, "paver_b")
	paint(0, 13, 79, 13, "curb_top")
	paint(0, 14, 79, 19, "asphalt")
	for x in range(2, 80, 4): paint(x, 16, x, 16, "road_line")
	for x in [7, 23, 41, 58, 73]: paint(x, 15, x, 15, "asphalt_crack")
	paint(70, 14, 72, 19, "crosswalk")
	paint(4, 14, 5, 19, "crosswalk")
	for x in [12, 37, 63]: paint(x, 18, x, 18, "manhole")
	for x in [5, 30, 55]: paint(x, 13, x, 13, "drain")
	paint(0, 20, 79, 20, "curb_bottom")
	paint(0, 21, 79, 23, "paver_a")
	for x in range(1, 80, 4): paint(x, 22, x, 22, "paver_b")
	paint(0, 24, 79, 26, "grass")
	for x in range(2, 80, 5): paint(x, 25, x, 25, "grass_flowers")
	paint(26, 21, 34, 23, "petals_paver")
	# Southern garden: two walkable pockets connected to the sidewalk.
	paint(35, 24, 46, 26, "paver_b")
	paint(67, 24, 71, 26, "paver_a")
	paint(4, 24, 12, 26, "gravel")
	paint(48, 24, 57, 26, "grass_flowers")
	# skyline behind everything
	var sky := Sprite2D.new(); sky.texture = load(ART + "skyline.png"); sky.centered = false
	sky.position = Vector2(0, -140); sky.z_index = -19; add_child(sky)
	var skyl := Sprite2D.new(); skyl.texture = load(ART + "skyline_lit.png"); skyl.centered = false
	skyl.position = sky.position
	skyl.z_index = -18
	distant_windows = skyl
	add_child(skyl)
	# buildings: front feet line at y = 320
	var B := 320.0
	# Rear gardens sit behind the continuous collision boundary.
	for x in [22, 347, 939, 1435, 1950, 2360, 2515]:
		prop("heights_garden", Vector2(x, 315), x % 2 == 0)
	prop("heights_mori", Vector2(170, B))
	prop("heights_flats", Vector2(620, B))
	prop("heights_tea", Vector2(1190, B))
	prop("heights_mart", Vector2(1710, B))
	prop("heights_mori", Vector2(2150, B), true)
	wall(Rect2(0, 270, W, 52))                       # back of the sidewalk (gaps between buildings are fenced lots)
	wall(Rect2(-20, -140, 20, 1040)); wall(Rect2(W, -140, 20, 1040))
	# upper sidewalk props
	prop("vending", Vector2(905, 334))
	prop("bikes", Vector2(965, 340))
	prop("planter", Vector2(398, 344)); prop("planter", Vector2(820, 344))
	prop("aframe", Vector2(1040, 366))
	prop("bins", Vector2(1950, 338))
	prop("lamp", Vector2(760, 412)); prop("lamp", Vector2(1460, 412)); prop("lamp", Vector2(2300, 412))
	# lower sidewalk: poles (with cables), tree, bench, mirror, garden wall
	var poles := [Vector2(240, 690), Vector2(1100, 690), Vector2(1900, 690), Vector2(2480, 690)]
	for p in poles: prop("pole", p)
	prop("heights_cherry", Vector2(980, 752))
	prop("bench", Vector2(1380, 744))
	prop("mirror", Vector2(2210, 690))
	prop("planter", Vector2(1640, 756))
	prop("heights_cherry", Vector2(390, 778))
	prop("heights_cherry", Vector2(1810, 778))
	prop("planter", Vector2(1175, 795))
	prop("planter", Vector2(1475, 795))
	prop("bench", Vector2(1270, 797))
	spot(Vector2(1270, 810), "Garden bench", "Sit", func(): _sit_at(Vector2(1270, 804)), 45)
	for k in 10:
		if k != 8: prop("low_wall", Vector2(128 + k * 256, 838))
	wall(Rect2(0, 860, W, 32))
	for i in poles.size() - 1:
		for k in 3:
			var ln := Line2D.new()
			var a: Vector2 = poles[i] + Vector2(-14 + k * 11, -276)
			var b: Vector2 = poles[i + 1] + Vector2(-14 + k * 11, -276)
			for s in 17:
				var t := s / 16.0
				ln.add_point(a.lerp(b, t) + Vector2(0, sin(t * PI) * (26 + k * 4)))
			ln.width = 1.0; ln.default_color = Color(0.14, 0.13, 0.2, 0.85); ln.z_index = 30
			ln.antialiased = false
			add_child(ln)
	for p in [Vector2(520, 560), Vector2(1560, 520), Vector2(1250, 730), Vector2(2050, 380)]:
		var pd := decal("puddle", p, -9); puddles.append(pd)
	# interactions
	var ap_x: float = 620 - 240
	for i in 3:
		var dx := ap_x + 63 + i * 140
		if i == 1:
			spot(Vector2(dx, 326), "Room 102", "Go home", func(): go("room102", Vector2(240, 410), "up"))
		else:
			spot(Vector2(dx, 326), "Room 10%d" % (i + 1), "Knock", func(): say(["No answer. Someone's TV is on, quietly."]))
	spot(Vector2(905, 340), "Vending machine", "Buy a drink (¥120)", _vend)
	spot(Vector2(1289, 326), "Café Komorebi", "Enter", func(): _enter_cafe())
	spot(Vector2(1846, 326), "Dan-Bini", "Enter", func(): go("danbini", Vector2(336, 440), "up"))
	spot(Vector2(70, 550), "Minami Station", "Walk to station", func(): go("station", Vector2(1470, 490), "left"), 65)
	spot(Vector2(2200, 816), "Shopping Lane", "Walk south", func(): go("shopping", Vector2(760, 100), "down"), 65)
	spot(Vector2(2490, 550), "Hoshino Park", "Walk to park", func(): go("park", Vector2(72, 490), "right"), 65)
	spot(Vector2(980, 760), "Cherry tree", "Look", _tree_line)
	spot(Vector2(1380, 748), "Bench", "Sit", func(): _sit_at(Vector2(1380, 740)))
	spot(Vector2(2210, 700), "Traffic mirror", "Look", func(): say(["A round orange mirror. You see yourself, tiny and curved, and the street behind you."]))
	spot(Vector2(170, 326), "Mori house", "Look", func(): say(["A wooden house with a neat little name plate: 森."]))
	# Outdoor cast; shop workers appear inside their shops.
	var daichi := _npc("daichi", Vector2(1300, 372), "down")
	spot(daichi.position, "Daichi", "Talk", func(): _talk("daichi", daichi), 56)
	var fumi := _npc("fumi", Vector2(715, 365), "down")
	spot(fumi.position, "Grandma Fumi", "Talk", func(): _talk("fumi", fumi), 56)
	_make_rain()

func _make_rain() -> void:
	# rain (screen space, cheap: 140 particles; reduced-weather setting halves it)
	var rl := CanvasLayer.new(); rl.layer = 2; add_child(rl)
	rain = CPUParticles2D.new()
	rain.amount = 70 if Settings.get_v("reduced_weather", false) else 140
	rain.lifetime = 0.7
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(760, 10)
	rain.position = Vector2(672, -20)
	rain.direction = Vector2(-0.18, 1); rain.spread = 2
	rain.initial_velocity_min = 900; rain.initial_velocity_max = 1100; rain.gravity = Vector2.ZERO
	rain.scale_amount_min = 1; rain.scale_amount_max = 1
	var g := Gradient.new(); g.set_color(0, Color(0.75, 0.82, 1, 0.0)); g.set_color(1, Color(0.75, 0.82, 1, 0.55))
	rain.color_ramp = g
	var rt := GradientTexture2D.new(); rt.width = 1; rt.height = 14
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
	var bl := Sprite2D.new(); bl.texture = load(ART + "room102_back_lit.png"); bl.centered = false
	bl.position = back.position; lights_root.add_child(bl)
	var dark := ColorRect.new(); dark.color = Color("#3b3446"); dark.position = Vector2(-600, -600); dark.size = Vector2(1700, 1700); dark.z_index = -40; add_child(dark)
	_draw_home_decor()
	prop("kitchen", Vector2(78, 196))
	prop("bookshelf", Vector2(318, 176))
	prop("desk", Vector2(398, 196))
	prop("plant", Vector2(28, 430))
	prop("kotatsu", Vector2(232, 340))
	prop("bed", Vector2(372, 424))
	wall(Rect2(-40, 0, 40, 500)); wall(Rect2(448, 0, 40, 500)); wall(Rect2(0, 120, 448, 36))
	wall(Rect2(0, 432, 188, 40)); wall(Rect2(292, 432, 156, 40))
	spot(Vector2(240, 440), "Door", "Go outside", func(): go("street", Vector2(583, 348), "down"), 50)
	spot(Vector2(372, 384), "Bed", "Sleep", _sleep)
	spot(Vector2(398, 206), "Desk", "Memory Lane", func(): _open_shop("memories"))
	spot(Vector2(210, 170), "Window", "Look outside", _window_view, 45)
	spot(Vector2(28, 410), "Houseplant", "Care for plant", func(): _hobby("plant"), 45)
	spot(Vector2(112, 235), "Kitchen counter", "Cook", func(): _start_activity("cook"), 45)
	spot(Vector2(260, 190), "Record player", "Music", func(): _open_shop("music"), 40)
	spot(Vector2(425, 270), "Wardrobe", "Change outfit", _wardrobe, 45)
	spot(Vector2(185, 260), "Apartment", "Decorate", func(): _open_shop("decorate"), 45)
	spot(Vector2(78, 206), "Kitchen", "Make tea", func(): Clock.advance(10); say(["You boil water and make tea. Ten quiet minutes."]))
	spot(Vector2(318, 186), "Bookshelf", "Browse", func(): say(["Manga, a city guide with folded corners, and a notebook that's still empty."]))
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
			prop("heights_mori", Vector2(300, 320))
			prop("mori_furniture", Vector2(1200, 320))
			prop("heights_bakery", Vector2(310, 690))
			_sign("MORI HOME GOODS", Vector2(1200, 335))
			spot(Vector2(1300, 350), "Furniture shop", "Enter", func(): go("furniture", Vector2(336, 440), "up"), 65)
			spot(Vector2(310, 725), "Bakery window", "Browse", func(): _open_shop("bakery"), 60)
			_exit_to(Vector2(760, 75), "street", Vector2(2200, 780), "up")
			_exit_to(Vector2(1470, 490), "community", Vector2(100, 650), "right")
		"community":
			paint(0, 12, 47, 20, "paver_a")
			paint(21, 0, 26, 29, "paver_b")
			paint(4, 21, 17, 27, "grass_flowers")
			prop("hoshino_library", Vector2(740, 335))
			prop("tree_sakura", Vector2(240, 710))
			prop("tree_sakura", Vector2(1250, 710))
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
	match id:
		"shopping": _backdrop(315)
		"community": _backdrop(330)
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
	_iwall({"ramen_inside": "iwall_ramen", "arcade_inside": "iwall_arcade", "furniture": "iwall_furniture", "library": "iwall_library"}[id])
	if id != "arcade_inside":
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
			spot(Vector2(135, 158), "Lost Signal", "Play", func(): _start_activity("arcade"), 55)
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

## Shop interior frame: drawn back wall (with night-lit lamps and windows), cut side walls and a
## front wall with the doorway, so rooms read as rooms instead of floors floating in the dark.
func _iwall(art: String) -> void:
	bounds = Rect2(-24, -150, 720, 670)
	var back := Sprite2D.new(); back.texture = load(ART + art + ".png"); back.centered = false
	back.position = Vector2(-16, -136); back.z_index = -15; add_child(back)
	var lit := Sprite2D.new(); lit.texture = load(ART + art + "_lit.png"); lit.centered = false
	lit.position = back.position; lights_root.add_child(lit)
	var dark := Color("#3b3446")
	for r in [Rect2(-800, -800, 2300, 664), Rect2(-800, -136, 784, 1400), Rect2(688, -136, 800, 1400),
			Rect2(-800, 496, 2300, 800), Rect2(-16, 480, 304, 16), Rect2(384, 480, 304, 16)]:
		var c := ColorRect.new(); c.color = dark; c.position = r.position; c.size = r.size; c.z_index = -40; add_child(c)
	for r in [Rect2(-16, 24, 4, 456), Rect2(684, 24, 4, 456), Rect2(-16, 480, 304, 3), Rect2(384, 480, 304, 3)]:
		var e := ColorRect.new(); e.color = dark.lightened(0.25); e.position = r.position; e.size = r.size; e.z_index = -39; add_child(e)
	var light := ColorRect.new(); light.color = Color(1.0, 0.9, 0.7, 0.07); light.position = Vector2(0, 24); light.size = Vector2(672, 80); light.z_index = -14; add_child(light)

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
	heading.add_theme_font_size_override("font_size", 25)
	shop_content.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 400)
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
	bounds = Rect2(-24, -24, 720, 520)
	paint(0, 0, 20, 14, "wood_a" if not store else "kitchen_tile")
	if not store:
		for y in range(0, 15, 2):
			paint(0, y, 20, y, "wood_b")
	else:
		paint(0, 12, 20, 14, "paver_a")
	paint(9, 14, 11, 14, "doorstep")
	_iwall("iwall_mart" if store else "iwall_cafe")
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
		if Clock.hour_f() >= 21.0 or Clock.hour_f() < 4.0:
			var mika := _npc("mika", Vector2(512, 102), "down")
			spot(Vector2(512, 112), "Mika", "Talk", func(): _talk("mika", mika), 56)
		spot(Vector2(336, 456), "Exit", "Go outside", func(): go("street", Vector2(1846, 360), "down"), 50)
	else:
		prop("kitchen", Vector2(520, 100))
		prop("desk", Vector2(510, 200))
		for x in [145, 330]:
			decal("rug", Vector2(x, 255), -12)
			prop("kotatsu", Vector2(x, 246))
			prop("bench", Vector2(x, 310))
		var hana := _npc("hana", Vector2(515, 260), "down")
		spot(hana.position, "Hana", "Talk", func(): _talk("hana", hana), 56)
		spot(Vector2(510, 218), "Counter", "Order", func(): _open_shop("cafe"))
		spot(Vector2(410, 118), "Shift board", "Help at café", func(): _open_shop("work_cafe"), 45)
		spot(Vector2(145, 328), "Window seat", "Sit", func(): _sit_at(Vector2(145, 323)))
		spot(Vector2(330, 328), "Table seat", "Sit", func(): _sit_at(Vector2(330, 323)))
		spot(Vector2(336, 456), "Exit", "Go outside", func(): go("street", Vector2(1289, 360), "down"), 50)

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
	spot(Vector2(72, 490), "Sakura Heights", "Walk home", func(): go("street", Vector2(2440, 550), "left"), 55)
	spot(Vector2(1470, 490), "Ramen Street", "Walk east", func(): go("ramen", Vector2(70, 490), "right"), 65)
	spot(Vector2(760, 880), "River Walk", "Follow the path", func(): go("river", Vector2(760, 100), "down"), 65)
	spot(Vector2(220, 490), "Bus stop", "Timetable", func(): _open_shop("bus"), 42)
	spot(Vector2(1110, 725), "Blossom garden", "Look", _tree_line)
	spot(Vector2(520, 720), "Picnic lawn", "Have a picnic", func(): _hobby("picnic"), 50)
	spot(Vector2(1370, 620), "Friendly cat", "Say hello", func(): _hobby("cat"), 45)
	spot(Vector2(760, 105), "Park overlook", "Look", func(): _hidden("overlook"))
	spot(Vector2(1410, 100), "Hilltop Shrine", "Follow steps", func(): go("shrine", Vector2(760, 840), "up"), 65)
	if Clock.hour_f() < 11.0 or Clock.hour_f() >= 22.0:
		var ren := _npc("ren", Vector2(870, 650), "left")
		spot(ren.position, "Ren", "Talk", func(): _talk("ren", ren), 56)
	_make_rain()

func _park_seat(p: Vector2) -> void:
	spot(p + Vector2(0, 15), "Park bench", "Sit", func(): _sit_at(p + Vector2(0, 14)))



# ------------------------------------------------------------------------------------------ connected districts
# All layouts use the same world-space foot anchors, tile atlas and actor depth sort.
const ROAD_DISTRICTS := ["station", "ramen", "neon"]

## Sidewalk, curb, two-lane road, lower sidewalk and a garden strip: reads as a real street
## instead of an open plaza. Rows are 32 px tiles; building fronts sit around row 12.
func _street_rows() -> void:
	paint(0, 12, 47, 16, "paver_a")
	for x in range(1, 48, 3): paint(x, 14, x, 14, "paver_b")
	paint(0, 17, 47, 17, "curb_top")
	paint(0, 18, 47, 22, "asphalt")
	for x in range(1, 48, 4): paint(x, 20, x, 20, "road_line")
	for x in [6, 19, 33, 44]: paint(x, 19, x, 19, "asphalt_crack")
	paint(22, 18, 25, 22, "crosswalk")
	for x in [9, 29, 40]: paint(x, 22, x, 22, "manhole")
	for x in [4, 27]: paint(x, 17, x, 17, "drain")
	paint(0, 23, 47, 23, "curb_bottom")
	paint(0, 24, 47, 26, "paver_b")
	for x in range(2, 48, 4): paint(x, 25, x, 25, "paver_a")
	paint(0, 27, 47, 29, "grass")
	for x in range(1, 48, 3): paint(x, 28, x, 28, "grass_flowers")
	for x in [140, 620, 920, 1400]:
		prop("heights_cherry", Vector2(x, 930))
	for k in 6:
		prop("low_wall", Vector2(128 + k * 256, 958))
	for x in [300, 1240]: prop("pole", Vector2(x, 790))

func _district(id: String) -> void:
	bounds = Rect2(0, 0, 1536, 960)
	paint(0, 0, 47, 29, "grass" if id in ["river", "coast", "country"] else "gravel")
	paint(0, 12, 47, 17, "paver_a")
	paint(21, 3, 26, 26, "paver_b")
	wall(Rect2(-32, 0, 32, 960))
	wall(Rect2(1536, 0, 32, 960))
	wall(Rect2(0, -32, 1536, 32))
	wall(Rect2(0, 960, 1536, 32))
	var road: bool = id in ROAD_DISTRICTS
	if road: _street_rows()
	var low := 812.0 if road else 700.0
	for p in [Vector2(260, 390), Vector2(760, 390), Vector2(1240, 390), Vector2(380, low), Vector2(1180, low)]:
		prop("lamp", p)
	for p in [Vector2(470, low if road else 640.0), Vector2(1080, low if road else 640.0)]:
		prop("bench", p)
		_park_seat(p)
	match id:
		"station":
			paint(3, 5, 44, 8, "asphalt")
			paint(3, 6, 44, 6, "road_line")
			paint(3, 9, 44, 11, "paver_a")
			wall(Rect2(96, 160, 1344, 128))
			_sign("MINAMI STATION", Vector2(768, 335))
			prop("minami_station", Vector2(768, 330))
			prop("heights_mori", Vector2(310, 380))
			prop("heights_mart", Vector2(1210, 380))
			spot(Vector2(845, 350), "Ticket gate", "Train tickets", func(): _open_shop("train"), 65)
			spot(Vector2(300, 560), "Bus shelter", "Timetable", func(): _open_shop("bus"), 60)
			_exit_to(Vector2(1470, 490), "street", Vector2(100, 550), "right")
		"ramen":
			paint(0, 18, 47, 22, "asphalt")
			prop("ren_ramen", Vector2(440, 380))
			prop("heights_mori", Vector2(1120, 380))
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
			prop("heights_records", Vector2(800, 380))
			prop("heights_mori", Vector2(1250, 380))
			_sign("ARCADE • ECLIPSE", Vector2(360, 392))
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
			prop("heights_mori", Vector2(780, 345))
			_sign("HOSHINO COUNTRYSIDE", Vector2(780, 360))
			spot(Vector2(780, 395), "Old house mailbox", "Read letter", func(): _hidden("letter"), 55)
			spot(Vector2(70, 490), "Country station", "Return train", func(): _open_shop("train"), 60)
	match id:
		"station": _backdrop(325)
		"ramen", "neon": _backdrop(375)
		"country": _backdrop(340)
	_make_rain()

## Rear gardens and trees behind a row of buildings, like Sakura Heights, so lots never look empty.
func _backdrop(y: float) -> void:
	var x := 20.0
	var k := 0
	while x < bounds.end.x + 80:
		prop("heights_garden", Vector2(x, y), k % 2 == 1)
		x += 168.0
		k += 1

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
	heading.add_theme_font_size_override("font_size", 25)
	shop_content.add_child(heading)
	var summary := Label.new()
	summary.text = message if not message.is_empty() else "You are in %s · ¥%d" % [Districts.title(area), Commerce.wallet(Game.flags)]
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_content.add_child(summary)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	shop_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var first: Button = null
	if shop_mode == "map":
		for id in AREAS:
			var l := Label.new()
			var visited: Array = Game.flags.get("districts_visited", [])
			l.text = ("%s · " % ("Here" if id == area else "Visited" if id in visited else "Explore")) + Districts.title(id)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rows.add_child(l)
		var note := Label.new()
		note.text = "Station — Sakura Heights — Park — Ramen — Neon\nPark — River Walk / Shrine\nSakura Heights — Shopping Lane — Community — Neon\nTrain: Station ↔ Coast / Countryside"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(note)
		first = _menu_button(rows, "Memory Lane", func(): _open_shop("memories"))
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
	player.target = null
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
	Clock.advance(journey_minutes)
	Clock.paused = journey_clock_paused
	Districts.remember(Game.flags, "ticket_" + journey_destination)
	var arrival := Vector2(100, 490)
	if journey_destination == "park": arrival = Vector2(220, 530)
	elif journey_destination == "station": arrival = Vector2(768, 420)
	go(journey_destination, arrival, "down")


# ------------------------------------------------------------------------------------------ actions
func go(id: String, at: Vector2, face := "down") -> void:
	if _transit or journey_active or not cinema_id.is_empty() or id not in AREAS: return
	_transit = true
	track_wet_shoes = area in OUTDOOR and id not in OUTDOOR and Clock.raining()
	pending_spot.clear()
	player.target = null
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
		Game.flags["w3q_x"] = at.x; Game.flags["w3q_y"] = at.y
		if not Save.save(0): toast_msg("Could not autosave. Your session is still active."))
	tw.tween_property(fade, "color:a", 0.0, duration)
	tw.parallel().tween_property(transition_caption, "modulate:a", 0.0, duration)
	tw.tween_callback(func():
		transition_caption.hide()
		_transit = false
		if is_instance_valid(player): player.busy = false
		_check_intro())



# ------------------------------------------------------------------------------------------ in-world cinematics
func _check_intro() -> void:
	if not Game.flags.get("intro_pending", false) or _transit or not cinema_id.is_empty(): return
	if area == "station" and not Cinema.seen(Game.flags,"arrival"):
		var daichi := _npc("daichi", player.global_position + Vector2(80, 18), "left")
		_start_cinema("arrival", daichi)
	elif area == "street" and not Cinema.seen(Game.flags,"welcome"):
		# Welcome is delivered when the player reaches Fumi, not from across the map.
		for n in npcs:
			if n.name == "fumi":
				if player.global_position.distance_to(n.global_position) < 100:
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
	player.target = null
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
	_commerce_save_note()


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
	rain_audio = AudioStreamPlayer.new()
	rain_audio.stream = load("res://assets/sfx/rain.wav")
	add_child(rain_audio)
	rain_audio.finished.connect(func():
		if Clock.raining(): rain_audio.play())
	effect_audio = AudioStreamPlayer.new()
	add_child(effect_audio)

func _exit_tree() -> void:
	# Release audio streams so quitting mid-playback leaks nothing.
	for p in [ambience, rain_audio, effect_audio]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null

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
	player.target = null
	player.global_position = p
	player.spr.face("down")
	player.sit(true)
	toast_msg("Move to stand up")

func _sleep() -> void:
	if _transit or journey_active: return
	_transit = true
	player.target = null
	player.velocity = Vector2.ZERO
	player.busy = true
	prompt.hide()
	touch_btn.hide()
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func():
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
	who.spr.face(LayeredSprite.dir_from_vector(player.global_position - who.global_position))
	player.spr.face(LayeredSprite.dir_from_vector(who.global_position - player.global_position))
	if id == "ren" and area == "park" and Clock.hour_f() >= 22.0 and not Cinema.seen(Game.flags,"night_music"):
		_start_cinema("night_music", who)
		return
	var lines := SmallTalk.visit(id, Clock.raining())
	if id == "fumi":
		var reply := int(Game.flags.get("fumi_windowsill", -1))
		if not Game.flags.has("fumi_windowsill"):
			lines.append({"question": "Fumi: What would you grow there?"})
		elif reply >= 0 and reply < SmallTalk.SILL.size() and not Game.flags.get("fumi_recalled", false):
			lines.append("Fumi: " + SmallTalk.SILL[reply][2])
			Game.flags["fumi_recalled"] = true
	say(lines, func(): who.busy = false)

# ------------------------------------------------------------------------------------------ per frame
func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player): return
	if area in OUTDOOR:
		for n in npcs:
			if n.has_meta("patrol") and not n.busy:
				var pts: Array = n.get_meta("patrol")
				if n.target == null:
					var i: int = n.get_meta("pi", 0)
					n.set_meta("pi", (i + 1) % pts.size())
					n.target = pts[i]
		for it in interactables:
			if it.has("actor"): it.pos = it.actor.global_position
	controls.visible = not (_transit or journey_active or dialog.visible or shop_panel.visible or not cinema_id.is_empty())
	clock_lbl.visible = controls.visible
	zoom_controls.visible = controls.visible and area in OUTDOOR
	if _transit or journey_active or not cinema_id.is_empty(): return
	if shop_panel.visible: return
	if not dialog.visible: _sync_people()
	if not pending_spot.is_empty() and not dialog.visible:
		if Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.1:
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
		s.modulate.a = move_toward(s.modulate.a, 0.42 if hide else 1.0, delta * 4.0)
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
		prompt.text = "%s  %s · %s" % [_key("interact"), focus.verb, focus.label]
		prompt.visible = true
		var sp: Vector2 = get_viewport().get_canvas_transform() * (player.global_position + Vector2(0, -94 - 46 / cam.zoom.y))
		prompt.reset_size()
		prompt.position = Vector2(clampf(sp.x - prompt.size.x / 2, 12, 1332 - prompt.size.x), maxf(80, sp.y))
	else:
		prompt.visible = false
	touch_btn.visible = Settings.device == "touch" and (focus != null or (dialog.visible and not dialog.choices.visible))
	if area in OUTDOOR and controls.visible and Input.is_action_just_pressed("zoom_in"): _zoom(0.25)
	if area in OUTDOOR and controls.visible and Input.is_action_just_pressed("zoom_out"): _zoom(-0.25)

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
	if _transit or player == null: return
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
			_close_shop()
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
	elif (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		var wp: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * e.position
		pending_spot.clear()
		if player.sitting: player.sit(false)
		for it in interactables:   # tapping a thing walks to it and uses it when close
			if wp.distance_to(it.pos + Vector2(0, -40)) < 50:
				if player.global_position.distance_to(it.pos) < it.r: _use(it)
				else:
					pending_spot = it.duplicate()
					player.target = it.pos + Vector2(0, 24)
				get_viewport().set_input_as_handled()
				return
		if player.sitting: player.sit(false)
		player.target = wp
		get_viewport().set_input_as_handled()

func _use(it: Dictionary) -> void:
	if _transit or journey_active or not cinema_id.is_empty() or dialog.visible or shop_panel.visible: return
	pending_spot.clear()
	player.target = null
	it.fn.call()

# ------------------------------------------------------------------------------------------ time of day
func _update_time() -> void:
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
	if lights_root: lights_root.modulate.a = n
	_update_grade(h, area in OUTDOOR)
	if area == "street" and is_instance_valid(distant_windows):
		distant_windows.modulate.a = n
	if rain: rain.emitting = wet
	_update_ambience()
	for p in puddles: p.visible = wet or Clock.forecast(Clock.day_index()).get("rain", false)
	clock_lbl.text = "%s · %s   %s   %s" % [Districts.title(area), Clock.clock_text(), Clock.date_text(), "Rain" if Clock.raining() else Clock.weather_now().capitalize()]

# ------------------------------------------------------------------------------------------ colour grade
var grade: ColorRect

## Screen-space finish under the HUD: a soft vignette plus a time-of-day colour wash
## (golden hour warmth, cool blue night) that a flat tint can't give.
func _make_grade() -> void:
	grade = ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 wash : source_color = vec4(1.0, 0.8, 0.55, 0.0);
uniform float vignette = 0.22;
void fragment() {
	vec2 d = UV - vec2(0.5);
	d.x *= 1.35;
	float v = smoothstep(0.38, 0.95, length(d)) * vignette;
	float top = (1.0 - UV.y) * wash.a;          // wash strongest at the top, like low sun / sky glow
	COLOR = vec4(mix(vec3(0.08, 0.06, 0.12), wash.rgb, top / max(top + v, 0.0001)), clamp(v + top, 0.0, 0.6));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	grade.material = mat
	hud.add_child(grade)
	hud.move_child(grade, 0)

func _update_grade(h: float, outdoor: bool) -> void:
	if grade == null: return
	var m: ShaderMaterial = grade.material
	var wash := Color(1.0, 0.72, 0.42, 0.0)
	if outdoor:
		if h >= 16.0 and h < 19.5:            # golden hour
			var k := 1.0 - absf(h - 17.75) / 1.75
			wash = Color(1.0, 0.66, 0.38, 0.22 * k)
		elif h >= 5.0 and h < 7.5:            # dawn
			wash = Color(1.0, 0.74, 0.62, 0.14 * (1.0 - absf(h - 6.25) / 1.25))
		elif h >= 20.0 or h < 5.0:            # night sky glow
			wash = Color(0.32, 0.40, 0.78, 0.12)
	m.set_shader_parameter("wash", wash)
	m.set_shader_parameter("vignette", 0.26 if (outdoor and (h >= 19.5 or h < 5.5)) else 0.16)

# ------------------------------------------------------------------------------------------ HUD
func _hud_button(bar: HBoxContainer, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(60 if bar == zoom_controls else 108, 56)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	bar.add_child(button)
	return button

func _hud() -> void:
	hud = CanvasLayer.new(); hud.layer = 10; add_child(hud)
	_make_grade()
	clock_lbl = Label.new()
	clock_lbl.position = Vector2(18, 12)
	clock_lbl.add_theme_font_size_override("font_size", 20)
	clock_lbl.add_theme_stylebox_override("normal", Porch.surface(Porch.PINE, Porch.HONEY))
	clock_lbl.add_theme_color_override("font_color", Porch.PAPER)
	hud.add_child(clock_lbl)
	controls.position = Vector2(985, 12)
	zoom_controls.position = Vector2(1198, 680)
	for bar in [controls, zoom_controls]:
		bar.theme = Porch.theme(21)
		bar.add_theme_constant_override("separation", 8)
		hud.add_child(bar)
	_hud_button(controls, "Phone", _open_shop.bind("phone"))
	wallet_btn = _hud_button(controls, "Bag", _open_shop.bind("bag"))
	_hud_button(controls, "Menu", _open_shop.bind("pause"))
	_hud_button(zoom_controls, "−", _zoom.bind(-0.25))
	_hud_button(zoom_controls, "+", _zoom.bind(0.25))
	_refresh_wallet()
	prompt = Label.new()
	prompt.add_theme_font_size_override("font_size", 17)
	var ps := StyleBoxFlat.new(); ps.bg_color = Color(0.1, 0.09, 0.18, 0.85); ps.set_corner_radius_all(8); ps.content_margin_left = 10; ps.content_margin_right = 10; ps.content_margin_top = 4; ps.content_margin_bottom = 4
	prompt.add_theme_stylebox_override("normal", ps)
	prompt.visible = false
	hud.add_child(prompt)
	dialog = Conversation.new()
	dialog.replied.connect(_reply_to_fumi)
	dialog.visible = false
	hud.add_child(dialog)
	toast = Label.new(); toast.position = Vector2(0, 80); toast.size = Vector2(1344, 30)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast.add_theme_font_size_override("font_size", 18)
	toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2)); toast.add_theme_constant_override("outline_size", 6)
	toast.modulate.a = 0; hud.add_child(toast)
	touch_btn = Button.new(); touch_btn.text = "A"; touch_btn.add_theme_font_size_override("font_size", 34)
	touch_btn.position = Vector2(1210, 560); touch_btn.custom_minimum_size = Vector2(96, 96); touch_btn.focus_mode = Control.FOCUS_NONE
	touch_btn.modulate.a = float(Settings.get_v("touch_opacity", 0.8))
	touch_btn.pressed.connect(func():
		if dialog.visible: _next_line()
		elif focus: _use(focus))
	touch_btn.visible = false
	touch_btn.theme = controls.theme
	hud.add_child(touch_btn)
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
	heading.add_theme_font_size_override("font_size", 25)
	shop_content.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	shop_content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var first: Button = null
	if not message.is_empty(): _life_label(rows, message)
	match shop_mode:
		"phone":
			_life_label(rows, Clock.clock_text() + " · " + Clock.date_text())
			for app in [["Mochi · Messages","messages"],["Michi · Map","map"],["Sora · Weather","weather"],["Hibi · Photo memories","photos"],["Nikki · Journal","journal"],["Oto · Music","music"],["Chirpy · Neighborhood feed","feed"],["YenGo · Wallet and bag","bag"],["Memory Lane","memories"]]:
				var b := _menu_button(rows, app[0], _open_shop.bind(app[1]))
				if first == null: first = b
		"messages":
			for line in Life.messages(Clock.day_index(), Clock.raining()): _life_label(rows, line)
			first = _menu_button(rows, "Send a hello to the group", _send_hello)
		"weather":
			_life_label(rows, "Now: " + Clock.weather_now().capitalize())
			for i in range(3):
				var forecast: Dictionary = Clock.forecast(Clock.day_index() + i)
				_life_label(rows, ["Today","Tomorrow","Day after tomorrow"][i] + " · " + str(forecast.kind).replace("_"," ").capitalize())
		"journal":
			for entry in Life.entries(Game.flags, "daily_journal"):
				_life_label(rows, "Day %d · %s" % [int(entry.day) + 1, Districts.title(entry.area)])
		"photos":
			first = _menu_button(rows, "Save a photo memory of this place", _photo_memory)
			for entry in Life.entries(Game.flags, "photo_memories"):
				_life_label(rows, "%s · Day %d · %s" % [Districts.title(entry.area), int(entry.day) + 1, entry.weather])
			for entry in Life.entries(Game.flags, "photo_memories"):
				var path: String = entry.get("file", "")
				if path.begins_with("user://photos/") and FileAccess.file_exists(path):
					var img := Image.load_from_file(path)
					if img and not img.is_empty():
						img.resize(320, 180, Image.INTERPOLATE_NEAREST)
						var photo := TextureRect.new()
						photo.texture = ImageTexture.create_from_image(img)
						photo.custom_minimum_size = Vector2(320, 180)
						photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
						photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
						rows.add_child(photo)
			_life_label(rows, "Photos stay on your device. If image saving is unavailable, the location memory remains.")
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

func _photo_memory() -> void:
	var added := Life.photo(Game.flags, area, Clock.day_index(), Clock.weather_now())
	if not added:
		_render_shop("You already recorded this place today.")
		return
	# Capture only the game viewport, never a device screen or external content.
	shop_panel.hide()
	wallet_btn.hide()
	var was_hud := hud.visible
	hud.hide()
	player.busy = true
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		if picture and not picture.is_empty():
			var dir := "user://photos/"
			DirAccess.make_dir_recursive_absolute(dir)
			var name := "%d_%s.png" % [Clock.day_index(), area]
			if picture.save_png(dir + name) == OK:
				var album: Array = Game.flags["photo_memories"]
				album[-1]["file"] = dir + name
	hud.visible = was_hud
	wallet_btn.show()
	shop_panel.show()
	_render_shop("Memory saved." + _commerce_save_note())

func _toggle_music() -> void:
	radio_on = not radio_on
	ambience.stream_paused = not radio_on
	_render_shop()

func _hobby(id: String) -> void:
	var message := Life.hobby(Game.flags, id, Clock.day_index())
	Clock.advance(5)
	_commerce_save_note()
	say([message])

func _begin_work(id: String) -> void:
	if not Districts.can_work(Game.flags, id, Clock.day_index(), Clock.hour_f()): return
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
	var key := "%s:%d" % [area, Clock.hour_i()]
	if key == schedule_key: return
	schedule_key = key
	if area not in ["danbini", "park", "ramen_inside"]: return
	var id := "mika" if area == "danbini" else "ren"
	var should := Life.resident_here(id, area, Clock.hour_f())
	var existing: Actor3Q = null
	for n in npcs:
		if n.name == id: existing = n
	if should and existing == null:
		var p := Vector2(512, 102) if area == "danbini" else Vector2(870, 650) if area == "park" else Vector2(510, 178)
		var person := _npc(id, p, "down")
		spot(p, id.capitalize(), "Talk", func(): _talk(id, person), 56)
	elif not should and existing != null:
		for i in range(interactables.size() - 1, -1, -1):
			if interactables[i].label == id.capitalize(): interactables.remove_at(i)
		npcs.erase(existing)
		existing.get_parent().remove_child(existing)
		existing.queue_free()


func _return_title() -> void:
	if _transit or journey_active or dialog.visible or shop_panel.visible: return
	var note := _commerce_save_note()
	if not note.is_empty():
		toast_msg("Save failed. Try again before leaving.")
		return
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _wardrobe() -> void:
	if not _commerce_save_note().is_empty():
		say(["Could not save your position. Try again."])
		return
	Game.set_meta("studio_return", true)
	get_tree().change_scene_to_file("res://scenes/Studio.tscn")

func _refresh_wallet() -> void:
	if wallet_btn:
		wallet_btn.tooltip_text = "¥%d" % Commerce.wallet(Game.flags)

func _make_shop_panel() -> void:
	shop_panel = PanelContainer.new()
	shop_panel.theme = Porch.theme()
	shop_panel.position = Vector2(372, 100)
	shop_panel.custom_minimum_size = Vector2(600, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#20383e")
	style.border_color = Porch.HONEY
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	shop_panel.add_theme_stylebox_override("panel", style)
	shop_content = VBoxContainer.new()
	shop_content.add_theme_constant_override("separation", 6)
	shop_panel.add_child(shop_content)
	hud.add_child(shop_panel)
	shop_panel.hide()

func _open_shop(mode: String) -> void:
	if _transit or journey_active or not cinema_id.is_empty() or dialog.visible or player == null: return
	player.target = null
	player.velocity = Vector2.ZERO
	player.busy = true
	pending_spot.clear()
	prompt.hide()
	touch_btn.hide()
	if not shop_panel.visible:
		shop_was_paused = Clock.paused
		if mode == "pause" or Settings.get_v("pause_in_menus", true): Clock.paused = true
	shop_mode = mode
	shop_panel.show()
	_render_shop()

func _pause_menu() -> void:
	var heading := Label.new()
	heading.text = Districts.title(area) + "    ·    " + Clock.clock_text()
	heading.add_theme_font_size_override("font_size", 26)
	shop_content.add_child(heading)
	var help := Label.new()
	help.text = "Walk with WASD, the stick or a tap. Use E or A to interact.\nZoom outdoors with + / − or click the right / left stick."
	shop_content.add_child(help)
	for caption in ["Resume", "Day length", "Motion", "Save", "Save and return to title"]:
		var button := Button.new()
		button.text = caption
		button.custom_minimum_size.y = 58
		shop_content.add_child(button)
		match caption:
			"Resume":
				button.pressed.connect(_close_shop)
				button.grab_focus()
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
	heading.add_theme_font_size_override("font_size", 25)
	shop_content.add_child(heading)
	var status := Label.new()
	status.text = message if not message.is_empty() else ("Choose an item. No purchase is required." if shop_mode != "bag" else "Items you own.")
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_content.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(550, 420)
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
		empty.text = "Your bag is empty."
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
	var result: String = Commerce.consume(Game.flags, id)
	_refresh_wallet()
	_render_shop(result + _commerce_save_note())

func _commerce_save_note() -> String:
	Game.flags["w3q_area"] = area
	Game.flags["w3q_x"] = player.global_position.x
	Game.flags["w3q_y"] = player.global_position.y
	return "" if Save.save(0) else " (Autosave failed; changes remain in memory.)"

func _close_shop() -> void:
	shop_panel.hide()
	shop_mode = ""
	activity_kind = ""
	Clock.paused = shop_was_paused
	if is_instance_valid(player): player.busy = false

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

func toast_msg(t: String) -> void:
	toast.text = t
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)
