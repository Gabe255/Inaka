## Three-quarter benchmark world: Sakura Heights street and Room 102.
## Ground = TileMapLayer from a reusable 32px atlas; buildings/props = sprites whose origin is their feet line,
## all inside one y-sorted node with the actors; collision footprints come from world3q.json.
## Night lights live on a separate CanvasLayer that follows the camera so the day/night tint never dims them.
extends Node2D

const Checkpoint := preload("res://scripts/core/StreetCheckpoint.gd")
const ART := "res://assets/world3q/"
const T := 32

var man: Dictionary
var area := "street"
var ground: TileMapLayer
var ysort: Node2D
var lights: CanvasLayer
var lights_root: Node2D
var tint: CanvasModulate
var player: Player3Q
var cam: Camera2D
var interactables: Array = []      # {pos, label, verb, fn, r}
var occluders: Array = []          # Sprite2D
var npcs: Array = []
var hud: CanvasLayer
var clock_lbl: Label
var prompt: Label
var dialog: PanelContainer
var dialog_lbl: Label
var dialog_lines: Array = []
var toast: Label
var fade: ColorRect
var rain: CPUParticles2D
var puddles: Array = []
var touch_btn: Button
var focus = null
var bounds := Rect2()
var _transit := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var f := FileAccess.open(ART + "world3q.json", FileAccess.READ)
	man = JSON.parse_string(f.get_as_text())
	_hud()
	var start := "street"
	var at := Vector2(583, 352)
	if Checkpoint.ENTRY.has(Game.flags.get("w3q_area", "")):
		start = Game.flags["w3q_area"]
		at = Checkpoint.position_for(start, Game.flags)
	build(start, at, "up" if start == "room102" else "down")
	Clock.minute_changed.connect(func(_t): _update_time())
	Game.paused = false

# ------------------------------------------------------------------------------------------ building areas
func _clear() -> void:
	for c in get_children():
		if c != hud:
			c.queue_free()
	interactables.clear(); occluders.clear(); npcs.clear(); puddles.clear()
	rain = null

func build(id: String, at: Vector2, face := "down") -> void:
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
	if id == "street":
		_street()
	else:
		_room()
	var look := CharacterAppearance.from_dict(Game.appearance) if not Game.appearance.is_empty() else CharacterPresets.make("player_f" if Game.look == "girl" else "player_m")
	player = Player3Q.new()
	player.setup(look)
	player.position = at
	ysort.add_child(player)
	player.spr.face(face)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = not Settings.get_v("reduced_motion", false)
	cam.position_smoothing_speed = 7.0
	cam.limit_left = int(bounds.position.x); cam.limit_top = int(bounds.position.y)
	cam.limit_right = int(bounds.end.x); cam.limit_bottom = int(bounds.end.y)
	cam.zoom = Vector2.ONE * float(Settings.get_v("zoom", 1.0))
	if id == "street":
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
	cam.reset_smoothing.call_deferred()
	_update_time()
	Game.flags["w3q_area"] = id

