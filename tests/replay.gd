extends Node
var failures := 0

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func _ready() -> void:
	Game.flags={"unknown":{"kept":true},"w3q_area":"park","wallet_yen":1389}
	Game.hearts={"fumi":3}
	Clock.total_minutes=3007
	check(Save.save(0),"snapshot")
	var before:=FileAccess.get_file_as_string(Save.path(0))
	Game.replay_moving_day()
	check(not Save.save(0),"no autosave during replay")
	var w=load("res://scenes/Street3Q.tscn").instantiate()
	await get_tree().process_frame
	get_tree().root.add_child(w)
	await get_tree().create_timer(0.45).timeout
	check(w.journey_active,"ride")
	w._finish_journey()
	w._finish_cinema()
	await get_tree().create_timer(0.8).timeout
	check(w.cinema_id=="welcome","welcome")
	w._finish_cinema()
	await get_tree().create_timer(0.8).timeout
	check(w.cinema_id=="room","room")
	# Keep the test driver alive while the game reloads its own scene.
	get_tree().current_scene=w
	w._finish_cinema()
	check(Clock.total_minutes==3007,"restore clock before simulation resumes")
	await get_tree().create_timer(0.85).timeout
	w=get_tree().current_scene
	check(w.area=="park" and not w.player.busy,"playable after closing the replay")
	check(before==FileAccess.get_file_as_string(Save.path(0)),"autosave unchanged")
	check(Game.flags.unknown.kept and Game.flags.w3q_area=="park" and Game.hearts.fumi==3,"return state")
	w.queue_free()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(failures)
