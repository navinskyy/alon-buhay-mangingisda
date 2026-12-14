class_name RecipeData
extends Resource
## A crafting recipe: inputs (+ a fee for the craftsman) -> output.

@export var id: StringName
@export var output_id: StringName
@export var output_quantity: int = 1
## item id -> quantity
@export var inputs: Dictionary = {}
## fish species id -> number of fish (any size)
@export var fish_inputs: Dictionary = {}
## Pesos paid for the work.
@export var fee: int = 0
## Reputation level needed to craft it.
@export var required_level: int = 0
