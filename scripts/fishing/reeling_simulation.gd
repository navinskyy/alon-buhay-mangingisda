class_name ReelingSimulation
extends RefCounted
## The reeling minigame as pure logic, so it can be unit tested and drawn by any UI.
##
## A vertical bar from 0 (bottom) to 1 (top). Holding "cast" pushes the catch zone
## up; letting go lets it sink. The fish moves on its own. While the fish is inside
## the zone the catch meter fills, otherwise it drains. Full = caught, empty = escaped.

enum Outcome { ONGOING, CAUGHT, ESCAPED }

const ZONE_RISE: float = 3.2
const ZONE_FALL: float = 2.6
const ZONE_MAX_SPEED: float = 1.6
const BOUNCE: float = 0.3
const PROGRESS_GAIN: float = 0.3
const PROGRESS_LOSS: float = 0.14
const START_PROGRESS: float = 0.35

var zone_size: float = 0.28
var zone_position: float = 0.0  ## Bottom edge of the catch zone.
var zone_velocity: float = 0.0
var fish_position: float = 0.5  ## Center of the fish.
var fish_target: float = 0.5
var progress: float = START_PROGRESS
var outcome: Outcome = Outcome.ONGOING
var time_inside: float = 0.0
var time_total: float = 0.0
var touched_outside: bool = false

var _difficulty: int = 1
var _behavior: FishData.Behavior = FishData.Behavior.STEADY
var _reel_power: float = 1.0
var _loss_multiplier: float = 1.0
var _retarget_timer: float = 0.0
var _rng: RandomNumberGenerator


## `stats` comes from FishingStats.from_gear(); null means a basic setup.
func _init(species: FishData, stats: FishingStats, fish_weight_kg: float, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_difficulty = species.difficulty
	_behavior = species.behavior
	var setup: FishingStats = stats if stats != null else FishingStats.new()
	_reel_power = setup.reel_power
	_loss_multiplier = setup.loss_multiplier
	var heavy_factor: float = clampf(setup.max_weight_kg / maxf(fish_weight_kg, 0.01), 0.68, 1.0)
	zone_size = clampf(setup.catch_zone * heavy_factor, 0.1, 0.5)
	zone_position = 0.0
	fish_position = 0.35
	fish_target = 0.35


func is_fish_in_zone() -> bool:
	return fish_position >= zone_position and fish_position <= zone_position + zone_size


## 0..1 share of time the fish spent inside the zone.
func get_performance() -> float:
	return time_inside / time_total if time_total > 0.0 else 0.0


func step(delta: float, holding: bool) -> Outcome:
	if outcome != Outcome.ONGOING or delta <= 0.0:
		return outcome
	time_total += delta
	_step_zone(delta, holding)
	_step_fish(delta)
	if is_fish_in_zone():
		time_inside += delta
		progress += PROGRESS_GAIN * _reel_power * delta
	else:
		touched_outside = true
		progress -= PROGRESS_LOSS * (0.6 + _difficulty * 0.08) * _loss_multiplier * delta
	if progress >= 1.0:
		progress = 1.0
		outcome = Outcome.CAUGHT
	elif progress <= 0.0:
		progress = 0.0
		outcome = Outcome.ESCAPED
	return outcome


func _step_zone(delta: float, holding: bool) -> void:
	zone_velocity += (ZONE_RISE if holding else -ZONE_FALL) * delta
	zone_velocity = clampf(zone_velocity, -ZONE_MAX_SPEED, ZONE_MAX_SPEED)
	zone_position += zone_velocity * delta
	var top: float = 1.0 - zone_size
	if zone_position < 0.0:
		zone_position = 0.0
		zone_velocity = -zone_velocity * BOUNCE
	elif zone_position > top:
		zone_position = top
		zone_velocity = -zone_velocity * BOUNCE


func _step_fish(delta: float) -> void:
	_retarget_timer -= delta
	if _retarget_timer <= 0.0:
		_pick_target()
	var speed: float = 0.2 + _difficulty * 0.055
	if _behavior == FishData.Behavior.SPRINTER:
		speed *= 1.15
	fish_position = move_toward(fish_position, fish_target, speed * delta)


func _pick_target() -> void:
	var calm: float = 1.0 - (_difficulty - 1) / 9.0
	_retarget_timer = lerpf(0.45, 1.6, calm) * _rng.randf_range(0.7, 1.3)
	match _behavior:
		FishData.Behavior.DARTING:
			_retarget_timer *= 0.6
			fish_target = _rng.randf_range(0.05, 0.95)
		FishData.Behavior.DIVING:
			fish_target = _rng.randf_range(0.05, 0.55) if _rng.randf() < 0.65 else _rng.randf_range(0.5, 0.95)
		FishData.Behavior.SPRINTER:
			# Long runs from one end to the other, then a breather.
			_retarget_timer *= 2.0
			fish_target = 0.82 if fish_position < 0.5 else 0.18
			fish_target += _rng.randf_range(-0.1, 0.1)
		_:
			fish_target = clampf(fish_position + _rng.randf_range(-0.3, 0.3), 0.05, 0.95)
	fish_target = clampf(fish_target, 0.02, 0.98)
