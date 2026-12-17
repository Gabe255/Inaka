extends Node2D
## Small cozy details for each area: scattered pots, boxes and ground decals, plus ambient
## life (sparrows that flee when you get close, butterflies, a napping cat you can pet,
## drifting petals, steam from kitchens). Deterministic per area so places feel consistent.
## Purely decorative; it never blocks an exit or sits on an interaction spot.

const ART := "res://assets/world3q/"
const STATIC := ["detail_pot_pink", "detail_pot_yellow", "detail_pot_blue", "detail_watering_can", "detail_boxes",
	"detail_mailbox", "detail_umbrella_stand", "detail_bucket", "detail_cone"]
const GROUND_OK := ["paver_a", "paver_b", "petals_paver", "gravel", "grass", "grass_flowers", "doorstep"]
const GRASS := ["grass", "grass_flowers"]
## Area id -> how busy it is (static detail count, sparrows, butterflies, cat?).
const PLAN := {
	"street": [10, 4, 2, true], "park": [12, 5, 5, true], "station": [10, 4, 0, false],
	"ramen": [10, 3, 0, true], "neon": [9, 2, 0, false], "river": [6, 4, 4, false], "coast": [6, 3, 3, false],
	"country": [9, 4, 6, true], "shopping": [12, 3, 1, false], "community": [11, 4, 3, true], "shrine": [8, 4, 4, true],
}
const KITCHENS := {"street": [Vector2(1260, 160)], "ramen": [Vector2(470, 200)]}

var w                     # World3Q
var rng := RandomNumberGenerator.new()
var placed: Array = []    # positions already used
var birds: Array = []     # {s, home, state, t}
var flies: Array = []     # {s, c, t, ph}
var cat: Sprite2D
var t := 0.0

func setup(world, area: String, outdoor: bool) -> void:
	w = world
	rng.seed = hash(area) & 0x7fffffff
	if not outdoor or not PLAN.has(area): return
	var plan: Array = PLAN[area]
	_scatter_static(plan[0])
	_scatter_decals(area)
	for i in plan[1]: _bird()
	var daytime := Clock.hour_f() > 6.5 and Clock.hour_f() < 18.5
	if daytime and not Clock.raining() and Clock.season() != "Winter":
		for i in plan[2]: _butterfly()
	if plan[3]: _cat()
	if Clock.season() == "Spring": _petals()
	for p in KITCHENS.get(area, []): _steam(p)

# ---------------------------------------------------------------- placement
func _tile_at(p: Vector2) -> String:
	var cell: Vector2i = w.ground.local_to_map(p)
	var ac: Vector2i = w.ground.get_cell_atlas_coords(cell)
	if ac.x < 0: return ""
	var i: int = ac.y * int(w.man.tiles_per_row) + ac.x
	return w.man.tiles[i] if i < w.man.tiles.size() else ""

func _free_spot(min_gap := 70.0, need := GROUND_OK) -> Vector2:
	var b: Rect2 = w.bounds.grow(-60)
	for attempt in 40:
		var p := Vector2(rng.randf_range(b.position.x, b.end.x), rng.randf_range(maxf(b.position.y, 0), b.end.y))
		if _tile_at(p) not in need: continue
		var ok := true
		for it in w.interactables:
			if p.distance_to(it.pos) < float(it.r) + 50.0: ok = false; break
		if not ok: continue
		for q in placed:
			if p.distance_to(q) < min_gap: ok = false; break
		if not ok: continue
		for s in w.ysort.get_children():           # not inside or right in front of big sprites
			if s is Sprite2D and s.texture and s.texture.get_height() > 80:
				var r := Rect2(s.global_position + s.offset, s.texture.get_size()).grow_individual(8, 0, 8, 24)
				if r.has_point(p): ok = false; break
		if not ok: continue
		if w.player and p.distance_to(w.player.global_position) < 70: continue
		placed.append(p)
		return p
	return Vector2.INF

func _scatter_static(n: int) -> void:
	for i in n:
		var p := _free_spot()
		if p == Vector2.INF: continue
		w.prop(STATIC[rng.randi() % STATIC.size()], p, rng.randf() < 0.5)
	# a stone lantern or two where there is grass
	for i in 2:
		var p := _free_spot(120.0, GRASS)
		if p != Vector2.INF: w.prop("detail_stone_lantern", p)

func _scatter_decals(area: String) -> void:
	var kind := "detail_leaves" if Clock.season() == "Autumn" else "detail_petals"
	if Clock.season() == "Winter": return
	for i in 14:
		var p := _free_spot(40.0)
		if p == Vector2.INF: continue
		placed.erase(p)          # decals don't reserve space
		var d := Sprite2D.new()
		d.texture = load(ART + kind + ".png")
		d.position = p
		d.z_index = -12
		d.flip_h = rng.randf() < 0.5
		add_child(d)

# ---------------------------------------------------------------- ambient life
func _strip(name: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ART + name + ".png")
	s.hframes = int(w.man.props[name].get("frames", 1))
	s.centered = true
	return s

