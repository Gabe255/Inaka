extends Control

const Porch = preload("res://scripts/ui/Porch.gd")
const RECIPES := ["Drip coffee","Iced latte","Mint tea"]
const STEPS := [["Grounds","Hot water","Coffee"],["Ice","Espresso","Milk"],["Mint leaves","Hot water","Honey"]]
const COLORS := [["#603549","#965138","#c87d48"],["#bde9ec","#804138","#ffdfad"],["#499666","#a6c56c","#ffbd49"]]
const COUNTER := preload("res://assets/ui/brew_counter.png")
const CUPS := [preload("res://assets/ui/brew_0.png"),preload("res://assets/ui/brew_1.png"),preload("res://assets/ui/brew_2.png")]
var world: Node
var recipe: int
var paid: bool
var cup_x := 66.0
var fill := 0.0
var served := false
var guide := Label.new()
var finish: Button
var mint: CheckButton
var auto: Button
var dragging := false

func setup(w: Node, index: int, shift: bool) -> void:
	world = w
	recipe = index
	paid = shift
	texture_filter = TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(540,326)
	mouse_default_cursor_shape = CURSOR_DRAG
	var title := Label.new()
	Porch.headline(title,36)
	title.text = RECIPES[recipe]+("    /    Table two" if paid else "    /    Practice")
	add_child(title)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	guide.position.y = 302
	guide.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(guide)
	var rows: Control = world.shop_content
	if not paid and recipe==2 and world.Commerce.count(Game.flags,"mint")>0:
		mint = CheckButton.new()
		mint.text = "Use garden mint for a tea to take home"
		rows.add_child(mint)
	finish = world._menu_button(rows,"Serve",serve)
	auto = world._menu_button(rows,"Help me pour",assist)
	world._menu_button(rows,"Leave the counter",world._close_shop)
	_update()
	auto.grab_focus()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging: place(event.position.x-roundf((size.x-540)/2))
	elif event is InputEventMouseMotion and dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		place(event.position.x-roundf((size.x-540)/2))
	elif event is InputEventScreenDrag or (event is InputEventScreenTouch and event.pressed):
		place(event.position.x-roundf((size.x-540)/2))

func place(x: float) -> void:
	cup_x = clampf(x,66,474)
	queue_redraw()

func _process(delta: float) -> void:
	if served or fill>=3 or not is_inside_tree() or not world.shop_panel.visible: return
	var axis := Input.get_axis("move_left","move_right")
	if axis!=0: place(cup_x+axis*delta*290)
	advance(delta)

# The saucer, dispenser and serving mat are three real positions on the counter.
# Moving away pauses that step without spilling or resetting a partially filled cup.
func advance(delta: float) -> void:
	if fill>=3: return
	var target: int = [270,474,66][int(fill)]
	if absf(target-cup_x)>31: return
	var before := int(fill)
	fill = minf(before+1,fill+delta*1.15)
	if before!=int(fill): _update()
	queue_redraw()

func _update() -> void:
	if fill<3:
		var i := int(fill)
		guide.text = "Slide or tap  /  "+STEPS[recipe][i]+"   ·   "+["center","right","left"][i]+" saucer"
	else:
		guide.text = "Ready. The little saucer goes with it."
		finish.text = "Serve   +¥420" if paid else "Enjoy your drink"
	finish.disabled = fill<3
	auto.disabled = fill>=3
	if not finish.disabled: finish.grab_focus()

func assist() -> void:
	fill = 3
	place(270)
	_update()

func serve() -> void:
	if served or fill<3 or world.shop_mode!="brew" or not is_inside_tree(): return
	served = true
	world.shop_mode = "work_cafe"
	Clock.paused = world.shop_was_paused or Settings.get_v("pause_in_menus", true)
	if paid:
		world._work_shift("work_cafe")
	elif mint and mint.button_pressed and world.Commerce.count(Game.flags,"mint")>0:
		var count: int = world.Commerce.count(Game.flags,"mint_tea")
		if count >= world.Commerce.STACK_LIMIT:
			world._render_shop("No room for more tea. Your garden mint is still in your bag.")
			return
		world.Commerce.consume(Game.flags,"mint")
		Game.flags.inventory_items.mint_tea = count+1
		world._render_shop("Packed one garden mint tea."+world._commerce_save_note())
	else:
		world._render_shop(["The last drip lands just as the train passes.","Ice clinks against the glass. A little swirl of milk stays on top.","The mint smells like the garden after rain."][recipe])

func _draw() -> void:
	var origin := Vector2(roundf((size.x-540)/2),40)
	draw_texture(COUNTER,origin)
	var cup := origin+Vector2(roundf(cup_x),216)
	if fill<3:
		var x: int = [270,474,66][int(fill)]
		var tip := origin+Vector2(x,89)
		draw_colored_polygon(PackedVector2Array([tip+Vector2(-12,0),tip+Vector2(12,0),tip+Vector2(0,13)]),Porch.HONEY)
		if absf(x-cup_x)<31:
			draw_line(tip+Vector2(0,16),cup-Vector2(0,80),Color(COLORS[recipe][int(fill)]),6)
	draw_texture(CUPS[recipe],cup-Vector2(48,96))
	for i in 3:
		var level := roundf(clampf(fill-i,0,1)*15)*1.2
		if level>0:
			draw_rect(Rect2(cup+Vector2(-18,-15-18*i-level),Vector2(39,level)),Color(COLORS[recipe][i]))
	if fill>=3:
		draw_circle(cup-Vector2(0,81),6,Porch.PAPER)
		for side in [-1,1]:
			draw_line(cup+Vector2(0,-78),cup+Vector2(10*side,-84),Porch.PAPER,4)
