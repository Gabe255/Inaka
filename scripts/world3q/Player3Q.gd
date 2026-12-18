## The player: keyboard / controller (normalized 8-way), tap or click to walk, jog on Shift / RB.
class_name Player3Q
extends Actor3Q

var analog := Vector2.ZERO
var route: Array[Vector2] = []

func _init() -> void:
	walk_speed = 88.0

func cancel_route() -> void:
	route.clear()
	target = null

func follow(points: PackedVector2Array) -> void:
	route.assign(points)
	target = route.pop_front()

func _physics_process(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() < analog.length(): v = analog
	if v.length() > 0.1:
		cancel_route()
		if sitting:
			sit(false)
	want = v
	jogging = Input.is_action_pressed("jog")
	var previous = target
	super(delta)
	if target == null and previous != null and not route.is_empty():
		if position.distance_to(previous) < 10:
			target = route.pop_front()
		else:
			cancel_route()
