class_name DayNight
extends CanvasModulate
## Tints the world by time of day and weather, turns night lights on and off,
## and tunes the region's water (sun glints, waves, clarity).
## Lives under the Game's World node, so it tints the world but not the UI.

## Seconds to blend into a new weather look.
const BLEND_TIME: float = 2.5

var _tint: Color = Color.WHITE
var _water_values: Dictionary = {"roughness": 1.0, "sparkle": 1.0, "clarity": 1.0}
var _lights_on: bool = false
var _light_level: float = 0.0


func _ready() -> void:
	name = "DayNight"
	_tint = target_tint()
	color = _tint
	_light_level = 1.0 if target_lights_on() else 0.0
	_apply_lights()


func _process(delta: float) -> void:
	var k: float = clampf(delta / BLEND_TIME * 3.0, 0.0, 1.0)
	_tint = _tint.lerp(target_tint(), k)
	color = _tint
	_light_level = move_toward(_light_level, 1.0 if target_lights_on() else 0.0, delta / BLEND_TIME)
	_apply_lights()
	_apply_water(k)


func target_tint() -> Color:
	return Weather.world_tint(TimeManager.get_hour_float(), WeatherManager.current)


func target_lights_on() -> bool:
	return Weather.lights_on(TimeManager.get_hour_float(), WeatherManager.current)


func light_level() -> float:
	return _light_level


func _apply_lights() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"night_lights"):
		var light := node as PointLight2D
		if light == null:
			continue
		var flicker: float = 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.006 + light.global_position.x)
		light.energy = float(light.get_meta(&"night_energy", 1.0)) * _light_level * flicker
		light.enabled = _light_level > 0.01


func _apply_water(k: float) -> void:
	var region: Region = GameManager.current_region
	if region == null:
		return
	var water: Sprite2D = region.get_node_or_null(^"Water") as Sprite2D
	if water == null or not (water.material is ShaderMaterial):
		return
	var kind: Weather.Kind = WeatherManager.current
	var day: float = Weather.daylight(TimeManager.get_hour_float())
	var targets: Dictionary = {
		"roughness": Weather.ROUGHNESS[kind],
		"sparkle": day * (0.25 if WeatherManager.is_raining() else (0.6 if kind == Weather.Kind.CLOUDY else 1.0)),
		"clarity": 0.55 if WeatherManager.is_raining() else 1.0,
	}
	var material := water.material as ShaderMaterial
	for key: String in targets.keys():
		_water_values[key] = lerpf(float(_water_values[key]), float(targets[key]), k)
		material.set_shader_parameter(StringName(key), _water_values[key])
