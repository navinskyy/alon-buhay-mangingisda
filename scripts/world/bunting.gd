class_name Bunting
extends Node2D
## Banderitas: strings of little triangle flags across the plaza, up only on
## fiesta day. Each string sags between its points and flutters in the wind.

const COLORS: Array[Color] = [Color("e63946"), Color("f2c14e"), Color("2a9d8f"), Color("ffffff"),
	Color("457b9d"), Color("f4a261"), Color("e76f9a")]

## Corners of the strings, in local pixels. Each pair (0-1, 1-2, ...) is a span.
@export var points: PackedVector2Array = PackedVector2Array()
@export var sag: float = 10.0

var _time: float = 0.0


func _ready() -> void:
	z_index = 40  # overhead, above people and roofs
	TimeManager.minute_changed.connect(func(_m: float) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	visible = FiestaManager.is_today()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var wind: float = WeatherManager.wind()
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		draw_rect(Rect2(a + Vector2(-1, -2), Vector2(2, 26)), Color("6b4524"))  # the posts
		draw_rect(Rect2(b + Vector2(-1, -2), Vector2(2, 26)), Color("6b4524"))
		var length: float = a.distance_to(b)
		var flags: int = int(length / 9.0)
		var previous: Vector2 = a
		for k: int in range(1, flags + 1):
			var t: float = float(k) / (flags + 1)
			var at: Vector2 = a.lerp(b, t) + Vector2(0, sin(t * PI) * sag)
			draw_line(previous, at, Color("3a2a1e"), 1.0)
			var flutter: float = sin(_time * (3.0 + wind * 4.0) + k * 1.3) * (1.0 + wind * 2.0)
			var color: Color = COLORS[(k + i * 3) % COLORS.size()]
			draw_colored_polygon(PackedVector2Array([at + Vector2(-3, 0), at + Vector2(3, 0),
				at + Vector2(flutter * 0.5, 7)]), color)
			previous = at
		draw_line(previous, b, Color("3a2a1e"), 1.0)
