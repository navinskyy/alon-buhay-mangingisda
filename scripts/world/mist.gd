class_name Mist
extends Node2D
## Drifting highland mist: soft banks of cloud that roll slowly across the
## island. Thickest at dawn, thin by midday, back in the evening; heavier on
## cloudy and rainy days.

const BANKS: int = 22

@export var area: Vector2 = Vector2(1280, 800)

var _banks: Array[Dictionary] = []
var _density: float = 0.0


func _ready() -> void:
	z_index = 45  # above trees and roofs, below the UI
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i: int in BANKS:
		_banks.append({"at": Vector2(rng.randf() * area.x, rng.randf() * area.y),
			"radius": rng.randf_range(50.0, 120.0), "speed": rng.randf_range(4.0, 10.0),
			"phase": rng.randf() * TAU})
	_density = target_density()


## 0..1: how misty it should be right now.
static func target_density() -> float:
	var hour: float = TimeManager.get_hour_float()
	var by_hour: float = 0.35
	if hour >= 4.0 and hour < 10.0:
		by_hour = 1.0 - (hour - 4.0) / 8.0  # the dawn mist burns off through the morning
	elif hour >= 10.0 and hour < 16.0:
		by_hour = 0.18
	elif hour >= 16.0 and hour < 20.0:
		by_hour = 0.18 + (hour - 16.0) / 4.0 * 0.3
	if WeatherManager.is_raining() or WeatherManager.current == Weather.Kind.CLOUDY:
		by_hour = minf(1.0, by_hour + 0.25)
	return by_hour


func density() -> float:
	return _density


func _process(delta: float) -> void:
	_density = move_toward(_density, target_density(), delta / 4.0)
	var wind: float = 0.5 + WeatherManager.wind()
	for bank: Dictionary in _banks:
		var at: Vector2 = bank["at"]
		at.x = fposmod(at.x + float(bank["speed"]) * wind * delta, area.x + 240.0)
		bank["at"] = at
	queue_redraw()


func _draw() -> void:
	if _density < 0.02:
		return
	for bank: Dictionary in _banks:
		var at: Vector2 = Vector2(bank["at"]) - Vector2(120, 0)
		var radius: float = float(bank["radius"]) * (0.9 + 0.1 * sin(float(bank["phase"]) + at.x * 0.01))
		for layer: int in 8:  # many faint concentric layers: a soft, cloudy edge
			var k: float = 1.0 - layer * 0.11
			draw_circle(at, radius * k, Color(0.9, 0.93, 0.97, 0.05 * _density))