func _tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = load(ART + "tiles.png")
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
func prop(name: String, pos: Vector2, flip := false) -> Sprite2D:
	var m: Dictionary = man.props[name]
	var s := Sprite2D.new()
	s.texture = load(ART + name + ".png")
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
		l.texture = load(ART + name + "_lit.png")
		l.centered = false
		l.offset = s.offset
		l.position = pos
		l.flip_h = flip
		lights_root.add_child(l)
	if m.occluder:
		occluders.append(s)
	return s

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
	bounds = Rect2(0, -140, W, 140 + 860)
	# ground rows (32px): back lots, upper sidewalk, curb, road, curb, lower sidewalk, garden strip
	paint(0, -5, 79, 9, "gravel")
	paint(0, 10, 79, 12, "paver_a")
	for x in range(0, 80, 3): paint(x, 11, x, 11, "paver_b")
	paint(0, 13, 79, 13, "curb_top")
	paint(0, 14, 79, 19, "asphalt")
	for x in range(0, 80, 2): paint(x, 16, x, 16, "road_line")
	for x in [7, 23, 41, 58, 73]: paint(x, 15, x, 15, "asphalt_crack")
	paint(70, 14, 72, 19, "crosswalk")
	for x in [12, 37, 63]: paint(x, 18, x, 18, "manhole")
	for x in [5, 30, 55]: paint(x, 13, x, 13, "drain")
	paint(0, 20, 79, 20, "curb_bottom")
	paint(0, 21, 79, 23, "paver_a")
	for x in range(1, 80, 4): paint(x, 22, x, 22, "paver_b")
	paint(0, 24, 79, 26, "grass")
	for x in range(2, 80, 5): paint(x, 25, x, 25, "grass_flowers")
	paint(26, 21, 34, 23, "petals_paver")
	# skyline behind everything
	var sky := Sprite2D.new(); sky.texture = load(ART + "skyline.png"); sky.centered = false
	sky.position = Vector2(0, -140); sky.z_index = -30; add_child(sky)
	var skyl := Sprite2D.new(); skyl.texture = load(ART + "skyline_lit.png"); skyl.centered = false
	skyl.position = sky.position; lights_root.add_child(skyl)
	# buildings: front feet line at y = 320
	var B := 320.0
	prop("house", Vector2(170, B))
	prop("apartment", Vector2(620, B))
	prop("cafe", Vector2(1190, B))
	prop("danbini", Vector2(1710, B))
	prop("house", Vector2(2150, B), true)
	wall(Rect2(0, 270, W, 52))                       # back of the sidewalk (gaps between buildings are fenced lots)
	wall(Rect2(-20, 0, 20, 900)); wall(Rect2(W, 0, 20, 900))
	# upper sidewalk props
	prop("vending", Vector2(905, 334))
	prop("bikes", Vector2(965, 340))
	prop("planter", Vector2(420, 344)); prop("planter", Vector2(820, 344))
	prop("aframe", Vector2(1040, 366))
	prop("bins", Vector2(1950, 338))
	prop("lamp", Vector2(760, 412)); prop("lamp", Vector2(1460, 412)); prop("lamp", Vector2(2300, 412))
	# lower sidewalk: poles (with cables), tree, bench, mirror, garden wall
	var poles := [Vector2(240, 690), Vector2(1100, 690), Vector2(1900, 690), Vector2(2480, 690)]
	for p in poles: prop("pole", p)
	prop("tree_sakura", Vector2(980, 752))
	prop("bench", Vector2(1380, 744))
	prop("mirror", Vector2(2210, 690))
	prop("planter", Vector2(1640, 756))
	for k in 10: prop("low_wall", Vector2(128 + k * 256, 806))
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
	spot(Vector2(1190 - 168 + 240 + 27, 326), "Café Komorebi", "Look inside", func(): say(["Warm light, a coffee machine hissing. A sign: “Opening soon — stop by tomorrow.”", "(The café interior is the next milestone.)"]))
	spot(Vector2(1710 - 200 + 336, 326), "Dan-Bini", "Look inside", func(): say(["The door chime plays its little tune. Shelves of onigiri and canned coffee.", "(Shopping arrives with the Dan-Bini interior next milestone.)"]))
	spot(Vector2(980, 760), "Cherry tree", "Look", _tree_line)
	spot(Vector2(1380, 748), "Bench", "Sit", func(): _sit_at(Vector2(1380, 740)))
	spot(Vector2(2210, 700), "Traffic mirror", "Look", func(): say(["A round orange mirror. You see yourself, tiny and curved, and the street behind you."]))
	spot(Vector2(170, 326), "Mori house", "Look", func(): say(["A wooden house with a neat little name plate: 森."]))
	# people: Hana waits by the café, Mika walks the lower sidewalk
	var hana := _npc("hana", Vector2(1300, 372), "down")
	spot(Vector2(1300, 372), "Hana", "Talk", func(): _talk("hana", hana), 56)
	var mika := _npc("mika", Vector2(1600, 716), "right")
	mika.set_meta("patrol", [Vector2(1500, 716), Vector2(2120, 716)])
	spot(Vector2.ZERO, "Mika", "Talk", func(): _talk("mika", mika), 56)
	interactables[-1]["actor"] = mika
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
	decal("rug", Vector2(232, 330), -12)
	prop("kitchen", Vector2(78, 196))
	prop("bookshelf", Vector2(318, 176))
	prop("desk", Vector2(398, 196))
	prop("plant", Vector2(28, 430))
	prop("kotatsu", Vector2(232, 340))
	prop("bed", Vector2(372, 424))
	wall(Rect2(-40, 0, 40, 500)); wall(Rect2(448, 0, 40, 500)); wall(Rect2(0, 120, 448, 36))
	wall(Rect2(0, 432, 448, 40))
	spot(Vector2(240, 440), "Door", "Go outside", func(): go("street", Vector2(583, 348), "down"), 50)
	spot(Vector2(372, 384), "Bed", "Sleep", _sleep)
	spot(Vector2(398, 206), "Desk", "Use laptop", func(): say(["Your laptop wakes up. Messages from home, a lo-fi playlist.", "(Phone and laptop apps arrive next milestone.)"]))
	spot(Vector2(78, 206), "Kitchen", "Make tea", func(): Clock.advance(10); say(["You boil water and make tea. Ten quiet minutes."]))
	spot(Vector2(318, 186), "Bookshelf", "Browse", func(): say(["Manga, a city guide with folded corners, and a notebook that's still empty."]))
	spot(Vector2(232, 350), "Kotatsu", "Sit", func(): _sit_at(Vector2(232, 356)))

