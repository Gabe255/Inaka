extends VBoxContainer
## DoorOS and the phone share local content. No request leaves this scene.
const Devices = preload("res://scripts/digital/Devices.gd")
const Porch = preload("res://scripts/ui/Porch.gd")
const Pocket = preload("res://scripts/ui/Pocket.gd")
const Commerce = preload("res://scripts/world3q/Commerce.gd")
const Review=preload("res://scripts/digital/RetroPocket.gd")
const Sites := {
	"viewtube":["ViewTube","camera","Retro Pocket   /   The morning commute","a0424b"],
	"ayo":["AYO","menu","Thor handheld","32575b"],
	"gamewiki":["GameWiki","journal","How to play","546a54"],
	"tuneid":["TuneID","music","Identify the current track","634265"],
	"beatcloud":["BeatCloud","music","Local listening","425480"],
	"amazen":["Amazen","bag","New electronics","ab6234"],
	"citylist":["CityList","wallet","Used handhelds","436554"],
	"delivery":["Delivery","map","Order tracking","506589"],
	"dasheat":["DashEat","flower","Dinner in Room 102","9e4946"],
	"pocketbank":["PocketBank","wallet","Balance and receipts","30675d"],
	"messenger":["Messenger","messages","Mail from friends","8c5371"],
	"instapic":["InstaPic","photos","Local friend photos","714d81"],
	"calendar":["Calendar","journal","Plans and notes","396b78"],
	"inn":["INN","feed","Local news","814a37"],
	"weather":["Weather","clear","Three-day forecast","386386"],
	"travelhub":["TravelHub","map","Minami departures","396977"],
	"careerhub":["CareerHub","bag","Local shifts","6b633b"],
	"wallspace":["WallSpace","photos","Desktop backgrounds","71568b"],
	"eclipse":["ECLIPSE","moon","Optional launcher","454575"],
	"gamevault":["GameVault","menu","Game downloads","39405c"],
	"gametracker":["GameTracker","journal","Personal records","55567a"]
}
var w:Node
var db:Dictionary
var body:VBoxContainer
var page := ""
var stack:Array[String]=[]
var address:LineEdit
var first:Button
var notice := ""
var mobile := false
var query := ""
var photo := 0

func setup(world:Node, initial:String) -> void:
	w=world
	db=Devices.data()
	mobile=initial!="desktop"
	w.shop_panel.custom_minimum_size.x=900
	Porch.arrive(w.shop_panel,Vector2(222,63),Vector2(0,8))
	name="Computer"
	show_page(db.tabs[int(db.tab)] if initial=="home" else initial)

func button(parent:Control,title:String,fn:Callable,icon:="") -> Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size.y=48
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if icon!="":
		b.icon=load(Pocket.ICON+icon+".png")
		b.add_theme_constant_override("icon_max_width",32)
		b.add_theme_constant_override("h_separation",9)
	b.pressed.connect(fn,CONNECT_DEFERRED)
	parent.add_child(b)
	if not first:first=b
	return b

func label(text:String) -> Label:
	var l:=Label.new()
	l.text=text
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",21)
	l.add_theme_color_override("font_color",Porch.PAPER)
	body.add_child(l)
	return l

func row(parent:Control) -> HBoxContainer:
	var r:=HBoxContainer.new()
	parent.add_child(r)
	r.add_theme_constant_override("separation",8)
	return r

func grid(columns:int) -> GridContainer:
	var g:=GridContainer.new()
	g.columns=columns
	g.add_theme_constant_override("h_separation",8)
	g.add_theme_constant_override("v_separation",8)
	body.add_child(g)
	return g

func save() -> void:
	var warning:String=w._commerce_save_note()
	if warning!="":notice=warning

func open(id:String) -> void:
	if not is_inside_tree() or not w.shop_panel.visible:return
	if id!=page and page!="play":stack.append(page)
	if Sites.has(id) or id=="home":
		db.tabs[int(db.tab)]=id
		if Sites.has(id):
			db.history.erase(id)
			db.history.push_front(id)
			db.history.resize(mini(40,db.history.size()))
	if Sites.has(id):save()
	show_page(id)

func back() -> void:
	if stack.is_empty():
		if mobile:w._open_shop("phone")
		else:w._close_shop()
		return
	var prev:String=stack.pop_back()
	if Sites.has(prev) or prev=="home":db.tabs[int(db.tab)]=prev
	show_page(prev)

