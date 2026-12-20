extends RefCounted
## East of the library. The sketchbook is optional and independent of episode gates.
const Districts = preload("res://scripts/world3q/Districts.gd")
const GATE := Vector2(512, 310)
const SUBJECTS := {
	"bike": ["A bike basket", "A sparrow has tucked three twigs through the mesh.", "Hana: You drew the whole bike except the bike. I like that.", "Hana: Four twigs today. I checked on my way to work."],
	"bench": ["The empty seat", "One dry rectangle on the seat. Someone just picked up their bag.", "Hana: Oh, I know whose bag that was. Mine.", "Hana: I left my bag on the other end today. In case you wanted a matching pair."],
}

static func quad(w) -> void:
	w.bounds = Rect2(0, 0, 1024, 704)
	w._area_border(1024, 704)
	# Each hand-drawn 16px patch is a 32px world tile on the existing ground layer.
	var atlas := TileSetAtlasSource.new()
	atlas.texture = preload("res://assets/world3q/quad_path.png")
	atlas.texture_region_size = Vector2i(32,32)
	w.ground.tile_set.add_source(atlas, 1)
	for y in 22:
		for x in 32:
			var cell := Vector2i(x,y)
			atlas.create_tile(cell)
			w.ground.set_cell(cell, 1, cell)
	w.wall(Rect2(0, 0, 1024, 90))
	var hall_b: Sprite2D = w.prop("hall_facade", Vector2(512, 286))
	var clock := preload("res://scripts/world3q/HallClock.gd").new()
	clock.name = "HallClock"
	clock.position = hall_b.offset + Vector2(280, 66)
	hall_b.add_child(clock)
	for point in [Vector2(278,424), Vector2(650,380), Vector2(445,558)]:
		w.decal("lane_petals", point)
	for x in [96, 928]:
		w.prop("lane_camphor", Vector2(x, 310))
		w.prop("lane_camphor", Vector2(182 if x == 96 else 856, 214))
		w.prop("lane_blossom", Vector2(x, 676))
		w.prop("quad_azalea", Vector2(x, 340))
	for x in [360, 664]:
		w.prop("lane_lamp", Vector2(x, 328))
		w.prop("quad_azalea", Vector2(x, 530), x > 512)
		w.prop("lane_fence", Vector2(x, 610))
	for point in [Vector2(122,510), Vector2(906,518), Vector2(745,602), Vector2(224,620)]:
		w.prop("quad_azalea", point, point.x < 512)
	w.spot(GATE, "Lecture Hall B", "Enter", func(): w.go("lecture", Vector2(336, 422), "up"), 54)
	w.prop("lane_board", Vector2(252, 340))
	w.spot(Vector2(252, 357), "Class notices", "Read", func():
		w.say(["Open studio · Hall B. Pick a detail in the courtyard and finish a postcard at the window desk.",
			"Hana’s sketch group meets here on weekdays, 8–10 AM. Drop in whenever you like."]), 52)
	w.prop("quad_bike", Vector2(793, 338))
	w.prop("lane_seat", Vector2(242, 504))
	w._park_seat(Vector2(242, 504))
	w.prop("lane_seat", Vector2(790, 504))
	for key in SUBJECTS:
		var point := Vector2(793, 362) if key == "bike" else Vector2(790, 522)
		w.spot(point, SUBJECTS[key][0], "Sketch", func(): sketch(w, key), 54)
	w._sign("Community District ↓", Vector2(335, 608))
	w._exit_to(Vector2(512, 639), "community", Vector2(1350, 490), "left")
	w._make_rain()

static func _furnish(w, key: String, point: Vector2) -> void:
	var item: Sprite2D = w.prop("hall_" + key, point)
	if key == "board": return
	var shade := Sprite2D.new()
	shade.texture = item.texture
	shade.centered = false
	shade.position = point + Vector2(4, 4)
	shade.offset = item.offset
	shade.scale.y = 0.18
	shade.modulate = Color(0.21,0.11,0.17,0.30)
	shade.z_index = -10
	w.add_child(shade)

