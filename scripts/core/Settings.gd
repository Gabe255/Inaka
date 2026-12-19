extends Node
## Settings + input in one service: player options (saved to user://settings.json), the full action map for
## keyboard / controller / touch, and which device is active (with a debounce so prompts don't flicker).

signal device_changed(kind: String)    # "kb", "pad" or "touch"
signal changed(key: String)

const PATH := "user://settings.json"
var values := {
	"day_length": 45.0,        # real seconds per game hour; relaxed = 90
	"pause_in_menus": true,
	"text_size": 1.0, "ui_scale": 1.0, "type_speed": 1.0,
	"reduced_motion": false, "reference_grade": true, "reduced_weather": false, "high_contrast": false,
	"vol_master": 1.0, "vol_music": 0.8, "vol_ambience": 0.8, "vol_footsteps": 0.8, "vol_ui": 0.8, "vol_dialogue": 0.8,
	"hud_mode": "minimal",     # minimal / full / ambient
	"touch_opacity": 0.8, "touch_size": 1.0, "hide_touch_with_pad": true, "deadzone": 0.2,
	"zoom": 1.75,
}
var device := "kb"
var _last_switch := 0

## action -> [keys..., joypad buttons (int) ..., joypad axis pairs "axis:<id>:<sign>"]
const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, "axis:0:-1"],
	"move_right": [KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, "axis:0:1"],
	"move_up": [KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, "axis:1:-1"],
	"move_down": [KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, "axis:1:1"],
	"interact": [KEY_E, KEY_SPACE, KEY_ENTER, JOY_BUTTON_A],
	"cancel": [KEY_ESCAPE, KEY_BACKSPACE, JOY_BUTTON_B],
	"phone": [KEY_TAB, KEY_P, JOY_BUTTON_Y],
	"inventory": [KEY_I, JOY_BUTTON_X],
	"pause": [KEY_F10, JOY_BUTTON_START],
	"jog": [KEY_SHIFT, JOY_BUTTON_RIGHT_SHOULDER],
	"zoom_in": [KEY_EQUAL, KEY_KP_ADD, JOY_BUTTON_RIGHT_STICK],
	"zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT, JOY_BUTTON_LEFT_STICK],
	"studio": [KEY_F2],          # developer entry: Character Studio
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	register_actions()


func register_actions() -> void:
	for a in ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, float(values["deadzone"]))
		for e in ACTIONS[a]:
			var ev: InputEvent
			if e is String:
				var parts: PackedStringArray = (e as String).split(":")
				ev = InputEventJoypadMotion.new()
				ev.axis = int(parts[1]); ev.axis_value = float(parts[2])
			elif e < 32:   # joypad buttons are 0-20; key codes start at 32 (space)
				ev = InputEventJoypadButton.new(); ev.button_index = e
			else:
				ev = InputEventKey.new(); ev.physical_keycode = e
			if not InputMap.action_has_event(a, ev):
				InputMap.action_add_event(a, ev)
	apply_deadzone()


func apply_deadzone() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		InputMap.action_set_deadzone(a, clampf(float(values["deadzone"]), 0.05, 0.6))


## Remap: replace the keyboard / pad binding of an action (keeps the other device's bindings).
func rebind(action: String, ev: InputEvent) -> void:
	for old in InputMap.action_get_events(action):
		if (old is InputEventKey) == (ev is InputEventKey) and (old is InputEventJoypadButton) == (ev is InputEventJoypadButton):
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, ev)


func _input(e: InputEvent) -> void:
	var k := ""
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventKey or e is InputEventMouseButton:
		k = "kb"
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		k = "pad"
	elif e is InputEventScreenTouch:
		k = "touch"
	if k != "" and k != device and Time.get_ticks_msec() - _last_switch > 400:
		device = k
		_last_switch = Time.get_ticks_msec()
		device_changed.emit(k)


func get_v(k: String, def = null):
	return values.get(k, def)


func set_v(k: String, v) -> void:
	values[k] = v
	save_settings()
	if k == "day_length":
		Clock.hour_seconds = float(v)
	elif k == "deadzone":
		apply_deadzone()
	changed.emit(k)


func load_settings() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f else null
	if d is Dictionary:
		for k in d:
			if values.has(k):
				values[k] = d[k]
	Clock.hour_seconds = float(values["day_length"])


func save_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(values, "\t"))