func show_page(id:String) -> void:
	page=id
	first=null
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var nav:=row(self)
	button(nav,"Back",back)
	if not mobile and page!="desktop":button(nav,"Desktop",open.bind("desktop"))
	button(nav,"Sites",open.bind("home"))
	button(nav,"Bookmarks",open.bind("pins"))
	button(nav,"History",open.bind("history"))
	button(nav,"Close",w._close_shop)
	if page in ["home","pins","history","results"] or Sites.has(page):
		var tabs:=row(self)
		for n in db.tabs.size():
			var tab:String=db.tabs[n]
			var caption:String=Sites[tab][0] if Sites.has(tab) else "Start"
			var t:=button(tabs,caption,switch_tab.bind(n))
			t.disabled=int(db.tab)==n
		if db.tabs.size()<4:button(tabs,"+",new_tab)
		if db.tabs.size()>1:button(tabs,"Close tab",close_tab)
		var bar:=row(self)
		address=LineEdit.new()
		address.placeholder_text="Search local sites or enter an .inaka address"
		address.text=page+".inaka" if Sites.has(page) else query if page=="results" else ""
		address.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		address.custom_minimum_size.x=495
		address.select_all_on_focus=true
		address.text_submitted.connect(search,CONNECT_DEFERRED)
		bar.add_child(address)
		button(bar,"Go",func():search(address.text))
		if Sites.has(page):button(bar,"Unpin" if page in db.pins else "Pin",pin)
	var scroll:=ScrollContainer.new()
	scroll.follow_focus=true
	scroll.custom_minimum_size=Vector2(850,510 if page in ["desktop","devices","play","games","shift","pocket","thor"] else 398)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",9)
	scroll.add_child(body)
	var fallback:=first
	first=null
	if notice!="":label(notice)
	notice=""
	if page=="desktop":desktop()
	elif page in ["home","pins","history","results"]:directory()
	elif Sites.has(page):
		var banner:=label("  "+Sites[page][0]+"    /    "+Sites[page][2])
		banner.add_theme_stylebox_override("normal",Porch.surface(Color(Sites[page][3]),Color.TRANSPARENT,6))
		content()
	else:library()
	if first:first.grab_focus()
	else:fallback.grab_focus()

func desktop() -> void:
	var hero:=Control.new()
	hero.custom_minimum_size.y=226
	body.add_child(hero)
	var art:=TextureRect.new()
	hero.add_child(art)
	art.texture=load("res://assets/world3q/minami_local.png" if db.get("wall","")=="train" else Pocket.ICON+"hill.png")
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title:=Label.new()
	title.text="DoorOS    /    "+Clock.clock_text()
	Porch.headline(title,48)
	title.add_theme_constant_override("outline_size",7)
	title.position=Vector2(20,12)
	hero.add_child(title)
	var dock:=grid(3)
	button(dock,"Browser",open.bind(db.tabs[int(db.tab)]),"map")
	for id in ["messenger","instapic","calendar","gamevault","wallspace","delivery","amazen"]:
		button(dock,Sites[id][0],open.bind(id),Sites[id][1])
	button(dock,"ViewTube",open.bind("viewtube"),"camera")
	if "eclipse" in db.downloads:button(body,"Launch ECLIPSE",open.bind("eclipse"))

func switch_tab(n:int) -> void:
	db.tab=n
	stack.clear()
	if not mobile:stack.append("desktop")
	show_page(db.tabs[n])

func new_tab() -> void:
	db.tabs.append("home")
	switch_tab(db.tabs.size()-1)

func close_tab() -> void:
	if db.tabs.size()<2:return
	db.tabs.remove_at(int(db.tab))
	switch_tab(maxi(0,int(db.tab)-1))

func search(text:String) -> void:
	query=text.strip_edges().to_lower().trim_suffix("/").trim_suffix(".inaka")
	open(query if Sites.has(query) else "results")

func pin() -> void:
	if page in db.pins:db.pins.erase(page)
	else:db.pins.append(page)
	save()
	show_page(page)

func directory() -> void:
	var ids:Array=db[page] if page in ["pins","history"] else Sites.keys()
	var cards:=grid(3)
	for id in ids:
		if not Sites.has(id):continue
		var s:Array=Sites[id]
		if page=="results" and not query in (str(id)+" "+s[0]+" "+s[2]).to_lower():continue
		var tile:=button(cards,s[0],open.bind(id),s[1])
		tile.custom_minimum_size=Vector2(268,61)
		tile.add_theme_stylebox_override("normal",Porch.surface(Color(s[3]),Color.TRANSPARENT,8))
	if cards.get_child_count()==0:label("Nothing here yet. Try Sites to browse the neighborhood.")

