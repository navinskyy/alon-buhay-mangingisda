class_name ReefGlow
extends Node2D
## Bioluminescent reef: specks of blue-green light scattered through the water
## that fade in after dusk, pulse slowly and drift a little, like plankton
## lighting up around the coral. Daytime leaves only a faint shimmer.

const COLORS: Array[Color] = [Color(0.45, 1.0, 0.92), Color(0.55, 0.85, 1.0), Color(0.85, 1.0, 0.7)]

@export var radius: float = 80.0
@export var count: int = 40

var _specks: Array[Dictionary] = []
var _level: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	z_index = 1  # above the water, below boats and props
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = add
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(position))
	for i: int in count:
		var angle: float = rng.randf() * TAU
		var dist: float = sqrt(rng.randf()) * radius
		_specks.append({
			"position": Vector2(cos(angle), sin(angle) * 0.7) * dist,
			"phase": rng.randf() * TAU,
			"speed": rng.randf_range(0.6, 1.6),
			"size": rng.randi_range(1, 2),
			"color": COLORS[rng.randi() % COLORS.size()],
		})
	_level = night_level()


## 0 in daylight, 1 at night (follows the same dusk/dawn as the village lamps).
static func night_level() -> float:
	return clampf(1.0 - Weather.daylight(TimeManager.get_hour_float()) * 1.6, 0.0, 1.0)


func level() -> float:
	return _level


func _process(delta: float) -> void:
	_time += delta
	_level = move_toward(_level, night_level(), delta / 3.0)
	queue_redraw()


func _draw() -> void:
	var strength: float = 0.12 + 0.88 * _level
	for speck: Dictionary in _specks:
		var phase: float = float(speck["phase"]) + _time * float(speck["speed"])
		var pulse: float = 0.5 + 0.5 * sin(phase)
		var alpha: float = strength * (0.25 + 0.75 * pulse)
		if alpha < 0.04:
			continue
		var drift := Vector2(sin(phase * 0.3), cos(phase * 0.23)) * 2.0
		var at: Vector2 = (Vector2(speck["position"]) + drift).round()
		var color: Color = speck["color"]
		var size: int = int(speck["size"])
		draw_rect(Rect2(at - Vector2(size, size), Vector2(size * 2 + 1, size * 2 + 1)),
				Color(color, alpha * 0.25 * _level))
		draw_rect(Rect2(at, Vector2(size, size)), Color(color, alpha))
