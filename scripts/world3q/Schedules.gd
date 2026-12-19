extends RefCounted
## Daily routines for the main cast. Each person keeps their own week: classes, shifts,
## errands, the café, the court, home. World3Q asks where someone is right now; people who
## change place while you're there walk out through the door instead of vanishing.
## Rows: [from_hour, to_hour, area, position, facing, what they're doing, patrol (optional)]
## Hours wrap past midnight when from > to. "home" means out of sight.

const CAST := ["fumi", "daichi", "hana", "mika", "ren"]
const NAMES := {"fumi": "Grandma Fumi", "daichi": "Daichi", "hana": "Hana", "mika": "Mika", "ren": "Ren"}

## Where people leave and arrive in each area (never where anyone stands).
const EXITS := {
	"campus": Vector2(512, 310), "lecture": Vector2(336, 440),
	"street": Vector2(2980, 432), "cafe": Vector2(336, 440), "danbini": Vector2(336, 440),
	"ramen_inside": Vector2(336, 440), "arcade_inside": Vector2(336, 440), "library": Vector2(336, 440),
	"park": Vector2(760, 840), "community": Vector2(100, 650), "river": Vector2(760, 90),
}

## On the street each person heads for their own door.
const STREET_DOORS := {"fumi": Vector2(620, 345), "daichi": Vector2(1524, 200), "hana": Vector2(1289, 256)}

static func exit_for(id: String, area: String) -> Vector2:
	if area == "street" and STREET_DOORS.has(id): return STREET_DOORS[id]
	return EXITS.get(area, Vector2.ZERO)

const WEEK := {
	"fumi": [
		[6, 8, "street", Vector2(690, 362), "down", "watering the garden", [Vector2(690, 362), Vector2(760, 380)]],
		[8, 11, "street", Vector2(715, 365), "down", "sweeping the steps", [Vector2(780, 392), Vector2(690, 362)]],
		[11, 12, "danbini", Vector2(270, 395), "up", "buying tofu and an argument with the price"],
		[12, 17, "street", Vector2(715, 365), "down", "on the porch", [Vector2(780, 392), Vector2(690, 362)]],
		[17, 18.5, "cafe", Vector2(145, 323), "down", "in her window seat"],
		[18.5, 6, "home", Vector2.ZERO, "down", "home"],
	],
	"daichi": [
		[6, 8, "street", Vector2(1370, 269), "down", "stretching before a run", [Vector2(1430, 265), Vector2(1370, 269)]],
		[8, 15, "lecture", Vector2(254, 195), "right", "classes"],
		[15, 18, "community", Vector2(1180, 610), "left", "dribbling drills by the noticeboard", [Vector2(1180, 610), Vector2(1060, 620)]],
		[18, 21, "street", Vector2(1370, 269), "down", "fixing his bike chain", [Vector2(1430, 265), Vector2(1370, 269)]],
		[21, 6, "home", Vector2.ZERO, "down", "home"],
	],
	"daichi_weekend": [
		[7, 12, "park", Vector2(600, 600), "right", "running laps", [Vector2(600, 600), Vector2(1100, 640), Vector2(900, 720)]],
		[12, 17, "community", Vector2(1060, 620), "left", "bouncing a ball against the library wall", [Vector2(1180, 610), Vector2(1060, 620)]],
		[17, 22, "street", Vector2(1370, 269), "down", "on his stoop", [Vector2(1430, 265), Vector2(1370, 269)]],
		[22, 7, "home", Vector2.ZERO, "down", "home"],
	],
	"hana": [
		[8, 10, "campus", Vector2(626, 407), "left", "sketching before class"],
		[10, 18, "cafe", Vector2(569, 102), "down", "on shift at Komorebi"],
		[18, 20, "street", Vector2(1000, 930), "left", "sketching the cherry tree"],
		[20, 8, "home", Vector2.ZERO, "down", "home"],
	],
	"hana_weekend": [
		[11, 16, "park", Vector2(520, 700), "up", "sketching on the picnic lawn"],
		[16, 19, "cafe", Vector2(569, 102), "down", "covering the late shift"],
		[19, 11, "home", Vector2.ZERO, "down", "home"],
	],
	"mika": [
		[13, 17, "library", Vector2(470, 210), "up", "editing at the art-books table"],
		[17, 21, "home", Vector2.ZERO, "down", "home"],
		[21, 4, "danbini", Vector2(512, 102), "down", "night shift"],
		[4, 13, "home", Vector2.ZERO, "down", "asleep"],
	],
	"ren": [
		[9, 11, "park", Vector2(870, 650), "left", "writing lyrics on the bench"],
		[11, 22, "ramen_inside", Vector2(510, 178), "down", "working the counter"],
		[22, 2, "park", Vector2(870, 650), "left", "playing guitar for nobody"],
		[2, 9, "home", Vector2.ZERO, "down", "asleep"],
	],
}

## Rain changes plans.
const RAIN := {
	"fumi": [[6, 18.5, "street", Vector2(715, 365), "down", "watching the rain from the porch"], [18.5, 6, "home", Vector2.ZERO, "down", "home"]],
	"daichi": [[15, 19, "arcade_inside", Vector2(135, 200), "up", "losing at Signal Steps"]],
	"hana": [[18, 21, "cafe", Vector2(330, 323), "down", "drawing the window, staying dry"]],
}

static func weekend(day: int) -> bool:
	return day % 7 >= 5

static func _in(h: float, a: float, b: float) -> bool:
	return (h >= a and h < b) if a <= b else (h >= a or h < b)

## The row for this person right now, or {} when they are out of sight.
static func now(id: String, day: int, hour: float, raining: bool, flags: Dictionary) -> Dictionary:
	if id == "fumi" and flags.get("fumi_passed", false): return {}
	# Story set-up: Fumi waits on the street until she has welcomed you.
	if id == "fumi" and flags.get("intro_pending", false):
		return {"area": "street", "pos": Vector2(715, 365), "face": "down", "doing": "waiting for you", "patrol": [Vector2(780, 392), Vector2(690, 362)]}
	if id == "mika" and not weekend(day) and _in(hour, 12, 13):
		return _row([12, 13, "campus", Vector2(440, 385), "down", "waiting for the lecture hall to open"])
	if raining and RAIN.has(id):
		for r in RAIN[id]:
			if _in(hour, r[0], r[1]): return _row(r)
	var key: String = id + "_weekend" if weekend(day) and WEEK.has(id + "_weekend") else id
	if id == "ren" and day % 7 == 1 and _in(hour, 11, 22):   # ramen shop closed on Tuesdays
		return _row([11, 22, "park", Vector2(870, 650), "left", "day off, still at the bench"])
	for r in WEEK.get(key, []):
		if _in(hour, r[0], r[1]): return _row(r)
	return {}

static func _row(r: Array) -> Dictionary:
	if r[2] == "home": return {}
	var d := {"area": r[2], "pos": r[3], "face": r[4], "doing": r[5]}
	if r.size() > 6: d["patrol"] = r[6]
	return d

## Everyone who should be in `area` now: {id: row}.
static func present(area: String, day: int, hour: float, raining: bool, flags: Dictionary) -> Dictionary:
	var out := {}
	for id in CAST:
		var r := now(id, day, hour, raining, flags)
		if not r.is_empty() and r.area == area: out[id] = r
	return out

## Where someone is, in words, for the phone and for neighbours' small talk.
static func whereabouts(id: String, day: int, hour: float, raining: bool, flags: Dictionary) -> String:
	var r := now(id, day, hour, raining, flags)
	if r.is_empty(): return "not around right now"
	return str(r.doing)
