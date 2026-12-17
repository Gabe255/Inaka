extends Node
## Each pot gains one stage per watered night. Dry days and ripe fruit can wait forever.
const Commerce = preload("res://scripts/world3q/Commerce.gd")
const SEEDS := {"tomato":"Tomatoes","sweet_pea":"Sweet peas","mint":"Mint"}
const FLAVOR := {"tomato":"One still warm from the sun.","sweet_pea":"A little bunch for the windowsill.","mint":"Just enough for a pot of tea at Komorebi."}
var world: Node
var pots: Array[Sprite2D] = []
var actions: Array[Dictionary] = []
var selected := -1
var soil: Dictionary

func setup(w: Node) -> void:
	world = w
	if not Game.flags.get("courtyard") is Dictionary: Game.flags.courtyard = {}
	soil = Game.flags.courtyard
	for i in 3:
		var p := Vector2(463+i*56,435)
		pots.append(w.prop("lane_bare0",p))
		w.spot(p,"Blue pot","Prepare soil",tend.bind(i),43)
		actions.append(w.interactables.back())
	refresh()

func plot(i: int) -> Dictionary:
	var id := str(i)
	if not soil.get(id) is Dictionary: soil[id] = {}
	return soil[id]

func watered(day: int, start: float, end: float) -> bool:
	for offset in [0,-1]:
		var sky := Clock.forecast(day+offset)
		if sky.kind in ["rain","light_rain","storm"] and sky.from+24*offset < end and sky.to+24*offset > start:
			return true
	return false

func refresh() -> void:
	for i in pots.size():
		var p := plot(i)
		var stem := "soil0" if p.get("ready",false) else "bare0"
		var verb := "Choose seeds" if stem=="soil0" else "Prepare soil"
		if p.get("crop","") in SEEDS:
			while p.day < Clock.day_index() and p.stage < 3:
				if p.wet or watered(p.day,p.from_hour,24.0): p.stage += 1
				p.day += 1
				p.wet = false
				p.from_hour = 0.0
			if not p.wet and p.stage < 3: p.wet = watered(p.day,p.from_hour,Clock.hour_f()) or Clock.raining()
			stem = p.crop+str(int(p.stage))
			verb = ("Pick " if p.stage==3 else "Check " if p.wet else "Water ") + SEEDS[p.crop].to_lower()
		actions[i].verb = verb
		var path := "res://assets/world3q/lane_"+stem+".png"
		if pots[i].texture.resource_path != path: pots[i].texture = load(path)

func tend(i: int) -> void:
	refresh()
	var p := plot(i)
	if not p.get("ready",false):
		p.ready = true
		_done("The soil crumbles between your fingers. Ready for seeds.")
	elif not p.has("crop"):
		selected = i
		world._open_shop("seeds")
	elif p.stage == 3:
		var crop: String = p.crop
		var count := Commerce.count(Game.flags,crop)
		if count >= Commerce.STACK_LIMIT:
			world.toast_msg("Your bag is full. This can wait.")
			return
		var bag := Commerce.inventory(Game.flags)
		bag[crop] = count+1
		Game.flags.inventory_items = bag
		soil[str(i)] = {}
		_done(FLAVOR[crop])
	elif p.wet:
		world.toast_msg("The soil is damp. Let’s see what tomorrow brings.")
	else:
		p.wet = true
		_done("The last few drops soak in.")

func seeds() -> void:
	var rows: Control = world.shop_content
	world._life_label(rows,"Fumi’s seed tin    ·    Take a few")
	world._life_label(rows,"Water once a day. Rain helps, too. Nothing wilts.")
	var first: Button
	for id in SEEDS:
		var b: Button = world._menu_button(rows, SEEDS[id], plant.bind(selected,id))
		var choice := int(Game.flags.get("fumi_windowsill",-1))
		if not first or (choice==0 and id=="tomato") or (choice==1 and id=="sweet_pea"): first = b
	world._menu_button(rows,"Put the lid back",world._close_shop)
	world.shop_panel.reset_size()
	first.grab_focus()

func plant(i: int, id: String) -> void:
	if world.shop_mode!="seeds" or i!=selected or id not in SEEDS or plot(i).has("crop"): return
	plot(i).merge({"crop":id,"stage":0,"day":Clock.day_index(),"from_hour":Clock.hour_f(),"wet":Clock.raining()},true)
	Game.flags.latest_plant = id
	world._close_shop()
	_done(SEEDS[id] + (" planted. The rain’s taking care of them." if Clock.raining() else " planted. A little water next."))

func _done(note: String) -> void:
	refresh()
	world.player.do_interact()
	world._refresh_wallet()
	world.toast_msg(note+world._commerce_save_note())