func order(id:String) -> void:
	if not Devices.order(id):return
	notice="Ordered. Look by the door in ten game minutes."
	save()
	open("delivery")

func content() -> void:
	match page:
		"viewtube":
			var review:=Review.new()
			body.add_child(review)
			review.setup(self)
		"ayo":
			var product:=TextureRect.new()
			product.texture=Review.art(0,1)
			product.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			product.texture_filter=TEXTURE_FILTER_NEAREST
			body.add_child(product)
			label("AYO Thor    ·    ¥1450    ·    Includes Caterpillar")
			button(body,"Watch Retro Pocket",open.bind("viewtube"))
			if "thor" in db.owned:button(body,"Open Caterpillar",open.bind("thor"))
			elif Devices.pending("thor"):button(body,"Track parcel",open.bind("delivery"))
			else:button(body,"Order from Amazen",open.bind("amazen"))
		"gamewiki":
			for id in Boards.TITLES:
				label(Boards.TITLES[id][0]+"    ·    "+Boards.TITLES[id][1])
			button(body,"Browse GameVault",open.bind("gamevault"))
		"tuneid":
			label("Neighborhood lo-fi   ·   INAKA soundtrack" if w.ambience.playing and not w.ambience.stream_paused else "No music is playing.")
			button(body,"Open BeatCloud",open.bind("beatcloud"))
		"beatcloud":
			label("Neighborhood lo-fi   /   INAKA soundtrack")
			button(body,"Pause" if w.radio_on else "Play",toggle_track)
			button(body,"Remove from favorites" if db.get("music_favorite",false) else "Favorite",func():
				db.music_favorite=not db.get("music_favorite",false)
				save()
				show_page(page))
		"amazen","citylist":
			label("Room 102    ·    ¥%d available"%Commerce.wallet(Game.flags))
			for id in Devices.PRODUCTS:
				if (id=="pocket")!=(page=="citylist"):continue
				var item:Array=Devices.PRODUCTS[id]
				label(item[0]+"   /   "+item[2])
				if id=="pocket":label("Daichi   “The little dent was already there. Probably.”")
				if id in db.owned:label("Owned")
				elif Devices.pending(id):button(body,"Track delivery",open.bind("delivery"))
				else:
					var buy:=button(body,"Order for ¥%d"%item[1],order.bind(id))
					buy.disabled=Commerce.wallet(Game.flags)<item[1]
		"delivery","pocketbank":
			label("¥%d    ·    Device receipts"%Commerce.wallet(Game.flags))
			if db.orders.is_empty():label("No orders yet.")
			for o in db.orders:
				var left:=int(o.due)-Clock.total_minutes
				var state:="Unpacked" if o.opened else "By the door in Room 102" if left<=0 else "Arriving in %d min"%left
				label("%s    ·    ¥%d    ·    %s"%[Devices.PRODUCTS[o.id][0],o.paid,state])
			button(body,"Shop electronics",open.bind("amazen"))
		"dasheat":
			label("Ren’s kitchen    ·    Delivered straight to your bag")
			for id in Commerce.stock("ramen",Clock.season(),Clock.hour_f()):
				var meal:Dictionary=Commerce.ITEMS[id]
				button(body,"%s    ¥%d"%[meal.name,meal.price],food.bind(id)).disabled=not Commerce.can_buy(Game.flags,id)
		"weather":
			label(Clock.weather_now().capitalize()+" now   ·   "+Clock.clock_text())
			for day in 3:label(["Today","Tomorrow","In two days"][day]+"    "+str(Clock.forecast(Clock.day_index()+day).kind).capitalize())
		"travelhub":
			for mode in ["train","bus"]:
				for route in w.Districts.routes("station",mode):
					label("%s from Minami to %s    ·    %d min    ·    ¥%d"%[mode.capitalize(),w.Districts.title(route.to),route.minutes,route.fare])
		"careerhub":
			for job in w.Districts.JOBS.values():
				label("%s   ·   %02d:00 – %02d:00   ·   ¥%d"%[job.label,job.opens,job.closes,job.pay])
		"messenger":
			if not db.shared.is_empty():
				label(db.shared[0].reply)
				button(body,"See shared picture",shared_picture)
			if Game.flags.get("met_daichi",false):
				label("Daichi    /    Hey, the cardboard dried out. You can still read the ‘home’ bit. Want me to keep it?")
				if not Game.flags.get("kept_sign",false):button(body,"Yeah. Save it for me.",keep_sign)
				else:label("You    /    Yeah. Save it for me.")
			Pocket.messages(w,body)
		"inn":
			label("Sakura Heights    /    "+Clock.date_text())
			label("The umbrella stand outside Komorebi is full. One blue umbrella has a train ticket tucked into its handle." if Clock.raining() else "Fumi has left a tray of cuttings by the flats. Take one, but please bring the blue pot back.")
			button(body,"Read the forecast",open.bind("weather"))
		"calendar":
			var key:=str(Clock.day_index())
			label(Clock.date_text()+"    ·    Today's note")
			var note:=LineEdit.new()
			note.max_length=150
			note.placeholder_text="Something worth remembering…"
			note.text=db.notes.get(key,"")
			body.add_child(note)
			button(body,"Save note",func():db.notes[key]=note.text;notice="Note saved";save();show_page(page))
			for date in db.notes:
				if date!=key:label("Day %d   %s"%[int(date)+1,db.notes[date]])
		"instapic":gallery()
		"wallspace":
			for wall in ["hill","train"]:button(body,"Use "+wall+" wallpaper",wallpaper.bind(wall))
		_:library()

