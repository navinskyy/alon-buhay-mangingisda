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
## How much likelier legendary fish are to bite (1 = normal). Lolo's rod: 3.
@export var legendary_multiplier: float = 1.0
## Extra reel power while fighting a legendary fish.
@export var legendary_power: float = 0.0
## Heaviest fish (kg) the rod handles comfortably. Heavier fish shrink the catch zone.
@export var max_weight_kg: float = 8.0
