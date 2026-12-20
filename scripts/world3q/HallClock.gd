extends Node2D
## Painted on the same two-world-pixel grid as the clock face.
var minute := -1

func _process(_delta: float) -> void:
	var now := Clock.minute_of_day()
	if minute != now:
		minute = now
		queue_redraw()

func _draw() -> void:
	_hand(TAU * minute / 720.0, 6)
	_hand(TAU * minute / 60.0, 9)
	draw_rect(Rect2(-2, -2, 6, 6), Color("603642"))

func _hand(angle: float, radius: int) -> void:
	var direction := Vector2.UP.rotated(angle)
	for step in range(radius + 1):
		var point := (direction * step).round() * 2
		draw_rect(Rect2(point, Vector2(2, 2)), Color("332338"))
