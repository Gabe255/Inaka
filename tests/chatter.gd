extends Node
## Ambient speech bubbles: appear near NPCs, never during conversations, menus or cinematics,
## and fade away on their own.
var failures := 0
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func _ready() -> void:
	Clock.seed = 1247
	Clock.total_minutes = 600
	Game.flags = {"w3q_area": "street", "w3q_x": 583, "w3q_y": 380, "met_fumi": true}
	for id in ["arrival", "welcome", "room"]: preload("res://scripts/world3q/Cinema.gd").complete(Game.flags, id)
	Game.appearance = CharacterPresets.make("player_stride").to_dict()
	var w = load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(1.0).timeout
	check(w.chatter != null, "chatter runs in the street")
	check(not w.npcs.is_empty(), "there are neighbours outside (%d)" % w.npcs.size())
	var npc = w.npcs[0]
	w.player.global_position = npc.global_position + Vector2(60, 30)
	w.chatter.gap = 0.0
	var seen := false
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		if w.chatter.visible_count() > 0: seen = true; break
	check(seen, "a bubble appears near %s" % npc.name)
	if seen and OS.get_environment("SHOT") != "":
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
	var label: Label = w.chatter.bubbles.values()[0] if seen else null
	check(label != null and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "bubbles never catch taps")
	check(label != null and label.text.length() < 60, "bubble line is short (%s)" % (label.text if label else ""))
	check(not w.player.busy and not w.dialog.visible, "bubbles never pause or lock the player")
	# Open a conversation: everything ambient disappears and stays quiet.
	w.say(["Someone: This is an important conversation."])
	await get_tree().process_frame
	await get_tree().process_frame
	check(w.chatter.visible_count() == 0, "bubbles vanish when a conversation starts")
	w.chatter.gap = 0.0
	w.chatter.next_ok.clear()
	var leaked := false
	for i in 30:
		await get_tree().create_timer(0.1).timeout
		if w.chatter.visible_count() > 0: leaked = true
	check(not leaked, "no bubble interrupts an active conversation")
	w._next_line()
	await get_tree().process_frame
	w._open_shop("phone")
	w.chatter.gap = 0.0; w.chatter.next_ok.clear()
	for i in 15:
		await get_tree().create_timer(0.1).timeout
		if w.chatter.visible_count() > 0: leaked = true
	check(not leaked, "no bubbles while the phone is open")
	w._close_shop()
	# Bubbles fade out by themselves.
	w.chatter.gap = 0.0; w.chatter.next_ok.clear()
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		if w.chatter.visible_count() > 0: break
	await get_tree().create_timer(4.4).timeout
	check(w.chatter.visible_count() == 0 or w.chatter.gap > 0, "bubbles fade away on their own")
	print("CHATTER RESULT: %d failures" % failures)
	w.queue_free()
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(failures)