func gallery() -> void:
	var album:Array=w.Life.entries(Game.flags,"photo_memories")
	if album.is_empty():
		label("Take a photo with Pika and it will appear here.")
		return
	photo=posmod(photo,album.size())
	var entry:Dictionary=album[photo]
	var path:String=entry.get("file","")
	label("%s    /    Day %d"%[w.Districts.title(entry.area),int(entry.day)+1])
	if path.begins_with("user://photos/") and path==path.simplify_path() and FileAccess.file_exists(path):
		var image:=Image.load_from_file(path)
		if image and not image.is_empty():
			var view:=TextureRect.new()
			view.texture=ImageTexture.create_from_image(image)
			view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			view.custom_minimum_size.y=220
			body.add_child(view)
	for post in db.shared:
		if post.file==path:label(post.reply)
	if path.begins_with("user://photos/") and FileAccess.file_exists(path) and not db.shared.any(func(p):return p.file==path):
		button(body,"Share with friends in INAKA",share.bind(entry))
	var nav:=row(body)
	button(nav,"Earlier",func():photo-=1;show_page(page))
	button(nav,"Later",func():photo+=1;show_page(page))

func share(entry:Dictionary) -> void:
	if Devices.share_photo(entry):save()
	show_page(page)

func shared_picture() -> void:
	var album:Array=w.Life.entries(Game.flags,"photo_memories")
	for index in album.size():
		if album[index].get("file","")==db.shared[0].file:
			photo=index
			open("instapic")
			return

func toggle_track() -> void:
	w.set_music_enabled(not w.radio_on)
	save()
	show_page(page)

func food(id:String) -> void:
	notice=Commerce.buy(Game.flags,id)
	save()
	show_page(page)

func wallpaper(wall:String) -> void:
	db.wall=wall
	save()
	open("desktop" if not mobile else "wallspace")

func keep_sign() -> void:
	Game.flags.kept_sign=true
	save()
	show_page(page)

const Boards = preload("res://scripts/digital/Boards.gd")
var active_game:=""
var cursor:=0

