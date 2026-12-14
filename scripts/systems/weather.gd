class_name Weather
extends RefCounted
## Weather rules (pure logic, no nodes): kinds, how they change, and their effects
## on fishing and on the look of the world.

enum Kind { CLEAR, CLOUDY, RAIN, STORM }

const IDS: Array[StringName] = [&"clear", &"cloudy", &"rain", &"storm"]
const NAMES: Array[String] = ["Clear", "Cloudy", "Rain", "Storm"]
## Chance of each next weather, by current weather (rows: CLEAR, CLOUDY, RAIN, STORM).
const TRANSITIONS: Array = [
	[0.62, 0.30, 0.08, 0.0],
	[0.35, 0.35, 0.25, 0.05],
	[0.15, 0.35, 0.35, 0.15],
	[0.05, 0.30, 0.55, 0.10],
]
## How long a spell of weather lasts, in game hours.
const DURATION_HOURS: Vector2 = Vector2(3.0, 7.0)

## Bites come this much faster (fish feed more under cloud and in rain).
const BITE_SPEED: Array[float] = [1.0, 1.1, 1.25, 0.85]
## Plant sway (global shader parameter "wind").
const WIND: Array[float] = [0.7, 1.0, 1.6, 3.0]
## Water roughness for shaders/water.gdshader.
const ROUGHNESS: Array[float] = [0.8, 1.0, 1.35, 2.0]
## How much the sky darkens the day (0 = none).
const GLOOM: Array[float] = [0.0, 0.12, 0.25, 0.42]
## Rain strength for the rain overlay.
const RAIN: Array[float] = [0.0, 0.0, 0.6, 1.0]
## Cloud cover for the drifting cloud shadows.
const CLOUDS: Array[float] = [0.2, 0.6, 0.85, 1.0]


static func next(current: Kind, rng: RandomNumberGenerator) -> Kind:
	var weights := PackedFloat32Array(TRANSITIONS[current])
	return rng.rand_weighted(weights) as Kind


static func duration_minutes(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(DURATION_HOURS.x, DURATION_HOURS.y) * 60.0


static func id(kind: Kind) -> StringName:
	return IDS[kind]


static func from_id(weather_id: StringName) -> Kind:
	var index: int = IDS.find(weather_id)
	return Kind.CLEAR if index < 0 else index as Kind


static func display_name(kind: Kind) -> String:
	return NAMES[kind]


## Daylight from 0 (night) to 1 (full day) for an hour of the day (0-24).
static func daylight(hour: float) -> float:
	if hour < 4.5 or hour >= 20.0:
		return 0.0
	if hour < 7.0:
		return smoothstep(4.5, 7.0, hour)
	if hour < 17.0:
		return 1.0
	return 1.0 - smoothstep(17.0, 20.0, hour)


## The world's tint at an hour, before weather: night blue, dawn and dusk warm, day white.
static func sky_color(hour: float) -> Color:
	var night := Color(0.30, 0.34, 0.58)
	var dawn := Color(0.98, 0.78, 0.66)
	var day := Color(1.0, 1.0, 1.0)
	var dusk := Color(1.0, 0.70, 0.55)
	if hour < 4.5 or hour >= 20.5:
		return night
	if hour < 6.0:
		return night.lerp(dawn, smoothstep(4.5, 6.0, hour))
	if hour < 8.0:
		return dawn.lerp(day, smoothstep(6.0, 8.0, hour))
	if hour < 16.5:
		return day
	if hour < 18.5:
		return day.lerp(dusk, smoothstep(16.5, 18.5, hour))
	return dusk.lerp(night, smoothstep(18.5, 20.5, hour))


## The tint with weather gloom applied (rain greys and darkens the day).
static func world_tint(hour: float, kind: Kind) -> Color:
	var tint: Color = sky_color(hour)
	var gloom: float = GLOOM[kind] * daylight(hour)
	var grey := Color(0.62, 0.66, 0.74)
	return tint.lerp(tint * grey, gloom * 2.0).clamp()


## True from dusk to dawn, when lamps and windows are lit.
static func lights_on(hour: float, kind: Kind) -> bool:
	return daylight(hour) < 0.55 or kind == Kind.STORM
