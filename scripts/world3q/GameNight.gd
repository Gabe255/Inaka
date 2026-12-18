extends RefCounted
## A visit ends on leaving the apartment or sleeping. The paper board survives both.
const LINES:=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]

static func board() -> Dictionary:
	if not Game.flags.has("paper_game"):
		Game.flags.paper_game={"cells":["","","","","","","","",""],"result":"","round":1}
	return Game.flags.paper_game

static func win(cells:Array,mark:String) -> bool:
	for row in LINES:
		if cells[row[0]]==mark and cells[row[1]]==mark and cells[row[2]]==mark:return true
	return false

static func pick(cells:Array) -> int:
	# Daichi spots an obvious win or block but falls for forks.
	for mark in ["O","X"]:
		for i in 9:
			if cells[i]!="":continue
			cells[i]=mark
			var wins:=win(cells,mark)
			cells[i]=""
			if wins:return i
	for i in [4,2,6,0,8,5,1,7,3]:
		if cells[i]=="":return i
	return -1

static func play(index:int) -> void:
	var b:=board()
	if index<0 or index>=9 or b.result!="" or b.cells[index]!="":return
	b.cells[index]="X"
	if win(b.cells,"X"):b.result="You win!   “I was looking at the oranges.”"
	elif "" not in b.cells:b.result="Draw.   “Just like the back of our maths books.”"
	else:
		b.cells[pick(b.cells)]="O"
		if win(b.cells,"O"):b.result="Daichi wins.   “Quick, get a picture of this.”"
	if b.result!="":
		Game.share_moment("daichi","kotatsu_game")
		Game.flags.last_game_night=Clock.day_index()

static func seat(w:Node) -> void:
	var friend:Actor3Q=w._npc("daichi",Vector2(152,318),"right")
	friend.sit(true)
	friend.collision_layer=0
	friend.collision_mask=0
	w.spot(friend.position,"Daichi","Play together",w._open_shop.bind("paper"),54)

static func invite(w:Node) -> void:
	if w.area!="room102" or Game.flags.get("daichi_over",false):return
	w._close_shop()
	Game.flags.daichi_over=true
	Clock.advance(10)
	seat(w)
	w._sound("bell")
	var memory:bool=Game.flags.has("last_game_night")
	w.say(["Daichi: I brought a pen that works this time." if memory else "Daichi: Remember that game we used to draw in the margins? I brought a pen.",
		"Daichi: You’re X. I get the warm side of the table."+w._commerce_save_note()])

static func render(w:Node,message:String) -> void:
	var b:=board()
	var rows:Control=w.shop_content
	var heading:=Label.new()
	preload("res://scripts/ui/Porch.gd").headline(heading,36)
	heading.text="At the kotatsu    /    Round %d"%b.round
	rows.add_child(heading)
	w._life_label(rows,("You’re X. Get three in a row before Daichi." if b.result=="" else b.result)+message)
	var tiles:=GridContainer.new()
	tiles.columns=3
	rows.add_child(tiles)
	var focus:Button
	for i in 9:
		var button:Button=w._menu_button(tiles,b.cells[i],turn.bind(w,i))
		button.custom_minimum_size=Vector2(178,84)
		button.add_theme_font_size_override("font_size",32)
		button.disabled=b.cells[i]!="" or b.result!=""
		if not button.disabled and not focus:focus=button
	if b.result!="":focus=w._menu_button(rows,"Another round",rematch.bind(w))
	w._menu_button(rows,"Put the notebook away",w._close_shop)
	if focus:focus.grab_focus()

static func turn(w:Node,index:int) -> void:
	if w.shop_mode!="paper":return
	play(index)
	w._sound("blip")
	refresh.call_deferred(w,w._commerce_save_note())

static func rematch(w:Node) -> void:
	if board().result=="":return
	var number:=int(board().round)+1
	Game.flags.erase("paper_game")
	board().round=number
	refresh.call_deferred(w,w._commerce_save_note())

static func refresh(w:Node,message:String) -> void:
	if is_instance_valid(w) and w.shop_mode=="paper":w._render_shop(message)
