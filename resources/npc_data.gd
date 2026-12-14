class_name NPCData
extends Resource
## Static definition of a villager. Authored as .tres files in data/npc/.

@export var id: StringName
@export var display_name: String
## Short description of who they are, e.g. "Market vendor".
@export var role: String
@export var sprite_frames: SpriteFrames
## Lines spoken when the player talks to them (Phase 1: simple greeting).
@export var greeting_lines: PackedStringArray = PackedStringArray()
## Optional: something this NPC gives when the player has no bait at all.
@export var help_item_id: StringName = &""
@export var help_amount: int = 0
@export var help_lines: PackedStringArray = PackedStringArray()
## Optional: the shop that opens when you talk to them.
@export var shop: ShopData
## Hours they are out and about (from, to); "to" may be past midnight (e.g. 20 -> 2).
## Outside these hours they've gone home and can't be talked to.
@export var hours: Vector2 = Vector2(0, 24)
## Said first when it's raining (optional).
@export var rain_line: String = ""
## Said first in the evening, from 5 PM (optional).
@export var evening_line: String = ""


func is_around_at(hour: float) -> bool:
	if hours.x <= hours.y:
		return hour >= hours.x and hour < hours.y
	return hour >= hours.x or hour < hours.y
