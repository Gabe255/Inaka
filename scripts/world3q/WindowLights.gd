extends Node2D
## Additive masks inherit the apartment's occlusion fade.
const HOURS := [[17.1,22.5],[18.7,1.4],[18.1,23.3],[17.6,21.7],[18.3,0.3],[19.1,2.0]]

func setup() -> void:
	use_parent_material = true
	for i in HOURS.size():
		var pane := Sprite2D.new()
		var floor_index := i/3
		pane.texture = load("res://assets/world3q/lane_pane%d.png"%floor_index)
		pane.centered = false
		pane.position = Vector2(140*(i%3),0) + (Vector2(46,94) if floor_index==0 else Vector2(106,240))
		pane.use_parent_material = true
		add_child(pane)

func update_hour(hour: float) -> void:
	for i in HOURS.size():
		var start := float(HOURS[i][0])
		var end := float(HOURS[i][1])
		if end<start: end += 24.0
		var h := hour+24.0 if hour<6 else hour
		var intensity := smoothstep(start,start+0.22,h)*(1.0-smoothstep(end,end+0.22,h))
		get_child(i).modulate.a = intensity
