## Built-in looks for the protagonists and the main cast, plus outfits. All original designs.
class_name CharacterPresets
extends RefCounted

const BASE := {"body": "body_a", "face": "face_soft", "eyes": "eyes_iris"}

## Upgrade the display of legacy defaults without rewriting the stored outfit.
static func player(ap: Dictionary, identity: String, flags: Dictionary) -> CharacterAppearance:
	if ap.is_empty():
		return make("player_f" if identity=="girl" else "player_denim")
	var saved := CharacterAppearance.from_dict(ap)
	if identity!="girl" and not flags.get("studio_selected",false) and saved.colors.is_empty() and saved.items.size()==1 and saved.get_item("sheet") in ["sheet_player_m","sheet_player_gold","sheet_player_stride"]:
		return make("player_denim")
	return saved

static func ids() -> Array:
	return ["player_m_hd", "player_m", "player_f", "hana", "mika", "ren", "daichi", "fumi", "player_gold", "player_stride", "player_denim"]

## Mix & match look built from the hand-drawn layer set.
static func make_hd() -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.display_name = "You (he) · mix & match"
	a.items = {"body": "hd_body_m", "shoes": "hd_shoes_sneakers", "top": "hd_top_tee", "outer": "hd_outer_zip_hoodie", "bottom": "hd_bottom_baggy",
		"hair": "hd_hair_messy", "head": "hd_head_headphones"}
	return a

static func _mk(name: String, its: Dictionary, cols: Dictionary) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.display_name = name
	a.items = BASE.duplicate()
	a.items.merge(its, true)
	a.colors = cols
	a.fill_required()
	a.enforce_rules()
	return a

## The director's hand-made sheet for this character if there is one, else the layered look.
static func make(id: String) -> CharacterAppearance:
	if id == "player_m_hd":
		return make_hd()
	if CharacterCatalog.has("sheet_" + id):
		var a := CharacterAppearance.new()
		a.display_name = CharacterCatalog.item("sheet_" + id).label
		a.items = {"sheet": "sheet_" + id}
		return a
	return make_layered(id)

static func make_layered(id: String) -> CharacterAppearance:
	if id == "player_m_hd":
		return make_hd()
	match id:
		"player_m", "player_gold", "player_stride", "player_denim":
			return _mk("You (he)", {"hair": "hair_messy", "top": "top_tee", "outer": "outer_zip_hoodie", "bottom": "bottom_cargo",
				"shoes": "shoes_sneakers", "head": "head_headphones", "back_item": "back_backpack"},
				{"hair": "#1d1b22", "top": "#f4f2ee", "outer": "#2a2a30", "bottom": "#5f6a44", "head": "#26262c"})
		"player_f":
			return _mk("You (she)", {"hair": "hair_bob", "top": "top_sweater", "outer": "outer_coat", "bottom": "bottom_pleated",
				"shoes": "shoes_loafers", "neck": "neck_scarf", "bag": "bag_tote", "face": "face_sharp"},
				{"hair": "#a9adb8", "top": "#e8dcc2", "outer": "#8ea6c4", "bottom": "#2a2a36", "neck": "#bcd8ec", "eyes": "#4a6fa8"})
		"hana":
			return _mk("Hana", {"hair": "hair_long", "top": "top_blouse", "outer": "outer_pinafore", "shoes": "shoes_loafers",
				"head": "head_beret", "clip": "clip_heart", "hand": "hand_can"},
				{"hair": "#f2a7c6", "outer": "#26262c", "head": "#7a4e32", "eyes": "#7a4fa8", "shoes": "#3a2a22"})
		"mika":
			return _mk("Mika", {"hair": "hair_bob", "top": "top_longsleeve", "outer": "outer_zip_hoodie", "bottom": "bottom_slim",
				"shoes": "shoes_sneakers", "head": "head_bows", "hand": "hand_keychain"},
				{"hair": "#d4d8e2", "top": "#7d5aa6", "outer": "#8e8e98", "bottom": "#26262c", "eyes": "#4a6fa8", "head": "#1d1b22"})
		"ren":
			return _mk("Ren", {"hair": "hair_medium", "top": "top_longsleeve", "bottom": "bottom_slim", "apron": "apron_work",
				"shoes": "shoes_sneakers", "head": "head_headband", "back_item": "back_guitar"},
				{"hair": "#2a3566", "top": "#efe6d2", "bottom": "#2a3044", "apron": "#2a3566", "eyes": "#7a4fa8", "shoes": "#5ec8d8"})
		"daichi":
			return _mk("Daichi", {"hair": "hair_spiky", "top": "top_hoodie", "outer": "outer_jacket", "bottom": "bottom_baggy",
				"shoes": "shoes_sneakers", "face_acc": "face_glasses_tinted", "ears": "ear_piercings", "face": "face_sharp"},
				{"hair": "#eeeae2", "top": "#f2c232", "outer": "#e0702e", "bottom": "#26262c"})
		"fumi":
			return _mk("Fumi", {"hair": "hair_wavy", "top": "top_blouse", "outer": "outer_cardigan", "bottom": "bottom_long_skirt",
				"shoes": "shoes_loafers", "face_acc": "face_glasses_round", "bag": "bag_satchel"},
				{"hair": "#cfcfd6", "top": "#8a6a4a", "outer": "#efe2c8", "bottom": "#6c8f6a", "bag": "#7a4e32"})
	return _mk("New", {}, {})

## Each protagonist has a second outfit (benchmark requirement: 2 outfits).
static func outfits() -> Array:
	return [
		Outfit.make("street_m", "Street (zip hoodie)", {"top": "top_tee", "outer": "outer_zip_hoodie", "bottom": "bottom_cargo", "shoes": "shoes_sneakers"},
			{"outer": "#2a2a30", "bottom": "#5f6a44"}),
		Outfit.make("rainy_m", "Rainy day (jacket)", {"top": "top_hoodie", "outer": "outer_jacket", "bottom": "bottom_slim", "shoes": "shoes_boots"},
			{"top": "#9a9aa4", "outer": "#3d5a7a", "bottom": "#2a3044"}),
		Outfit.make("coat_f", "Coat and scarf", {"top": "top_sweater", "outer": "outer_coat", "bottom": "bottom_pleated", "neck": "neck_scarf", "shoes": "shoes_loafers"},
			{"outer": "#8ea6c4"}),
		Outfit.make("casual_f", "Weekend (cropped hoodie)", {"top": "top_crop_hoodie", "outer": "", "bottom": "bottom_slim", "neck": "", "shoes": "shoes_sneakers"},
			{"top": "#9fb7d6", "bottom": "#e8dcc2"}),
	]

static func hd_outfits() -> Array:
	return [
		Outfit.make("hd_street","Street",{"top":"hd_top_tee","bottom":"hd_bottom_baggy","outer":"hd_outer_zip_hoodie","shoes":"hd_shoes_sneakers"},
			{"top":"#ffffff","bottom":"#ffffff","shoes":"#ffffff"}),
		Outfit.make("hd_weekend","Weekend",{"top":"hd_top_tee","bottom":"hd_bottom_baggy","outer":"","shoes":"hd_shoes_sneakers"},
			{"top":"#9ecfca","bottom":"#ccc4dc","shoes":"#ffe3c0"})
	]
