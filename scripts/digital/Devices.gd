extends RefCounted
## All screens use the same local record. The world clock drives deliveries.
const Commerce = preload("res://scripts/world3q/Commerce.gd")
const PRODUCTS := {
	"samora":["Samora Leaf",950,"DroidOS · app drawer and split weather view"],
	"thor":["AYO Thor",1450,"Dual screen · Caterpillar library"],
	"shift":["Nintaro Shift",1120,"Handheld · play at home or outdoors"],
	"pocket":["PlaySphere Pocket",640,"Secondhand · a few scratches on the lid"]
}
const DOOR := Vector2(144,411)

static func data() -> Dictionary:
	if not Game.flags.get("devices") is Dictionary: Game.flags.devices={}
	var d: Dictionary = Game.flags.devices
	d.merge({"owned":["pear","laptop"],"phone":"pear","orders":[],"pins":[],"history":[],"tabs":["home"],"tab":0,"notes":{},"games":{},"downloads":[],"likes":[],"shared":[]})
	# JSON numbers load as floats. Array.find and membership compare Variant types.
	for game in d.games.values():
		var board:Dictionary=game.board
		if typeof(board.n)==TYPE_FLOAT:
			board.n=int(board.n)
			for field in ["cells","matched","shown"]:
				for i in board[field].size():board[field][i]=int(board[field][i])
	return d

static func pending(id:String) -> bool:
	for order in data().orders:
		if order.id==id and not order.opened: return true
	return false

static func arrived() -> Dictionary:
	for order in data().orders:
		if not order.opened and int(order.due)<=Clock.total_minutes: return order
	return {}

static func order(id:String) -> bool:
	var d := data()
	if not PRODUCTS.has(id) or id in d.owned or pending(id): return false
	var price := int(PRODUCTS[id][1])
	if Commerce.wallet(Game.flags)<price: return false
	Game.flags.wallet_yen=Commerce.wallet(Game.flags)-price
	d.orders.append({"id":id,"due":Clock.total_minutes+10,"paid":price,"opened":false})
	return true

static func unpack() -> String:
	var parcel := arrived()
	if parcel.is_empty(): return ""
	parcel.opened=true
	var id: String = parcel.id
	if id not in data().owned: data().owned.append(id)
	if id=="samora": data().phone=id
	return PRODUCTS[id][0]

static func refresh_room(w:Node) -> void:
	if w.area!="room102": return
	var old:Node = w.ysort.get_node_or_null("Parcel")
	if arrived().is_empty():
		if old:
			w.ysort.remove_child(old)
			old.queue_free()
			w.interactables=w.interactables.filter(func(p):return p.label!="Delivery")
		return
	if old: return
	var box := Sprite2D.new()
	box.name="Parcel"
	box.texture=preload("res://assets/world3q/parcel.png")
	box.offset=Vector2(0,-21)
	box.position=DOOR
	w.ysort.add_child(box)
	w.spot(DOOR,"Delivery","Unbox",func():
		var device := unpack()
		if device.is_empty(): return
		refresh_room(w)
		w.say(["Inside the box, wrapped in yesterday’s paper, is your "+device+"."+w._commerce_save_note()])
	,39)

static func share_photo(entry:Dictionary) -> bool:
	var file:String=entry.get("file","")
	if not file.begins_with("user://photos/") or file!=file.simplify_path() or not FileAccess.file_exists(file):return false
	var d:=data()
	for post in d.shared:
		if post.file==file:return false
	var reply:String={
		"room102":"Daichi: Oh good, the desk fits. We did NOT measure that right.",
		"station":"Daichi: You can almost hear the train in this one.",
		"cafe":"Hana: Wait, is that the table by the window? My favorite!",
		"park":"Mika: Zoom in. I swear there was a cat there."
	}.get(entry.area,"Hana: I want to try those colors in my sketchbook.")
	d.shared.push_front({"file":file,"reply":reply,"day":Clock.day_index()})
	return true
