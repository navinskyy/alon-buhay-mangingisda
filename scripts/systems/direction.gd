class_name Direction
extends RefCounted
## Helpers for 4-way facing used by characters and boats.

const DOWN: StringName = &"down"
const UP: StringName = &"up"
const LEFT: StringName = &"left"
const RIGHT: StringName = &"right"


## Snaps any vector to the closest cardinal unit vector. Ties favor vertical.
## Returns Vector2.ZERO for a zero vector.
static func to_cardinal(v: Vector2) -> Vector2:
	if v.is_zero_approx():
		return Vector2.ZERO
	if absf(v.x) > absf(v.y):
		return Vector2(signf(v.x), 0.0)
	return Vector2(0.0, signf(v.y))


## Character-facing name ("down", "up", "left", "right") for a vector.
static func facing_name(v: Vector2) -> StringName:
	var c: Vector2 = to_cardinal(v)
	if c == Vector2.UP:
		return UP
	if c == Vector2.LEFT:
		return LEFT
	if c == Vector2.RIGHT:
		return RIGHT
	return DOWN


## Unit vector for a facing name. Unknown names fall back to DOWN.
static func facing_vector(facing: StringName) -> Vector2:
	match facing:
		UP:
			return Vector2.UP
		LEFT:
			return Vector2.LEFT
		RIGHT:
			return Vector2.RIGHT
	return Vector2.DOWN


## Compass heading ("north", "east", "south", "west") for a vector, used by boats.
static func heading_name(v: Vector2) -> StringName:
	match facing_name(v):
		UP:
			return &"north"
		LEFT:
			return &"west"
		RIGHT:
			return &"east"
	return &"south"
