extends Panel

signal replied(index: int)
const Porch = preload("res://scripts/ui/Porch.gd")
const CAST := ["Fumi", "Daichi", "Mika", "Hana", "Ren"]
var portrait := TextureRect.new()
var speaker := Label.new()
var line := Label.new()
var more := Label.new()
var choices := HBoxContainer.new()

func _ready() -> void:
	theme = Porch.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Porch.surface(Porch.PAPER, Porch.PINE, 22))
	add_child(portrait)
	portrait.position = Vector2(12,12)
	portrait.size = Vector2(132,132)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	for label in [speaker, line, more]:
		add_child(label)
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color", Porch.PINE if label == line else Color("#934b37"))
		label.add_theme_font_size_override("font_size", 24 if label == line else 21)
	Porch.headline(speaker,35)
	speaker.add_theme_color_override("font_color",Color("#95432e"))
	speaker.position = Vector2(158,9)
	line.add_theme_font_size_override("font_size",23)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choices.theme = Porch.theme()
	choices.add_theme_constant_override("separation", 14)
	add_child(choices)
	choices.hide()

func present(text: String, last: bool, options: Array = []) -> void:
	var name_tag := text.get_slice(": ",0)
	var named := name_tag in CAST and ": " in text
	portrait.visible = named
	speaker.visible = named
	if named:
		speaker.text = "Grandma Fumi" if name_tag == "Fumi" else name_tag
		var head := AtlasTexture.new()
		var cast_art := "res://assets/characters/cast/%s.png" % name_tag.to_lower()
		head.atlas = load(cast_art if ResourceLoader.exists(cast_art) else "res://assets/characters/sheets/%s.png" % name_tag.to_lower())
		head.region = Rect2(8,2,48,48) if ResourceLoader.exists(cast_art) else Rect2(24,0,48,48)
		portrait.texture = head
	line.position = Vector2(158,50) if named else Vector2(32,26)
	line.size = Vector2(872 - line.position.x, 0)
	line.text = text.trim_prefix(name_tag + ": ") if named else text
	var height := maxf(156, line.position.y + line.get_minimum_size().y + 20)
	more.text = "Done" if last else "Next  ›"
	more.position = Vector2(885, height - 50)
	more.visible = options.is_empty()
	for button in choices.get_children():
		choices.remove_child(button)
		button.queue_free()
	choices.visible = not options.is_empty()
	if choices.visible:
		choices.position = Vector2(34, height)
		height += 74
		for i in options.size():
			var option := Button.new()
			option.text = options[i]
			option.custom_minimum_size = Vector2(448,56)
			option.pressed.connect(replied.emit.bind(i))
			choices.add_child(option)
		choices.get_child(0).grab_focus()
	size = Vector2(980, height)
	Porch.arrive(self,Vector2(182,690-height),Vector2(0,12))
