extends RefCounted
## All prices use fictional in-game yen. State is stored in existing versioned story flags.
const STARTING_YEN := 2500
const STACK_LIMIT := 99
const ITEMS := {
	"mint":{"name":"Fresh mint","price":0},
	"tomato":{"name":"Garden tomato","price":0},
	"sweet_pea":{"name":"Sweet pea bouquet","price":0},
	"latte":{"name":"Iced latte","price":0},
	"mint_tea":{"name":"Mint tea","price":0},
	"milk_bread":{"name":"Milk bread","price":190},
	"butter_roll":{"name":"Butter roll","price":150},
	"ramen": {"name":"Shoyu ramen","price":650},
	"miso_ramen": {"name":"Miso ramen","price":700},
	"gyoza": {"name":"Gyoza","price":320},
	"coffee": {"name": "Canned coffee", "price": 120},
	"tea": {"name": "Barley tea", "price": 120},
	"soda": {"name": "Peach soda", "price": 140},
	"milk_tea": {"name": "Hot milk tea", "price": 150},
	"corn_soup": {"name": "Corn soup", "price": 150},
	"crackers": {"name": "Rice crackers", "price": 130},
	"melon_bread": {"name": "Melon bread", "price": 180},
	"onigiri": {"name": "Onigiri", "price": 160},
	"drip": {"name": "Drip coffee", "price": 280},
	"cafe_tea": {"name": "Café tea", "price": 250},
	"cake": {"name": "Slice of cake", "price": 350},
	"sakura": {"name": "Sakura pastry", "price": 240},
}
static func title(mode: String) -> String:
	return {"gift":"Give a gift", "bakery":"Shopping Lane Bakery", "ramen":"Ren’s ramen", "bag": "My bag", "cafe": "Café Komorebi", "store": "Dan-Bini", "snacks": "Snack shelf", "drinks": "Drink shelf", "vending": "Vending machine"}.get(mode, "Shop")

static func stock(mode: String, season: String, hour: float) -> Array:
	match mode:
		"bakery": return ["milk_bread","butter_roll","sakura"] if season == "Spring" else ["milk_bread","butter_roll"]
		"ramen": return ["ramen", "miso_ramen", "gyoza"]
		"cafe": return ["drip", "cafe_tea", "melon_bread", "cake", "sakura"] if season == "Spring" else ["drip", "cafe_tea", "melon_bread", "cake"]
		"vending": return ["coffee", "corn_soup", "milk_tea"] if season == "Winter" or hour < 9.0 else ["coffee", "tea", "soda"]
		"snacks": return ["crackers", "melon_bread", "onigiri"]
		"drinks": return ["coffee", "tea", "soda"]
		"store": return ["crackers", "melon_bread", "onigiri", "coffee", "tea", "soda"]
	return []

static func wallet(flags: Dictionary) -> int:
	var value = flags.get("wallet_yen", STARTING_YEN)
	return clampi(int(value), 0, 999999999) if value is int or value is float else STARTING_YEN

static func inventory(flags: Dictionary) -> Dictionary:
	var data = flags.get("inventory_items", {})
	return data if data is Dictionary else {}

static func count(flags: Dictionary, id: String) -> int:
	var value = inventory(flags).get(id, 0)
	return clampi(int(value), 0, STACK_LIMIT) if value is int or value is float else 0

static func owned(flags: Dictionary) -> Array:
	var ids: Array = []
	for id in ITEMS:
		if count(flags, id) > 0: ids.append(id)
	return ids

static func can_buy(flags: Dictionary, id: String) -> bool:
	return ITEMS.has(id) and wallet(flags) >= int(ITEMS[id].price) and count(flags, id) < STACK_LIMIT

static func buy(flags: Dictionary, id: String) -> String:
	if not ITEMS.has(id): return "Unknown item."
	if not can_buy(flags, id): return "Not enough yen or your item stack is full."
	var next := inventory(flags).duplicate(true)
	next[id] = count(flags, id) + 1
	flags["inventory_items"] = next
	flags["wallet_yen"] = wallet(flags) - int(ITEMS[id].price)
	return "Bought %s." % ITEMS[id].name

static func consume(flags: Dictionary, id: String) -> String:
	if not ITEMS.has(id) or count(flags, id) == 0: return "You do not have that item."
	var next := inventory(flags).duplicate(true)
	var remaining := count(flags, id) - 1
	if remaining == 0: next.erase(id)
	else: next[id] = remaining
	flags["inventory_items"] = next
	if id=="sweet_pea":
		flags["sill_bouquet"] = true
		return "Set the flowers on the windowsill in Room 102."
	return "Enjoyed %s. Take your time." % ITEMS[id].name
