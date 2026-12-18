extends Node
var failures := 0

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func shot(id: String) -> void:
	await get_tree().create_timer(0.65).timeout
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png("user://"+id+".png")
	check(err==OK,id)

const Devices=preload("res://scripts/digital/Devices.gd")
func _ready() -> void:
	Game.flags={"wallet_yen":2500,"w3q_area":"room102","w3q_x":392,"w3q_y":230}
	var w=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(0.7).timeout
	w._open_shop("laptop")
	var c=w.shop_content.get_node("Computer")
	c.open("viewtube")
	var video=c.body.get_child(1)
	video.toggle()
	await shot("retro")
	check(video.time>0 and video.is_processing(),"review playing")
	video.toggle()
	var resume=video.time
	c.open("beatcloud")
	c.toggle_track()
	check(w.ambience.stream_paused and not Game.flags.music_enabled,"pause shared audio")
	c.toggle_track()
	check(not w.ambience.stream_paused,"play shared audio")
	c.open("viewtube")
	video=c.body.get_child(1)
	check(video.time==resume and not video.is_processing(),"restore paused review")
	video.toggle()
	video._process(4.2)
	check(video.line==1,"next handheld and subtitles")
	video._process(25.0)
	check(c.db.review_seen and not video.is_processing(),"review ends")
	c.open("amazen")
	c.order("thor")
	w._close_shop()
	Clock.advance(11)
	for p in w.interactables:
		if p.label=="Delivery":p.fn.call()
	w._next_line()
	check("thor" in Devices.data().owned and Game.flags.wallet_yen==1050,"unbox Thor")
	w._open_shop("device")
	c=w.shop_content.get_node("Computer")
	c.open("gamevault")
	for id in c.Boards.TITLES:c.install(id)
	c.launch("delivery")
	c.move(1)
	c.back()
	c.open("thor")
	await shot("caterpillar")
	c.launch("delivery")
	check(c.db.games.delivery.board.bike==1,"resume on handheld")
	await shot("courier")
	w._close_shop()
	if DisplayServer.get_name()!="headless":
		w._open_shop("photos")
		await w._photo_memory()
		w._close_shop()
		w._open_shop("laptop")
		c=w.shop_content.get_node("Computer")
		c.open("instapic")
		var entry=Game.flags.photo_memories.back()
		c.share(entry)
		check(not Devices.share_photo(entry) and c.db.shared.size()==1,"share camera photo once")
		c.open("messenger")
		c.shared_picture()
		check(c.page=="instapic","friend reply links to original")
		await shot("shared")
		w._close_shop()
	Save.load_slot(0)
	check(Devices.data().review_seen and Devices.data().games.delivery.board.bike==1,"save media and game")
	w.queue_free()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(failures)