# ------------------------------------------------------------------------------------------ actions
func go(id: String, at: Vector2, face := "down") -> void:
	if _transit: return
	_transit = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	tw.tween_callback(func():
		build(id, at, face)
		Game.flags["w3q_x"] = at.x; Game.flags["w3q_y"] = at.y
		_autosave())
	tw.tween_property(fade, "color:a", 0.0, 0.3)
	tw.tween_callback(func(): _transit = false)

func _autosave() -> void:
	if not Save.save(0):
		toast_msg("Autosave failed. " + Save.last_error)

func _vend() -> void:
	player.do_interact()
	var drinks := ["canned coffee (hot)", "peach soda", "barley tea", "melon cream soda"]
	if Clock.season() == "Winter" or Clock.hour_f() < 9: drinks = ["canned coffee (hot)", "corn soup", "milk tea (hot)"]
	say(["Clunk. You got a %s." % drinks[Clock.day_index() % drinks.size()]])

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
	if Clock.hour_f() > 6.0 and Clock.hour_f() < 20.0:
		say(["You're not sleepy yet. Maybe later tonight."])
		return
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func():
		Clock.sleep_until(7.0)
		_autosave()
		_update_time())
	tw.tween_interval(0.6)
	tw.tween_property(fade, "color:a", 0.0, 0.8)
	tw.tween_callback(func(): say(["Morning. %s." % Clock.date_text()]))

const NPC_LINES := {
	"hana": [["Oh! You're the new person in 102, right? I'm Hana.", "I come here every morning for the coffee. Well, mostly for the coffee."],
		["Rainy days are the best for café windows. Everything outside looks like a painting."],
		["If you see Ren, tell him the bread was perfect yesterday. He'll pretend not to care."]],
	"mika": [["...Hi. Mika. I'm just walking. It helps me think.", "The cat on the keychain? Her name is Mochi. She's not real. Yet."],
		["The vending machine by Sakura Heights has melon soda again. Important information."]],
}

func _talk(id: String, who: Actor3Q) -> void:
	who.busy = true
	who.spr.face(LayeredSprite.dir_from_vector(player.global_position - who.global_position))
	player.spr.face(LayeredSprite.dir_from_vector(who.global_position - player.global_position))
	var seen: Array = Game.seen.get(id, [])
	var sets: Array = NPC_LINES[id]
	var pick := 0
	for i in sets.size():
		if not seen.has("w3q_%d" % i):
			pick = i; break
		pick = (Clock.day_index() + i) % sets.size()
	Game.share_moment(id, "w3q_%d" % pick)
	var lines: Array = []
	for l in sets[pick]: lines.append("%s: %s" % [id.capitalize(), l])
	say(lines, func(): who.busy = false)

# ------------------------------------------------------------------------------------------ per frame
func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player): return
	if area == "street":
		for n in npcs:
			if n.has_meta("patrol") and not n.busy:
				var pts: Array = n.get_meta("patrol")
				if n.target == null:
					var i: int = n.get_meta("pi", 0)
					n.set_meta("pi", (i + 1) % pts.size())
					n.target = pts[i]
		for it in interactables:
			if it.has("actor"): it.pos = it.actor.global_position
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
		var sp: Vector2 = get_viewport().get_canvas_transform() * (player.global_position + Vector2(0, -112))
		prompt.position = sp - Vector2(prompt.size.x / 2, 0)
	else:
		prompt.visible = false
	touch_btn.visible = Settings.device == "touch" and (focus != null or dialog.visible)
	if area == "street" and Input.is_action_just_pressed("zoom_in"): _zoom(0.25)
	if area == "street" and Input.is_action_just_pressed("zoom_out"): _zoom(-0.25)

func _zoom(d: float) -> void:
	var z := clampf(cam.zoom.x + d, 1.0, 2.0)
	cam.zoom = Vector2(z, z)
	Settings.set_v("zoom", z)

func _key(action: String) -> String:
	match Settings.device:
		"pad": return "Ⓐ"
		"touch": return "Tap"
	return "[E]"

