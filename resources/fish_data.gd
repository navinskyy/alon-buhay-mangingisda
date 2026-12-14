class_name FishData
extends Resource
## Static definition of a fish species. Authored as .tres files in data/fish/.

enum Rarity { COMMON, UNCOMMON, RARE, VERY_RARE, LEGENDARY }
## How the fish moves in the reeling minigame.
enum Behavior { STEADY, DARTING, DIVING, SPRINTER }

const RARITY_NAMES: PackedStringArray = ["Common", "Uncommon", "Rare", "Very rare", "Legendary"]

@export var id: StringName
@export var name_fil: String
@export var name_en: String
@export_multiline var description: String
@export var rarity: Rarity = Rarity.COMMON
@export var icon: Texture2D
## Minimum (x) and maximum (y) weight in kilograms.
@export var weight_kg: Vector2 = Vector2(0.2, 1.0)
## Minimum (x) and maximum (y) length in centimeters.
@export var length_cm: Vector2 = Vector2(10.0, 30.0)
## Market value in pesos of an average-sized, fresh, ordinary-quality fish.
@export var base_price: int = 20
## Bait tags this fish prefers (e.g. &"bread", &"worm", &"shrimp", &"squid").
@export var preferred_baits: Array[StringName] = []
## Habitats where it lives: &"coastal", &"reef", &"deep_sea", &"freshwater", &"mangrove".
@export var habitats: Array[StringName] = []
## Active from x:00 to y:00 (24h clock). Wraps past midnight when x > y. (0, 24) = always.
@export var active_hours: Vector2i = Vector2i(0, 24)
## Weather it prefers. Empty = no preference.
@export var weather: Array[StringName] = []
@export_range(1, 10) var difficulty: int = 3
@export var behavior: Behavior = Behavior.STEADY
## Protected species must be released.
@export var protected: bool = false
## Regions where it lives (region ids). Empty = anywhere with the right habitat.
@export var regions: Array[StringName] = []
## Fish shorter than this (cm) are undersized and should be released. 0 = no limit.
@export var min_legal_length_cm: float = 0.0


func get_display_name() -> String:
	return name_fil if name_fil == name_en else "%s (%s)" % [name_fil, name_en]


func get_rarity_name() -> String:
	return RARITY_NAMES[rarity]


func is_active_at(hour: int) -> bool:
	var start: int = active_hours.x
	var finish: int = active_hours.y
	if start == finish or (start == 0 and finish >= 24):
		return true
	if start < finish:
		return hour >= start and hour < finish
	return hour >= start or hour < finish


func lives_in(habitat: StringName) -> bool:
	return habitats.has(habitat)


func average_weight() -> float:
	return (weight_kg.x + weight_kg.y) * 0.5


func lives_in_region(region_id: StringName) -> bool:
	return regions.is_empty() or region_id == &"" or regions.has(region_id)
