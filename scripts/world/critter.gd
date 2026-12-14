class_name Critter
extends Node2D
## Ambient wildlife with no gameplay effect: chickens wander and peck,
## butterflies flutter around flowers, seagulls glide across the sky.
##
## Critters hide at night (chickens roost, butterflies sleep); seagulls stay home
## in storms. They read TimeManager and WeatherManager when those exist.

enum Kind { CHICKEN, BUTTERFLY, SEAGULL, FISH, HERON, FIREFLY, DOLPHIN }

const SHEETS: Dictionary = {
	Kind.CHICKEN: ["res://assets/sprites/critters/chicken.png", 4],
	Kind.BUTTERFLY: ["res://assets/sprites/critters/butterfly.png", 2],
	Kind.SEAGULL: ["res://assets/sprites/critters/seagull.png", 4],
	Kind.FISH: ["res://assets/sprites/fish/fish_galunggong.png", 1],
	Kind.HERON: ["res://assets/sprites/critters/heron.png", 2],
	Kind.FIREFLY: ["res://assets/sprites/fx/sparkle.png", 4],
	Kind.DOLPHIN: ["res://assets/sprites/critters/dolphin.png", 1],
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
		Kind.HERON:
			_speed = 6.0
			_sprite.offset = Vector2(0, -10)
		Kind.FIREFLY:
			_speed = 10.0
			_sprite.modulate = Color(1.0, 1.0, 0.55, 1.0)
			_sprite.scale = Vector2(0.5, 0.5)
			z_index = 26
			var glow := PointLight2D.new()
			glow.texture = load("res://assets/lights/glow.tres")
			glow.texture_scale = 0.5
			glow.color = Color(0.85, 1.0, 0.45)
			glow.energy = 1.0
			add_child(glow)
		Kind.FISH, Kind.DOLPHIN:
			_sprite.visible = false
			_wait = _rng.randf_range(1.0, 6.0)
			z_index = 4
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
		Kind.FISH, Kind.DOLPHIN:
			_update_fish(delta)
		Kind.HERON:
			_update_heron(delta)
		Kind.FIREFLY:
			_update_firefly(delta)


func _is_out() -> bool:
	var hour: float = _hour()
	match kind:
		Kind.CHICKEN:
			return hour >= 5.5 and hour < 19.0
		Kind.BUTTERFLY:
			return hour >= 7.0 and hour < 17.5 and not _is_raining()
		Kind.FISH, Kind.DOLPHIN:
			return true
		Kind.HERON:
			return hour >= 5.0 and hour < 19.0
		Kind.FIREFLY:
			return hour >= 18.5 or hour < 5.0
		_:
			return hour >= 5.0 and hour < 19.5 and not _is_stormy()


func _hour() -> float:
	var time: Node = get_node_or_null(^"/root/TimeManager")
	if time == null or not time.has_method(&"get_hour_float"):
		return 12.0
	return time.call(&"get_hour_float")


func _is_raining() -> bool:
	var weather: Node = get_node_or_null(^"/root/WeatherManager")
	return weather != null and bool(weather.call(&"is_raining"))


func _is_stormy() -> bool:
	var weather: Node = get_node_or_null(^"/root/WeatherManager")
	return weather != null and bool(weather.call(&"is_stormy"))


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


## A fish now and then leaps out of the water in an arc and splashes back in.
func _update_fish(delta: float) -> void:
	if _sprite.visible:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _rng.randf_range(3.0, 9.0)
	var region: Region = GameManager.current_region
	var start: Vector2 = home + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * roam_radius
	var reach: float = 2.0 if kind == Kind.DOLPHIN else 1.0
	var hop: Vector2 = Vector2(_rng.randf_range(14.0, 26.0) * reach * (1.0 if _rng.randf() < 0.5 else -1.0), 0.0)
	if region == null or not region.is_water_at(start) or not region.is_water_at(start + hop):
		return
	position = start
	_sprite.visible = true
	_sprite.flip_h = hop.x < 0.0
	FX.splash(get_parent(), start)
	var tween: Tween = create_tween()
	tween.tween_method(_fish_arc.bind(hop), 0.0, 1.0, 0.65 * reach).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_sprite.visible = false
		FX.splash(get_parent(), position + hop))


func _fish_arc(k: float, hop: Vector2) -> void:
	_sprite.position = hop * k + Vector2(0, -sin(k * PI) * (24.0 if kind == Kind.DOLPHIN else 14.0))
	_sprite.rotation = lerpf(-0.7, 0.7, k) * (1.0 if hop.x > 0.0 else -1.0)


## Herons wade very slowly and spear at the water now and then.
func _update_heron(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_sprite.frame = 1 if fmod(_anim_time, 2.4) < 0.5 else 0
		return
	if _move_towards_target(delta):
		_wait = _rng.randf_range(2.0, 6.0)
		_pick_target()


## Fireflies drift and blink at night.
func _update_firefly(delta: float) -> void:
	_sprite.frame = int(_anim_time * 8.0 + home.x) % 4
	_sprite.modulate.a = 0.35 + 0.65 * maxf(0.0, sin(_anim_time * 2.3 + home.y))
	_sprite.position.y = sin(_anim_time * 1.7 + home.x) * 3.0
	if _move_towards_target(delta):
		_pick_target()
