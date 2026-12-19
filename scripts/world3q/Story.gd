extends RefCounted
## Season 1 — Finding Home. Twelve connected episodes built from ordinary moments that pay
## off later (the sticking key, the loud kettle, three hummed notes, the fourth blue, the
## second firework, "eat vegetables"). Beats unlock by place, time and days passed, so the
## story arrives through everyday life instead of a checklist. Fumi's passing in Episode 11
## is canonical: no choice, gift or score changes it.

const GROUP := "Heights + strays"
const MAX_PER_DAY := 2

## gap = in-game days after the previous episode ends. optional beats never block progress.
const EPISODES := [
	{"n": 1, "title": "A New Beginning", "gap": 0, "beats": ["ep1_text", "ep1_hana", "ep1_mika", "ep1_ren"]},
	{"n": 2, "title": "Familiar Faces", "gap": 1, "beats": ["ep2_group", "ep2_library"], "optional": ["ep2_rain"]},
	{"n": 3, "title": "After Class", "gap": 1, "beats": ["ep3_invite", "ep3_arcade", "ep3_fumi"]},
	{"n": 4, "title": "More Than a Game", "gap": 2, "beats": ["ep4_msg", "ep4_court", "ep4_result"]},
	{"n": 5, "title": "Rainy Afternoon", "gap": 2, "beats": ["ep5_cafe"], "optional": ["ep5_mika"]},
	{"n": 6, "title": "Unfinished Dreams", "gap": 2, "beats": ["ep6_hana", "ep6_ren", "ep6_mika", "ep6_daichi"]},
	{"n": 7, "title": "Somewhere Beyond the City", "gap": 2, "beats": ["ep7_plan", "ep7_coast"]},
	{"n": 8, "title": "Things Left Unsaid", "gap": 2, "beats": ["ep8_argue", "ep8_fumi", "ep8_sorry"]},
	{"n": 9, "title": "Summer Nights", "gap": 2, "beats": ["ep9_plan", "ep9_fumi"]},
	{"n": 10, "title": "Beneath the Fireworks", "gap": 1, "beats": ["ep10_river"]},
	{"n": 11, "title": "The Empty Seat", "gap": 3, "beats": ["ep11_call", "ep11_street", "ep11_cafe", "ep11_letter"]},
	{"n": 12, "title": "Until Tomorrow", "gap": 2, "beats": ["ep12_ren", "ep12_river"]},
]

## area "*" = a phone moment that can reach you anywhere. after = must follow that beat.
const BEATS := {
	"ep1_text": {"area": "*", "hours": [18, 24]},
	"ep1_hana": {"area": "cafe", "hours": [10, 18]},
	"ep1_mika": {"area": "danbini", "hours": [21, 4]},
	"ep1_ren": {"area": "ramen_inside", "hours": [11, 22]},
	"ep2_group": {"area": "*", "hours": [12, 22]},
	"ep2_library": {"area": "library", "hours": [9, 18]},
	"ep2_rain": {"area": "street", "hours": [7, 21], "rain": true},
	"ep3_invite": {"area": "*", "hours": [14, 19]},
	"ep3_arcade": {"area": "arcade_inside", "hours": [17, 24], "after": "ep3_invite"},
	"ep3_fumi": {"area": "street", "hours": [8, 18]},
	"ep4_msg": {"area": "*", "hours": [7, 13]},
	"ep4_court": {"area": "community", "hours": [14, 20], "after": "ep4_msg"},
	"ep4_result": {"area": "*", "hours": [8, 22], "after": "ep4_court", "next_day": true},
	"ep5_cafe": {"area": "cafe", "hours": [10, 18]},
	"ep5_mika": {"area": "danbini", "hours": [21, 4], "rain": true},
	"ep6_hana": {"area": "*", "hours": [12, 22]},
	"ep6_ren": {"area": "park", "hours": [20, 3]},
	"ep6_mika": {"area": "danbini", "hours": [21, 4]},
	"ep6_daichi": {"area": "street", "hours": [17, 22]},
	"ep7_plan": {"area": "*", "hours": [9, 21]},
	"ep7_coast": {"area": "coast", "hours": [8, 19], "after": "ep7_plan"},
	"ep8_argue": {"area": "ramen_inside", "hours": [11, 22]},
	"ep8_fumi": {"area": "street", "hours": [8, 18]},
	"ep8_sorry": {"area": "*", "hours": [19, 24], "after": "ep8_argue"},
	"ep9_plan": {"area": "*", "hours": [9, 21]},
	"ep9_fumi": {"area": "street", "hours": [15, 21]},
	"ep10_river": {"area": "river", "hours": [18, 24]},
	"ep11_call": {"area": "*", "hours": [6, 12]},
	"ep11_street": {"area": "street", "hours": [7, 20], "after": "ep11_call", "next_day": true},
	"ep11_cafe": {"area": "cafe", "hours": [10, 18], "after": "ep11_call", "next_day": true},
	"ep11_letter": {"area": "room102", "hours": [16, 24], "after": "ep11_street", "also": "ep11_cafe"},
	"ep12_ren": {"area": "park", "hours": [19, 3]},
	"ep12_river": {"area": "river", "hours": [18, 24], "after": "ep12_ren"},
}

