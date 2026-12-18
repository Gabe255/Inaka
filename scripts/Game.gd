extends Node
## Time, weather, story flags and friendships. One game hour = 45 real seconds.

## Time lives in Clock (scripts/core/Clock.gd); these are thin legacy views onto it so older code keeps working.
const HOUR_SECONDS := 45.0
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]

var look := "boy"
var appearance := {}      # CharacterAppearance.to_dict() of the player (empty = use the preset for `look`)
var flags := {}
var hearts := {}          # person id -> closeness (0..10); grows with new shared moments, never decays
var seen := {}            # person id -> [conversation keys already shared] (no daily-talk grind)

## legacy hour: reading gives the clock's hour; writing a later time advances the clock (signals fire once),
## writing an earlier one (tests) just sets the time of day.
var hour: float:
	get: return Clock.hour_f()
	set(v):
		var delta := int(round(v * 60.0)) - Clock.minute_of_day()
		if delta > 0:
			Clock.advance(delta)
		else:
			Clock.set_hour(v)
var day: int:
	get: return Clock.day_index() + 1
var paused: bool:
	get: return Clock.paused
	set(v): Clock.paused = v

## legacy test override: setting rain_from / rain_to pins a rain window for today instead of the forecast
var _rain_pin := false
var _rain_from := 99.0
var _rain_to := 99.0
var rain_from: float:
	get: return _rain_from
	set(v): _rain_from = v; _rain_pin = true
var rain_to: float:
	get: return _rain_to
	set(v): _rain_to = v; _rain_pin = true


func season() -> String:
	return Clock.season()

func raining() -> bool:
	if _rain_pin:
		return hour >= _rain_from and hour < _rain_to
	return Clock.raining()

func clock_text() -> String:
	return Clock.clock_text()

## Sleep to a wake hour. Crosses midnight at most once (asleep at 1 AM, up at 8 AM = same date).
func sleep_until(wake: float) -> void:
	_rain_pin = false
	Clock.sleep_until(wake)

## weights for the day / sunset / night pictures
func blend() -> Vector3:
	var h := hour
	if h < 5.0 or h >= 20.0:
		return Vector3(0, 0, 1)
	if h < 6.5:
		var t := (h - 5.0) / 1.5
		return Vector3(t, 0, 1 - t)
	if h < 16.0:
		return Vector3(1, 0, 0)
	if h < 17.2:
		var t := (h - 16.0) / 1.2
		return Vector3(1 - t, t, 0)
	if h < 18.6:
		return Vector3(0, 1, 0)
	var t := (h - 18.6) / 1.4
	return Vector3(0, 1 - t, t)

## colour to tint people so they sit in the scene's light
func people_tint() -> Color:
	var b := blend()
	var c := Color(1, 1, 1) * b.x + Color(1.0, 0.86, 0.84) * b.y + Color(0.52, 0.5, 0.78) * b.z
	if raining():
		c = c.darkened(0.08)
	c.a = 1.0
	return c

## Closeness grows only from a *new* shared moment (first meeting, a conversation not had before, events).
## Repeating yesterday's chat gives nothing, and staying away takes nothing.
func share_moment(id: String, key: String) -> bool:
	var got: Array = seen.get(id, [])
	if key in got:
		return false
	got.append(key)
	seen[id] = got
	hearts[id] = mini(10, int(hearts.get(id, 0)) + 1)
	return true

func objective() -> String:
	if not flags.get("met_fumi", false):
		return "Find your new place: Sakura Heights"
	if not flags.get("slept_first", false):
		return "Check out your room, then get some sleep"
	if not flags.get("met_hana", false):
		return "Grandma Fumi said to try the café down the ramen street lane"
	return "Explore the neighborhood"

# A replay is transient. The regular game stays in memory, including unknown fields.
var moving_day_return:Dictionary={}

func replay_moving_day() -> void:
	if not moving_day_return.is_empty():return
	moving_day_return={"flags":flags,"clock":Clock.to_dict(),"hearts":hearts,"seen":seen}
	flags={"intro_pending":true,"moving_day_train":true,"w3q_area":"station","w3q_x":768,"w3q_y":420}
	hearts={}
	seen={}
	Clock.total_minutes=1044
	Clock.seed=1247

func restore_after_replay() -> void:
	if moving_day_return.is_empty():return
	flags=moving_day_return.flags
	hearts=moving_day_return.hearts
	seen=moving_day_return.seen
	Clock.from_dict(moving_day_return.clock)
	moving_day_return={}
