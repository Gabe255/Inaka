extends Control
## Opening ride. The destination world is already loaded behind this view.
const Porch = preload("res://scripts/ui/Porch.gd")
const CAR := preload("res://assets/world3q/minami_local.png")
var time := 0.0
var scenery := TextureRect.new()
var drops: Array[ColorRect] = []
var caption := Label.new()
var quiet := false

func setup(look: CharacterAppearance, arrive: Callable) -> void:
	size = Vector2(1344,756)
	texture_filter = TEXTURE_FILTER_NEAREST
	theme = Porch.theme(23)
	quiet = Settings.get_v("reduced_motion",false)
	var coach := TextureRect.new()
	coach.texture = CAR
	coach.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coach.size = size
	add_child(coach)
	var window := Control.new()
	window.position = Vector2(113,171)
	window.size = Vector2(1116,254)
	window.clip_contents = true
	add_child(window)
	var outside := AtlasTexture.new()
	outside.atlas = CAR
	outside.region = Rect2(145,215,1382,315)
	scenery.texture = outside
	scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scenery.size = Vector2(1480,338)
	scenery.position.y = -45
	window.add_child(scenery)
	for i in 43:
		var drop := ColorRect.new()
		drop.color = Color(0.82,0.92,1,0.28)
		drop.position = Vector2((i*173)%1116,(i*91)%254)
		drop.size = Vector2(2,4+i%11)
		drop.rotation = -0.18
		window.add_child(drop)
		drops.append(drop)
	var passenger := LayeredSprite.new()
	passenger.set_appearance(look)
	passenger.position = Vector2(450,648)
	passenger.scale = Vector2.ONE*4
	add_child(passenger)
	passenger.face("right")
	passenger.play("sit")
	caption.position = Vector2(58,677)
	caption.add_theme_font_size_override("font_size",26)
	caption.add_theme_color_override("font_color",Porch.PAPER)
	caption.add_theme_constant_override("outline_size",6)
	caption.add_theme_color_override("font_outline_color",Color("#282333"))
	caption.text = "Mum packed two umbrellas. I forgot them both."
	add_child(caption)
	var skip := Button.new()
	skip.text = "Minami Station  ›"
	skip.position = Vector2(1058,666)
	skip.custom_minimum_size = Vector2(240,64)
	add_child(skip)
	skip.pressed.connect(arrive)
	skip.grab_focus()

func _process(delta: float) -> void:
	time += delta
	if time>=4.5: caption.text = "There’s Daichi. He’s waving something made of cardboard."
	if quiet: return
	scenery.position.x = roundf(-360*(1.0-pow(maxf(0,1-time/9),2)))
	for i in drops.size():
		drops[i].position.y = fmod(i*91+time*(26+i%7*13),272)-16