const LETTER := "To the tenant in 102,\n\nIf you're reading this, I've finally stopped complaining about the stairs. Don't let the council fix them now. It would be very rude timing.\n\nWhen you moved in, you walked like someone expecting to leave. You don't anymore. I don't know when that changed. I think the building knew before you did.\n\nSome practical things. Lift the handle when you turn the key. The kettle is loud because it's honest. Daichi will drown my garden. Show him how, kindly; he listens better than he pretends. Tell Hana the plum syrup needs one more day than she thinks. Tell Ren the rest of the tune is his now. I only ever knew the start. Kenji wrote it for me badly on purpose, so I'd hum it right. And tell Mika I liked the fourth blue too.\n\nDon't be sad for too long. Be sad properly, then go to the river next summer and watch the second one.\n\nYou were a good neighbour. That's the best thing I know how to call anyone.\n\n— Fumi\n\nP.S. Eat vegetables. Daichi promised me."

# ------------------------------------------------------------------------------------------ progress
static func done(flags: Dictionary, beat: String) -> bool:
	return beat in flags.get("story_done", [])

static func episode_done(flags: Dictionary, i: int) -> bool:
	for b in EPISODES[i].beats:
		if not done(flags, b): return false
	return true

## Index of the episode in progress (EPISODES.size() when the season is finished).
static func current(flags: Dictionary) -> int:
	for i in EPISODES.size():
		if not episode_done(flags, i): return i
	return EPISODES.size()

static func unlocked(flags: Dictionary, i: int, day: int) -> bool:
	if i == 0: return flags.get("room_seen", false) and not flags.get("intro_pending", false)
	var ends: Dictionary = flags.get("story_episode_day", {})
	return ends.has(str(i - 1)) and day >= int(ends[str(i - 1)]) + int(EPISODES[i].gap)

static func _in(h: float, a: float, b: float) -> bool:
	if b >= 24: return h >= a or h < b - 24
	return (h >= a and h < b) if a <= b else (h >= a or h < b)

## The beat that should play here and now, or "".
static func pick(flags: Dictionary, area: String, day: int, hour: float, raining: bool) -> String:
	var i := current(flags)
	if i >= EPISODES.size() or not unlocked(flags, i, day): return ""
	var today: Dictionary = flags.get("story_today", {})
	if int(today.get("day", -1)) == day and int(today.get("count", 0)) >= MAX_PER_DAY: return ""
	var ep: Dictionary = EPISODES[i]
	for b in ep.beats + ep.get("optional", []):
		if done(flags, b): continue
		var d: Dictionary = BEATS[b]
		if d.has("after") and not done(flags, d.after): continue
		if d.has("also") and not done(flags, d.also): continue
		if d.get("next_day", false) and int(flags.get("story_beat_day", {}).get(d.get("after", ""), day)) >= day: continue
		if d.area != "*" and d.area != area: continue
		if d.has("rain") and bool(d.rain) != raining: continue
		var hours: Array = d.hours
		if not _in(hour, float(hours[0]), float(hours[1])): continue
		return b
	return ""

static func mark(flags: Dictionary, beat: String, day: int) -> void:
	var list: Array = flags.get("story_done", [])
	if beat in list: return
	list.append(beat)
	flags["story_done"] = list
	var days: Dictionary = flags.get("story_beat_day", {})
	days[beat] = day
	flags["story_beat_day"] = days
	var today: Dictionary = flags.get("story_today", {})
	if int(today.get("day", -1)) != day: today = {"day": day, "count": 0}
	today["count"] = int(today.get("count", 0)) + 1
	flags["story_today"] = today
	for i in EPISODES.size():
		if beat in EPISODES[i].beats and episode_done(flags, i):
			var ends: Dictionary = flags.get("story_episode_day", {})
			if not ends.has(str(i)): ends[str(i)] = day
			flags["story_episode_day"] = ends

