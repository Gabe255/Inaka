extends Node2D
## A comparison at gameplay scale, using the same sheet renderer and street textures.
var neighbor := LayeredSprite.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * 2
	_art("heights_flats",Vector2(18,-38))
	_art("lane_cuttings",Vector2(119,-18))
	_art("lane_lamp",Vector2(-115,32))
	_art("lane_petals",Vector2(-75,36))
	_art("lane_bed1",Vector2(112,54))
	add_child(neighbor)
	neighbor.set_appearance(CharacterPresets.make("fumi"))
	neighbor.position = Vector2(53,0)

func _art(id: String,p: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/world3q/"+id+".png")
	sprite.position = p-Vector2(0,sprite.texture.get_height()/2)
	add_child(sprite)

func _draw() -> void:
	var tiles := preload("res://assets/world3q/lane_tiles.png")
	for x in range(-5,5):
		for y in range(-3,5):
			draw_texture_rect_region(tiles,Rect2(32*x,32*y,32,32),Rect2(posmod(x+3*y,8)*32,32 if y<1 else 64,32,32))
	draw_ellipse_shadow()

func draw_ellipse_shadow() -> void:
	draw_set_transform(Vector2(53,0),0,Vector2(1,0.3))
	draw_circle(Vector2.ZERO,17,Color("#25182f44"))
