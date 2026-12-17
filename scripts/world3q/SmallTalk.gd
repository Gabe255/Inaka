extends RefCounted

# Keep the first two/three keys stable for returning neighbors.
const CHATS := {
	"daichi": [
		["I brought you a housewarming present.", "Remember that umbrella I borrowed in middle school?", "Yeah. Turns out it was yours."],
		["I found our old class photo. You’re looking at the camera. I’m looking at your lunch."],
		["I left the good seat on the bus for you today.", "Halfway here I remembered you live within walking distance now."]],
	"fumi": [
		["How’s the light in 102, dear? The last tenant grew tomatoes on that sill.", "By August we were all getting a little tired of tomatoes."],
		["If you hear a little thump in the morning, that’s my newspaper.", "If you hear two, the boy’s missed the basket again."]],
	"hana": [
		["You’re in 102, right? I’m Hana. I drew your building once.", "I got every single railing in. Forgot the front doors."],
		["I almost threw that sketch away. Then Fumi asked for a copy.", "She said she liked the idea of a day when nobody had to go out."]],
	"mika": [
		["Mika. I work nights here.", "If you see a cat outside, don’t let her in. She knows where the tuna is."],
		["The cat waited for me after my shift.", "Walked me all the way home. Then walked back here with the morning crew."]],
	"ren": [
		["Hear that little tune when the crossing gate comes down?", "I’ve been trying to play it on guitar. I keep getting the last note wrong."],
		["Dad’s started humming my song while he makes noodles.", "He thinks it’s something he heard on the radio. I haven’t told him yet."]]
}
const RAIN := {
	"daichi": "I’m holding the umbrella steady. You’re the one walking diagonally.",
	"fumi": "There’s a dry towel by the mailboxes. Leave it on the rail when you’re done, dear.",
	"hana": "Look down at the puddle. You can fit the whole café in a teaspoon of sky.",
	"mika": "That cardboard box under the awning? It’s occupied. Watch your step.",
	"ren": "That drainpipe’s keeping better time than I do."
}
const REGULAR := {
	"daichi": ["There you are. I saved you the last rice cracker.", "Okay, half of it."],
	"fumi": ["Oh, hello again. I was just about to put the kettle on."],
	"hana": ["I’ve been saving the paper sleeves from the coffee cups. Just enough room for a tiny sketch."],
	"mika": ["She’s asleep on my jacket. Guess I’m staying a little longer."],
	"ren": ["I’m giving my fingers a rest. Want to listen to the street for a bit?"]
}

static func visit(id: String, rainy: bool) -> Array:
	var seen: Array = Game.seen.get(id, [])
	var chats: Array = CHATS[id]
	var lines: Array = REGULAR[id]
	for i in chats.size():
		var key := "w3q_%d" % i
		if not seen.has(key):
			Game.share_moment(id, key)
			lines = chats[i]
			break
	if rainy and seen.has("w3q_0") and lines == REGULAR[id]:
		lines = [RAIN[id]]
	var result := []
	for text in lines:
		result.append("%s: %s" % [id.capitalize(), text])
	return result

const SILL := [
	["Tomatoes sound good.", "I’ll save you a seedling. Just the one, mind you.", "I put a little bamboo stake aside for your tomato plant."],
	["I’d grow flowers.", "Sweet peas, maybe? Open the window a crack and the whole room smells of them.", "I saw some sweet peas this morning and thought of your windowsill."]
]
