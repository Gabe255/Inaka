extends Node2D
## Ambient speech bubbles above NPCs (spec §13). Short, contextual, fade on their own, never pause
## anything, and stay silent whenever the player is in a conversation, cinematic, menu, activity
## or transition. Two neighbours standing together sometimes trade a line.

const RANGE := 300.0           # only NPCs this close to the player speak
const PAIR_RANGE := 150.0      # two NPCs this close can talk to each other
const GLOBAL_GAP := 5.0        # seconds between any two bubbles
const PERSON_GAP := Vector2(18.0, 34.0)
const SHOW := 3.2

## Short lines per person and context. Kept plain on purpose: no catchphrases.
const LINES := {
	"fumi": {
		"morning": ["Morning. Mind the step, it's wet.", "The paper's late again.", "Kettle's on, if you're passing."],
		"day": ["These railings want painting.", "Somebody's left a bike in the hedge."],
		"evening": ["Smells like someone's frying onions.", "Lights are coming on early."],
		"rain": ["Good weather for the plants.", "Towel's by the mailboxes."],
		"any": ["Hm.", "Have you eaten?"]},
	"daichi": {
		"morning": ["Five more minutes would've been nice.", "Who schedules anything before ten."],
		"day": ["I could eat.", "Court's free after three, apparently."],
		"evening": ["Arcade or ramen. Or both.", "My legs are done."],
		"rain": ["So much for practice.", "My shoes are never drying."],
		"any": ["Huh.", "Wait, is that a new vending machine?"]},
	"hana": {
		"morning": ["The light's nice on that wall.", "I need coffee before shapes."],
		"day": ["That awning's a great colour.", "Hold still, sky."],
		"evening": ["Everything's orange for ten minutes.", "I'm out of grey markers."],
		"rain": ["Puddles are free mirrors.", "My sketchbook's gonna warp."],
		"any": ["Hmm…", "Oh, that's cute."]},
	"mika": {
		"night": ["Quiet one tonight.", "Cat's late."],
		"evening": ["Shift soon.", "Should've brought a jacket."],
		"rain": ["Delivery's going to be soggy.", "Umbrella stand's full again."],
		"any": ["Mm.", "…"]},
	"ren": {
		"day": ["Lunch rush in ten.", "Dad's humming that song again."],
		"evening": ["That crossing bell's in B flat.", "Need new strings."],
		"night": ["Streets sound different after eleven.", "One more take."],
		"rain": ["Rain's got good rhythm today.", "Gutter's off-beat."],
		"any": ["Hm.", "Not bad."]},
	"_resident": {
		"morning": ["Morning.", "Is the train on time?"],
		"day": ["Hot one.", "Where's the post office again?"],
		"evening": ["Long day.", "What's for dinner…"],
		"night": ["Night.", "So quiet."],
		"rain": ["Ugh, rain.", "Forgot my umbrella."],
		"any": ["Hm.", "Excuse me."]},
}

## A says one line, B answers a moment later.
const PAIRS := [
	["daichi", "ren", "You working tonight?", "Every night. Bring friends. Dad likes a full counter."],
	["hana", "mika", "Can I draw your shop window?", "Sure. Don't draw me."],
	["fumi", "daichi", "You've grown again.", "I'm twenty, Fumi. That's done."],
	["hana", "ren", "Is that a new song?", "It's an old song with a new mistake."],
	["fumi", "hana", "Is that my building?", "It is. I left out the bike in the hedge."],
	["mika", "daichi", "You bought six onigiri.", "Five are for later."],
]

var world: Node
var bubbles := {}          # npc -> Label
var next_ok := {}          # npc -> time when it may speak again
var gap := 2.5
var rng := RandomNumberGenerator.new()
var said := {}             # recent lines, to avoid repeats

func setup(w: Node) -> void:
	world = w
	z_index = 60
	rng.seed = hash(str(Clock.day_index()) + str(w.area))