static func episode_of(beat: String) -> Dictionary:
	for ep in EPISODES:
		if beat in ep.beats or beat in ep.get("optional", []): return ep
	return {}

## Words for the phone's Story page.
static func progress_text(flags: Dictionary) -> String:
	var i := current(flags)
	if i >= EPISODES.size(): return "Season 1 · Finding Home — complete"
	return "Season 1 · Episode %d — %s" % [EPISODES[i].n, EPISODES[i].title]

# ------------------------------------------------------------------------------------------ helpers
static func _p(from: String, text: String, group := false) -> Dictionary:
	var v := {"from": from, "text": text}
	if group: v["thread"] = GROUP
	return {"phone": v}

static func _near(id: String, dx: float, dy: float, face := "down") -> Dictionary:
	return {"spawn": {"id": id, "near": [dx, dy], "face": face}}

static func _title(beat: String) -> Dictionary:
	var ep := episode_of(beat)
	return {"caption": "Episode %d · %s" % [ep.n, ep.title], "t": 2.0}

# ------------------------------------------------------------------------------------------ scenes
static func seq(beat: String) -> Array:
	var first: bool = beat == episode_of(beat).get("beats", [""])[0]
	var s: Array = []
	if first and BEATS[beat].area != "*": s.append(_title(beat))
	s.append_array(_body(beat))
	if first and BEATS[beat].area == "*": s.push_front(_title(beat))
	return s

