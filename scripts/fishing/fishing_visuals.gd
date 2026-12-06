class_name FishingVisuals
extends Node2D
## Draws everything fishing shows in the world: the cast-power meter, the line,
## the bobber, ripples and the bite bubble. Holds no game state of its own;
## FishingController sets the fields below every frame.

const BOBBER_TEXTURE: Texture2D = preload("res://assets/sprites/fishing/bobber.png")
const BUBBLE_TEXTURE: Texture2D = preload("res://assets/sprites/fishing/bite_bubble.png")
const RIPPLE_TEXTURE: Texture2D = preload("res://assets/sprites/fishing/ripple.png")
const LINE_COLOR: Color = Color(0.957, 0.914, 0.812, 0.85)
const METER_BACK: Color = Color("1a1420")
const METER_FILL: Color = Color("f2c14e")
const METER_FULL: Color = Color("6fbf55")

var rod_tip: Vector2 = Vector2.ZERO
var bobber_position: Vector2 = Vector2.ZERO
## Extra height of the bobber while it flies through the air.
var bobber_height: float = 0.0
var show_line: bool = false
var bobber_dip: bool = false
var show_bubble: bool = false
var bubble_anchor: Vector2 = Vector2.ZERO
## -1 hides the cast meter, otherwise 0..1.
var power: float = -1.0
var meter_anchor: Vector2 = Vector2.ZERO
var ripple_time: float = -1.0


func _ready() -> void:
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if ripple_time >= 0.0:
		ripple_time += delta
		if ripple_time > 0.75:
			ripple_time = -1.0
	queue_redraw()


func start_ripple() -> void:
	ripple_time = 0.0


func _draw() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	if show_line:
		var bob: float = 0.0 if bobber_height > 0.0 else roundf(sin(t * 3.0) * 0.6)
		var dip: float = 2.0 if bobber_dip else 0.0
		var end: Vector2 = (bobber_position + Vector2(0, -bobber_height + bob + dip)).round()
		_draw_line(rod_tip.round(), end + Vector2(0, -3))
		if ripple_time >= 0.0:
			var frame: int = mini(int(ripple_time / 0.25), 2)
			draw_texture_rect_region(RIPPLE_TEXTURE, Rect2(bobber_position.round() + Vector2(-8, -3), Vector2(16, 8)),
					Rect2(frame * 16, 0, 16, 8))
		draw_texture(BOBBER_TEXTURE, end + Vector2(-4, -6))
	if show_bubble:
		var hop: float = roundf(absf(sin(t * 10.0)) * -2.0)
		draw_texture(BUBBLE_TEXTURE, (bubble_anchor + Vector2(-5, -46 + hop)).round())
	if power >= 0.0:
		var origin: Vector2 = (meter_anchor + Vector2(-12, -42)).round()
		draw_rect(Rect2(origin, Vector2(24, 5)), METER_BACK)
		var fill: Color = METER_FULL if power > 0.9 else METER_FILL
		draw_rect(Rect2(origin + Vector2(1, 1), Vector2(roundf(22.0 * power), 3)), fill)


## A slightly sagging line drawn as 1px segments.
func _draw_line(from: Vector2, to: Vector2) -> void:
	var length: float = from.distance_to(to)
	var segments: int = maxi(4, int(length / 6.0))
	var sag: float = clampf(length * 0.12, 1.0, 8.0) if bobber_height <= 0.0 else 0.0
	var previous: Vector2 = from
	for i: int in range(1, segments + 1):
		var k: float = float(i) / segments
		var point: Vector2 = from.lerp(to, k) + Vector2(0, sag * 4.0 * k * (1.0 - k))
		draw_line(previous, point.round(), LINE_COLOR, 1.0)
		previous = point.round()
