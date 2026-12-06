class_name RodData
extends ItemData
## A fishing rod. Better rods cast farther and make reeling easier.

@export var tier: int = 1
## Maximum cast distance in pixels.
@export var cast_distance: float = 56.0
## Size of the catch zone in the reeling minigame (fraction of the bar).
@export_range(0.1, 0.5) var catch_zone: float = 0.28
## Multiplies how fast the catch meter fills.
@export_range(0.5, 2.0) var reel_power: float = 1.0
## Heaviest fish (kg) the rod handles comfortably. Heavier fish shrink the catch zone.
@export var max_weight_kg: float = 8.0
