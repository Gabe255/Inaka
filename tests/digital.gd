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
const Boards=preload("res://scripts/digital/Boards.gd")

func _ready() -> void:
	Game.flags={"wallet_yen":3000,"w3q_area":"room102","w3q_x":392,"w3q_y":228,"met_daichi":true}
	Game.appearance=CharacterPresets.make("player_denim").to_dict()
	Clock.total_minutes=620
	var w=load("res://scenes/Street3Q.tscn").instantiate()
	add_child(w)
	await shot("desk")
	Clock.paused=false
	for p in w.interactables:
		if p.label=="Laptop":p.fn.call()
	await shot("desktop")
	var c=w.shop_content.get_node("Computer")
	check(c.page=="desktop","desk opens DoorOS")
	for id in c.Sites:
		c.search(id+".inaka")
		check(c.page==id,"local site "+id)
	c.search("amazen.inaka")
	c.pin()
	c.new_tab()
	c.search("Weather.inaka")
	c.switch_tab(0)
	check(c.page=="amazen","switch tabs")
	await shot("amazen")
	c.order("samora")
	check(not Devices.order("samora") and Game.flags.wallet_yen==2050,"single debit")
	check(not Devices.order("bogus") and Devices.arrived().is_empty(),"no invalid or early orders")
	c.open("gamevault")
	for id in Boards.TITLES:
		c.install(id)
		c.launch(id)
		if id=="garden":await shot("garden")
		c.move(0)
		c.back()
	c.install("eclipse")
	c.open("eclipse")
	c.favorite("garden")
	w._close_shop()
	check(not Clock.paused and not w.player.busy,"laptop releases player")
	Clock.advance(10)
	await shot("delivery")
	check(w.ysort.has_node("Parcel"),"parcel arrives")
	for p in w.interactables:
		if p.label=="Delivery":p.fn.call()
	check(Devices.unpack()=="" and not w.ysort.has_node("Parcel"),"unpack once")
	w._next_line()
	Game.flags={}
	Save.load_slot(0)
	var d:=Devices.data()
	var loaded:Dictionary=d.games.rush.board
	var gap:int=loaded.cells.find(9)
	check(gap>=0,"loaded puzzle gap")
	if gap>=0:Boards.play(loaded,"rush",Boards.nearby(gap,3)[1])
	check(d.phone=="samora" and "amazen" in d.pins and "garden" in d.likes and d.games.garden.board.moves==1,"local reload")
	w._open_shop("phone")
	await shot("droid")
	w._open_shop("device")
	w.shop_content.get_node("Computer").select_phone("pear")
	await shot("pear")
	check(Devices.data().phone=="pear","phone switch")
	w._close_shop()
	for p in w.interactables:
		if p.label=="Door":p.fn.call()
	await get_tree().create_timer(1.2).timeout
	check(w.area=="street" and not w.player.busy,"can leave Room 102")
	for id in Boards.TITLES:
		var b:Dictionary=JSON.parse_string(JSON.stringify(Boards.start(id,false)))
		match id:
			"stars":
				for cell in b.pilots:Boards.play(b,id,cell)
			"delivery":
				while not b.won:
					var dx:=int(b.stops[0])%int(b.n)-int(b.bike)%int(b.n)
					Boards.play(b,id,int(b.bike)+(signi(dx) if dx else int(b.n)*signi(int(b.stops[0])-int(b.bike))))
			"word":
				for k in b.cells.size():
					for i in b.cells.size():
						if int(b.cells[i])==k:Boards.play(b,id,i)
			"rush":
				b.cells=[1,2,3,4,5,6,7,9,8]
				Boards.play(b,id,0)
				check(b.moves==0,"invalid slide")
				Boards.play(b,id,8)
			"garden":
				b.cells=[0,0,1,0,1,1,1,1,1]
				Boards.play(b,id,0)
			"pairs":
				for value in 8:
					for i in 16:
						if b.cells[i]==value:Boards.play(b,id,i)
		check(b.won,"finish "+id)
	w.queue_free()
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(failures)
