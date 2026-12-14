class_name WeatherOverlay
extends CanvasLayer
## Draws rain, cloud shadows and lightning over the world (below the UI) and
## plays the rain and thunder ambience. Follows the current camera.

const LAYER: int = 5
const BLEND_TIME: float = 3.0

var _rect: ColorRect
var _material: ShaderMaterial
var _values: Dictionary = {"rain": 0.0, "clouds": 0.2, "wind": 1.0}
var _flash: float = 0.0
var _next_flash: float = 6.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "WeatherOverlay"
	layer = LAYER
	_rng.randomize()
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/weather_overlay.gdshader")
	_rect = ColorRect.new()
	_rect.name = "Effects"
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	var kind: Weather.Kind = WeatherManager.current
	_values = {"rain": Weather.RAIN[kind], "clouds": Weather.CLOUDS[kind], "wind": Weather.WIND[kind]}


func _process(delta: float) -> void:
	var kind: Weather.Kind = WeatherManager.current
	var targets: Dictionary = {"rain": Weather.RAIN[kind], "clouds": Weather.CLOUDS[kind], "wind": Weather.WIND[kind]}
	for key: String in targets.keys():
		_values[key] = move_toward(float(_values[key]), float(targets[key]), delta / BLEND_TIME)
		_material.set_shader_parameter(StringName(key), _values[key])
	_material.set_shader_parameter(&"daylight", Weather.daylight(TimeManager.get_hour_float()))
	_update_lightning(delta, kind)
	_material.set_shader_parameter(&"flash", _flash)
	var viewport: Viewport = get_viewport()
	var view_size: Vector2 = viewport.get_visible_rect().size
	_material.set_shader_parameter(&"view_size", view_size)
	var camera: Camera2D = viewport.get_camera_2d()
	if camera != null:
		var center: Vector2 = camera.get_screen_center_position()
		_material.set_shader_parameter(&"world_offset", center - view_size / 2.0)


func _update_lightning(delta: float, kind: Weather.Kind) -> void:
	_flash = maxf(0.0, _flash - delta * 3.0)
	if kind != Weather.Kind.STORM or get_tree().paused:
		return
	_next_flash -= delta
	if _next_flash <= 0.0:
		_flash = 1.0
		_next_flash = _rng.randf_range(5.0, 14.0)
		AudioManager.play_sfx(&"thunder")


## Current rain strength (0-1), for tests.
func rain_level() -> float:
	return float(_values["rain"])
