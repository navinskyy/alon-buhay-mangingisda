class_name QuestData
extends Resource
## A quest: who gives it, when it becomes available, what to do and the reward.

@export var id: StringName
## Story order (quests are listed and offered in this order).
@export var order: int = 0
@export var title: String
## The NPC id who offers it and takes it back.
@export var giver: StringName
@export_multiline var summary: String
@export var objectives: Array[QuestObjective] = []
## Quests that must be complete first.
@export var requires: Array[StringName] = []
@export var min_level: int = 0
@export var offer_lines: PackedStringArray = PackedStringArray()
@export var waiting_lines: PackedStringArray = PackedStringArray()
@export var done_lines: PackedStringArray = PackedStringArray()
@export var reward_money: int = 0
@export var reward_reputation: int = 0
## Item id -> quantity, added to the bag.
@export var reward_items: Dictionary = {}
## Boat part ids installed on the player's boat.
@export var reward_boat_parts: Array[StringName] = []

