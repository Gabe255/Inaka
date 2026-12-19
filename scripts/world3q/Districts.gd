extends RefCounted
const NAMES := {"campus":"University Courtyard","lecture":"Lecture Hall B","street":"Sakura Heights","room102":"Room 102","cafe":"Café Komorebi","danbini":"Dan-Bini","park":"Hoshino Park","station":"Minami Station","ramen":"Ramen Street","neon":"Neon District","river":"River Walk","coast":"Seaside Town","country":"Hoshino Countryside","shopping":"Shopping Lane","community":"Community District","shrine":"Hilltop Shrine","ramen_inside":"Ren’s Ramen","arcade_inside":"Neon Arcade","furniture":"Mori Home Goods","library":"Hoshino Library"}
const JOBS := {
	"work_cafe":{"label":"Prepare a drink","minutes":60,"pay":420,"opens":8,"closes":20},
	"work_store":{"label":"Restock shelves","minutes":60,"pay":380,"opens":0,"closes":24},
	"work_ramen":{"label":"Help prepare orders","minutes":60,"pay":450,"opens":11,"closes":22},
}
static func title(id: String) -> String:
	return NAMES.get(id, id)
static func visit(flags: Dictionary, id: String) -> void:
	var visited: Array = flags.get("districts_visited", [])
	if id not in visited:
		visited.append(id)
		flags["districts_visited"] = visited
static func routes(area: String, mode: String) -> Array:
	if mode == "train":
		match area:
			"station": return [{"to":"coast","fare":220,"minutes":30},{"to":"country","fare":180,"minutes":25}]
			"coast": return [{"to":"station","fare":220,"minutes":30}]
			"country": return [{"to":"station","fare":180,"minutes":25}]
	if mode == "bus":
		match area:
			"station": return [{"to":"park","fare":100,"minutes":10}]
			"park": return [{"to":"station","fare":100,"minutes":10}]
	return []
# Remote destinations have no walking route home. Never trap a player who spent their last yen.
static func effective_fare(flags: Dictionary, area: String, route: Dictionary) -> int:
	var fare: int = route.get("fare", -1)
	var commerce = preload("res://scripts/world3q/Commerce.gd")
	if area in ["coast", "country"] and route.get("to", "") == "station" and fare > commerce.wallet(flags): return 0
	return fare
static func pay_fare(flags: Dictionary, route: Dictionary, area := "") -> bool:
	var fare := effective_fare(flags, area, route)
	var commerce = preload("res://scripts/world3q/Commerce.gd")
	if fare < 0 or commerce.wallet(flags) < fare: return false
	flags["wallet_yen"] = commerce.wallet(flags) - fare
	return true
static func can_work(flags: Dictionary, id: String, day: int, hour: float) -> bool:
	if not JOBS.has(id): return false
	var job: Dictionary = JOBS[id]
	var shifts: Dictionary = flags.get("job_last_day", {})
	return hour >= job.opens and hour + float(job.minutes) / 60.0 <= job.closes and int(shifts.get(id, -1)) != day
static func complete_work(flags: Dictionary, id: String, day: int) -> void:
	var shifts: Dictionary = flags.get("job_last_day", {})
	if not JOBS.has(id) or int(shifts.get(id, -1)) == day: return
	var commerce = preload("res://scripts/world3q/Commerce.gd")
	flags["wallet_yen"] = commerce.wallet(flags) + int(JOBS[id].pay)
	shifts[id] = day
	flags["job_last_day"] = shifts
static func remember(flags: Dictionary, id: String) -> void:
	var memories: Array = flags.get("hidden_memories", [])
	if id not in memories:
		memories.append(id)
		flags["hidden_memories"] = memories
static func memory_name(id: String) -> String:
	return {"postcard_bike":"Postcard · Three twigs","postcard_bench":"Postcard · An empty seat","night_music":"A song after midnight","sunset":"The sunset over Hoshino Park","rainwater":"Rain on the waterfront","letter":"A letter from the old neighborhood","arcade":"The Signal Steps arcade cabinet","ticket_coast":"A ticket to Seaside Town","ticket_country":"A ticket to the countryside","ticket_station":"A ticket home","ticket_park":"A bus ticket to Hoshino Park"}.get(id,id)
static func moment(id: String, hour: float, season: String, wet: bool) -> Dictionary:
	match id:
		"overlook":
			if hour >= 16.5 and hour < 19.0 and not wet:
				return {"memory":"sunset","lines":["The rooftops turn gold. For a little while, everything feels still."]}
			return {"lines":["Rooftops, laundry, and distant trains."]}
		"water":
			if wet: return {"memory":"rainwater","lines":["Tiny circles spread across the water. You stay a little longer."]}
			return {"lines":["The water reflects the sky."]}
		"letter": return {"memory":"letter","lines":["A faded letter: 'When the blossoms return, remember to come home.'"]}
		"arcade": return {"memory":"arcade","lines":["An old cabinet reads SIGNAL STEPS. Next to it, a fictional ECLIPSE handheld sits in the window."]}
	return {"lines":["A quiet moment."]}
