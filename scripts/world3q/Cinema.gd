extends RefCounted
const SCENES := {
	"arrival":{"title":"A new beginning","lines":["The train has gone. A different town, a different rhythm.","Daichi: YO. You actually made it!","Daichi: I was going to make a welcome sign, but then I remembered I can't draw.","Daichi: Sakura Heights is just east. Fumi's waiting for you. See you around!"]},
	"welcome":{"title":"Sakura Heights","lines":["Fumi: There you are. Welcome to Sakura Heights.","Fumi: Room 102 is yours. Here's the key.","Fumi: Take your time getting settled. There's a lovely café down the street."]},
	"room":{"title":"INAKA","lines":["The room is quiet. Your belongings can wait a little longer.","Somewhere outside, a bicycle bell rings.","For now, this is home."]},
	"night_music":{"title":"A song after midnight","lines":["Ren: Couldn't sleep either?","Ren: I come here when the city goes quiet. It's easier to hear the melody.","For a while, the neighborhood feels a little smaller."]},
}
static func seen(flags: Dictionary,id: String) -> bool:
	return id in flags.get("cutscenes_seen", [])
static func complete(flags: Dictionary,id: String) -> void:
	if not SCENES.has(id) or seen(flags,id): return
	var entries: Array = flags.get("cutscenes_seen",[])
	entries.append(id)
	flags["cutscenes_seen"] = entries
	match id:
		"arrival": flags["met_daichi"] = true
		"welcome": flags["met_fumi"] = true
		"room":
			flags["room_seen"] = true
			flags["intro_pending"] = false
		"night_music":
			var memories: Array = flags.get("hidden_memories", [])
			if "night_music" not in memories: memories.append("night_music")
			flags["hidden_memories"] = memories
