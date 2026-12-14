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
