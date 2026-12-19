extends RefCounted
## The two-area build can only resume checkpoints it knows how to render.
const ENTRY := {"street": Vector2(583, 348), "room102": Vector2(240, 410)}

static func problem(data: Dictionary) -> String:
	if data.is_empty():
		return "Neither save copy could be read. Both files were kept."
	if data.get("version", 1) > Save.VERSION:
		return "Open this save with a newer version of INAKA."
	var flags: Dictionary = data.story.get("flags", {})
	var area = flags.get("w3q_area", "")
	if not area is String or not ENTRY.has(area):
		return "This save needs the expanded neighborhood build."
	var items = data.story.get("appearance", {}).get("items", {})
	if not items is Dictionary:
		return "The saved outfit could not be read."
	for id in items.values():
		if id != "" and CharacterCatalog.item(str(id)).is_empty():
			return "This outfit needs the expanded neighborhood build."
	return ""


static func position_for(area: String, flags: Dictionary) -> Vector2:
	# Legacy builds only saved door checkpoints. Never spawn inside a prop
	# or outside the map when the saved coordinates are missing or invalid.
	var entry: Vector2 = ENTRY[area]
	var x = flags.get("w3q_x")
	var y = flags.get("w3q_y")
	if not (x is float or x is int) or not (y is float or y is int):
		return entry
	var point := Vector2(x, y)
	return point if point.distance_to(entry) <= 6 else entry
