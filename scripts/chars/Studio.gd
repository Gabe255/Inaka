## Character Studio: build and preview looks layer by layer. Touch, mouse, keyboard and controller.
## Q/E or LB/RB rotate, Tab or Y cycles animation, +/- zoom, Esc/B goes back.
extends Control

const ANIMS := ["idle", "walk", "jog", "sit", "interact"]
const DIRS := ["down", "left", "up", "right"]
const LOOK_DIR := "user://looks/"
const OPTIONAL_NONE := "—"

var look: CharacterAppearance
var spr: LayeredSprite
var stage: Node2D
var zoom := 4.0
var dir_i := 0
var anim_i := 0
var rows := {}         # slot -> {label: Label, color: Button}
var status: Label
var preset_btn: OptionButton
var first_focus: Control

func _ready() -> void:
	look = CharacterPresets.make("player_m_hd")
	_ui()
	_refresh()
	first_focus.grab_focus.call_deferred()

func _theme_btn(b: Button) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size.y = 34

func _btn(text: String, cb: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.text = text
	_theme_btn(b)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#1f2430")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 16)
	root.offset_left = 16; root.offset_top = 12; root.offset_right = -16; root.offset_bottom = -12
	add_child(root)

	# ---- left: preview
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 560
	root.add_child(left)
	var title := Label.new()
	title.text = "Character Studio"
	title.add_theme_font_size_override("font_size", 28)
	left.add_child(title)
	var view := Panel.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#a8c3a0"); sb.set_corner_radius_all(10)
	view.add_theme_stylebox_override("panel", sb)
	left.add_child(view)
	stage = Node2D.new()
	view.add_child(stage)
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		pts.append(Vector2(cos(a) * 14, sin(a) * 4))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.18)
	stage.add_child(shadow)
	spr = LayeredSprite.new()
	stage.add_child(spr)
	view.resized.connect(func(): stage.position = Vector2(view.size.x / 2, view.size.y * 0.86))
	var ctl := HBoxContainer.new()
	left.add_child(ctl)
	first_focus = _btn("⟲ Turn", func(): _turn(-1), ctl)
	_btn("Turn ⟳", func(): _turn(1), ctl)
	_btn("Anim ▸", func(): _anim(1), ctl)
	_btn("−", func(): _zoom(-1), ctl)
	_btn("+", func(): _zoom(1), ctl)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 16)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(540, 48)
	left.add_child(status)

	# ---- right: presets + layers
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	var top := HBoxContainer.new()
	right.add_child(top)
	preset_btn = OptionButton.new()
	_theme_btn(preset_btn)
	for id in CharacterPresets.ids():
		preset_btn.add_item(CharacterPresets.make(id).display_name)
	preset_btn.item_selected.connect(func(i): look = CharacterPresets.make(CharacterPresets.ids()[i]); _refresh())
	top.add_child(preset_btn)
	var outfit_btn := OptionButton.new()
	_theme_btn(outfit_btn)
	outfit_btn.add_item("Outfit…")
	for o in CharacterPresets.outfits():
		outfit_btn.add_item(o.label)
	outfit_btn.item_selected.connect(func(i):
		if i > 0:
			look.wear(CharacterPresets.outfits()[i - 1]); _refresh()
		outfit_btn.select(0))
	top.add_child(outfit_btn)
	_btn("Random", _randomize, top)
	_btn("Reset", func(): look = CharacterPresets.make(CharacterPresets.ids()[preset_btn.selected]); _refresh(), top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	right.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for slot in CharacterCatalog.slots():
		var r := HBoxContainer.new()
		list.add_child(r)
		var name := Label.new()
		name.text = slot.capitalize().replace("Face Acc", "Glasses").replace("Back Item", "On back")
		name.custom_minimum_size.x = 110
		name.add_theme_font_size_override("font_size", 17)
		r.add_child(name)
		_btn("◀", func(): _cycle(slot, -1), r)
		var lab := Label.new()
		lab.custom_minimum_size.x = 210
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.add_theme_font_size_override("font_size", 17)
		r.add_child(lab)
		_btn("▶", func(): _cycle(slot, 1), r)
		var col := _btn("  color  ", func(): _color(slot, 1), r)
		rows[slot] = {"label": lab, "color": col}

	var bottom := HBoxContainer.new()
	right.add_child(bottom)
	_btn("Use as my look", _use, bottom)
	_btn("Save look", _save_look, bottom)
	_btn("Load look", _load_look, bottom)
	_btn("Check assets", _validate, bottom)
	_btn("Back", _back, bottom)

func _refresh() -> void:
	look.fill_required()
	look.enforce_rules()
	spr.set_appearance(look)
	spr.face(DIRS[dir_i])
	spr.play(ANIMS[anim_i])
	spr.scale = Vector2(zoom, zoom)
	for slot in rows:
		rows[slot].label.modulate.a = 0.45 if look.uses_sheet() else 1.0
		var id := look.get_item(slot)
		var it := CharacterCatalog.item(id)
		rows[slot].label.text = it.get("label", OPTIONAL_NONE) if id != "" else OPTIONAL_NONE
		var cb: Button = rows[slot].color
		var pals: Array = it.get("palettes", [])
		cb.disabled = pals.is_empty()
		var c := look.color(slot)
		var st := StyleBoxFlat.new()
		st.bg_color = c if not pals.is_empty() else Color(0.3, 0.3, 0.35)
		st.set_corner_radius_all(6)
		st.border_color = Color.WHITE; st.set_border_width_all(0)
		var stf := st.duplicate(); stf.set_border_width_all(3)
		cb.add_theme_stylebox_override("normal", st)
		cb.add_theme_stylebox_override("hover", st)
		cb.add_theme_stylebox_override("pressed", st)
		cb.add_theme_stylebox_override("disabled", st)
		cb.add_theme_stylebox_override("focus", stf)
		cb.add_theme_color_override("font_color", Color.BLACK if c.get_luminance() > 0.5 else Color.WHITE)
	status.text = "%s%s · %s · %s · zoom %d×" % [look.display_name if look.display_name != "" else "Custom", " (hand-drawn sheet; change any layer to customize)" if look.uses_sheet() else "", DIRS[dir_i], ANIMS[anim_i], int(zoom)]

## Hand-made sheets are fixed outfits; editing a layer switches to that character's layered version.
func _to_layers() -> void:
	if look.uses_sheet():
		look = CharacterPresets.make_layered(CharacterPresets.ids()[preset_btn.selected])
		status.text = "Switched to the editable layered version."

func _cycle(slot: String, step: int) -> void:
	_to_layers()
	var fam := look.family()
	var opts := CharacterCatalog.items_for(slot, fam)
	if (fam == "hd" and slot != "body") or (fam != "hd" and not CharacterCatalog.required().has(slot)):
		opts.push_front("")
	if opts.is_empty():
		status.text = "No %s pieces drawn for this set yet." % slot
		return
	var i := opts.find(look.get_item(slot))
	var id: String = opts[posmod(i + step, opts.size())]
	if id == "":
		look.items.erase(slot)
	else:
		look.items[slot] = id
	look.colors.erase(slot)
	# a new item that excludes something: the excluded slot is dropped by enforce_rules
	_refresh()

func _color(slot: String, step: int) -> void:
	_to_layers()
	var it := CharacterCatalog.item(look.get_item(slot))
	var pals: Array = it.get("palettes", [])
	if pals.is_empty():
		return
	var cur := look.color(slot).to_html(false)
	var i := -1
	for k in pals.size():
		if Color.html(pals[k]).to_html(false) == cur:
			i = k
	look.colors[slot] = pals[posmod(i + step, pals.size())]
	_refresh()

func _randomize() -> void:
	var a := CharacterAppearance.new()
	a.display_name = "Random"
	for slot in CharacterCatalog.slots():
		var opts := CharacterCatalog.items_for(slot)
		var req := CharacterCatalog.required().has(slot)
		if not req and randf() < (0.35 if slot in ["bottom", "outer"] else 0.7):
			continue
		if opts.is_empty():
			continue
		var id: String = opts.pick_random()
		a.items[slot] = id
		var pals: Array = CharacterCatalog.item(id).get("palettes", [])
		if not pals.is_empty():
			a.colors[slot] = pals.pick_random()
	if a.get_item("bottom") == "" and a.get_item("outer") != "outer_pinafore":
		a.items["bottom"] = CharacterCatalog.items_for("bottom").pick_random()
	a.enforce_rules()
	look = a
	_refresh()

func _turn(s: int) -> void:
	dir_i = posmod(dir_i + s, DIRS.size()); _refresh()

func _anim(s: int) -> void:
	anim_i = posmod(anim_i + s, ANIMS.size()); _refresh()

func _zoom(s: int) -> void:
	zoom = clampf(zoom + s, 2, 7); _refresh()

func _use() -> void:
	Game.appearance = look.to_dict()
	status.text = "Saved as your look (kept in your save file)."

func _save_look() -> void:
	DirAccess.make_dir_recursive_absolute(LOOK_DIR)
	var f := FileAccess.open(LOOK_DIR + "custom.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(look.to_dict(), " "))
	status.text = "Look saved."

func _load_look() -> void:
	var f := FileAccess.open(LOOK_DIR + "custom.json", FileAccess.READ)
	if f == null:
		status.text = "No saved look yet."
		return
	var d = JSON.parse_string(f.get_as_text())
	look = CharacterAppearance.from_dict(d if d is Dictionary else {})
	_refresh()
	status.text = "Look loaded."

func _validate() -> void:
	var p := CharacterCatalog.validate()
	status.text = "Assets OK: %d items, no problems." % CharacterCatalog.data().items.size() if p.is_empty() else "%d problem(s): %s" % [p.size(), "; ".join(p.slice(0, 4))]

func _back() -> void:
	if Game.has_meta("studio_return"):
		Game.remove_meta("studio_return")
		get_tree().change_scene_to_file("res://scenes/Street3Q.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("cancel"):
		_back()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_Q: _turn(-1)
			KEY_E: _turn(1)
			KEY_TAB: _anim(1)
			KEY_EQUAL, KEY_KP_ADD: _zoom(1)
			KEY_MINUS, KEY_KP_SUBTRACT: _zoom(-1)
			KEY_R: _randomize()
			_: return
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_LEFT_SHOULDER: _turn(-1)
			JOY_BUTTON_RIGHT_SHOULDER: _turn(1)
			JOY_BUTTON_Y: _anim(1)
			JOY_BUTTON_X: _randomize()
			_: return
		get_viewport().set_input_as_handled()
