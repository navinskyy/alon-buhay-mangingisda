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
## Reeling: the hooked fish fights under the surface at bobber_position.
var fighting: bool = false
## 0..1: how hard the fish is pulling right now (bends the rod, shakes the line).
var tension: float = 0.0
## Half-length of the fish's shadow, in pixels (bigger fish, bigger shadow).
var fish_size: float = 4.0
## Which way the fish is swimming (its shadow points this way).
var fish_heading: Vector2 = Vector2.RIGHT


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
	if show_line and fighting:
		_draw_fight(t)
	elif show_line:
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


## The fight: a dark fish shape thrashing just under the surface, the rod tip
## bent toward it and the line pulled straight and trembling.
func _draw_fight(t: float) -> void:
	var fish_at: Vector2 = bobber_position.round()
	var along: Vector2 = fish_heading.normalized() if fish_heading.length() > 0.01 else Vector2.RIGHT
	var across := Vector2(-along.y, along.x)
	var wiggle: float = sin(t * (10.0 + tension * 14.0)) * (0.6 + tension * 1.4)
	var shade := Color(0.02, 0.07, 0.11, 0.75)
	for i: int in range(-int(fish_size), int(fish_size) + 1):  # the body, thickest in the middle
		var k: float = float(i) / maxf(fish_size, 1.0)
		var half: float = maxf(0.5, (1.0 - k * k) * fish_size * 0.38)
		var center: Vector2 = fish_at + along * i + across * (wiggle * (1.0 - k) * 0.5 if i < 0 else 0.0)
		draw_line((center - across * half).round(), (center + across * half).round(), shade, 1.0)
	var foam := Color(0.92, 1.0, 1.0, 0.35 + tension * 0.35)
	for s: float in [-1.0, 1.0]:  # a little V of foam where it cuts the surface
		var from: Vector2 = fish_at + along * (fish_size * 0.6) + across * s * 2.0
		draw_line(from.round(), (from - along * 4.0 + across * s * 3.0).round(), foam, 1.0)
	var tail: Vector2 = fish_at - along * (fish_size + 1.0) + across * wiggle * 1.5
	draw_line(tail.round(), (tail - along * 2.0 + across * 2.0).round(), shade, 1.0)
	draw_line(tail.round(), (tail - along * 2.0 - across * 2.0).round(), shade, 1.0)
	var pull: Vector2 = (fish_at - rod_tip).normalized()
	var bent_tip: Vector2 = (rod_tip + pull * tension * 3.0 + Vector2(0, tension * 3.0)).round()
	draw_line(rod_tip.round(), bent_tip, Color("7d5530"), 1.0)  # the rod's flexing tip
	var shake: Vector2 = Vector2(-pull.y, pull.x) * (0.5 if int(t * 40.0) % 2 == 0 else -0.5) * tension
	var segments: int = maxi(3, int(bent_tip.distance_to(fish_at) / 8.0))
	var previous: Vector2 = bent_tip
	for i: int in range(1, segments + 1):  # taut: no sag, just a tremble in the middle
		var k: float = float(i) / segments
		var point: Vector2 = bent_tip.lerp(fish_at, k) + shake * sin(k * PI) * 2.0
		draw_line(previous, point.round(), LINE_COLOR, 1.0)
		previous = point.round()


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
