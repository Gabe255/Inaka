class_name Figure
extends Node2D
## Placeholder person drawn in code (side view, feet at the origin).
## Swapped for real character art later.

const LOOKS := {
	"boy": {"hair": Color("201e2c"), "style": "messy", "top": Color("2c2a3c"), "inner": Color("f0f0f4"),
		"legs": Color("222030"), "shoes": Color("f0f0f4"), "phones": true, "pack": Color("46707a")},
	"girl": {"hair": Color("60626f"), "style": "bob", "top": Color("58688c"), "inner": Color("c8b096"),
		"legs": Color("3c384c"), "shoes": Color("82593f"), "scarf": Color("aac8ec"), "skirt": Color("3c4058"), "long": 10},
	"fumi": {"hair": Color("dcdce6"), "style": "bun", "top": Color("e4dcc6"), "inner": Color("8a6648"),
		"legs": Color("4a6656"), "shoes": Color("6e4e3a"), "glasses": true, "skirt": Color("4a6656"), "long": 18, "short": 8},
	"hana": {"hair": Color("f0a0b4"), "style": "long", "top": Color("f6f2f0"), "inner": Color("2c2830"),
		"legs": Color("2c2830"), "shoes": Color("5a3a34"), "beret": Color("9a6a52"), "skirt": Color("2c2830"), "long": 12},
	"mika": {"hair": Color("d6dae6"), "style": "bob", "top": Color("c4c6d0"), "inner": Color("6e5a9a"),
		"legs": Color("2a2c3c"), "shoes": Color("f0f0f4"), "skirt": Color("343850"), "bows": true},
	"ren": {"hair": Color("2c3a66"), "style": "tied", "top": Color("2a2a30"), "inner": Color("e8e4dc"),
		"legs": Color("2a2a34"), "shoes": Color("3a3a44"), "band": Color("f4f4f4"), "apron": Color("1c1c22")},
}

var look := {}
var walking := false
var face := 1.0
var _t := 0.0
var _h := 1.0

func setup(id: String) -> Figure:
	look = LOOKS.get(id, LOOKS["boy"])
	_h = 0.97 if id in ["hana", "mika", "girl"] else (0.92 if id == "fumi" else 1.0)
	return self

var _last_key := Vector3.INF
func _process(d: float) -> void:
	_t += d * (9.0 if walking else 2.0)
	scale = Vector2(face * _h, _h) * 1.38
	# redraw only when the pose actually changes (walk phase, or the slow idle breath in small steps)
	var key := Vector3(snappedf(_t, 0.25 if walking else 0.5), 1.0 if walking else 0.0, face)
	if key != _last_key:
		_last_key = key
		queue_redraw()

func _r(rect: Rect2, c: Color, rad := 4.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(rad))
	sb.border_color = c.darkened(0.45)
	sb.set_border_width_all(2)
	draw_style_box(sb, rect)

func _draw() -> void:
	if look.is_empty():
		return
	var sw := sin(_t) * (7.0 if walking else 0.0)
	var bob := (absf(sin(_t)) * -2.0) if walking else sin(_t) * 0.8
	draw_set_transform(Vector2.ZERO)
	# shadow
	draw_circle(Vector2(0, 0), 1.0, Color(0, 0, 0, 0))
	draw_set_transform(Vector2(0, 0), 0, Vector2(1, 0.25))
	draw_circle(Vector2.ZERO, 22, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2(0, bob))
	var legs: Color = look["legs"]
	var shoes: Color = look["shoes"]
	# back leg then front leg
	for k in [-1.0, 1.0]:
		var off: float = sw * k
		var c := legs.darkened(0.25) if k < 0 else legs
		draw_set_transform(Vector2(0, bob - 38), deg_to_rad(off * 2.2), Vector2.ONE)
		_r(Rect2(-5, 0, 10, 34), c, 3)
		_r(Rect2(-5, 30, 15, 8), shoes.darkened(0.15 if k < 0 else 0.0), 3)
	draw_set_transform(Vector2(0, bob))
	if look.has("pack"):
		_r(Rect2(-22, -78, 12, 30), look["pack"], 5)
	var long: int = look.get("long", 0)
	var top: Color = look["top"]
	if look.has("skirt"):
		_r(Rect2(-14, -44, 28, 14 + long * 0.4), look["skirt"], 5)
	_r(Rect2(-13, -82, 26, 46 + long), top, 8)
	_r(Rect2(4, -80, 9, 34), look["inner"], 4)
	if look.has("apron"):
		_r(Rect2(-8, -66, 21, 34), look["apron"], 3)
	if look.has("scarf"):
		_r(Rect2(-15, -86, 30, 11), look["scarf"], 5)
		_r(Rect2(-15, -80, 9, 26), look["scarf"], 4)
	# arm
	draw_set_transform(Vector2(0, bob - 78), deg_to_rad(-sw * 3.0), Vector2.ONE)
	_r(Rect2(-5, 0, 10, 34), top.darkened(0.12), 5)
	_r(Rect2(-4, 31, 8, 7), Color("f6d4bc"), 4)
	draw_set_transform(Vector2(0, bob))
	# head
	var skin := Color("f6d4bc")
	_r(Rect2(-4, -90, 8, 8), skin.darkened(0.1), 3)
	_r(Rect2(-17, -122, 34, 34), skin, 15)
	draw_rect(Rect2(8, -108, 3, 5), Color("2a2438"))
	draw_rect(Rect2(10, -99, 4, 2), Color(0.95, 0.6, 0.6, 0.7))
	if look.get("glasses", false):
		draw_arc(Vector2(10, -105), 5, 0, TAU, 16, Color("8a6a4a"), 1.5)
	var hc: Color = look["hair"]
	match look.get("style", "messy"):
		"messy":
			_r(Rect2(-19, -128, 34, 16), hc, 8)
			_r(Rect2(-20, -120, 14, 24), hc, 6)
			for i in 5:
				_r(Rect2(-18 + i * 7, -131 + (i % 2) * 3, 9, 9), hc, 4)
			_r(Rect2(6, -118, 12, 7), hc, 3)
		"bob":
			_r(Rect2(-19, -128, 36, 16), hc, 9)
			_r(Rect2(-21, -120, 18, 34), hc, 7)
			_r(Rect2(4, -120, 15, 9), hc, 4)
		"long":
			_r(Rect2(-19, -128, 36, 16), hc, 9)
			_r(Rect2(-22, -120, 18, 70), hc, 8)
			_r(Rect2(4, -120, 15, 9), hc, 4)
		"bun":
			_r(Rect2(-19, -126, 36, 14), hc, 9)
			_r(Rect2(-20, -122, 14, 28), hc, 7)
			_r(Rect2(-24, -136, 16, 14), hc, 7)
		"tied":
			_r(Rect2(-19, -127, 36, 14), hc, 8)
			_r(Rect2(-20, -120, 12, 18), hc, 6)
			_r(Rect2(-29, -116, 12, 8), hc, 4)
	if look.has("band"):
		_r(Rect2(-18, -122, 36, 6), look["band"], 2)
	if look.has("beret"):
		_r(Rect2(-22, -136, 40, 13), look["beret"], 7)
	if look.get("bows", false):
		_r(Rect2(10, -126, 8, 6), Color("1e1c26"), 2)
	if look.get("phones", false):
		draw_arc(Vector2(0, -112), 19, PI * 1.08, PI * 1.92, 20, Color("a8a8bc"), 3.0)
		_r(Rect2(-8, -110, 9, 14), Color("8a8aa0"), 4)
	draw_set_transform(Vector2.ZERO)
