class_name LighthouseBeacon
extends Node2D
## The lighthouse lamp. Once Tatay Ramon's lamp is repaired (quest
## q_parola_ilaw), it shines from dusk to dawn and in storms: a warm glow and a
## long beam sweeping slowly around the sea.

const REPAIR_QUEST: StringName = &"q_parola_ilaw"
## Seconds per full turn of the beam.
const TURN_TIME: float = 9.0

var _beam: Sprite2D
var _glow: PointLight2D
var _level: float = 0.0


func _ready() -> void:
	z_index = 40
	_beam = Sprite2D.new()
	_beam.texture = load("res://assets/sprites/fx/beam.png")
	_beam.centered = false
	_beam.offset = Vector2(0, -20)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_beam.material = add
	add_child(_beam)
	_glow = PointLight2D.new()
	_glow.texture = load("res://assets/lights/glow.tres")
	_glow.texture_scale = 2.5
	_glow.color = Color(1.0, 0.92, 0.65)
	add_child(_glow)
	_apply()


func is_lit() -> bool:
	return QuestManager.is_done(REPAIR_QUEST) \
			and Weather.lights_on(TimeManager.get_hour_float(), WeatherManager.current)


func _process(delta: float) -> void:
	_level = move_toward(_level, 1.0 if is_lit() else 0.0, delta / 2.0)
	_beam.rotation = fmod(Time.get_ticks_msec() / 1000.0, TURN_TIME) / TURN_TIME * TAU
	_apply()


func _apply() -> void:
	_beam.visible = _level > 0.01
	_beam.modulate.a = _level
	_glow.enabled = _level > 0.01
	_glow.energy = 1.2 * _level
