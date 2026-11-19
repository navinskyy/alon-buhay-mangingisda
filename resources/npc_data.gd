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
