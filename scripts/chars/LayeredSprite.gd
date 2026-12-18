## Draws a CharacterAppearance as stacked Sprite2D layers that share ONE animation clock.
## Origin of this node = the character's feet (pivot from the catalog), so y-sorting by position works.
## Layer order changes with direction (catalog "order"). Collision is NOT derived from the sprite.
class_name LayeredSprite
extends Node2D

signal anim_finished(anim: String)

const DIRS := ["down", "left", "right", "up"]

var appearance: CharacterAppearance
var dir := "down"
var anim := "idle"
var speed_scale := 1.0
var _t := 0.0
var _blink_at := 2.5
var _layers: Array = []          # [{sprite, slot, part, entry}]
var _cat: Dictionary
var sort_as_actor := false
static var tee_mask: ShaderMaterial

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if appearance == null:
		set_appearance(CharacterAppearance.new())

func set_appearance(a: CharacterAppearance) -> void:
	appearance = a
	appearance.fill_required()
	_build()

## 8-way movement -> 4 art directions. Diagonals use the dominant axis; near-equal leans horizontal so
## sideways walking reads clearly (documented mapping, see docs/IMPLEMENTATION_STATUS.md).
static func dir_from_vector(v: Vector2, current := "down") -> String:
	if v.length() < 0.01:
		return current
	if absf(v.x) >= absf(v.y) * 0.85:
		return "right" if v.x > 0 else "left"
	return "down" if v.y > 0 else "up"

func face(d: String) -> void:
	if d != dir and DIRS.has(d):
		dir = d
		_restack()
		_apply_frame()

func play(a: String) -> void:
	if a != anim:
		anim = a
		_t = 0.0
		_apply_frame()

func _build() -> void:
	for l in _layers:
		l.sprite.queue_free()
	_layers.clear()
	_cat = CharacterCatalog.data()
	if appearance.uses_sheet() and CharacterCatalog.has(appearance.get_item("sheet")):
		_build_sheet(appearance.get_item("sheet"))
		return
	var fam := appearance.family()
	if fam == "hd":
		_cat = CharacterCatalog.sheets()
	var fw: int = _cat.get("frame", [64, 96])[0]
	var fh: int = _cat.get("frame", [64, 96])[1]
	var piv: Array = _cat.get("pivot", [32, 92])
	for slot in CharacterCatalog.slots():
		var id := appearance.get_item(slot)
		if id == "":
			continue
		var missing := not CharacterCatalog.has(id)
		if not missing and CharacterCatalog.family(id) != fam:
			continue
		var legless: bool = slot == "body" and CharacterCatalog.item(appearance.get_item("bottom")).get("hides_legs", false)
		for part in ["main", "front", "detail"]:
			var tex: Texture2D = CharacterCatalog.placeholder() if missing and part == "main" else CharacterCatalog.texture(id, part) if not missing else null
			var short_sleeves: bool = legless and part=="main" and id=="hd_body_m" and appearance.get_item("outer")=="" and appearance.get_item("top")=="hd_top_tee"
			if legless and not short_sleeves and part == "main" and CharacterCatalog.item(id).get("files", {}).has("nolegs"):
				tex = CharacterCatalog.texture(id, "nolegs")
			if tex == null:
				continue
			var s := Sprite2D.new()
			s.texture = tex
			if short_sleeves:
				if not tee_mask:
					tee_mask = ShaderMaterial.new()
					tee_mask.shader = preload("res://scripts/chars/TeeMask.gdshader")
				s.material = tee_mask
			s.centered = false
			s.offset = Vector2(-piv[0], -piv[1])
			s.hframes = int(_cat.get("cols", 10))
			s.vframes = int(_cat.get("rows", 4))
			s.modulate = Color.WHITE if part == "detail" or missing else appearance.color(slot)
			add_child(s)
			_layers.append({"sprite": s, "slot": slot, "part": part, "missing": missing})
	_restack()
	_apply_frame()

## Full body and optional accent layers share the sheet's pivot and timeline.
func _build_sheet(id: String) -> void:
	_cat = CharacterCatalog.sheets()
	var entry := CharacterCatalog.item(id)
	var piv: Array = entry.get("pivot",_cat.pivot)
	for part in entry.files:
		var s := Sprite2D.new()
		s.texture = CharacterCatalog.texture(id, part)
		s.centered = false
		s.offset = Vector2(-piv[0], -piv[1])
		s.hframes = int(_cat.cols)
		s.vframes = int(_cat.rows)
		if part != "main":
			s.modulate = appearance.color(part)
		add_child(s)
		_layers.append({"sprite": s, "slot": "sheet", "part": part, "missing": false})
	_apply_frame()

## z order from the catalog order table for the current direction.
func _restack() -> void:
	if appearance and appearance.uses_sheet():
		return
	var order := CharacterCatalog.order(dir)
	for l in _layers:
		var entry: String = l.slot
		if l.slot == "hair":
			entry = "hair_front" if l.part == "front" else "hair_back"
		elif l.part == "front" and order.has(l.slot + "_f"):
			entry = l.slot + "_f"
		var i := order.find(entry)
		if i < 0:
			i = order.find(l.slot)
		var z := i * 3
		if l.part == "front" and entry == l.slot:
			z += 1            # front drawn right after its own main when the order has no separate front entry
		if l.part == "detail":
			z += 2
			if l.slot == "hair":
				z = order.find("hair_front") * 3 + 2
		l.sprite.z_index = z
		l.sprite.z_as_relative = true
		l.sprite.visible = i >= 0 or l.missing

	# Keep worn items together at the foot pivot in a y-sorted world.
	# The studio still uses the explicit layer indices for previews.
	if sort_as_actor:
		var stack := _layers.duplicate()
		stack.sort_custom(func(a,b): return a.sprite.z_index < b.sprite.z_index)
		for part in stack:
			move_child(part.sprite,-1)
			part.sprite.z_index = 0

func frames_of(a: String) -> Array:
	return _cat.get("anims", {}).get(a, [0])

func _process(delta: float) -> void:
	_t += delta * speed_scale
	if anim == "idle":
		_blink_at -= delta
	_apply_frame()

func _apply_frame() -> void:
	if _layers.is_empty():
		return
	var key := "jog" if anim == "jog" else anim
	var fr := frames_of("walk" if anim == "jog" else anim)
	var fps: float = CharacterCatalog.data().get("fps", {}).get(key, 6.0)
	var idx := int(_t * fps)
	if anim == "interact" and idx >= fr.size():
		idx = fr.size() - 1
		if idx >= 0 and _t * fps >= fr.size() + 0.5:
			anim_finished.emit(anim)
	var col: int = fr[idx % fr.size()]
	if anim == "idle" and _blink_at < 0.0:
		col = frames_of("blink")[0]
		if _blink_at < -0.12:
			_blink_at = randf_range(2.0, 5.0)
	var row: int = _cat.get("directions", {}).get(dir, 0)
	var f := row * int(_cat.get("cols", 10)) + col
	for l in _layers:
		l.sprite.frame = f

func current_frame() -> int:
	return _layers[0].sprite.frame if not _layers.is_empty() else -1

func layer_count() -> int:
	return _layers.size()