static func _body(beat: String) -> Array:
	match beat:
		# ---------------------------------------------------------------- 1 · A New Beginning
		"ep1_text":
			return [{"sfx": "notify"}, _p("Daichi", "You alive? Fumi says your light was on till two. She notices everything btw. EVERYTHING."),
				{"wait": 0.6}, _p("Daichi", "Also she asked if you eat vegetables. I said yes. Don't make me a liar."),
				{"say": ["I put the phone face down. Then I pick it back up and type: “define vegetables.”"]}]
		"ep1_hana":
			return [_near("hana", 70, -40), {"focus": "hana", "t": 0.8}, {"say": [
				"Hana: Hi! Sorry, one sec—",
				"She finishes drawing something on a takeaway cup. A cat. Wearing headphones.",
				"Hana: You're the new one in 102, right? Fumi's been describing you to everyone. “Tall. Headphones. Looks lost but polite.”",
				"Hana: I was going to say the cat looks nothing like you. It sort of does now.",
				"Hana: First coffee's on the house. The second one you pay for, and you tell me if the cat was rude."]},
				{"react": {"who": "hana", "icon": "♪"}}, {"flag": {"met_hana": true}}]
		"ep1_mika":
			return [_near("mika", 60, -50), {"focus": "mika", "t": 0.8}, {"say": [
				"The receipt printer is printing a receipt that won't end. The clerk watches it like a weather report.",
				"Mika: It does this. I've stopped taking it personally.",
				"Mika: You can still pay. It'll just print you a scroll.",
				"The receipt reaches the floor.",
				"Mika: …Keep that. It's your history now.",
				"Mika: I'm Mika. Nights, mostly. If you come in after midnight, don't buy the egg sandwich. That's all the advice I have."]},
				{"flag": {"met_mika": true}}]
		"ep1_ren":
			return [_near("ren", 60, -50), {"focus": "ren", "t": 0.8}, {"say": [
				"Ren: Counter or table? Counter's faster. Table's where people go to have feelings about their noodles.",
				"Ren: You're Fumi's new tenant. She came in last night and ordered your dinner for you. She was sure you hadn't eaten.",
				"Ren: She was right, wasn't she.",
				"Ren: Shoyu. Trust me. I'll put an egg in. Don't tell my boss it was free.",
				"He hums while he works. Three notes, over and over, like he's trying to remember the rest."]},
				{"flag": {"met_ren": true, "heard_three_notes": true}}]
		# ---------------------------------------------------------------- 2 · Familiar Faces
		"ep2_group":
			return [{"sfx": "notify"}, _p("Hana", "Adding the new tenant. Rules: no stickers before 9am, Daichi.", true),
				_p("Daichi", "I've never broken that rule in my life", true),
				_p("Ren", "you sent a sticker at 6:40 today. it was a crying bread roll", true),
				_p("Mika", "hi receipt", true),
				{"say": ["Four people. One of them already has a nickname for me. It's a start."]}]
		"ep2_library":
			return [_near("mika", 60, -40, "left"), {"focus": "mika"}, {"say": [
				"The library's quiet enough to hear someone else's pen. It's Mika, surrounded by printouts of the same poster in eleven slightly different blues.",
				"Mika: Hi, receipt.",
				"Mika: Sorry. I remember people by what they bought. You're receipt now. It's an honour.",
				"Mika: Which blue? Don't think. Point.",
				"I point at the fourth one.",
				"Mika: That's the one my professor hated.",
				"Mika: …Okay. Good. I needed someone to disagree with him."]}, {"flag": {"fourth_blue": true}}]
		"ep2_rain":
			return [{"weather": "rain"}, {"music": "heights_ambient"}, _near("daichi", 80, 10, "left"), {"focus": "daichi"}, {"say": [
				"Daichi comes running down the lane holding an umbrella the wind has turned inside out. He doesn't fix it. He just keeps holding it.",
				"Daichi: Don't. I know.",
				"Daichi: I had it the right way for a whole block. People saw.",
				"We stand under an awning and watch the drain overflow like it's a sport.",
				"Daichi: Back home, rain meant no practice. I used to love that. Now I just feel like I'm falling behind.",
				"Daichi: …That got heavier than I meant. Want a melon bread? Mika gives me the dented ones."]},
				{"memory": "rain_awning"}]
		# ---------------------------------------------------------------- 3 · After Class
		"ep3_invite":
			return [{"sfx": "notify"}, _p("Hana", "Arcade tonight?? The music cabinet got a new song and I need witnesses", true),
				_p("Ren", "I'm off at 8. I'm not dancing.", true), _p("Daichi", "he says that every time", true),
				_p("Mika", "I'll come if receipt comes", true),
				{"say": ["Everyone's waiting to see what I'll say. I send a thumbs up and immediately worry it looks too casual."]}]
		"ep3_arcade":
			return [_near("hana", -60, -30, "right"), _near("daichi", 60, -40), _near("ren", 110, 10, "left"), _near("mika", -100, 20, "right"),
				{"music": "daichi_upbeat"}, {"say": [
				"Hana: Okay. Rules. Losers buy drinks. Winners also buy drinks, but they feel good about it.",
				"Daichi's on his third round of Signal Steps. His face is the face of a man at a funeral.",
				"Daichi: It's rigged. The arrows are faster on this side.",
				"Ren: It's the same machine, Daichi.",
				"Ren, who said he wasn't dancing, has quietly taken the high score on the music cabinet.",
				"Mika: I'm putting this on the internet.",
				"Ren: You won't.",
				"Mika: I won't. But I want you to live in fear."]},
				{"photo": "Arcade night"},
				{"say": ["Hana: Same time next week? We could make this a thing. A small thing. A medium thing."]},
				{"memory": "arcade_night"}, {"flag": {"group_formed": true}}]
		"ep3_fumi":
			return [_near("fumi", 60, -30), {"focus": "fumi"}, {"say": [
				"Fumi: So. You've been going about with my Daichi.",
				"Fumi: And the girl with paint on her sleeves. She buys my plum syrup and pretends it's for her mother.",
				"Fumi: And Ren. He walked me home in the rain once and complained the entire way. Good boy.",
				"Fumi: I don't know the quiet one yet. Mika. Bring her round. I'll make the barley tea strong, so she has to stay while it cools.",
				"Fumi: It's good, you know. The building feels fuller."]}]
		# ---------------------------------------------------------------- 4 · More Than a Game
		"ep4_msg":
			return [{"sfx": "notify"}, _p("Daichi", "tryouts are saturday. my dad's driving in. no pressure lol"), {"wait": 1.0},
				_p("Daichi", "ok some pressure"),
				{"say": ["I start typing something encouraging. I delete it. I send: “I'll be there.” He replies with the crying bread roll."]}]
		"ep4_court":
			return [_near("daichi", 70, -20, "left"), {"focus": "daichi"}, {"music": "daichi_piano"}, {"say": [
				"Daichi's been shooting at a chalk square on the library wall since before I got here. He counts out loud and keeps losing count.",
				"Daichi: Forty… forty-something.",
				"Daichi: My dad played. University, then a company team. He still has the jacket.",
				"Daichi: He never says I have to. He just asks the score of everything. Practice. Games. Tests. A board game with my cousin.",
				"He throws one more. It rattles out.",
				"Daichi: I love it. I do. I just want to know if I'd still love it if nobody was counting.",
				"Daichi: …Rebound for me? Ten more. Then you're buying me a drink for listening."]},
				{"memory": "free_throws"}]
		"ep4_result":
			return [{"sfx": "notify"}, _p("Daichi", "made the second round. dad said “good.” just “good.”"), {"wait": 1.2},
				_p("Daichi", "I'll take it"), {"say": ["He sends a photo of the scoreboard. In the corner, someone in the crowd is holding up a sign that just says DAICHI with the I backwards."]}]
		# ---------------------------------------------------------------- 5 · Rainy Afternoon
		"ep5_cafe":
			return [{"weather": "rain"}, {"light": "#c9cde0", "t": 2.0}, {"music": "heights_ambient"}, _near("hana", 70, -30, "left"), {"focus": "hana"}, {"say": [
				"Three days of rain. The café windows have given up being windows and turned into watercolours.",
				"Hana's on break with her sketchbook open, covering the page with her arm whenever I look.",
				"Hana: Don't. It's bad. It's practice-bad.",
				"Hana: …Fine. One page.",
				"It's the street, seen from the café window. Fumi on her porch, tiny. The bike rack. A figure in white headphones.",
				"Hana: I draw what's there. You were there. Don't make it weird.",
				"Hana: My teacher says my work is “pleasant.” Do you know how bad that is? Pleasant is what you call wallpaper.",
				"Hana: I'm going to submit something to the spring show. Maybe. If I don't throw up first."]},
				{"memory": "rain_sketch"}]
		"ep5_mika":
			return [_near("mika", 60, -50), {"say": [
				"Mika: People buy strange things when it rains. Six people bought batteries tonight. Nobody bought an umbrella.",
				"Mika: I think about that a lot. What people reach for.",
				"Mika: My mother calls every Sunday to ask if I've applied to the firm my uncle runs. I tell her I'm thinking about it.",
				"Mika: I'm thinking about not."]}]
		# ---------------------------------------------------------------- 6 · Unfinished Dreams
		"ep6_hana":
			return [{"sfx": "notify"}, _p("Hana", "[photo: a canvas, half finished. Fumi's porch in evening light]", true),
				_p("Hana", "WRONG CHAT. delete that", true), _p("Mika", "too late. saved it", true),
				_p("Daichi", "that's actually really good???", true),
				_p("Hana", "ok. I'm submitting it. someone hold me to that", true)]
		"ep6_ren":
			return [{"music": "silence"}, _near("ren", 60, -20, "left"), {"focus": "ren"}, {"say": [
				"Ren's on the bench with his guitar. He plays three notes and stops. Plays them again. Stops.",
				"Ren: I've had this for a month. Three notes. Every morning I walk past your building and someone's playing them on something tiny. A music box, maybe.",
				"Ren: Then it stops. Like whoever it is only knows that much.",
				"Ren: I could finish it myself. Feels like stealing, though. Finishing someone else's sentence.",
				"Ren: My first demo's due in spring. Everything I write sounds like other people. This doesn't. Which is funny, since it isn't mine."]},
				{"flag": {"ren_three_notes": true}}]
		"ep6_mika":
			return [_near("mika", 60, -50), {"say": [
				"Mika: The firm sent an offer. Real money. A desk with a window. My mother cried on the phone. Happy crying. The worst kind to argue with.",
				"Mika: Or I stay, freelance, make things nobody asked for, and live on convenience-store food for five more years.",
				"Mika: You don't have to say anything. I don't want advice. I just wanted to say it out loud to someone who wasn't going to cry.",
				"Mika: …Thanks for not crying."]}]
		"ep6_daichi":
			return [_near("daichi", 70, -20, "left"), {"say": [
				"Daichi: Made the team. Bench, mostly. Coach says “next season.” Dad says “next season” too, but differently.",
				"Daichi: You know what I did after? Came home and carried Fumi's rice up the steps. Felt better than the tryout.",
				"Daichi: Don't tell anyone that. I have a reputation."]}]
		# ---------------------------------------------------------------- 7 · Somewhere Beyond the City
		"ep7_plan":
			return [{"sfx": "notify"}, _p("Hana", "TRIP. we need one. the sea. saturday", true), _p("Ren", "I can swap a shift", true),
				_p("Mika", "I'll bring the camera", true), _p("Daichi", "I'll bring a ball. it's the beach. you bring a ball to the beach", true),
				_p("Hana", "new tenant, you're coming. this isn't a question, it's a scheduling update", true),
				{"say": ["The coast is a train ride from the station. Whenever I'm ready."]}]
		"ep7_coast":
			return [_near("hana", -70, -20, "right"), _near("daichi", 70, -30, "left"), _near("ren", 120, 20, "left"), _near("mika", -120, 20, "right"),
				{"music": "heights_acoustic"}, {"pan": [0, -60], "t": 1.4}, {"say": [
				"The train smelled like sunscreen and someone's oranges. Now everyone's standing at the edge of the water like it might be a trick.",
				"Daichi throws the ball. The wind throws it back.",
				"Hana: It's so blue. It's an unreasonable amount of blue.",
				"Mika: That's the fourth blue. Receipt's blue.",
				"Ren picks up a shell and pockets it without a word. Later I see him tapping it against his knee in rhythm.",
				"Mika: Everyone, stand there. Closer. Daichi, your arm's in Ren's face.",
				"Daichi: That's where it lives."]},
				{"photo": "The coast, all five of us"},
				{"say": ["Hana: Let's come back. Every year. Even when we're old and boring.", "Ren: You're already boring.", "Hana: Even then."]},
				{"memory": "first_trip"}]
		# ---------------------------------------------------------------- 8 · Things Left Unsaid
		"ep8_argue":
			return [_near("daichi", -60, -40, "right"), _near("ren", 60, -50), {"music": "fade"}, {"say": [
				"Daichi's sitting at the counter not eating. Ren's behind it not looking at him.",
				"Daichi: It was the first game I started. Everyone came. You said you'd come.",
				"Ren: I had a gig. A real one. People paid to get in.",
				"Daichi: You could've said. You could've texted “can't.” One word.",
				"Ren: …Yeah. I could've."]}, {"wait": 2.0}, {"say": [
				"Neither of them says anything. The broth bubbles. Somewhere a customer asks for more napkins.",
				"Daichi: I'm going to go. The ramen's good. I'm just not hungry."]},
				{"walk": {"who": "daichi", "to": [336, 440]}, "t": 3.0}, {"say": [
				"After he leaves, Ren wipes the same spot on the counter four times.",
				"Ren: Don't say it. I know."]}]
		"ep8_fumi":
			return [_near("fumi", 60, -30), {"focus": "fumi"}, {"music": "fade", "t": 3.0}, {"say": [
				"Fumi's halfway up the steps to her door, holding the rail with both hands. When she sees me she lets go with one and waves, like she was only resting.",
				"Fumi: These steps get taller every year. I've written to the council.",
				"Fumi: Carry the watering can for me, would you? Not because I can't. Because you're here.",
				"Fumi: …Don't look at me like that. Old women are allowed to be slow. It's in the constitution.",
				"She sits on the top step to catch her breath and asks about my classes. She keeps asking until I forget to worry."]},
				{"flag": {"fumi_tired": true}}]
		"ep8_sorry":
			return [{"sfx": "notify"}, _p("Ren", "daichi. I'm sorry. I should've told you. next game, front row. I'll bring a sign", true),
				{"wait": 1.5}, _p("Daichi", "it has to be a bad sign. like mine was", true), _p("Ren", "deal", true),
				_p("Hana", "I'm crying in the café bathroom", true), _p("Mika", "she isn't. she's laughing. so am I", true)]
		# ---------------------------------------------------------------- 9 · Summer Nights
		"ep9_plan":
			return [{"sfx": "notify"}, _p("Hana", "festival on the river this week!! who has a yukata", true),
				_p("Daichi", "I have one from when I was 12. it's a crop top now", true), _p("Mika", "send a photo", true),
				_p("Daichi", "absolutely not", true), _p("Ren", "shift ends at 7. save me a spot by the river", true)]
		"ep9_fumi":
			return [_near("fumi", 60, -30), {"focus": "fumi"}, {"music": "fumi_piano"}, {"say": [
				"Fumi's on her porch, fanning herself with a festival flyer.",
				"Fumi: My first summer here, Kenji, my husband, took me down to the river steps. We were so early we watched them hang the lanterns.",
				"Fumi: He always said the second firework is the best one. The first one surprises you. By the second, you're ready. You can actually see it.",
				"Fumi: Fifty-one summers, I think. I've only missed two. Once for a fever. Once because I was angry at him.",
				"Fumi: Silly reason. Good fireworks that year, the neighbours said.",
				"Fumi: You'll go with your friends? Good. Save me a spot on the steps. I walk slowly now, but I get there."]},
				{"memory": "second_firework"}]
		# ---------------------------------------------------------------- 10 · Beneath the Fireworks
		"ep10_river":
			return [{"light": "#55558c", "t": 1.5}, {"music": "heights_ambient"},
				_near("fumi", -40, -50), _near("ren", -100, -30, "right"), _near("hana", 50, -40), _near("mika", 110, -20, "left"), _near("daichi", 160, 10, "left"),
				{"caption": "Summer festival · the river steps", "t": 2.4}, {"say": [
				"Lanterns drift down the river in a slow, crooked line. Every stall smells like something burnt in a good way.",
				"Daichi won a goldfish he doesn't know how to keep. He keeps introducing it to people.",
				"Hana's yukata has paint on the sleeve. She swears it's part of the pattern.",
				"Fumi's on the steps, exactly where she said she'd be. Ren brought her a cushion and pretends he found it."]},
				{"music": "silence"}, {"pan": [0, -90], "t": 1.5}, {"fireworks": 1, "t": 2.5},
				{"say": ["The first one goes up. Everyone flinches, then laughs about flinching.", "Fumi: Now. Watch this one."]},
				{"music": "fumi_orchestral", "t": 0.5}, {"fireworks": 7, "t": 4.5},
				{"say": ["The second one opens over the water. Same colour as the first. It looks completely different.", "Fumi: See? You were ready for it."]},
				{"photo": "Beneath the fireworks"},
				{"say": ["Nobody says anything for a while. Mika forgets to take more pictures. Daichi's goldfish swims in slow circles.", "Fumi: Fifty-two."]},
				{"memory": "fireworks_river"}]
		# ---------------------------------------------------------------- 11 · The Empty Seat
		"ep11_call":
			return [{"music": "silence"}, {"wait": 1.5}, {"sfx": "notify"}, _p("Daichi", "are you up"), {"wait": 1.2},
				_p("Daichi", "can you come down. it's Fumi"), {"wait": 2.5}, {"react": {"who": "player", "icon": "…"}},
				{"say": ["I read it three times. The kettle clicks off. I don't pour it."]},
				{"fade": 1.0, "t": 2.5}, {"caption": "Three days later", "t": 2.5}, {"say": [
				"Fumi passed away in her sleep. Peacefully, the doctor said, as if that's a word that helps.",
				"The neighbourhood came in ones and twos. People I'd never met brought food. Someone brought plum syrup, which made Hana laugh and then cry.",
				"Daichi didn't speak for most of the first day. Then he didn't stop."]},
				{"flag": {"fumi_passed": true}}, {"fade": 0.0, "t": 2.5}]
		"ep11_street":
			return [{"music": "fumi_ambient", "t": 3.0}, _near("daichi", 70, -30, "left"), {"focus": "daichi", "t": 1.2}, {"say": [
				"The porch is swept. Someone's been doing it every morning.",
				"Daichi's watering her garden with her can. He's doing it wrong. Too much, all at once.",
				"Daichi: Someone has to. They don't know. The plants.",
				"Daichi: She used to yell at me for this. “You're drowning them, Daichi.”",
				"Daichi: I keep waiting for it."]}, {"wait": 2.0}, {"say": [
				"I take the can and show him the way she showed me. Slowly. A little at a time. He watches and doesn't say anything."]},
				{"memory": "watering_can"}]
		"ep11_cafe":
			return [_near("hana", 70, -30, "left"), {"music": "fade", "t": 2.0}, {"say": [
				"Her window seat at Komorebi is empty. Hana's put a small glass of water there with one flower in it. Customers walk around it without being asked."]},
				{"focus": "hana"}, {"say": [
				"Hana: She came every Monday and Thursday at five. Ordered barley tea and complained it was too hot. Every time.",
				"Hana: I tried her plum syrup this morning. It's wrong. I don't know what she did.",
				"Hana: I'm going to keep getting it wrong until it's right. That's allowed, I think."]}]
		"ep11_letter":
			return [{"music": "silence"}, {"wait": 1.0}, {"say": [
				"There's an envelope under my door. My name on the front, in handwriting that leans like it's in a hurry.",
				"Daichi (through the door): She gave it to me in the spring. Said “when it's time.” I didn't ask what that meant. I think I knew."]},
				{"music": "fumi_musicbox", "t": 2.0}, {"letter": {"id": "fumi_letter", "from": "Fumi", "text": LETTER}},
				{"say": ["I read it twice. The second time, I'm ready for it. I can actually see it."]},
				{"memory": "fumi_letter"}, {"flag": {"fumi_letter": true}}]
		# ---------------------------------------------------------------- 12 · Until Tomorrow
		"ep12_ren":
			return [{"music": "silence"}, _near("ren", 60, -20, "left"), {"focus": "ren"}, {"say": [
				"Ren's on his bench. He plays the three notes. Then he keeps going."]},
				{"music": "fumi_acoustic", "t": 1.0}, {"wait": 3.0}, {"say": [
				"Ren: She told you to tell me, didn't she. Daichi read me that part. Twice. Badly.",
				"Ren: I'm calling it “Windowsill.” She'd hate that. Too sentimental. She'd say “call it Tuesday.”",
				"Ren: First track on the demo. Not because it's sad. Because it's the first thing I've written that sounds like here."]},
				{"memory": "windowsill_song"}, {"flag": {"windowsill_song": true}}]
		"ep12_river":
			return [{"light": "#6b6ba2", "t": 1.5}, {"music": "heights_piano"},
				_near("ren", -100, -30, "right"), _near("hana", 50, -40), _near("mika", 110, -20, "left"), _near("daichi", 160, 10, "left"),
				{"caption": "Until tomorrow", "t": 2.2}, {"say": [
				"We end up at the river steps without anyone suggesting it. Hana brought barley tea. It's too hot. Nobody complains, out of respect.",
				"Daichi: She'd say we're sitting wrong. Too close to the edge.",
				"Mika: She'd say we look thin.",
				"Ren: She'd say Daichi's goldfish needs a bigger bowl.",
				"Daichi: He's thriving. He has a name now. Kenji.",
				"That makes everyone laugh, then go quiet, then laugh again."]},
				{"montage": "Our first months in INAKA"}, {"say": [
				"Hana: The spring show's in two weeks. You're all coming. Front row. Ren's bringing the bad sign.",
				"Mika: I turned down the firm. I start freelancing on Monday. My mother isn't speaking to me. It's very peaceful.",
				"Daichi: Coach wants me starting next season. Dad asked the score. I told him I didn't keep it.",
				"Ren: The demo's almost done. One more track. I'm waiting for something worth writing about.",
				"They all look at me.",
				"I don't have a big announcement. I have a key that sticks halfway, a kettle that's too loud, and four people who text me at 6:40 in the morning.",
				"It turns out that's enough."]},
				{"music": "fumi_orchestral", "t": 2.0}, {"caption": "INAKA has become home", "t": 3.0},
				{"caption": "Season 1 · Finding Home — complete", "t": 2.5},
				{"memory": "until_tomorrow"}, {"flag": {"season1_complete": true}}]
	return []

