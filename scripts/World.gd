extends Node2D
## One place: its pictures (day / sunset / night), people, the player, rain and petals.

const W := 1344.0
const SPEED := 230.0

var id := ""
var data := {}
var main: Node
var pics := {}
var player: Figure
var people := []          # [{node, info}]
var target_x := -1.0
var pending := {}         # spot or person to use when we arrive
var prompt: Label
var rain: CPUParticles2D
var petals: CPUParticles2D
var rain_tint: ColorRect
var _step_t := 0.0

func setup(scene_id: String, spawn_x: float, m: Node) -> void:
	id = scene_id
	main = m
	data = Scenes.DATA[id]
	var base := "res://assets/scenes/%s/" % Scenes.pic(id)
	for k in ["night", "sunset", "day"]:
		var s := Sprite2D.new()
		s.texture = load(base + k + ".jpg")
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)
		pics[k] = s
	for p in Scenes.people_in(id):
		_add_person(p, false)
	Clock.minute_changed.connect(_on_minute)
	player = Figure.new().setup(Game.look)
	player.position = Vector2(spawn_x, data["ground"])
	player.face = 1.0 if spawn_x < W / 2 else -1.0
	add_child(player)
	prompt = Label.new()
	prompt.add_theme_font_size_override("font_size", 22)
	prompt.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
	prompt.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.22))
	prompt.add_theme_constant_override("outline_size", 8)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size = Vector2(320, 30)
	add_child(prompt)
	if not data["indoor"]:
		_make_weather()
	_refresh_light()

func _make_weather() -> void:
	rain_tint = ColorRect.new()
	rain_tint.size = Vector2(W, 756)
	rain_tint.color = Color(0.2, 0.22, 0.4, 0.0)
	rain_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rain_tint)
	rain = CPUParticles2D.new()
	rain.texture = load("res://assets/fx/rain.png")
	rain.amount = 170   # was 420: same look with bigger drops, a third of the CPU
	rain.lifetime = 0.8
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(W * 0.6, 10)
	rain.position = Vector2(W / 2 + 80, -20)
	rain.direction = Vector2(-0.12, 1)
	rain.spread = 2
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 950
	rain.initial_velocity_max = 1150
	rain.scale_amount_min = 2.0
	rain.scale_amount_max = 3.0
	rain.rotation = 0
	rain.emitting = false
	add_child(rain)
	if Game.season() == "Spring" and id in ["home_street", "shrine", "ramen_street"]:
		petals = CPUParticles2D.new()
		petals.texture = load("res://assets/fx/petal.png")
		petals.amount = 26
		petals.lifetime = 9
		petals.preprocess = 9
		petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		petals.emission_rect_extents = Vector2(W * 0.6, 10)
		petals.position = Vector2(W / 2, -10)
		petals.direction = Vector2(-0.4, 1)
		petals.spread = 25
		petals.gravity = Vector2(-6, 14)
		petals.initial_velocity_min = 20
		petals.initial_velocity_max = 45
		petals.angular_velocity_min = -90
		petals.angular_velocity_max = 90
		petals.scale_amount_min = 3
		petals.scale_amount_max = 4.5
		add_child(petals)

func _refresh_light() -> void:
	var b := Game.blend()
	pics["sunset"].modulate.a = 1.0 - b.z
	pics["day"].modulate.a = b.x / maxf(0.0001, 1.0 - b.z) if b.z < 0.999 else 0.0
	var tint := Game.people_tint()
	if data["indoor"]:
		tint = tint.lerp(Color(1, 0.92, 0.86), 0.55)
	for p in people:
		p["node"].modulate = Color(tint, p["node"].modulate.a)   # keep any fade in progress
	player.modulate = tint
	if petals:
		petals.modulate = tint
	if rain:
		var r := Game.raining()
		rain.emitting = r
		rain_tint.color.a = move_toward(rain_tint.color.a, 0.16 if r else 0.0, 0.01)

