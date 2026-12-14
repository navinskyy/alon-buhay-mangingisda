class_name Reputation
extends RefCounted
## Reputation ("pangalan") levels 0-10 from reputation points.

## Points needed to reach each level (index = level).
const THRESHOLDS: Array[int] = [0, 10, 25, 50, 80, 120, 170, 230, 300, 380, 470]
const MAX_LEVEL: int = 10


static func level_for(points: int) -> int:
	var level: int = 0
	for i: int in THRESHOLDS.size():
		if points >= THRESHOLDS[i]:
			level = i
	return level


## Points needed for the next level, or -1 at the top.
static func next_threshold(points: int) -> int:
	var level: int = level_for(points)
	return THRESHOLDS[level + 1] if level < MAX_LEVEL else -1


## "Lv 2 (31/50)" for the UI.
static func describe(points: int) -> String:
	var next: int = next_threshold(points)
	if next < 0:
		return "Lv %d (max)" % level_for(points)
	return "Lv %d (%d/%d)" % [level_for(points), points, next]
