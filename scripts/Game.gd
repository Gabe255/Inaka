extends Node
## Time, weather, story flags and friendships. One game hour = 45 real seconds.

const HOUR_SECONDS := 45.0
const SEASONS := ["Spring", "Summer", "Fall", "Winter"]
const DAYS_PER_SEASON := 7

var hour := 17.4
var day := 1
var look := "boy"
var flags := {}
var hearts := {}          # person id -> hearts (0..10)
var talked_today := {}    # person id -> true
var rain_from := 20.4
var rain_to := 23.2
var paused := true

func season() -> String:
	return SEASONS[int((day - 1) / DAYS_PER_SEASON) % 4]

func raining() -> bool:
	return hour >= rain_from and hour < rain_to

func _process(d: float) -> void:
	if paused:
		return
	hour += d / HOUR_SECONDS
	if hour >= 24.0:
		hour -= 24.0
		rain_from -= 24.0
		rain_to -= 24.0

func clock_text() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0) / 10 * 10
	var hh := h % 12
	if hh == 0:
		hh = 12
	return "%d:%02d %s" % [hh, m, "AM" if h < 12 else "PM"]

func sleep_until(wake: float) -> void:
	day += 1
	hour = wake
	talked_today.clear()
	if randf() < 0.35:
		rain_from = randf_range(wake + 1.0, 22.0)
		rain_to = rain_from + randf_range(1.5, 4.0)
	else:
		rain_from = 99.0
		rain_to = 99.0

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

func add_heart(id: String) -> bool:
	if talked_today.get(id, false):
		return false
	talked_today[id] = true
	hearts[id] = mini(10, hearts.get(id, 0) + 1)
	return true

func objective() -> String:
	if not flags.get("met_fumi", false):
		return "Find your new place: Sakura Heights"
	if not flags.get("slept_first", false):
		return "Check out your room, then get some sleep"
	if not flags.get("met_hana", false):
		return "Grandma Fumi said to try the café down the ramen street lane"
	return "Explore the neighborhood"