# ------------------------------------------------------------------------------------------ places remember
## Extra things to look at that only exist because of what happened. [pos, label, lines]
static func traces(flags: Dictionary, area: String) -> Array:
	var out: Array = []
	var passed: bool = flags.get("fumi_passed", false)
	match area:
		"street":
			if passed:
				out.append([Vector2(715, 380), "Fumi's porch", ["The steps are swept. A watering can waits on the top one, already full.",
					"Someone's tucked a festival flyer under the door, even though there's nobody inside to read it."]])
		"cafe":
			if passed:
				out.append([Vector2(145, 330), "Her window seat", ["A single flower in a glass of water. Hana changes it every morning.",
					"The barley tea menu card has a new line, written by hand: “served slightly too hot.”"]])
		"river":
			if done(flags, "ep10_river"):
				out.append([Vector2(760, 690), "River steps", ["This is where Fumi sat." if passed else "Fumi's spot on the steps. She said she'd be back next year.",
					"People still leave a space here. Nobody's said why. Nobody needs to."]])
		"room102":
			if flags.get("fumi_letter", false):
				out.append([Vector2(330, 220), "Fumi's letter", LETTER.split("\n\n")])
		"park":
			if flags.get("windowsill_song", false):
				out.append([Vector2(870, 680), "Ren's bench", ["Someone's carved three tiny notes into the armrest. They're slightly out of tune, on purpose."]])
	return out

## Neighbours remember her too: lines for ambient chatter once she's gone.
const REMEMBRANCE := [
	"Fumi would've had something to say about that sky.",
	"I still look for her on the porch.",
	"She lent me a pot in 1998. I never gave it back.",
	"Her plum syrup. I miss it in my tea.",
	"The steps look taller without her on them.",
]
