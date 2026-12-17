extends RefCounted

const DISPLAY := preload("res://assets/fonts/jersey10-Jersey10-Regular.ttf")
const BODY := preload("res://assets/fonts/mplusrounded1c-MPLUSRounded1c-Medium.ttf")

static func headline(label: Label, point_size: int) -> void:
	label.add_theme_font_override("font",DISPLAY)
	label.add_theme_font_size_override("font_size",point_size)
	label.add_theme_color_override("font_color",PAPER)

const PINE := Color("#264648")
const PAPER := Color("#fff1d5")
const HONEY := Color("#ffc885")

static func surface(fill: Color, rim: Color, radius := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = rim
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.set_content_margin_all(10)
	s.shadow_color = Color("#261d3533")
	s.shadow_offset = Vector2(0, 4)
	s.shadow_size = 3
	return s

static func theme(font_size := 19) -> Theme:
	var t := Theme.new()
	t.default_font = BODY
	t.set_font_size("font_size", "Button", font_size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var fill := {"normal": PINE, "hover": Color("#3c6965"), "pressed": Color("#804937"), "disabled": Color("#515657")}
		t.set_stylebox(state, "Button", surface(fill[state], Color("#73908a")))
		t.set_color("font_" + ("" if state == "normal" else state + "_") + "color", "Button", PAPER if state != "disabled" else Color("#c6c1b6"))
	t.set_color("font_focus_color", "Button", HONEY)
	var ring := surface(Color.TRANSPARENT, HONEY)
	ring.shadow_size = 0
	ring.shadow_offset = Vector2.ZERO
	ring.set_border_width_all(3)
	t.set_stylebox("focus", "Button", ring)
	return t
