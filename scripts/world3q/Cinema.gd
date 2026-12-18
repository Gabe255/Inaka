extends RefCounted
const SCENES := {
	"arrival":{"title":"A new beginning","lines":["The doors slide shut. For a second, all I can hear is rain on the platform.","Daichi: Hey! You still wear those headphones. I spotted you three cars back.","Daichi: I made you a sign. The rain got to it first. Hold on…","Daichi: See? That smudge says “Welcome home.” Give me the heavy bag. I know a shortcut."]},
	"welcome":{"title":"Sakura Heights","lines":["Fumi: There you are. Welcome to Sakura Heights.","Fumi: Here’s the key to 102. Lift the handle a little when you turn it.","Fumi: Green door on your left. I left a mug in the cupboard. Kettle’s a bit loud."]},
	"room":{"title":"INAKA","lines":["My key catches halfway. Lift the handle, like Fumi said. There.","The fridge hums. Downstairs, Daichi rings his bike bell twice.","I ring the little bell on my keychain back. No way he heard that.","Two more rings."]},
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