static func hall(w) -> void:
	w.bounds = Rect2(-24, -24, 720, 520)
	w._area_border(672, 480)
	w.paint(0, 0, 20, 14, "wood_a")
	w.paint(9, 14, 11, 14, "doorstep")
	w.wall(Rect2(0, 0, 672, 140))
	for x in [168, 504]:
		var view := preload("res://scripts/world3q/ApartmentWindow.gd").new()
		view.landscape = Rect2(0 if x == 168 else 192, 24, 192, 104)
		view.position = Vector2(x - 224, -10)
		w.add_child(view)
		var frame: Sprite2D = w.decal("flat_window", Vector2(x, 66), -13)
		frame.region_enabled = true
		frame.region_rect = Rect2(56, 0, 336, 152)
	w.add_child(preload("res://scripts/world3q/StudioLight.gd").new())
	for key in SUBJECTS:
		if Game.flags.get("shown_" + key, false):
			var card: Sprite2D = w.decal("hall_card_" + key, Vector2(138 if key == "bike" else 202, 108))
			card.name = "Postcard_" + key
	_furnish(w, "shelf", Vector2(61, 175))
	_furnish(w, "board", Vector2(336, 143))
	_furnish(w, "desk", Vector2(534, 177))
	_furnish(w, "leaf", Vector2(629, 165))
	_furnish(w, "easel", Vector2(52, 328))
	_furnish(w, "cart", Vector2(622, 311))
	_furnish(w, "leaf", Vector2(50, 459))
	for key in SUBJECTS:
		if Game.flags.get("shown_" + key, false):
			var card: Sprite2D = w.decal("hall_card_" + key, Vector2(138 if key == "bike" else 202, 108))
			card.name = "Postcard_" + key
	_furnish(w, "shelf", Vector2(612, 470))
	for x in [173, 462]:
		for y in [266, 392]:
			var desk := "book" if (x == 173) == (y == 266) else "case"
			_furnish(w, desk, Vector2(x,y))
			var seat := Vector2(x, y + 18)
			_furnish(w, "chair", seat + Vector2(0, 29))
			w.spot(seat + Vector2(36 if x == 173 else -36, 0), "Lecture seat", "Sit", func():
				w._sit_at(seat)
				w.player.spr.face("up"), 46)
	w.spot(Vector2(540, 193), "Window desk", "Finish postcard", func(): finish(w), 53)
	w.spot(Vector2(336, 175), "Today's exercise", "Read", func():
		w.say(["Draw a person without drawing a person. Try the bike basket or the east bench outside."]), 52)
	w.spot(Vector2(336, 456), "University Courtyard", "Exit", func(): w.go("campus", Vector2(512, 352), "down"), 65)

static func sketch(w, key: String) -> void:
	w.player.do_interact()
	w.say([SUBJECTS[key][1]], func():
		Game.flags.campus_study = key
		w.toast_msg("Take your sketch to Hall B." + w._commerce_save_note()))

static func finish(w) -> void:
	var key: String = Game.flags.get("campus_study", "")
	if not SUBJECTS.has(key):
		w.say(["A stack of blank postcards. The board has today’s drawing exercise."])
		return
	w.player.do_interact()
	w.say(["You ink the pencil lines and rub away the smudges. The corner still has a thumbprint."], func():
		Game.flags.campus_card = key
		Game.flags.erase("campus_study")
		Districts.remember(Game.flags, "postcard_" + key)
		w.toast_msg("Postcard saved · " + SUBJECTS[key][0] + w._commerce_save_note()))

static func conversation(w, id: String, actor) -> bool:
	var key: String = Game.flags.get("campus_card", "")
	var lines := []
	var mark := ""
	if id == "hana" and w.area == "campus":
		if SUBJECTS.has(key) and not Game.flags.get("shown_" + key, false):
			lines = [SUBJECTS[key][2], "Hana: We’ve got an exhibition going. Well, a windowsill. There’s room for yours."]
			mark = "shown_" + key
		elif not Game.flags.get("campus_hana", false):
			lines = ["Hana: Could you hold this page down for a second?", "Hana: Thanks. Last week a whole page of faces blew into the bike rack.", "Hana: We’re doing postcards today. Try the bench on the right, then take your sketch into Hall B."]
			mark = "campus_hana"
	elif id == "hana" and w.area == "cafe" and SUBJECTS.has(key) and Game.flags.get("shown_" + key, false) and not Game.flags.get("recalled_" + key, false):
		lines = [SUBJECTS[key][3]]
		mark = "recalled_" + key
	elif id == "mika" and w.area == "campus" and not Game.flags.get("campus_mika", false):
		lines = ["Mika: Looking for B? Brick building. Big B above the doors.", "Mika: I followed a third-year for ten minutes yesterday. He was going to his car."]
		mark = "campus_mika"
	if lines.is_empty(): return false
	actor.spr.play("wave")
	w.say(lines, func():
		actor.busy = false
		actor.spr.play("idle")
		Game.flags[mark] = true
		var note: String = w._commerce_save_note()
		if not note.is_empty(): w.toast_msg(note))
	return true
