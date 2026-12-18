extends Control

const Porch = preload("res://scripts/ui/Porch.gd")
const ART := "res://assets/world3q/"
var menu := VBoxContainer.new()
var host: Node
var choosing := false
var breeze := 0.0
var petals: Array[ColorRect] = []

func setup(main: Node) -> void:
	host = main
	size = Vector2(1344, 756)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = Porch.theme(25)
	# Build a dusk vignette from street sprites, independent of the save.
	_sprite("skyline", 0, 89, 1.0).modulate = Color("#f3c7be")
	_sprite("heights_garden", 470, 232, 1.6)
	_sprite("heights_garden", 1180, 232, 1.6)
	_sprite("residence", 570, 75, 1.5).modulate = Color("#ffd9c9")
	_sprite("residence_lit", 570, 75, 1.5)
	_sprite("lane_blossom", 1110, 124, 1.8)
	_sprite("bikes", 1155, 587, 1.6)
	_sprite("lane_blossom", 242, 49, 2.28)
	for i in 2:
		var actor := LayeredSprite.new()
		add_child(actor)
		actor.set_appearance(CharacterPresets.make(["player_denim", "player_f"][i]))
		actor.position = Vector2(854 + i*138, 690 - i*12)
		actor.scale = Vector2.ONE * 3
		actor.face("right" if i == 0 else "left")
	for i in 24:
		var petal := ColorRect.new()
		petal.color = Color("#ffe1ce")
		petal.size = Vector2(7,4)
		petal.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(petal)
		petals.append(petal)
	_process(0)
	set_process(not Settings.get_v("reduced_motion", false))
	var board := Panel.new()

	board.size = Vector2(454,612)
	board.add_theme_stylebox_override("panel", Porch.surface(Color("#203b40fa"), Porch.HONEY, 32))
	add_child(board)
	Porch.arrive(board,Vector2(56,72),Vector2(-22,0))
	var mark := Label.new()
	mark.text = "INAKA"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.position = Vector2(0,9)
	mark.size.x = 454
	Porch.headline(mark,148)
	mark.add_theme_color_override("font_shadow_color",Color("#bf6948"))
	mark.add_theme_constant_override("shadow_offset_y",5)
	mark.add_theme_color_override("font_color", Porch.PAPER)
	board.add_child(mark)
	var sub := Label.new()
	sub.text = "桜ハイツ    /    Sakura Heights"
	sub.add_theme_font_size_override("font_size",22)
	sub.position = Vector2(0,164)
	sub.size.x = 454
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Porch.HONEY)
	board.add_child(sub)
	board.add_child(menu)
	menu.position = Vector2(46,228)
	menu.size.x = 362
	menu.add_theme_constant_override("separation", 15)
	_home()

func _sprite(id: String, x: int, y: int, factor: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + id + ".png")
	sprite.centered = false
	sprite.position = Vector2(x,y)
	sprite.scale = Vector2.ONE * factor
	add_child(sprite)
	return sprite

func _draw() -> void:
	for i in 40:
		draw_rect(Rect2(0,i*10,1344,10), Color("#ae819b").lerp(Color("#ffd59d"), i/39.0))
	draw_circle(Vector2(1150,94), 54, Color("#ffe8b1"))
	draw_rect(Rect2(0,300,1344,456), Color("#938685"))
	for y in range(300,756,24):
		draw_line(Vector2(0,y),Vector2(1344,y),Color("#766c74"),2)
		for x in range(y%48,1344,48):
			draw_line(Vector2(x,y),Vector2(x,y+24),Color("#84767a"),2)
	for x in [854,992]:
		draw_set_transform(Vector2(x,687 if x == 854 else 675),0,Vector2(1,0.26))
		draw_circle(Vector2.ZERO,52,Color("#392c454f"))

func _process(delta: float) -> void:
	breeze += delta
	for i in petals.size():
		var y := fmod(i*137 + breeze*(18+i%7), 780)
		petals[i].position = Vector2(505 + fmod(i*233 + y*0.42 + sin(i+y/60)*22, 857), y-10).round()

func _clear() -> void:
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()

func _option(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	Porch.feedback(button)
	button.custom_minimum_size.y = 68
	button.pressed.connect(action,CONNECT_DEFERRED)
	menu.add_child(button)
	if menu.get_child_count() == 1: button.grab_focus()
	return button

func _home() -> void:
	choosing = false
	_clear()
	if Save.exists(0):
		_option("Continue", _resume)
		_option("Replay moving day", _resume.bind(true))
	else:
		_option("Move in · Story intro", _choose)
		_option("Take a walk", _resume)
	_option("Character Studio", func(): get_tree().change_scene_to_file.call_deferred("res://scenes/Studio.tscn"))
	var legacy := _option("Original story · Legacy", func(): host._start(Game.look))
	legacy.add_theme_font_size_override("font_size", 18)

func _choose() -> void:
	choosing = true
	_clear()
	if Game.flags.get("studio_selected",false) and not Game.appearance.is_empty():
		_option("Use my look", host._enter_3q.bind("studio"))
	_option("Play as him", host._enter_3q.bind("boy"))
	_option("Play as her", host._enter_3q.bind("girl"))
	_option("Back", _home)

func _resume(replay:=false) -> void:
	if not Save.exists(0) and Game.appearance.is_empty() and Game.look != "girl":
		Game.appearance = CharacterPresets.make("player_denim").to_dict()
	if Save.exists(0) and Save.load_slot(0).is_empty():
		menu.get_child(0).text = "Save unreadable"
		return
	if replay:Game.replay_moving_day()
	get_tree().change_scene_to_file.call_deferred("res://scenes/Street3Q.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if choosing and event.is_action_pressed("cancel"):
		_home()
		get_viewport().set_input_as_handled()
