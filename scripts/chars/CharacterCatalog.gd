## Loads assets/characters/catalog.json once and caches every texture (no per-frame loads).
## Item ids are stable; unknown ids resolve to a labelled placeholder instead of crashing.
class_name CharacterCatalog
extends RefCounted

const PATH := "res://assets/characters/catalog.json"
const SHEETS := "res://assets/characters/sheets/sheets.json"
const HD := "res://assets/characters/hd/hd.json"              # hand-drawn mix & match layers (same frames as sheets)     # full-body hand-made sheets (fixed outfits)
static var _hd: Dictionary = {}
static var _sheets: Dictionary = {}
static var _data: Dictionary = {}
static var _items: Dictionary = {}
static var _tex: Dictionary = {}
static var _placeholder: Texture2D

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_data = d
		for it in _data.get("items", []):
			_items[it.id] = it
		var sf := FileAccess.open(SHEETS, FileAccess.READ)
		if sf:
			var sd = JSON.parse_string(sf.get_as_text())
			if sd is Dictionary:
				_sheets = sd
				for it in sd.get("items", []):
					_items[it.id] = it
		var hf := FileAccess.open(HD, FileAccess.READ)
		if hf:
			var hd = JSON.parse_string(hf.get_as_text())
			if hd is Dictionary:
				_hd = hd
				for it in hd.get("items", []):
					_items[it.id] = it
	return _data

static func family(id: String) -> String:
	return str(item(id).get("family", "proc"))

static func sheets() -> Dictionary:
	data()
	return _sheets

static func is_sheet(id: String) -> bool:
	return item(id).get("slot", "") == "sheet"

static func item(id: String) -> Dictionary:
	data()
	return _items.get(id, {})

static func has(id: String) -> bool:
	data()
	return _items.has(id)

static func slots() -> Array:
	return data().get("slots", [])

static func required() -> Array:
	return data().get("required", [])

static func items_for(slot: String, fam := "proc") -> Array:
	data()
	var out := []
	for id in _items:
		var it: Dictionary = _items[id]
		if it.slot == slot and str(it.get("family", "proc")) == fam:
			out.append(id)
	return out

static func order(dir: String) -> Array:
	var o: Dictionary = data().get("order", {})
	return o.get("side" if dir == "left" or dir == "right" else dir, [])

static func texture(id: String, part: String) -> Texture2D:
	var it := item(id)
	if it.is_empty():
		return placeholder()
	var files: Dictionary = it.get("files", {})
	if not files.has(part):
		return null
	var key := "%s:%s" % [id, part]
	if not _tex.has(key):
		var t = load(files[part]) if ResourceLoader.exists(files[part]) else null
		_tex[key] = t if t else placeholder()
	return _tex[key]

## Magenta/black checker sheet with an "X" per frame: obviously a missing asset.
static func placeholder() -> Texture2D:
	if _placeholder == null:
		var d := data()
		var fw: int = d.get("frame", [64, 96])[0]
		var fh: int = d.get("frame", [64, 96])[1]
		var cols: int = d.get("cols", 10)
		var rows: int = d.get("rows", 4)
		var img := Image.create(fw * cols, fh * rows, false, Image.FORMAT_RGBA8)
		for y in fh * rows:
			for x in fw * cols:
				var lx := x % fw
				var ly := y % fh
				if lx > 16 and lx < 48 and ly > 20 and ly < 92:
					var on := ((lx / 4) + (ly / 4)) % 2 == 0
					img.set_pixel(x, y, Color(1, 0, 1, 0.85) if on else Color(0, 0, 0, 0.85))
		_placeholder = ImageTexture.create_from_image(img)
	return _placeholder

