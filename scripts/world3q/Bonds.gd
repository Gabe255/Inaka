extends RefCounted
## Friendships with the five neighbours. Points only ever go up: taking a break from the game
## never costs friendship (MASTER_PROMPT §10, no penalties for breaks). One chat and one gift
## count per person per day. Each new level unlocks one personal conversation.

const PEOPLE := ["fumi", "daichi", "hana", "mika", "ren"]
const LEVELS := [
	{"name": "Stranger", "at": 0},
	{"name": "Neighbour", "at": 30},
	{"name": "Friend", "at": 90},
	{"name": "Good friend", "at": 170},
	{"name": "Close friend", "at": 270},
]
const TALK_POINTS := 8
const GIFT_POINTS := {"loved": 30, "liked": 15, "neutral": 6, "disliked": 2}

const LIKES := {
	"fumi": {"loved": ["sweet_pea", "tomato", "mint_tea"], "liked": ["milk_bread", "tea", "cafe_tea", "sakura"], "disliked": ["soda", "coffee"]},
	"daichi": {"loved": ["melon_bread", "gyoza", "crackers"], "liked": ["ramen", "miso_ramen", "soda", "onigiri"], "disliked": ["mint_tea", "sweet_pea"]},
	"hana": {"loved": ["latte", "cake", "sakura"], "liked": ["drip", "sweet_pea", "butter_roll"], "disliked": ["gyoza", "corn_soup"]},
	"mika": {"loved": ["coffee", "onigiri", "corn_soup"], "liked": ["milk_tea", "crackers", "melon_bread"], "disliked": ["cake"]},
	"ren": {"loved": ["miso_ramen", "milk_tea", "tomato"], "liked": ["tea", "drip", "mint"], "disliked": ["latte"]},
}

const REACTIONS := {
	"fumi": {"loved": "Oh, for me? You remembered. I'll find the good vase.", "liked": "How thoughtful, dear. Thank you.", "neutral": "Thank you, dear. Come in for tea some time.", "disliked": "Ah… the grandchildren will love this. Thank you."},
	"daichi": {"loved": "No way. You actually know me. This is going straight in my mouth.", "liked": "Nice! I'm not sharing it.", "neutral": "Oh, cool. Thanks.", "disliked": "Huh. I'll… give it to my mum. She'll get it."},
	"hana": {"loved": "Wait, this is perfect. I'm drawing it before I eat it.", "liked": "Thank you! That's really sweet.", "neutral": "Oh, thanks. That's kind.", "disliked": "Thanks… I'll find a good home for it."},
	"mika": {"loved": "You get the night shift. Thanks. Seriously.", "liked": "Oh, nice. That'll get me to 4 AM.", "neutral": "Thanks. Appreciated.", "disliked": "Thanks. The cat might want it."},
	"ren": {"loved": "This is my favourite. How did you know?", "liked": "Thanks. Dad'll be jealous.", "neutral": "Oh, thanks. Cool of you.", "disliked": "Thanks. I'll… keep it for later."},
}

## One personal conversation per level reached (index = level). Level 0 has none.
const LEVEL_TALKS := {
	"fumi": ["", "Fumi: You know, my husband built that bench by the mailboxes. Crooked leg and all. I sit there every morning.",
		"Fumi: I used to run the sweet shop where Dan-Bini is now. Children paid me in bottle caps. I still have a jar of them.",
		"Fumi: When I first came to Sakura Heights, I didn't know a soul. Then someone left tomatoes on my step. I've been leaving them ever since.",
		"Fumi: I'm glad it was you who took 102, dear. The building feels lived in again."],
	"daichi": ["", "Daichi: Honestly? I was nervous you'd moved here and gotten all grown-up. You haven't. Good.",
		"Daichi: I failed my first job interview because I talked about arcade high scores for ten minutes. I still think it was a strong answer.",
		"Daichi: Remember when you moved away in third year? I kept your seat empty for a month. Teacher made me stop.",
		"Daichi: Whatever happens with work and stuff, we keep Friday games. Deal? Deal."],
	"hana": ["", "Hana: I'm trying to draw every building in the neighbourhood before they change. Yours was the first.",
		"Hana: I applied to art school twice. Didn't get in. I draw here instead. Honestly, I think I like it more.",
		"Hana: Can I draw you sometime? Just walking. People look most like themselves when they're not posing.",
		"Hana: I made you something. It's the street from your window, in every season. Don't look at it until you're home."],
	"mika": ["", "Mika: Night shifts aren't lonely, really. The same eight people come in every night. You're number nine now.",
		"Mika: I'm studying for my nursing exam between deliveries. The cat sits on the textbook. Every time.",
		"Mika: I like the hour before sunrise. The whole street is blue and nobody wants anything from you.",
		"Mika: If you ever can't sleep, come by. I'll put the kettle on behind the counter. Don't tell the manager."],
	"ren": ["", "Ren: I play the old songs Dad likes when the shop's quiet. He pretends not to listen.",
		"Ren: I wrote a song about the crossing near the station. It's mostly bells. It's better than it sounds.",
		"Ren: Dad wants me to take over the shop. I want to play music. Maybe I can do both. Maybe noodles have a rhythm.",
		"Ren: I'm playing a little set at the park next Saturday night. You don't have to come. …You should come."],
}

