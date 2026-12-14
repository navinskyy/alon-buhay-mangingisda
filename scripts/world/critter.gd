class_name Critter
extends Node2D
## Ambient wildlife with no gameplay effect: chickens wander and peck,
## butterflies flutter around flowers, seagulls glide across the sky.
##
## Critters hide at night (chickens roost, butterflies sleep); seagulls stay home
## in storms. They read the time and weather from TimeManager when available.

enum Kind { CHICKEN, BUTTERFLY, SEAGULL }

const SHEETS: Dictionary = {
	Kind.CHICKEN: ["res://assets/sprites/critters/chicken.png", 4],
	Kind.BUTTERFLY: ["res://assets/sprites/critters/butterfly.png", 2],
	Kind.SEAGULL: ["res://assets/sprites/critters/seagull.png", 4],
}
const BUTTERFLY_COLORS: Array[Color] = [
	Color(1, 1, 1), Color(0.6, 0.8, 1.6), Color(1.4, 1.3, 0.5), Color(1.3, 0.7, 1.3)]

@export var kind: Kind = Kind.CHICKEN
## How far (px) the critter strays from where it was placed.
@export var roam_radius: float = 40.0

var home: Vector2
var _target: Vector2
var _wait: float = 0.0
var _anim_time: float = 0.0
var _speed: float = 14.0
var _rng := RandomNumberGenerator.new()
var _sprite: Sprite2D
var _shadow: Sprite2D


func _ready() -> void:
	home = position
	_rng.seed = hash(position)
	var sheet: Array = SHEETS[kind]
	_sprite = Sprite2D.new()
	_sprite.texture = load(sheet[0])
	_sprite.hframes = sheet[1]
	add_child(_sprite)
	match kind:
		Kind.CHICKEN:
			_sprite.offset = Vector2(0, -6)
			_speed = 14.0
		Kind.BUTTERFLY:
			_speed = 18.0
			_sprite.modulate = BUTTERFLY_COLORS[_rng.randi() % BUTTERFLY_COLORS.size()]
			z_index = 5
		Kind.SEAGULL:
			_speed = 34.0
			z_index = 20
			_shadow = Sprite2D.new()
			_shadow.texture = _sprite.texture
			_shadow.hframes = sheet[1]
			_shadow.modulate = Color(0, 0, 0, 0.22)
			_shadow.position = Vector2(10, 26)
			_shadow.z_index = -19
			add_child(_shadow)
	_pick_target()
	position = _target if kind == Kind.SEAGULL else position


func _process(delta: float) -> void:
	_anim_time += delta
	visible = _is_out()
	if not visible:
		return
	match kind:
		Kind.CHICKEN:
			_update_chicken(delta)
		Kind.BUTTERFLY:
			_update_butterfly(delta)
		Kind.SEAGULL:
			_update_seagull(delta)


func _is_out() -> bool:
	var hour: float = _hour()
	match kind:
		Kind.CHICKEN:
			return hour >= 5.5 and hour < 19.0
		Kind.BUTTERFLY:
			return hour >= 7.0 and hour < 17.5 and not _is_raining()
		_:
			return hour >= 5.0 and hour < 19.5 and not _is_stormy()


func _hour() -> float:
	var time: Node = get_node_or_null(^"/root/TimeManager")
	if time == null or not time.has_method(&"get_hour_float"):
		return 12.0
	return time.call(&"get_hour_float")


func _is_raining() -> bool:
	var time: Node = get_node_or_null(^"/root/TimeManager")
	return time != null and time.has_method(&"is_raining") and bool(time.call(&"is_raining"))


func _is_stormy() -> bool:
	var time: Node = get_node_or_null(^"/root/TimeManager")
	return time != null and time.has_method(&"is_stormy") and bool(time.call(&"is_stormy"))


func _pick_target() -> void:
	var angle: float = _rng.randf() * TAU
	_target = home + Vector2(cos(angle), sin(angle) * 0.7) * _rng.randf_range(0.2, 1.0) * roam_radius


func _move_towards_target(delta: float) -> bool:
	var to_target: Vector2 = _target - position
	if to_target.length() < 1.0:
		return true
	position += to_target.limit_length(_speed * delta)
	_sprite.flip_h = to_target.x < 0.0
	return false


func _update_chicken(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_sprite.frame = 1 if fmod(_anim_time, 0.9) < 0.3 and _wait < 1.5 else 0  # peck
		return
	if _move_towards_target(delta):
		_wait = _rng.randf_range(1.0, 4.0)
		_pick_target()
	else:
		_sprite.frame = 2 + int(_anim_time * 8.0) % 2


func _update_butterfly(delta: float) -> void:
	_sprite.frame = int(_anim_time * 10.0) % 2
	_sprite.position.y = -8.0 + sin(_anim_time * 5.0) * 2.0
	if _move_towards_target(delta):
		_pick_target()


func _update_seagull(delta: float) -> void:
	var gliding: bool = fmod(_anim_time, 4.0) > 1.6
	_sprite.frame = 1 if gliding else int(_anim_time * 7.0) % 4
	if _shadow != null:
		_shadow.frame = _sprite.frame
		_shadow.flip_h = _sprite.flip_h
	if _move_towards_target(delta):
		_pick_target()
