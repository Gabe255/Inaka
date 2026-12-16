## The player: keyboard / controller (normalized 8-way), tap or click to walk, jog on Shift / RB.
class_name Player3Q
extends Actor3Q

func _physics_process(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() > 0.1:
		target = null
		if sitting:
			sit(false)
	want = v
	jogging = Input.is_action_pressed("jog")
	super(delta)
