class_name FX
extends RefCounted
## Little one-shot effects: dust puffs, water splashes, ripples and leaping fish.
## Each effect frees itself when it's done. Pass the node to add it to (usually
## the region's Entities so it y-sorts with everything else).

const DUST_SAND: Color = Color(0.93, 0.84, 0.64, 0.85)
const DUST_PATH: Color = Color(0.72, 0.55, 0.36, 0.85)
const LEAF: Color = Color(0.45, 0.7, 0.32, 0.9)
const SPRAY: Color = Color(0.92, 0.99, 1.0, 0.95)


static func _burst(parent: Node, at: Vector2, amount: int, color: Color, speed: Vector2, lifetime: float,
		gravity: Vector2, spread: float = 180.0, direction: Vector2 = Vector2.UP) -> CPUParticles2D:
	if parent == null:
		return null
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = lifetime
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = gravity
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([color, Color(color, 0.0)])
	p.color_ramp = fade
	p.position = at
	p.z_index = 1
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## A soft puff at the feet. `kind` is the ground: "sand", "path" or "grass".
static func dust(parent: Node, at: Vector2, kind: String) -> void:
	match kind:
		"sand":
			_burst(parent, at, 5, DUST_SAND, Vector2(6, 14), 0.45, Vector2(0, -6), 70.0)
		"path":
			_burst(parent, at, 4, DUST_PATH, Vector2(5, 12), 0.4, Vector2(0, -5), 70.0)
		"grass":
			_burst(parent, at, 2, LEAF, Vector2(8, 16), 0.35, Vector2(0, 60), 60.0)


## Water thrown up where something hits the surface, with a ripple ring.
static func splash(parent: Node, at: Vector2, big: bool = false) -> void:
	_burst(parent, at, 14 if big else 7, SPRAY, Vector2(18, 42) if big else Vector2(12, 26),
			0.55, Vector2(0, 150), 50.0)
	ripple(parent, at, 14.0 if big else 9.0)


static func ripple(parent: Node, at: Vector2, radius: float) -> void:
	if parent == null:
		return
	var ring := RippleRing.new()
	ring.position = at
	ring.max_radius = radius
	parent.add_child(ring)


## A fish leaping from the water at `from` in an arc to `to` (the angler), spinning.
static func fish_leap(parent: Node, from: Vector2, to: Vector2, texture: Texture2D) -> void:
	if parent == null or texture == null:
		return
	splash(parent, from, true)
	var fish := Sprite2D.new()
	fish.texture = texture
	fish.position = from
	fish.z_index = 30
	parent.add_child(fish)
	var height: float = 26.0 + from.distance_to(to) * 0.25
	var tween: Tween = fish.create_tween()
	tween.tween_method(func(k: float) -> void:
		fish.position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * height)
		fish.rotation = lerpf(-0.6, 0.6, k) * signf(to.x - from.x + 0.01)
		fish.scale = Vector2.ONE * (1.0 + sin(k * PI) * 0.35), 0.0, 1.0, 0.6) \
			.set_trans(Tween.TRANS_SINE)
	tween.tween_property(fish, ^"modulate:a", 0.0, 0.15)
	tween.tween_callback(fish.queue_free)


## A footprint pressed into sand that fades away. `left` alternates the feet.
static func footprint(parent: Node, at: Vector2, facing: Vector2, left: bool) -> void:
	if parent == null:
		return
	var print_node := Footprint.new()
	var side := Vector2(-facing.y, facing.x) * (1.5 if left else -1.5)
	print_node.position = (at + side + Vector2(0, -Footprint.SORT_LIFT)).round()
	print_node.facing = facing
	parent.add_child(print_node)


## The angler holds the catch up over their head for a moment, with sparkles.
## Legendary fish shine gold. `delay` lets the fish's leap land first.
static func hold_up(parent: Node, at: Vector2, texture: Texture2D, legendary: bool, delay: float = 0.6) -> void:
	if parent == null or texture == null:
		return
	var trophy := HeldCatch.new()
	trophy.texture = texture
	trophy.legendary = legendary
	trophy.position = at + Vector2(0, -30)
	trophy.delay = delay
	parent.add_child(trophy)