## Developer import validator: returns a list of human-readable problems (empty = OK).
static func validate() -> Array:
	var probs := []
	var d := data()
	if d.is_empty():
		return ["catalog.json missing or not valid JSON"]
	var fw: int = d.frame[0]
	var fh: int = d.frame[1]
	var want := Vector2i(fw * int(d.cols), fh * int(d.rows))
	var seen := {}
	var known_slots: Array = d.get("slots", [])
	for it in d.get("items", []):
		for k in ["id", "slot", "label", "files", "tint", "license"]:
			if not it.has(k):
				probs.append("%s: missing field '%s'" % [it.get("id", "?"), k])
		if seen.has(it.id):
			probs.append("%s: duplicate id" % it.id)
		seen[it.id] = true
		if not known_slots.has(it.slot):
			probs.append("%s: unknown slot '%s'" % [it.id, it.slot])
		if not Color.html_is_valid(str(it.get("tint", ""))):
			probs.append("%s: bad tint" % it.id)
		if it.get("files", {}).is_empty():
			probs.append("%s: no image files" % it.id)
		for part in it.get("files", {}):
			var path: String = it.files[part]
			if not ResourceLoader.exists(path):
				probs.append("%s: file not found %s" % [it.id, path])
				continue
			var t: Texture2D = load(path)
			if t == null or Vector2i(t.get_size()) != want:
				probs.append("%s/%s: sheet must be %dx%d" % [it.id, part, want.x, want.y])
		for ex in it.get("excludes", []):
			if not known_slots.has(ex):
				probs.append("%s: excludes unknown slot %s" % [it.id, ex])
	for s in d.get("required", []):
		if items_for(s).is_empty():
			probs.append("required slot '%s' has no items" % s)
	probs.append_array(validate_hd(_sheets,_hd))
	return probs

# The cast and modular HD garments share a fixed animation contract.
# Keep this out of _process. "Check assets" and the test suite call it on demand.
static func validate_hd(cast: Dictionary, layers: Dictionary) -> Array:
	var errors := []
	if cast.get("frame") != [96.0,96.0] or cast.get("pivot") != [48.0,92.0] or cast.get("cols") != 9 or cast.get("rows") != 4:
		errors.append("HD sheets need 9 × 4 cells of 96 px with feet at (48,92).")
	if cast.get("directions") != {"down":0.0,"left":1.0,"right":2.0,"up":3.0}:
		errors.append("HD row order must be down, left, right, up.")
	var clips := {"idle":[0.0],"blink":[1.0],"walk":[2.0,3.0,4.0,5.0],"sit":[6.0],"interact":[7.0,8.0]}
	for key in clips:
		if cast.get("anims",{}).get(key) != clips[key]:
			errors.append("Unexpected HD frames for "+key)
	var seen := {}
	for manifest in [cast,layers]:
		if manifest.get("items",[]).is_empty():
			errors.append("Missing HD catalog entries.")
		for entry in manifest.get("items",[]):
			var id: String = entry.get("id","")
			if id.is_empty() or seen.has(id): errors.append("Invalid or repeated HD id "+id)
			seen[id] = true
			if entry.get("files",{}).is_empty(): errors.append("No HD artwork for "+id)
			var compact := id in ["sheet_player_gold","sheet_player_stride","sheet_player_denim"]
			if id=="sheet_player_stride":
				for part in ["main","head","bottom"]:
					var path: String = entry.get("motion",{}).get(part,"")
					if not ResourceLoader.exists(path,"SpriteFrames"):
						errors.append("Missing stride animation for "+part)
			var size := Vector2(576,384) if compact else Vector2(864,384)
			if entry.get("motion",{}).has("main") and (not compact or id=="sheet_player_denim"):
				size=Vector2(1280,384)
				if not ResourceLoader.exists(entry.get("motion",{}).get("main",""),"SpriteFrames"):
					errors.append("Missing animation for "+id)
			if compact and (entry.get("frame") != [64.0,96.0] or entry.get("pivot") != [32.0,92.0]):
				errors.append("Golden hour needs 64 × 96 cells with feet at (32,92).")
			for path in entry.get("files",{}).values():
				var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
				if not tex or tex.get_size()!=size:
					errors.append("%s requires a %s PNG." % [id,size])
	return errors