func _process(d: float) -> void:
	_refresh_light()
	if main.busy():
		player.walking = false
		prompt.text = ""
		return
	var dir := Input.get_axis("left", "right")
	if dir != 0:
		target_x = -1.0
		pending = {}
	elif target_x >= 0.0:
		var dx := target_x - player.position.x
		if absf(dx) < 6.0:
			target_x = -1.0
			if not pending.is_empty():
				var p := pending
				pending = {}
				_use(p)
		else:
			dir = signf(dx)
	player.walking = dir != 0
	if dir != 0:
		player.face = signf(dir)
		player.position.x += dir * SPEED * d
		_step_t -= d
		if _step_t <= 0:
			_step_t = 0.34
			main.step_sound()
	# leaving the place
	var lo := 40.0 if data["left"] != "" else 70.0
	var hi := W - (40.0 if data["right"] != "" else 70.0)
	if player.position.x < lo:
		if data["left"] != "":
			main.go(data["left"], data.get("left_spawn", W - 80.0))
			return
		player.position.x = lo
	if player.position.x > hi:
		if data["right"] != "":
			main.go(data["right"], data.get("right_spawn", 80.0))
			return
		player.position.x = hi
	var near := _nearest()
	if near.is_empty():
		prompt.text = ""
	else:
		prompt.text = near["label"]
		prompt.position = Vector2(near["x"] - 160, data["ground"] - 210)
	if Input.is_action_just_pressed("act") and not near.is_empty():
		_use(near)

func _things() -> Array:
	var out := []
	for s in data["spots"]:
		var t: Dictionary = s.duplicate()
		t["label"] = s["prompt"]
		out.append(t)
	for p in people:
		out.append({"x": p["node"].position.x, "w": 70, "person": p["info"]["id"],
			"label": "Talk to " + Talk.NAMES.get(p["info"]["id"], "?")})
	return out

func _nearest() -> Dictionary:
	var best := {}
	var bd := 1e9
	for t in _things():
		var dd := absf(player.position.x - float(t["x"]))
		if dd <= float(t["w"]) and dd < bd:
			bd = dd
			best = t
	return best

func _unhandled_input(e: InputEvent) -> void:
	if main.busy():
		return
	var pos := Vector2.ZERO
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pos = get_local_mouse_position()
	elif e is InputEventScreenTouch and e.pressed:
		pos = get_global_transform_with_canvas().affine_inverse() * e.position
	else:
		return
	target_x = clampf(pos.x, 20.0, W - 20.0)
	pending = {}
	for t in _things():
		if absf(pos.x - float(t["x"])) <= float(t["w"]) * 0.8 and pos.y > 200:
			pending = t
			target_x = clampf(float(t["x"]) + signf(player.position.x - float(t["x"])) * 30.0, 20.0, W - 20.0)
			if absf(player.position.x - float(t["x"])) <= float(t["w"]):
				target_x = -1.0
				_use(t)
				pending = {}
			break
	get_viewport().set_input_as_handled()

func _use(t: Dictionary) -> void:
	if t.has("person"):
		for p in people:
			if p["info"]["id"] == t["person"]:
				p["node"].face = signf(player.position.x - p["node"].position.x)
		player.face = signf(float(t["x"]) - player.position.x)
		main.talk(t["person"])
	elif t.has("go"):
		main.go(t["go"], t.get("spawn", 120.0))
	elif t.has("do"):
		main.action(t["do"])
	else:
		main.say(Scenes.spot_lines(t))

func _add_person(p: Dictionary, fade: bool) -> void:
	var f := Figure.new().setup(p["id"])
	f.position = Vector2(p["x"], data["ground"])
	f.face = p.get("face", 1)
	add_child(f)
	if player:
		move_child(f, player.get_index())   # people stand behind the player
	people.append({"node": f, "info": p})
	if fade:
		f.modulate.a = 0.0
		create_tween().tween_property(f, "modulate:a", 1.0, 0.9)


## Schedules follow the live clock: people turn up and head off while you stay in a place,
## instead of only being decided when the scene loads.
func _on_minute(_t: int) -> void:
	if Clock.minute_of_day() % 5 != 0:
		return
	var want: Array = Scenes.people_in(id)
	for p in people.duplicate():
		if not want.has(p["info"]):
			remove_person(p["info"]["id"])
	for w in want:
		if not people.any(func(p): return p["info"] == w):
			_add_person(w, true)


func remove_person(pid: String) -> void:
	for p in people.duplicate():
		if p["info"]["id"] == pid:
			var tw := create_tween()
			tw.tween_property(p["node"], "modulate:a", 0.0, 0.8)
			tw.tween_callback(p["node"].queue_free)
			people.erase(p)