## A legendary catch: a burst of gold, a warm flash and a quick camera punch-in.
static func legend_burst(parent: Node, at: Vector2) -> void:
	if parent == null:
		return
	_burst(parent, at, 36, Color(1.0, 0.85, 0.35, 1.0), Vector2(40, 90), 0.9, Vector2(0, 40), 180.0)
	_burst(parent, at, 18, Color(1.0, 1.0, 0.9, 1.0), Vector2(20, 50), 1.2, Vector2(0, -10), 180.0)
	var flash_layer := CanvasLayer.new()
	flash_layer.layer = 80
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.97, 0.85, 0.55)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_layer.add_child(flash)
	parent.get_tree().root.add_child(flash_layer)
	var fade: Tween = flash.create_tween()
	fade.tween_property(flash, ^"color:a", 0.0, 0.5)
	fade.tween_callback(flash_layer.queue_free)
	var camera: Camera2D = parent.get_viewport().get_camera_2d()
	if camera != null:
		var base: Vector2 = camera.zoom
		var punch: Tween = camera.create_tween()
		punch.tween_property(camera, ^"zoom", base * 1.12, 0.18).set_trans(Tween.TRANS_SINE)
		punch.tween_interval(0.5)
		punch.tween_property(camera, ^"zoom", base, 0.5).set_trans(Tween.TRANS_SINE)


## A footprint that fades over a few seconds.
class Footprint extends Node2D:
	const LIFE: float = 5.0
	## Sits this far above the feet so y-sorting draws it under whoever stands there.
	const SORT_LIFT: float = 2.0
	var facing: Vector2 = Vector2.DOWN
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		if int(_t * 10.0) % 5 == 0:
			queue_redraw()

	func _draw() -> void:
		var alpha: float = 0.8 * (1.0 - _t / LIFE)
		var ink := Color(0.45, 0.31, 0.17, alpha)
		var at := Vector2(0, SORT_LIFT)
		if absf(facing.x) > absf(facing.y):  # a little sole and a heel
			draw_rect(Rect2(at + Vector2(-2, 0), Vector2(3, 2)), ink)
			draw_rect(Rect2(at + Vector2(2 * signf(facing.x), 0), Vector2(1, 1)), Color(ink, alpha * 0.7))
		else:
			draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 3)), ink)
			draw_rect(Rect2(at + Vector2(-1, 2 * signf(facing.y)), Vector2(1, 1)), Color(ink, alpha * 0.7))


## The catch, held over the angler's head: it rises, bobs, glints and fades.
class HeldCatch extends Node2D:
	const SHOW_TIME: float = 1.8
	var texture: Texture2D
	var legendary: bool = false
	var delay: float = 0.6
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 40
		visible = false

	func _process(delta: float) -> void:
		_t += delta
		if _t < delay:
			return
		visible = true
		if _t > delay + SHOW_TIME:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k: float = _t - delay
		var rise: float = minf(k / 0.2, 1.0)
		var bob: float = roundf(sin(k * 6.0) * 1.0)
		var alpha: float = clampf((SHOW_TIME - k) / 0.3, 0.0, 1.0)
		var at := Vector2(-8, -8 + (1.0 - rise) * 10.0 + bob)
		if legendary:  # a soft golden halo behind it
			for r: int in [14, 10, 7]:
				draw_circle(Vector2(0, at.y + 8), r, Color(1.0, 0.85, 0.35, 0.12 * alpha))
		draw_texture(texture, at.round(), Color(1, 1, 1, alpha))
		var gold := Color(1.0, 0.9, 0.45, alpha) if legendary else Color(1.0, 1.0, 1.0, alpha)
		for i: int in 5:  # twinkling sparkles around it
			var twinkle: float = maxf(0.0, sin(k * 5.0 + i * 1.7))
			if twinkle < 0.3:
				continue
			var spot := Vector2(cos(i * 1.256) * 12.0, sin(i * 1.256) * 8.0 + at.y + 8).round()
			var size: int = 2 if twinkle > 0.8 else 1
			draw_rect(Rect2(spot - Vector2(size / 2, 0), Vector2(size, 1)), gold)
			draw_rect(Rect2(spot - Vector2(0, size / 2), Vector2(1, size)), gold)


## An expanding, fading ring on the water.
class RippleRing extends Node2D:
	var max_radius: float = 10.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta / 0.7
		if _t >= 1.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var r: float = lerpf(2.0, max_radius, _t)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, Color(0.92, 1.0, 1.0, 0.8 * (1.0 - _t)), 1.0)
		draw_arc(Vector2.ZERO, r * 0.55, 0.0, TAU, 14, Color(0.92, 1.0, 1.0, 0.5 * (1.0 - _t)), 1.0)
