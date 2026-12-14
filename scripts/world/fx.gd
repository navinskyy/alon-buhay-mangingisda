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
