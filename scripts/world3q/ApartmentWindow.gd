extends Node2D
## The view is behind the window cutout, so rain cannot fall across the room.
const HILL = preload("res://assets/ui/pocket_hill.png")
var elapsed:=0.0
var landscape := Rect2(98,0,268,144)

func _ready() -> void:
	z_index=-14
	Clock.minute_changed.connect(refresh)
	refresh(0)

func refresh(_minute:int) -> void:
	set_process(Clock.raining() and not Settings.get_v("reduced_motion",false))
	queue_redraw()

func _process(delta:float) -> void:
	elapsed+=delta
	queue_redraw()

func _draw() -> void:
	var h:=Clock.hour_f()
	var night:=h>=19.5 or h<5.5
	var color:=Color("#54578c") if night else Color("#a3bfcd") if Clock.raining() else Color.WHITE
	draw_texture_rect_region(HILL,Rect2(138,30,172,92),landscape,color)
	if night:
		for p in [Vector2(166,106),Vector2(172,106),Vector2(238,98),Vector2(267,104),Vector2(292,112)]:
			draw_rect(Rect2(p,Vector2(3,3)),Color("#ffd88b"))
	if Clock.raining():
		for i in (7 if Settings.get_v("reduced_weather",false) else 27):
			var start:=Vector2(149+i*37%146,34+fposmod(i*19+elapsed*(65+i%4*11),78)).floor()
			draw_line(start,start+Vector2(-2,6),Color("#c3e5ff99"))
