extends Node2D
var t := 0.0
const FISH = preload("res://assets/world3q/lane_koi.png")

func _process(delta: float) -> void:
	if Settings.get_v("reduced_motion",false) and t>0: return
	t += delta
	queue_redraw()

func _draw() -> void:
	for i in 3:
		var phase := t*0.45+i*2.1
		var p := Vector2(109*sin(phase),43*cos(phase)+i*12)
		var angle := Vector2(109*cos(phase),-43*sin(phase)).angle()
		draw_set_transform(p.round(),angle)
		draw_texture(FISH,Vector2(-24,-12),[Color.WHITE,Color("#ffd592"),Color("#ffa673")][i])
		draw_set_transform(Vector2.ZERO)
		var pulse := fposmod(t*0.45+i*0.51,1.0)
		draw_set_transform(Vector2(42+i*41,20-i*44),0,Vector2(1,0.47))
		draw_arc(Vector2.ZERO,26*pulse,0,TAU,20,Color(1,1,0.95,0.6*(1-pulse)),2)
