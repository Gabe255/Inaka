extends RefCounted
const Porch = preload("res://scripts/ui/Porch.gd")
const Devices = preload("res://scripts/digital/Devices.gd")
const ICON := "res://assets/ui/pocket_"
const APPS := [
	["Mochi","messages","messages"], ["Pika","camera","camera"], ["Hibi","photos","photos"],
	["Michi","map","map"], ["Sora","weather","clear"], ["Oto","music","music"],
	["Nikki","journal","journal"], ["Chirpy","feed","feed"], ["YenGo","bag","wallet"],
	["Tomo","friends","flower"], ["Browser","browser","moon"], ["Devices","device","phone"], ["Games","games","menu"]
]

static func layout(w: Node) -> void:
	var panel: PanelContainer = w.shop_panel
	var mode: String = w.shop_mode
	var phone := mode=="phone"
	var pause := mode=="pause"
	var skin := Porch.surface(Color("#20383e"),Porch.HONEY,20)
	if phone:
		skin = Porch.surface(Color("#273248"),Color("#171625"),42)
		if Devices.data().phone=="samora": skin=Porch.surface(Color("#204346"),Color("#16282d"),18)
		skin.set_border_width_all(9)
	elif pause:
		skin = Porch.surface(Color("#1c343a"),Porch.HONEY,24)
	skin.shadow_size = 12
	skin.shadow_offset = Vector2(0,8)
	skin.shadow_color = Color("#1e152f59")
	skin.set_content_margin_all(20 if phone else 18)
	panel.add_theme_stylebox_override("panel",skin)
	panel.custom_minimum_size = Vector2(424 if phone else 492 if pause else 600,0)
	var at := Vector2(875,58) if phone else Vector2(66,56) if pause else Vector2(372,62)
	if mode=="seeds": at.y = 164
	Porch.arrive(panel,at,Vector2(28,0) if phone else Vector2(-22,0) if pause else Vector2(0,14))
	panel.reset_size.call_deferred()

static func panorama(rows: Control, title: String, sub: String, height: int) -> void:
	var frame := Control.new()
	frame.custom_minimum_size.y = height
	rows.add_child(frame)
	var art := TextureRect.new()
	art.texture = load(ICON+"hill.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heading := Label.new()
	Porch.headline(heading,47)
	heading.text = title
	heading.position = Vector2(14,8)
	var caption := Label.new()
	caption.text = sub
	caption.add_theme_font_size_override("font_size",18)
	caption.position = Vector2(17,58)
	for label in [heading,caption]:
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("#372c43"))
		frame.add_child(label)

static func home(w: Node) -> void:
	var rows: Control = w.shop_content
	var drawer:bool=Devices.data().phone=="samora"
	if drawer:
		panorama(rows,Clock.weather_now().capitalize(), "Samora   /   DroidOS     "+Clock.clock_text(),112)
	else:
		panorama(rows,Clock.clock_text(),"PearOS    "+Clock.date_text(),108)
	var grid := GridContainer.new()
	grid.name = "Apps"
	grid.columns = 2 if drawer else 3
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",4)
	rows.add_child(grid)
	for app in APPS:
		var b := Button.new()
		b.text = app[0]
		b.icon = load(ICON+app[2]+".png")
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width",34)
		b.custom_minimum_size = Vector2(119,83)
		if drawer:
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(180,54)
		b.add_theme_font_size_override("font_size",18)
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		b.add_theme_constant_override("h_separation",2)
		Porch.feedback(b)
		grid.add_child(b)
		b.pressed.connect(w._open_shop.bind(app[1]),CONNECT_DEFERRED)
	var album: Button = w._menu_button(rows,"Memory Lane",w._open_shop.bind("memories"))
	album.icon = load(ICON+"flower.png")
	album.add_theme_constant_override("icon_max_width",34)
	w._menu_button(rows,"Put away",w._close_shop)
	grid.get_child(w.phone_selection).grab_focus()

static func messages(w: Node, rows: Control) -> void:
	var messages:Array=w.Life.messages(Clock.day_index(),Clock.raining())
	if Game.flags.has("last_game_night"):messages.push_front("Daichi: The notebook’s still on your table, right? I want a rematch.")
	var shared:Array=Devices.data().shared
	if not shared.is_empty():messages.push_front(shared[0].reply)
	for text in messages:
		var person: String = text.get_slice(": ",0)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",12)
		rows.add_child(line)
		var portrait := TextureRect.new()
		var head := AtlasTexture.new()
		head.atlas = load("res://assets/characters/sheets/"+person.to_lower()+".png")
		head.region = Rect2(24,0,48,48)
		portrait.texture = head
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.custom_minimum_size = Vector2(60,60)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(portrait)
		var bubble := Label.new()
		bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bubble.add_theme_stylebox_override("normal",Porch.surface(Color("#f7e7cd"),Color("#cfb597"),16))
		bubble.add_theme_color_override("font_color",Porch.PINE)
		bubble.add_theme_font_size_override("font_size",17)
		bubble.text = text
		line.add_child(bubble)
