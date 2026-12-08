class_name Talk
## Everything people say. "Name: text" sets who is talking.

const NAMES := {"fumi": "Grandma Fumi", "hana": "Hana", "ren": "Ren", "mika": "Mika", "daichi": "Daichi"}

const FIRST := {
	"fumi": [
		"Grandma Fumi: Oh! You must be the new one for room 102.",
		"Grandma Fumi: I'm Fumi, the landlady. Everybody calls me Grandma Fumi, so you might as well too.",
		"Grandma Fumi: Here's your key. Don't lose it, I only made two and the other one is on my cat.",
		"Grandma Fumi: I run the bathhouse on Ramen Street. First soak is free for new faces.",
		"Grandma Fumi: Oh, and the café down the little lane by the ramen stall? Hana makes the best latte in the city.",
		"Grandma Fumi: If you're up late, Mika works nights at the corner store. Quiet girl. Sweet once she warms up.",
		"Grandma Fumi: And Ren from the ramen stall plays guitar on the roof some nights. Loudly.",
		"Grandma Fumi: Go on, get settled. Welcome to the neighborhood, dear.",
	],
	"hana": [
		"Hana: Welcome in! Oh, wait. You're new. You've got the 'where even am I' face.",
		"Hana: I'm Hana! I make the coffee here and I study art at the college around the corner.",
		"Hana: Sit by the window, it's the best seat. Trust me, I've drawn it like forty times.",
		"Hana: Come back tomorrow and I'll make you something that's not on the menu. Deal?",
	],
	"ren": [
		"Ren: ...Evening. Sit anywhere.",
		"Ren: You're the new one at Sakura Heights? Fumi told everybody. She tells everybody everything.",
		"Ren: First bowl's on the house. Don't make it weird.",
		"Ren: ...It's good, right? My grandpa's recipe. Don't tell him I said it's good. He'll get a big head.",
	],
	"mika": [
		"Mika: ...You're staring.",
		"Mika: I'm on break. Don't tell the manager. Actually, the manager at night is me.",
		"Mika: That cat? Not mine. She just likes me. Lots of things are like that.",
		"Mika: You're the new one. Room 102. Fumi told me. ...Night, new one.",
	],
}

const AGAIN := {
	"hana": [
		["Hana: You came back! Okay, sit, sit. I'm testing a sakura latte. You're the guinea pig.", "Hana: Well? Be honest. ...Okay, be nice AND honest."],
		["Hana: I drew the street from the window again. Look, that's you walking by. Tiny you!", "Hana: Don't laugh, you're just a blob right now. A cute blob."],
		["Hana: Sometimes I think about moving to a big studio downtown...", "Hana: But then who'd make your coffee? Exactly."],
	],
	"ren": [
		["Ren: The usual? ...You have a usual now. Congrats.", "Ren: Rain's coming tonight. Good ramen weather."],
		["Ren: I was up on the roof late last night. Writing a song. It's bad.", "Ren: ...Maybe I'll play it for you. When it's less bad."],
		["Ren: People come here tired. They leave a little less tired. That's the whole job.", "Ren: Kind of nice, right?"],
	],
	"mika": [
		["Mika: The night shift's quiet. I like quiet.", "Mika: ...You're not too loud. That's a compliment, by the way."],
		["Mika: I beat that whole game last night. The one in my pocket. Don't ask how long it took.", "Mika: ...Six hours. Don't tell anybody."],
		["Mika: The cat brought me a leaf today. Pretty sure that's a proposal.", "Mika: I said I'd think about it."],
	],
	"fumi": [
		["Grandma Fumi: Eat something warm and go to bed early, dear."],
	],
}

static func lines_for(id: String) -> Array:
	var key := "met_" + id
	if not Game.flags.get(key, false):
		Game.flags[key] = true
		Game.add_heart(id)
		return FIRST.get(id, ["..."])
	var tiers: Array = AGAIN.get(id, [["..."]])
	var h: int = Game.hearts.get(id, 0)
	var opts: Array = tiers.slice(0, clampi(h, 1, tiers.size()))
	var pick: Array = opts[randi() % opts.size()]
	var out := pick.duplicate()
	if Game.add_heart(id):
		out.append("(You and %s are getting closer.)" % NAMES.get(id, id))
	return out

const FORTUNES := [
	"GREAT LUCK. Something sweet is coming your way.",
	"GOOD LUCK. Talk to someone new today.",
	"SMALL LUCK. Bring an umbrella. Trust.",
	"GOOD LUCK. The person you're thinking about is thinking about you too.",
	"FUTURE LUCK. Be patient. Good things are slow.",
]
