extends Node2D
## Small bounded cosmetic effects. No textures or external dependencies.
var actor: Node2D
var region: Rect2
var outdoors := false
var wet_steps := false
var wet_left := 12.0
var last_step := Vector2.ZERO
var elapsed := 0.0
var marks: Array[Dictionary] = []
var particles: Array[Vector2] = []
var step_side := 1.0

func setup(p: Node2D, b: Rect2, outside: bool, shoes: bool) -> void:
	actor = p
	region = b
	outdoors = outside
	wet_steps = shoes
	last_step = p.global_position
	z_index = -8
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for i in (10 if Settings.get_v("reduced_weather", false) else 25):
		particles.append(Vector2(rng.randf_range(0, b.size.x), rng.randf_range(0, b.size.y)))

func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	elapsed += delta
	wet_left = maxf(0.0, wet_left - delta)
	if wet_steps and wet_left > 0 and actor.global_position.distance_to(last_step) > 17.0:
		last_step = actor.global_position
		step_side *= -1.0
		marks.append({"at": last_step + Vector2(5 * step_side, 0), "end": elapsed + 3.0})
		if marks.size() > 16: marks.pop_front()
	while not marks.is_empty() and float(marks[0].end) <= elapsed:
		marks.pop_front()
	if outdoors and not Settings.get_v("reduced_motion", false):
		for i in particles.size():
			var p := particles[i] + Vector2((9.0 + i % 4) * delta, (11.0 + i % 7) * delta)
			particles[i] = Vector2(fposmod(p.x, region.size.x), fposmod(p.y, region.size.y))
	queue_redraw()

func _draw() -> void:
	for m in marks:
		var alpha := clampf((float(m.end) - elapsed) / 3.0, 0.0, 1.0) * 0.3
		draw_rect(Rect2(m.at - Vector2(3, 2), Vector2(6, 4)), Color(0.16, 0.23, 0.3, alpha))
	if not outdoors or Clock.raining() or Settings.get_v("reduced_motion", false): return
	var spring := Clock.season() == "Spring"
	var autumn := Clock.season() == "Autumn"
	if not spring and not autumn: return
	var color := Color("#eab4c8") if spring else Color("#c38b56")
	for p in particles:
		var at := (p + region.position).floor()
		draw_rect(Rect2(at, Vector2(3, 2)), color)
		draw_rect(Rect2(at + Vector2(1, 2), Vector2(2, 1)), color.darkened(0.18))