func _unhandled_input(e: InputEvent) -> void:
	if _transit: return
	if dialog.visible:
		if e.is_action_pressed("interact") or e.is_action_pressed("cancel") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			_next_line(); get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact") and focus:
		_use(focus); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("cancel") and player.sitting:
		player.sit(false)
	elif e.is_action_pressed("pause"):
		get_tree().change_scene_to_file("res://scenes/Main.tscn")
	elif (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		var wp: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * e.position
		for it in interactables:   # tapping a thing walks to it and uses it when close
			if wp.distance_to(it.pos + Vector2(0, -40)) < 50:
				if player.global_position.distance_to(it.pos) < it.r: _use(it)
				else: player.target = it.pos + Vector2(0, 14)
				get_viewport().set_input_as_handled()
				return
		if player.sitting: player.sit(false)
		player.target = wp
		get_viewport().set_input_as_handled()

func _use(it: Dictionary) -> void:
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
	var wet := Clock.raining() and area == "street"
	if wet: c = c * Color(0.82, 0.86, 0.95)
	if area == "room102": c = c.lerp(Color(1, 0.95, 0.88), 0.55)   # warm lamp light indoors
	tint.color = c
	var n := clampf((1.0 - c.v) / 0.45, 0.0, 1.0) if area == "street" else clampf((1.0 - c.v) / 0.3, 0.0, 1.0)
	if lights_root: lights_root.modulate.a = n
	if rain: rain.emitting = wet
	for p in puddles: p.visible = wet or Clock.forecast(Clock.day_index()).get("rain", false)
	clock_lbl.text = "%s   %s   %s" % [Clock.clock_text(), Clock.date_text(), "Rain" if Clock.raining() else Clock.weather_now().capitalize()]

# ------------------------------------------------------------------------------------------ HUD
func _hud() -> void:
	hud = CanvasLayer.new(); hud.layer = 10; add_child(hud)
	clock_lbl = Label.new()
	clock_lbl.position = Vector2(18, 12)
	clock_lbl.add_theme_font_size_override("font_size", 20)
	clock_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2))
	clock_lbl.add_theme_constant_override("outline_size", 6)
	hud.add_child(clock_lbl)
	var back := Button.new(); back.text = "Title"; back.position = Vector2(1250, 10); back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Main.tscn"))
	hud.add_child(back)
	var hint := Label.new()
	hint.text = "Move: WASD / stick / tap    Jog: Shift / RB    Use: E / Ⓐ    Zoom: + −    Title: F10 / Start"
	hint.position = Vector2(18, 722); hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2)); hint.add_theme_constant_override("outline_size", 5)
	hud.add_child(hint)
	prompt = Label.new()
	prompt.add_theme_font_size_override("font_size", 17)
	var ps := StyleBoxFlat.new(); ps.bg_color = Color(0.1, 0.09, 0.18, 0.85); ps.set_corner_radius_all(8); ps.content_margin_left = 10; ps.content_margin_right = 10; ps.content_margin_top = 4; ps.content_margin_bottom = 4
	prompt.add_theme_stylebox_override("normal", ps)
	prompt.visible = false
	hud.add_child(prompt)
	dialog = PanelContainer.new()
	var ds := StyleBoxFlat.new(); ds.bg_color = Color(0.99, 0.96, 0.92, 0.96); ds.set_corner_radius_all(14); ds.border_color = Color("#3b3446"); ds.set_border_width_all(3)
	ds.content_margin_left = 22; ds.content_margin_right = 22; ds.content_margin_top = 14; ds.content_margin_bottom = 14
	dialog.add_theme_stylebox_override("panel", ds)
	dialog.position = Vector2(222, 560); dialog.size = Vector2(900, 120); dialog.custom_minimum_size = Vector2(900, 120)
	dialog_lbl = Label.new(); dialog_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_lbl.add_theme_font_size_override("font_size", 22); dialog_lbl.add_theme_color_override("font_color", Color("#2e2838"))
	dialog.add_child(dialog_lbl)
	dialog.visible = false
	hud.add_child(dialog)
	toast = Label.new(); toast.position = Vector2(0, 80); toast.size = Vector2(1344, 30)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast.add_theme_font_size_override("font_size", 18)
	toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2)); toast.add_theme_constant_override("outline_size", 6)
	toast.modulate.a = 0; hud.add_child(toast)
	touch_btn = Button.new(); touch_btn.text = "A"; touch_btn.add_theme_font_size_override("font_size", 34)
	touch_btn.position = Vector2(1210, 600); touch_btn.custom_minimum_size = Vector2(96, 96); touch_btn.focus_mode = Control.FOCUS_NONE
	touch_btn.modulate.a = float(Settings.get_v("touch_opacity", 0.8))
	touch_btn.pressed.connect(func():
		if dialog.visible: _next_line()
		elif focus: _use(focus))
	touch_btn.visible = false
	hud.add_child(touch_btn)
	fade = ColorRect.new(); fade.color = Color(0.06, 0.05, 0.12, 1.0); fade.size = Vector2(1344, 756); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.5)

var _on_done = null
func say(lines: Array, done = null) -> void:
	dialog_lines = lines.duplicate()
	_on_done = done
	player.busy = true
	dialog.visible = true
	_next_line()

func _next_line() -> void:
	if dialog_lines.is_empty():
		dialog.visible = false
		if player: player.busy = false
		if _on_done: _on_done.call()
		_on_done = null
		return
	dialog_lbl.text = dialog_lines.pop_front()

func toast_msg(t: String) -> void:
	toast.text = t
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)