static func _data(flags: Dictionary, id: String) -> Dictionary:
	if not flags.has("bonds") or not flags.bonds is Dictionary: flags["bonds"] = {}
	if not flags.bonds.has(id): flags.bonds[id] = {"pts": 0, "talk_day": -1, "gift_day": -1, "told": 0}
	return flags.bonds[id]

static func points(flags: Dictionary, id: String) -> int:
	return int(_data(flags, id).pts)

static func level(flags: Dictionary, id: String) -> int:
	var p := points(flags, id)
	var lv := 0
	for i in LEVELS.size():
		if p >= int(LEVELS[i].at): lv = i
	return lv

static func level_name(flags: Dictionary, id: String) -> String:
	return LEVELS[level(flags, id)].name

## 0..1 progress toward the next level (1.0 at the top level).
static func progress(flags: Dictionary, id: String) -> float:
	var lv := level(flags, id)
	if lv >= LEVELS.size() - 1: return 1.0
	var a: int = LEVELS[lv].at
	var b: int = LEVELS[lv + 1].at
	return clampf(float(points(flags, id) - a) / float(b - a), 0.0, 1.0)

static func _add(flags: Dictionary, id: String, n: int) -> int:
	var before := level(flags, id)
	_data(flags, id).pts = points(flags, id) + n
	return level(flags, id) - before

## Called when the player chats. Returns extra dialogue lines (level-up talk), possibly empty.
static func talk(flags: Dictionary, id: String, day: int) -> Array:
	if id not in PEOPLE: return []
	var d := _data(flags, id)
	var out := []
	if int(d.talk_day) != day:
		d.talk_day = day
		if _add(flags, id, TALK_POINTS) > 0: out.append(level_up_line(flags, id))
	out.append_array(pending_talk(flags, id))
	return out

## Personal conversations unlocked but not yet heard, one at a time.
static func pending_talk(flags: Dictionary, id: String) -> Array:
	var d := _data(flags, id)
	var lv := level(flags, id)
	if int(d.told) < lv:
		d.told = int(d.told) + 1
		return [LEVEL_TALKS[id][int(d.told)]]
	return []

static func taste(id: String, item: String) -> String:
	var likes: Dictionary = LIKES.get(id, {})
	for kind in ["loved", "liked", "disliked"]:
		if item in likes.get(kind, []): return kind
	return "neutral"

static func can_gift(flags: Dictionary, id: String, day: int) -> bool:
	return id in PEOPLE and int(_data(flags, id).gift_day) != day

## Gives one item (caller removes it from the bag). Returns {line, kind, level_up}.
static func gift(flags: Dictionary, id: String, item: String, day: int) -> Dictionary:
	if not can_gift(flags, id, day): return {}
	var kind := taste(id, item)
	_data(flags, id).gift_day = day
	var known: Dictionary = _data(flags, id).get("known", {})
	known[item] = kind
	_data(flags, id)["known"] = known
	var up := _add(flags, id, int(GIFT_POINTS[kind]))
	var lines := ["%s: %s" % [id.capitalize(), REACTIONS[id][kind]]]
	if up > 0: lines.append(level_up_line(flags, id))
	return {"lines": lines, "kind": kind, "level_up": up > 0}

static func level_up_line(flags: Dictionary, id: String) -> String:
	var name := "Grandma Fumi" if id == "fumi" else id.capitalize()
	return "♥  %s · %s" % [name, LEVELS[level(flags, id)].name]

## What the player has learned about someone's tastes, as "Loves: …" lines for the Friends app.
static func known_tastes(flags: Dictionary, id: String, names: Dictionary) -> String:
	var known: Dictionary = _data(flags, id).get("known", {})
	var parts := []
	for kind in ["loved", "liked", "disliked"]:
		var got := []
		for item in known:
			if known[item] == kind: got.append(names.get(item, item))
		if not got.is_empty(): parts.append("%s %s" % [{"loved": "Loves", "liked": "Likes", "disliked": "Not keen on"}[kind], ", ".join(got)])
	return "   ·   ".join(parts) if not parts.is_empty() else "Try a gift to learn what they like."

static func hearts(flags: Dictionary, id: String) -> String:
	var lv := level(flags, id)
	return "♥".repeat(lv) + "♡".repeat(LEVELS.size() - 1 - lv)
