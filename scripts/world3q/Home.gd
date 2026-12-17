extends RefCounted
const Commerce = preload("res://scripts/world3q/Commerce.gd")
# Fixed placement anchors keep the door, furniture collisions and walking path unobstructed.
const SLOTS := {"rug":Vector2(232,330),"shelf":Vector2(312,82)}
const ITEMS := {
	"rug_default":{"label":"Original rug","slot":"rug","art":"rug","price":0,"scale":1.0,"tint":"#ffffff"},
	"rug_rose":{"label":"Rose rug","slot":"rug","art":"rug","price":450,"scale":1.0,"tint":"#e9a8b8"},
	"rug_moss":{"label":"Moss rug","slot":"rug","art":"rug","price":450,"scale":1.0,"tint":"#a6c6a1"},
	"rug_blue":{"label":"Midnight rug","slot":"rug","art":"rug","price":500,"scale":1.0,"tint":"#95a4d8"},
	"shelf_plant":{"label":"Little shelf plant","slot":"shelf","art":"plant","price":300,"scale":0.42,"tint":"#ffffff"},
	"shelf_rose":{"label":"Rose pot plant","slot":"shelf","art":"plant","price":350,"scale":0.42,"tint":"#f0b4b8"},
}
static func owned(flags: Dictionary) -> Array:
	var value = flags.get("home_owned", ["rug_default"])
	return value if value is Array else ["rug_default"]
static func owns(flags: Dictionary,id: String) -> bool:
	return id == "rug_default" or id in owned(flags)
static func equipped(flags: Dictionary, slot: String) -> String:
	var state: Dictionary = flags.get("home_equipped", {})
	var id: String = state.get(slot,"rug_default" if slot == "rug" else "")
	return id if ITEMS.has(id) and ITEMS[id].slot == slot and owns(flags,id) else ""
static func buy(flags: Dictionary,id: String) -> String:
	if not ITEMS.has(id): return "Unknown item."
	if owns(flags,id): return "Already owned."
	var price: int = ITEMS[id].price
	if Commerce.wallet(flags) < price: return "Not enough yen."
	var next := owned(flags).duplicate()
	next.append(id)
	flags["home_owned"] = next
	flags["wallet_yen"] = Commerce.wallet(flags) - price
	return "Bought " + ITEMS[id].label + "."
static func equip(flags: Dictionary,id: String) -> bool:
	if not ITEMS.has(id) or not owns(flags,id): return false
	var next: Dictionary = flags.get("home_equipped", {}).duplicate(true)
	next[ITEMS[id].slot] = id
	flags["home_equipped"] = next
	return true
static func clear_slot(flags: Dictionary,slot: String) -> void:
	if not SLOTS.has(slot): return
	var next: Dictionary = flags.get("home_equipped", {}).duplicate(true)
	next.erase(slot)
	flags["home_equipped"] = next
