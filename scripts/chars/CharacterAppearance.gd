## A whole look: one item id per slot (or none) plus a tint per slot. Versioned and validated on load.
class_name CharacterAppearance
extends Resource

const VERSION := 1

@export var display_name := ""
@export var items: Dictionary = {}     # slot -> item id
@export var colors: Dictionary = {}    # slot -> "#rrggbb"

func duplicate_look() -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.display_name = display_name
	a.items = items.duplicate()
	a.colors = colors.duplicate()
	return a

func get_item(slot: String) -> String:
	return str(items.get(slot, ""))

func color(slot: String) -> Color:
	if colors.has(slot) and Color.html_is_valid(str(colors[slot])):
		return Color.html(colors[slot])
	var it := CharacterCatalog.item(get_item(slot))
	return Color.html(it.get("tint", "#ffffff")) if not it.is_empty() else Color.WHITE

## Apply an outfit (a partial look) over this one.
func wear(outfit: Outfit) -> void:
	for s in outfit.items:
		if outfit.items[s] == "":
			items.erase(s)
		else:
			items[s] = outfit.items[s]
	for s in outfit.colors:
		colors[s] = outfit.colors[s]
	enforce_rules()

## Drop items that another worn item excludes (e.g. a pinafore replaces the bottom).
func enforce_rules() -> void:
	for s in items.keys():
		var it := CharacterCatalog.item(get_item(s))
		for ex in it.get("excludes", []):
			items.erase(ex)

func to_dict() -> Dictionary:
	return {"v": VERSION, "name": display_name, "items": items.duplicate(), "colors": colors.duplicate()}

## Unknown ids / slots are dropped; required slots fall back to the first catalog item. Returns notes on what was fixed.
static func from_dict(d: Dictionary) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.display_name = str(d.get("name", ""))
	var known := CharacterCatalog.slots()
	var its = d.get("items", {})
	if its is Dictionary:
		for s in its:
			var id := str(its[s])
			var it := CharacterCatalog.item(id)
			if (known.has(s) or s == "sheet") and not it.is_empty() and it.slot == s:
				a.items[s] = id
	var cs = d.get("colors", {})
	if cs is Dictionary:
		for s in cs:
			if known.has(s) and Color.html_is_valid(str(cs[s])):
				a.colors[s] = str(cs[s])
	a.fill_required()
	a.enforce_rules()
	return a

func uses_sheet() -> bool:
	return get_item("sheet") != ""

## "hd" = the hand-drawn layer set, "proc" = the code-drawn set. Layers of different sets never mix.
func family() -> String:
	return CharacterCatalog.family(get_item("body")) if get_item("body") != "" else "proc"

func fill_required() -> void:
	if uses_sheet():
		return
	if family() == "hd":
		for s in items.keys():
			if CharacterCatalog.family(get_item(s)) != "hd":
				items.erase(s)
		return
	for s in CharacterCatalog.required():
		if get_item(s) == "":
			var opts := CharacterCatalog.items_for(s)
			if not opts.is_empty():
				items[s] = opts[0]