func library() -> void:
	match page:
		"devices":
			label("Carried phone    /    "+("PearPhone" if db.phone=="pear" else "Samora Leaf"))
			for id in db.owned:
				if id in ["pear","samora"]:
					button(body,"Use "+("PearPhone" if id=="pear" else "Samora Leaf"),select_phone.bind(id)).disabled=id==db.phone
				elif id=="laptop":label("DoorOS laptop   ·   On the desk in Room 102")
				else:button(body,Devices.PRODUCTS[id][0],open.bind(id))
			button(body,"Track deliveries",open.bind("delivery"))
			button(body,"Browse secondhand",open.bind("citylist"))
			button(body,"Browse new devices",open.bind("amazen"))
		"gamevault":
			for id in Boards.TITLES:
				var info:Array=Boards.TITLES[id]
				label(info[1])
				if id in db.downloads:button(body,"Play "+info[0],launch.bind(id))
				else:button(body,"Install free   ·   "+info[0],install.bind(id))
		"gametracker":
			if db.games.is_empty():label("Play your first game to start a record.")
			for id in db.games:
				var game:Dictionary=db.games[id]
				label("%s   ·   %d wins   ·   Best moves   %s"%[Boards.TITLES[id][0],game.wins,str(game.get("best","—"))])
			button(body,"My games",open.bind("games"))
		"play":board_view()
		_:
			if page=="eclipse" and "eclipse" not in db.downloads:
				button(body,"Install ECLIPSE   ·   Free",install.bind("eclipse"))
				return
			if page in Devices.PRODUCTS:
				var header:=row(body)
				var product:=TextureRect.new()
				product.texture=Review.art(Review.ICONS.find(page),1)
				header.add_child(product)
				var brand:=Label.new()
				Porch.headline(brand,36)
				brand.text={"thor":"Caterpillar   /   AYO Thor","pocket":"Pocket   /   Cartridge shelf","shift":"Shift   /   Home"}[page]
				header.add_child(brand)
				if "eclipse" in db.downloads:button(body,"Open ECLIPSE",open.bind("eclipse"))
			if page=="thor":
				var recent:String=db.get("recent","")
				if recent in Boards.TITLES:button(body,"Resume   ·   "+Boards.TITLES[recent][0],launch.bind(recent))
				label("Library")

			if page=="games":
				for id in ["shift","pocket","thor"]:
					if id in db.owned:button(body,Devices.PRODUCTS[id][0],open.bind(id))
				if "eclipse" in db.downloads:button(body,"Open ECLIPSE",open.bind("eclipse"))
			var titles:=grid(3 if page=="shift" else 2 if page=="thor" else 1)
			for id in db.downloads:
				if id not in Boards.TITLES:continue
				var line:=row(titles)
				var b:=button(line,Boards.TITLES[id][0],launch.bind(id),"flower" if id=="garden" else "menu")
				if page=="shift":b.custom_minimum_size.y=135
				if page in ["shift","thor","pocket","eclipse"]:
					var color:String={"shift":"9e473d","thor":"356969","pocket":"5b4066","eclipse":"353e77"}[page]
					b.add_theme_stylebox_override("normal",Porch.surface(Color(color),Color.TRANSPARENT,8))
				if page=="eclipse":button(line,"Unfavorite" if id in db.likes else "Favorite",favorite.bind(id))
			button(body,"Get games on GameVault",open.bind("gamevault"))
			button(body,"Records",open.bind("gametracker"))

func select_phone(id:String) -> void:
	db.phone=id
	save()
	w._open_shop("phone")

func install(id:String) -> void:
	if id not in db.downloads:db.downloads.append(id)
	save()
	show_page(page)

func favorite(id:String) -> void:
	if id in db.likes:db.likes.erase(id)
	else:
		db.likes.append(id)
		db.downloads.erase(id)
		db.downloads.push_front(id)
	save()
	show_page(page)

func launch(id:String) -> void:
	active_game=id
	db.recent=id
	cursor=0
	if not db.games.has(id):db.games[id]={"wins":0,"board":Boards.start(id,false)}
	save()
	open("play")

func restart(hard:bool) -> void:
	cursor=0
	db.games[active_game].board=Boards.start(active_game,hard)
	save()
	show_page("play")

func move(i:int) -> void:
	var game:Dictionary=db.games[active_game]
	var b:Dictionary=game.board
	if b.won:return
	cursor=i
	Boards.play(b,active_game,i)
	if b.won:
		game.wins+=1
		game.best=mini(game.get("best",999999),b.moves)
	save()
	show_page("play")

func board_view() -> void:
	var b:Dictionary=db.games[active_game].board
	var info:Array=Boards.TITLES[active_game]
	label("%s    /    %d moves   %s"%[info[0],b.moves," ·   Cleared!" if b.won else ""])
	label(info[1])
	if not b.won and active_game in Boards.Arcade.TITLES:label(Boards.Arcade.status(b,active_game))
	var tiles:=grid(b.n)
	for i in b.cells.size():
		var value:=int(b.cells[i])
		var caption:=""
		var icon:=""
		match active_game:
			"stars","delivery","word":caption=Boards.Arcade.caption(b,active_game,i)
			"garden":icon="flower" if value else "rain"
			"rush":caption=str(value) if value!=b.cells.size() else ""
			"pairs":caption=["Fox","Owl","Frog","Koi","Cat","Finch","Hare","Pup"][value] if i in b.shown or i in b.matched else "?"
		var tile:=button(tiles,caption,move.bind(i),icon)
		tile.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if icon=="flower" or i in b.matched:tile.add_theme_stylebox_override("normal",Porch.surface(Color("#44765c"),Porch.HONEY,6))
		if i==cursor:first=tile
	var controls:=row(body)
	button(controls,"Pause & return",back)
	button(controls,"New round",restart.bind(false))
	if active_game!="pairs":button(controls,"New hard round",restart.bind(true))
