extends RefCounted
const MENUS := {"friends":"Tomo · Friends", "phone":"INAKA Phone","messages":"Mochi","weather":"Sora · Forecast","journal":"Nikki · Daily journal","photos":"Hibi · Photo memories","music":"Oto · Music","feed":"Chirpy · Local feed","activity":"A little activity"}
static func entries(flags: Dictionary, key: String) -> Array:
	var value = flags.get(key, [])
	return value if value is Array else []
static func journal(flags: Dictionary, day: int, area: String) -> void:
	var list := entries(flags, "daily_journal")
	if not list.is_empty() and list[-1].day == day and list[-1].area == area: return
	list.append({"day":day,"area":area})
	flags["daily_journal"] = list
static func photo(flags: Dictionary, area: String, day: int, weather: String) -> bool:
	var list := entries(flags, "photo_memories")
	for entry in list:
		if entry.area == area and entry.day == day: return false
	list.append({"area":area,"day":day,"weather":weather})
	flags["photo_memories"] = list
	return true
static func messages(day: int, rain: bool) -> Array:
	return ["Hana: Rain makes every window look like a painting." if rain else "Hana: Anyone up for coffee later?", ["Daichi: I lost to a vending machine.","Daichi: I am officially unbeatable at arcade games. Do not fact-check.","Daichi: Who put my snack in the fridge? I did. Mystery solved."][day % 3], "Mika: Please do not send 47 messages before breakfast.", "Ren: There is a new ramen recipe on the menu.", "Fumi: Take the scenic route sometimes."]
static func feed(day: int, season: String) -> Array:
	return ["Hana · Sketchbook update: a little " + season.to_lower() + " color.", ["Daichi · Unverified arcade champion.","Daichi · Today's weather: snack weather."][day % 2], "Mika · The neighborhood cat has claimed another bench.", "Ren · A melody for the evening train.", "Fumi · Found an old photograph of Sakura Heights."]
static func resident_here(id: String, area: String, hour: float) -> bool:
	if id == "mika": return area == "danbini" and (hour >= 21 or hour < 4)
	if id == "ren": return (area == "ramen_inside" and hour >= 11 and hour < 22) or (area == "park" and (hour < 11 or hour >= 22))
	return true
static func hobby(flags: Dictionary, id: String, day: int) -> String:
	var state: Dictionary = flags.get("hobby_days", {})
	var count: Dictionary = flags.get("hobby_count", {})
	if int(state.get(id, -1)) != day:
		state[id] = day
		count[id] = int(count.get(id, 0)) + 1
		flags["hobby_days"] = state
		flags["hobby_count"] = count
	return {"plant":"You water the plant and straighten a little leaf.","picnic":"A quiet picnic under the trees. Nothing else needs doing.","cat":"The cat blinks slowly and settles beside you.","shell":"A small shell joins your seaside collection.","wish":"You make a quiet wish for the days ahead.","fortune":"The note reminds you that small steps count.","history":"You read about the first railway through the neighborhood.","reading":"A few pages of a quiet story.","art":"You find inspiration in an old watercolor."}.get(id,"A quiet moment.")
static func record_activity(flags: Dictionary, id: String, score: int) -> void:
	var stats: Dictionary = flags.get("activity_best", {})
	stats[id] = maxi(int(stats.get(id, 0)), score)
	flags["activity_best"] = stats
static func question(id: String, round_no: int, day: int) -> Dictionary:
	var sets := {
		"work_cafe":[["Coffee, please.","Coffee","Tea","Cake"],["One slice of cake.","Cake","Coffee","Bread"],["Barley tea, thanks.","Tea","Cake","Coffee"]],
		"work_store":[["Put the rice crackers with snacks.","Snacks","Drinks","Books"],["Restock canned coffee.","Drinks","Books","Snacks"],["Put the guidebook away.","Books","Snacks","Drinks"]],
		"work_ramen":[["Order: miso ramen.","Miso","Shoyu","Gyoza"],["Order: gyoza.","Gyoza","Miso","Shoyu"],["Order: shoyu ramen.","Shoyu","Gyoza","Miso"]],
		"cook":[["First, wash the rice.","Wash rice","Serve","Turn off stove"],["Rice is ready to cook.","Cook rice","Serve","Wash rice"],["Rice is cooked. Finish up.","Serve","Wash rice","Cook rice"]],
		"fish":[["The float bobs gently. Wait for a clear dip.","Wait","Reel","Pack up"],["The float dips below the water.","Reel","Wait","Pack up"],["The line is ashore. End the cast.","Pack up","Wait","Reel"]],
		"arcade":[["Signal Steps: match the signal ▲.","▲","●","■"],["Signal Steps: match the signal ●.","●","■","▲"],["Signal Steps: match the signal ■.","■","▲","●"]],
		"music":[["Practice the note DO.","DO","RE","MI"],["Practice the note MI.","MI","DO","RE"],["Practice the note RE.","RE","MI","DO"]],
	}
	var pool: Array = sets.get(id, sets.arcade)
	var q: Array = pool[round_no % pool.size()]
	var choices: Array = [q[1],q[2],q[3]]
	for i in range((day + round_no) % 3): choices.append(choices.pop_front())
	return {"prompt":q[0],"answer":q[1],"options":choices}
