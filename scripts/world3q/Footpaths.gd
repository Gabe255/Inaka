extends RefCounted
## A single collision source for taps and loaded positions. Grid centres are foot pivots.
const STEP := 16
var grid := AStarGrid2D.new()
var blocks: Array[Rect2] = []
var limits: Rect2
var origin: Vector2i

func setup(world: Node, bounds: Rect2, spawn := Vector2(583,352)) -> void:
	limits = bounds.grow(-14)
	grid.region = Rect2i(Vector2i(bounds.position / STEP), Vector2i(bounds.size / STEP))
	grid.cell_size = Vector2.ONE * STEP
	grid.offset = Vector2(8, 8)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for body in world.get_children():
		if not body is StaticBody2D: continue
		for col in body.get_children():
			if not col is CollisionShape2D or not col.shape is RectangleShape2D: continue
			var size: Vector2 = col.shape.size
			var box := Rect2(body.position + col.position - size / 2, size)
			# Capsule is 26 by 18, with centre four pixels above the feet.
			blocks.append(box.grow_individual(13,5,13,13))
			var padded := box.grow_individual(16,8,16,16)
			grid.fill_solid_region(Rect2i(cell(padded.position), cell(padded.end) - cell(padded.position) + Vector2i.ONE).intersection(grid.region))
	origin = cell(spawn)

func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / STEP).floor())

func walkable(c: Vector2i) -> bool:
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)

func closest(p: Vector2, radius: int) -> Vector2i:
	var centre := cell(p)
	var best := Vector2i.MAX
	var cost := INF
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var c := centre + Vector2i(x,y)
			if not walkable(c): continue
			var d := grid.get_point_position(c).distance_squared_to(p)
			if d < cost:
				best = c
				cost = d
	return best

func recover(p: Vector2) -> Vector2:
	var bounded := p.clamp(limits.position,limits.end)
	var safe := true
	for block in blocks:
		if block.has_point(bounded):
			safe = false
			break
	var c := closest(bounded, 1 if safe else 18)
	if c != Vector2i.MAX and not grid.get_id_path(origin,c).is_empty():
		return bounded if safe else grid.get_point_position(c)
	return grid.get_point_position(origin)

func route(start: Vector2, goal: Vector2, reach := 0.0) -> PackedVector2Array:
	var a := closest(start, 2)
	if a == Vector2i.MAX or not limits.has_point(goal): return []
	var dest := closest(goal + Vector2.DOWN * minf(21,reach/2), 4 if reach > 0 else 1)
	if dest == Vector2i.MAX: return []
	var end := grid.get_point_position(dest)
	if end.distance_to(goal) >= (reach if reach > 0 else 24.0): return []
	var raw := grid.get_point_path(a,dest)
	var path := PackedVector2Array()
	for i in raw.size():
		if i > 0 and i+1 < raw.size() and raw[i]-raw[i-1] == raw[i+1]-raw[i]: continue
		path.append(raw[i])
	return path
