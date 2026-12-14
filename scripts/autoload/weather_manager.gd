extends Node
## Owns the current weather and changes it every few game hours.
## Pure rules live in Weather (scripts/systems/weather.gd).
##
## Sets the global shader parameter "wind" (plant sway) whenever it changes.

signal weather_changed(kind: Weather.Kind)

var current: Weather.Kind = Weather.Kind.CLEAR
## Game minute (TimeManager.total_minutes) when the weather next changes.
var next_change: float = 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	TimeManager.minute_changed.connect(_on_minute_changed)
	_apply_globals()


func get_id() -> StringName:
	return Weather.id(current)


func is_raining() -> bool:
	return current == Weather.Kind.RAIN or current == Weather.Kind.STORM


func is_stormy() -> bool:
	return current == Weather.Kind.STORM


## The current "wind" global shader value (plant sway).
func wind() -> float:
	return Weather.WIND[current]


func bite_speed() -> float:
	return Weather.BITE_SPEED[current]


## Forces the weather (tests, story events). Lasts a normal spell from now.
func set_weather(kind: Weather.Kind) -> void:
	next_change = TimeManager.total_minutes + Weather.duration_minutes(rng)
	if kind == current:
		return
	current = kind
	_apply_globals()
	weather_changed.emit(current)


func reset() -> void:
	current = Weather.Kind.CLEAR
	next_change = TimeManager.total_minutes + Weather.duration_minutes(rng)
	_apply_globals()
	weather_changed.emit(current)


func _on_minute_changed(total_minutes: float) -> void:
	if next_change <= 0.0:
		next_change = total_minutes + Weather.duration_minutes(rng)
	if total_minutes < next_change:
		return
	var kind: Weather.Kind = Weather.next(current, rng)
	next_change = total_minutes + Weather.duration_minutes(rng)
	if kind != current:
		current = kind
		_apply_globals()
		weather_changed.emit(current)


func _apply_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"wind", Weather.WIND[current])


func to_save_data() -> Dictionary:
	return {"current": String(get_id()), "next_change": next_change}


func load_save_data(data: Dictionary) -> void:
	current = Weather.from_id(StringName(data.get("current", "clear")))
	next_change = float(data.get("next_change", TimeManager.total_minutes + 240.0))
	_apply_globals()
	weather_changed.emit(current)