## True whenever ambient chatter must stay quiet.
func suppressed() -> bool:
	var w = world
	if w == null or w.player == null: return true
	return w._transit or w.journey_active or not w.cinema_id.is_empty() or w.dialog.visible \
		or w.shop_panel.visible or w.taking_photo or not str(w.activity_kind).is_empty()

func _context() -> String:
	if Clock.raining(): return "rain"
	var h := Clock.hour_f()
	if h >= 5 and h < 11: return "morning"
	if h >= 11 and h < 17: return "day"
	if h >= 17 and h < 22: return "evening"
	return "night"

func _line_for(id: String) -> String:
	var table: Dictionary = LINES.get(id, LINES["_resident"])
	var pool: Array = table.get(_context(), []) + table.get("any", [])
	if Game.flags.get("fumi_passed", false):
		if id == "fumi": return ""
		pool = pool + preload("res://scripts/world3q/Story.gd").REMEMBRANCE
	if pool.is_empty(): return ""
	for i in 4:
		var line: String = pool[rng.randi() % pool.size()]
		if not said.has(id + line): return line
	return pool[rng.randi() % pool.size()]

func _process(delta: float) -> void:
	if suppressed():
		hide_all()
		return
	for npc in bubbles.keys():
		if not is_instance_valid(npc):
			bubbles.erase(npc)
			continue
		bubbles[npc].global_position = npc.global_position + Vector2(-bubbles[npc].size.x / 2.0, -112)
	gap -= delta
	if gap > 0: return
	var near := []
	for npc in world.npcs:
		if is_instance_valid(npc) and not npc.busy and npc.global_position.distance_to(world.player.global_position) < RANGE:
			near.append(npc)
	if near.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	# A pair conversation first, if two neighbours stand together.
	for p in PAIRS:
		var a = _find(near, p[0]); var b = _find(near, p[1])
		if a and b and a.global_position.distance_to(b.global_position) < PAIR_RANGE \
				and now >= float(next_ok.get(a, 0)) and now >= float(next_ok.get(b, 0)) and not said.has(p[2]):
			say(a, p[2])
			get_tree().create_timer(1.8).timeout.connect(func(): if is_instance_valid(b) and not suppressed(): say(b, p[3]))
			said[p[2]] = true
			next_ok[a] = now + rng.randf_range(PERSON_GAP.x, PERSON_GAP.y) * 2
			next_ok[b] = next_ok[a]
			gap = GLOBAL_GAP + 3.0
			return
	near.shuffle()
	for npc in near:
		if now < float(next_ok.get(npc, 0)): continue
		var id := str(npc.name)
		var line := _line_for(id)
		if line.is_empty(): continue
		say(npc, line)
		said[id + line] = true
		next_ok[npc] = now + rng.randf_range(PERSON_GAP.x, PERSON_GAP.y)
		gap = GLOBAL_GAP
		return

func _find(list: Array, id: String):
	for n in list:
		if str(n.name) == id: return n
	return null

func say(npc: Node2D, text: String) -> void:
	if suppressed() or not is_instance_valid(npc): return
	if bubbles.has(npc) and is_instance_valid(bubbles[npc]): bubbles[npc].queue_free()
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color("#3a2c33"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fff6e4f0")
	sb.border_color = Color("#6b4b45")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 7; sb.content_margin_right = 7; sb.content_margin_top = 2; sb.content_margin_bottom = 3
	l.add_theme_stylebox_override("normal", sb)
	l.modulate.a = 0.0
	add_child(l)
	l.reset_size()
	l.global_position = npc.global_position + Vector2(-l.size.x / 2.0, -112)
	bubbles[npc] = l
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.18)
	tw.tween_interval(SHOW)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func():
		if bubbles.get(npc) == l: bubbles.erase(npc)
		l.queue_free())

func hide_all() -> void:
	for npc in bubbles.keys():
		if is_instance_valid(bubbles[npc]): bubbles[npc].queue_free()
	bubbles.clear()

func visible_count() -> int:
	var n := 0
	for npc in bubbles:
		if is_instance_valid(bubbles[npc]): n += 1
	return n
