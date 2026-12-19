extends Node2D
## Two panes per window. Draw on the floor below the actors and props.
func _ready() -> void:
	z_index = -11
	Clock.minute_changed.connect(_refresh)

func _refresh(_minute: int) -> void:
	queue_redraw()

func _draw() -> void:
	var hour := Clock.hour_f()
	var sun := clampf(minf(hour-6,18.5-hour),0,1)
	var slope := clampf((hour-12)*0.063,-0.32,0.32)
	var strength := sun * (0.21 if not Clock.raining() else 0.05)
	for center in [168,504]:
		for y in range(142,424,4):
			var d := y-142
			var x: int = center + 2*roundi(slope*d/2.0)
			var light := Color("#ffdda0") if hour>15 else Color("#fff1c3")
			light.a = strength * (1.0 - d/300.0)
			if d in [68,72]: continue
			draw_rect(Rect2(x-76,y,72,4),light)
			draw_rect(Rect2(x+4,y,72,4),light)
	if sun < 1:
		for at in [Vector2(166,290),Vector2(506,290)]:
			for i in 5:
				draw_circle(at, 156-22*i, Color(1,0.69,0.36,0.026*(1-sun)))
