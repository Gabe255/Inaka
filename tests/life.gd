extends Node
const Life = preload("res://scripts/world3q/Life.gd")
var fails := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: fails += 1
func _ready() -> void:
	var data := {"unrelated": 42}
	Life.journal(data, 0, "street")
	Life.journal(data, 0, "street")
	check(data.daily_journal.size() == 1, "journal avoids repeats")
	check(Life.photo(data, "park", 0, "rain"), "photo record")
	check(not Life.photo(data, "park", 0, "rain"), "photo duplicate")
	Life.hobby(data, "plant", 0)
	Life.hobby(data, "plant", 0)
	check(data.hobby_count.plant == 1, "hobby daily count")
	for id in ["work_cafe","work_store","work_ramen","cook","fish","arcade","music"]:
		for i in range(3):
			var q := Life.question(id, i, 1)
			check(q.options.size() == 3 and q.answer in q.options, id + " has answer")
	Life.record_activity(data, "arcade", 3)
	Life.record_activity(data, "arcade", 1)
	check(data.activity_best.arcade == 3 and data.unrelated == 42, "score and unrelated state")
	check(Life.resident_here("mika","danbini",23.0), "Mika night shift")
	check(not Life.resident_here("mika","danbini",12.0), "Mika daytime")
	check(Life.resident_here("ren","ramen_inside",12.0), "Ren at ramen")
	check(Life.resident_here("ren","park",23.0), "Ren at park")
	print("LIFE RESULT: ", fails, " failures")
	get_tree().quit(1 if fails else 0)
