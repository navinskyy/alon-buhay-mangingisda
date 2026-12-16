class_name ItemData
extends Resource
## Static definition of an inventory item (bait, rod, material...).
## Fish are not ItemData: a caught fish is a FishInstance of a FishData.

enum Category { BAIT, ROD, GEAR, MATERIAL, MISC, BOAT_PART, FOOD }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category: Category = Category.MISC
@export var icon: Texture2D
@export var max_stack: int = 99
## Default shop price in pesos. Shops can override it.
@export var base_price: int = 0


## Short name without the English translation: "Hipon (Shrimp)" -> "Hipon".
func short_name() -> String:
	return display_name.get_slice(" (", 0)
