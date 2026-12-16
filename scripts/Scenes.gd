class_name Scenes
## Where every place is, what's in it and how places connect.
## x positions are in the 1344 x 756 picture.

const DATA := {
	"station": {
		"title": "Minami Station", "ground": 700, "indoor": false,
		"left": "", "right": "home_street",
		"spots": [
			{"x": 115, "w": 70, "prompt": "Ticket gates", "lines": ["The trains downtown run all night.", "Not today, though. You just got here."]},
			{"x": 430, "w": 60, "prompt": "Vending machines", "do": "drink"},
			{"x": 600, "w": 60, "prompt": "Bench", "lines": ["You sit for a minute and listen to the crossing bells."]},
			{"x": 945, "w": 70, "prompt": "Station sign", "lines": ["MINAMI STATION. The end of the line. Your line, anyway."]},
		],
	},
	"home_street": {
		"title": "Sakura Heights", "ground": 682, "indoor": false,
		"left": "station", "right": "ramen_street",
		"spots": [
			{"x": 150, "w": 80, "prompt": "Vending machines", "do": "drink"},
			{"x": 500, "w": 45, "prompt": "Your door", "go": "room", "spawn": 150},
			{"x": 665, "w": 55, "prompt": "Cherry tree", "lines": ["Petals keep landing on your shoulders.", "The whole street smells like spring."],
				"seasons": {"Summer": ["Thick green leaves. The cicadas in it are LOUD.", "It throws a nice patch of shade over the sidewalk."],
					"Autumn": ["The leaves have gone orange and red.", "Fumi sweeps them up every morning and they come right back."],
					"Winter": ["Bare branches with a little snow on them.", "Hard to believe it'll be pink again in a few weeks."]}},
			{"x": 830, "w": 45, "prompt": "Path to the shrine", "go": "shrine", "spawn": 120},
			{"x": 1170, "w": 60, "prompt": "Dan-Bini corner store", "do": "store"},
		],
	},
	"ramen_street": {
		"title": "Ramen Street", "ground": 682, "indoor": false,
		"left": "home_street", "right": "neon_street",
		"spots": [
			{"x": 250, "w": 110, "prompt": "Ramen stall", "do": "ramen"},
			{"x": 660, "w": 45, "prompt": "Lane to the café", "go": "cafe", "spawn": 120},
			{"x": 1100, "w": 70, "prompt": "Bathhouse", "do": "bath"},
		],
	},
	"neon_street": {
		"title": "Neon Street", "ground": 682, "indoor": false,
		"left": "ramen_street", "right": "",
		"spots": [
			{"x": 290, "w": 110, "prompt": "Arcade", "lines": ["The claw machines are rigged. Everyone knows. Everyone plays anyway.", "(Arcade games coming soon.)"]},
			{"x": 430, "w": 40, "prompt": "Vending machine", "do": "drink"},
			{"x": 660, "w": 45, "prompt": "Back alley", "lines": ["A cat stares at you from a crate, then decides you're fine."]},
			{"x": 1100, "w": 110, "prompt": "Karaoke", "lines": ["Someone inside is going all in on a love song. Respect.", "(Karaoke night coming soon.)"]},
		],
	},
	"shrine": {
		"title": "Hilltop Shrine", "ground": 705, "indoor": false,
		"left": "home_street", "right": "", "left_spawn": 830,
		"spots": [
			{"x": 490, "w": 90, "prompt": "Shrine gate", "do": "pray"},
			{"x": 830, "w": 70, "prompt": "Water basin", "lines": ["You rinse your hands the way the sign shows. Cold. Nice."]},
			{"x": 1150, "w": 90, "prompt": "Shrine", "lines": ["A little wooden shrine. Old charms hang from the rope.", "From up here you can see the whole neighborhood."]},
		],
	},
	"cafe": {
		"title": "Café", "ground": 692, "indoor": true,
		"left": "ramen_street", "right": "", "left_spawn": 660,
		"spots": [
			{"x": 500, "w": 60, "prompt": "Pastry case", "lines": ["Strawberry shortcake, melon bread, something with matcha.", "Everything looks too cute to eat."]},
			{"x": 1150, "w": 110, "prompt": "Window seat", "lines": ["You sit by the window and watch the street for a while.", "This might be your new favorite seat."]},
		],
	},
	"room": {
		"title": "Your Room", "ground": 700, "indoor": true,
		"left": "home_street", "right": "", "left_spawn": 500,
		"spots": [
			{"x": 300, "w": 120, "prompt": "Bed", "do": "sleep"},
			{"x": 670, "w": 120, "prompt": "Window", "do": "window"},
			{"x": 1170, "w": 80, "prompt": "Desk", "lines": ["Your laptop. Fourteen unread messages from Daichi.", "\"yo did u make it\"  \"bro\"  \"BRO\"", "You send him a picture of the cherry tree."]},
		],
	},
}

const PICS := {"room": "room_sunset"}

## who is where, and when (hours, wrapping past midnight)
const PEOPLE := [
	{"id": "fumi", "scene": "home_street", "x": 590, "from": 0.0, "to": 24.0, "until_flag": "met_fumi", "face": -1},
	# after the introduction: sweeping the front step in the morning, running the bathhouse afternoon to late
	{"id": "fumi", "scene": "home_street", "x": 560, "from": 7.0, "to": 11.0, "after_flag": "met_fumi", "face": 1},
	{"id": "fumi", "scene": "ramen_street", "x": 1010, "from": 15.0, "to": 23.5, "after_flag": "met_fumi", "face": -1},
	{"id": "hana", "scene": "cafe", "x": 330, "from": 8.0, "to": 20.0, "face": 1},
	{"id": "ren", "scene": "ramen_street", "x": 380, "from": 17.0, "to": 25.0, "face": 1},
	{"id": "mika", "scene": "home_street", "x": 1265, "from": 21.0, "to": 28.0, "face": -1},
]

## A spot's lines for the current season ("seasons" overrides the default spring text).
static func spot_lines(t: Dictionary) -> Array:
	var by: Dictionary = t.get("seasons", {})
	return by.get(Game.season(), t.get("lines", ["..."]))


static func pic(id: String) -> String:
	return PICS.get(id, id)

static func people_in(id: String) -> Array:
	var out := []
	for p in PEOPLE:
		if p["scene"] != id:
			continue
		if p.has("until_flag") and Game.flags.get(p["until_flag"], false):
			continue
		if p.has("after_flag") and not Game.flags.get(p["after_flag"], false):
			continue
		var h := Game.hour
		if h < p["from"]:
			h += 24.0
		if h >= p["from"] and h < p["to"]:
			out.append(p)
	return out