func _bird() -> void:
	var p := _free_spot(40.0)
	if p == Vector2.INF: return
	placed.erase(p)
	var s := _strip("detail_sparrow")
	s.position = p
	s.offset = Vector2(0, -6)
	w.ysort.add_child(s)
	birds.append({"s": s, "home": p, "state": "idle", "t": rng.randf_range(0.5, 3.0)})

func _butterfly() -> void:
	var p := _free_spot(30.0, GRASS)
	if p == Vector2.INF: return
	placed.erase(p)
	var s := _strip("detail_butterfly")
	s.position = p
	s.z_index = 3
	add_child(s)
	flies.append({"s": s, "c": p, "t": rng.randf() * 10.0, "ph": rng.randf() * TAU})

func _cat() -> void:
	var p := _free_spot(100.0)
	if p == Vector2.INF: return
	cat = _strip("detail_cat")
	cat.position = p
	cat.offset = Vector2(0, -8)
	w.ysort.add_child(cat)
	w.spot(p, "Napping cat", "Pet", _pet_cat, 40)

func _pet_cat() -> void:
	var lines := ["The cat stretches, purrs, and goes right back to sleep.",
		"A slow blink. You've been approved.",
		"Warm fur, a tiny rumble of a purr."]
	w.say([lines[rng.randi() % lines.size()]])
	for i in 3:
		var h := Label.new()
		h.text = "♥"
		h.add_theme_color_override("font_color", Color("#f38aa3"))
		h.add_theme_font_size_override("font_size", 14)
		h.position = cat.position + Vector2(rng.randf_range(-12, 8), -30)
		h.z_index = 5
		add_child(h)
		var tw := create_tween()
		tw.tween_property(h, "position:y", h.position.y - 26, 1.0).set_delay(i * 0.18)
		tw.parallel().tween_property(h, "modulate:a", 0.0, 1.0).set_delay(i * 0.18)
		tw.tween_callback(h.queue_free)

func _petals() -> void:
	var cp := CPUParticles2D.new()
	cp.amount = 26
	cp.lifetime = 9.0
	cp.preprocess = 9.0
	cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cp.emission_rect_extents = Vector2(w.bounds.size.x / 2.0, 10)
	cp.position = Vector2(w.bounds.get_center().x, w.bounds.position.y + 40)
	cp.direction = Vector2(0.6, 1)
	cp.spread = 20
	cp.gravity = Vector2(6, 14)
	cp.initial_velocity_min = 10; cp.initial_velocity_max = 26
	cp.angular_velocity_min = -90; cp.angular_velocity_max = 90
	cp.scale_amount_min = 1.5; cp.scale_amount_max = 2.5
	cp.color = Color("#f8c2d0")
	cp.z_index = 4
	add_child(cp)

func _steam(p: Vector2) -> void:
	var cp := CPUParticles2D.new()
	cp.amount = 8
	cp.lifetime = 2.6
	cp.position = p
	cp.direction = Vector2(0, -1)
	cp.spread = 12
	cp.gravity = Vector2(4, -6)
	cp.initial_velocity_min = 8; cp.initial_velocity_max = 14
	cp.scale_amount_min = 3; cp.scale_amount_max = 6
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.35)); g.set_color(1, Color(1, 1, 1, 0))
	cp.color_ramp = g
	cp.z_index = 4
	add_child(cp)

func _process(delta: float) -> void:
	t += delta
	var pp: Vector2 = w.player.global_position if w and is_instance_valid(w.player) else Vector2.INF
	for b in birds:
		var s: Sprite2D = b.s
		if not is_instance_valid(s): continue
		b.t -= delta
		match b.state:
			"idle":
				if s.position.distance_to(pp) < 90:
					b.state = "fly"; b.t = 1.6; s.frame = 2
					b.vel = Vector2(signf(s.position.x - pp.x) * 140 if s.position.x != pp.x else 140, -110)
					s.flip_h = b.vel.x < 0
				elif b.t <= 0:
					s.frame = 1 if s.frame == 0 else 0           # peck
					if rng.randf() < 0.3:                          # hop
						var hop := Vector2(rng.randf_range(-14, 14), rng.randf_range(-6, 6))
						s.flip_h = hop.x < 0
						s.position = (s.position + hop).clamp(b.home - Vector2(40, 20), b.home + Vector2(40, 20))
					b.t = rng.randf_range(0.4, 1.8)
			"fly":
				s.position += b.vel * delta
				s.frame = 2
				s.modulate.a = clampf(b.t / 0.6, 0.0, 1.0)
				if b.t <= 0:
					b.state = "away"; b.t = rng.randf_range(8.0, 16.0); s.visible = false
			"away":
				if b.t <= 0 and b.home.distance_to(pp) > 220:
					s.position = b.home; s.modulate.a = 1.0; s.visible = true; s.frame = 0; b.state = "idle"; b.t = 1.0
	for f in flies:
		var s: Sprite2D = f.s
		f.t += delta
		s.position = f.c + Vector2(sin(f.t * 0.7 + f.ph) * 46, sin(f.t * 1.3 + f.ph) * 18 - 10)
		s.frame = int(f.t * 8.0) % 2
	if is_instance_valid(cat):
		cat.frame = int(t / 1.4) % 2
