extends Node
## The in-game clock. Runs while playing (not on menus or while paused).
## One game day lasts about 18 real minutes. Day/night visuals come in Phase 4.

signal minute_changed(total_minutes: float)
signal hour_changed(hour: int)
signal day_changed(day: int)

const MINUTES_PER_DAY: int = 1440
const START_MINUTE: int = 6 * 60
const REAL_SECONDS_PER_GAME_MINUTE: float = 0.75

## Game minutes since the start of day 1 (00:00).
var total_minutes: float = START_MINUTE
var running: bool = true

var _last_whole_minute: int = START_MINUTE


func _process(delta: float) -> void:
	if not running or not GameManager.in_game or get_tree().paused:
		return
	if not GameManager.is_gameplay_input_allowed(&"fishing"):
		return  # Time stops during dialogue and other blocking moments.
	advance(delta / REAL_SECONDS_PER_GAME_MINUTE)


func advance(minutes: float) -> void:
	if minutes <= 0.0:
		return
	var old_hour: int = get_hour()
	var old_day: int = get_day()
	total_minutes += minutes
	var whole: int = int(total_minutes)
	if whole != _last_whole_minute:
		_last_whole_minute = whole
		minute_changed.emit(total_minutes)
	if get_hour() != old_hour:
		hour_changed.emit(get_hour())
	if get_day() != old_day:
		day_changed.emit(get_day())


func reset() -> void:
	total_minutes = START_MINUTE
	_last_whole_minute = START_MINUTE
	minute_changed.emit(total_minutes)


func get_day() -> int:
	return int(total_minutes / MINUTES_PER_DAY) + 1


func get_hour() -> int:
	return int(fmod(total_minutes, MINUTES_PER_DAY) / 60.0)


## Hour of the day with a fraction: 13.5 = 1:30 PM.
func get_hour_float() -> float:
	return fmod(total_minutes, MINUTES_PER_DAY) / 60.0


func get_minute() -> int:
	return int(fmod(total_minutes, 60.0))


func format_clock() -> String:
	return TimeManager.format_time(total_minutes)


## "Day 2 · 7:05 PM" for a total-minutes value.
static func format_time(minutes: float) -> String:
	var day: int = int(minutes / MINUTES_PER_DAY) + 1
	var of_day: int = int(fmod(minutes, MINUTES_PER_DAY))
	var hour: int = of_day / 60
	var minute: int = of_day % 60
	var suffix: String = "AM" if hour < 12 else "PM"
	var hour_12: int = hour % 12
	if hour_12 == 0:
		hour_12 = 12
	return "Day %d  ·  %d:%02d %s" % [day, hour_12, minute, suffix]


func to_save_data() -> Dictionary:
	return {"total_minutes": total_minutes}


func load_save_data(data: Dictionary) -> void:
	total_minutes = float(data.get("total_minutes", START_MINUTE))
	_last_whole_minute = int(total_minutes)
	minute_changed.emit(total_minutes)
