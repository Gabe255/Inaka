extends Node
## The one authoritative calendar. Everything that needs the time asks here.
## Time is kept as whole game minutes since the start of the save (minute 0 = Spring, Day 1, Year 1, 00:00),
## so midnight, day, season and year rollover can never drift or double-count.
## Weather is deterministic per day from the save's seed: the forecast is the simulation, not a guess.

signal minute_changed(total: int)
signal hour_changed(hour: int)
signal day_changed(day: int)        # fires once per new calendar day, also when sleep crosses midnight
signal season_changed(season: String)

const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const DAYS_PER_SEASON := 7          # legacy baseline; a setting can raise it later
const MIN_PER_DAY := 1440

## Real seconds per game hour. 45 is the legacy baseline; "relaxed" is 90.
var hour_seconds := 45.0
var total_minutes := 17 * 60 + 24   # legacy start: 5:24 PM on day 1
var paused := true                  # menus, dialogue, minigames, photos pause time
var seed := 1234
var _acc := 0.0                     # sub-minute real-time accumulator


func _process(d: float) -> void:
	if paused or hour_seconds <= 0.0:
		return
	_acc += d * 60.0 / hour_seconds
	if _acc >= 1.0:
		var n := int(_acc)
		_acc -= n
		advance(n)


## Moves time forward by n minutes, firing hour/day/season signals exactly once each for every boundary crossed.
func advance(n: int) -> void:
	if n <= 0:
		return
	var before := total_minutes
	total_minutes += n
	minute_changed.emit(total_minutes)
	var h0 := int(before / 60)
	var h1 := int(total_minutes / 60)
	if h1 != h0:
		hour_changed.emit(hour_i())
	var d0 := int(before / MIN_PER_DAY)
	var d1 := int(total_minutes / MIN_PER_DAY)
	for k in range(d0 + 1, d1 + 1):
		day_changed.emit(k + 1)
		if k % DAYS_PER_SEASON == 0:
			season_changed.emit(season())


## Jump to a time of day (0..24). If that time is earlier than now, it means tomorrow.
func advance_to_hour(h: float) -> void:
	var target_min := int(round(h * 60.0))
	var now_min := minute_of_day()
	var delta := target_min - now_min
	if delta <= 0:
		delta += MIN_PER_DAY
	advance(delta)


## Sleep until a wake hour: crosses midnight at most once (sleeping at 1 AM until 8 AM stays on the same date).
func sleep_until(wake: float) -> void:
	advance_to_hour(wake)


## Test / legacy helper: set the clock to an hour on the current day without firing day changes.
func set_hour(h: float) -> void:
	total_minutes = day_index() * MIN_PER_DAY + int(round(fposmod(h, 24.0) * 60.0))


func minute_of_day() -> int:
	return total_minutes % MIN_PER_DAY

func hour_f() -> float:
	return minute_of_day() / 60.0

func hour_i() -> int:
	return int(minute_of_day() / 60)

## 0-based day count since the start
func day_index() -> int:
	return int(total_minutes / MIN_PER_DAY)

## 1-based day of the current season, as shown to the player
func day_of_season() -> int:
	return day_index() % DAYS_PER_SEASON + 1

func season_index() -> int:
	return int(day_index() / DAYS_PER_SEASON) % 4

func season() -> String:
	return SEASONS[season_index()]

func year() -> int:
	return int(day_index() / (DAYS_PER_SEASON * 4)) + 1

func clock_text() -> String:
	var h := hour_i()
	var m := minute_of_day() % 60 / 10 * 10
	var hh := h % 12
	if hh == 0:
		hh = 12
	return "%d:%02d %s" % [hh, m, "AM" if h < 12 else "PM"]

func date_text() -> String:
	return "%s %d · Year %d" % [season(), day_of_season(), year()]


# ---- weather -------------------------------------------------------------------------------------
## One forecast per day, the same every time for a given seed: kind + rain window (hours of that day).
## Kinds: clear, cloudy, light_rain, rain, fog, snow (winter), storm (rare, summer/autumn).
func forecast(day_i: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, day_i])
	var s := int(day_i / DAYS_PER_SEASON) % 4
	var roll := r.randf()
	var kind := "clear"
	var wet: float = [0.25, 0.3, 0.3, 0.18][s]
	if roll < wet:
		kind = "light_rain" if r.randf() < 0.5 else "rain"
		if s in [1, 2] and r.randf() < 0.12:
			kind = "storm"
		if s == 3:
			kind = "snow"
	elif roll < wet + 0.25:
		kind = "cloudy"
	elif roll < wet + 0.32:
		kind = "fog"
	var from := r.randf_range(6.0, 21.0)
	var dur := r.randf_range(2.0, 6.0)
	return {"kind": kind, "from": from, "to": from + dur}


## What the sky is doing right now. Rain windows that run past midnight carry into the next day.
func weather_now() -> String:
	var di := day_index()
	var h := hour_f()
	var today := forecast(di)
	var y := forecast(di - 1)
	if y["kind"] in ["light_rain", "rain", "storm", "snow"] and float(y["to"]) > 24.0 and h < float(y["to"]) - 24.0:
		return y["kind"]
	if today["kind"] in ["light_rain", "rain", "storm", "snow"]:
		return today["kind"] if h >= float(today["from"]) and h < float(today["to"]) else "cloudy"
	return today["kind"]

func raining() -> bool:
	return weather_now() in ["light_rain", "rain", "storm"]


func to_dict() -> Dictionary:
	return {"total_minutes": total_minutes, "seed": seed, "hour_seconds": hour_seconds}

func from_dict(d: Dictionary) -> void:
	total_minutes = int(d.get("total_minutes", total_minutes))
	seed = int(d.get("seed", seed))
	hour_seconds = float(d.get("hour_seconds", hour_seconds))
