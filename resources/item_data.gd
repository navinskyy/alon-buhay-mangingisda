class_name ItemData
extends Resource
## Static definition of an inventory item (bait, rod, material...).
## Fish are not ItemData: a caught fish is a FishInstance of a FishData.

enum Category { BAIT, ROD, MATERIAL, MISC }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category: Category = Category.MISC
@export var icon: Texture2D
@export var max_stack: int = 99
## Shop value in pesos (used from Phase 3).
@export var base_price: int = 0
