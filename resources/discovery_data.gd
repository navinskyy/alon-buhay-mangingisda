class_name DiscoveryData
extends Resource
## A special place to find: a landmark, a wreck, a hidden spot. Walk or sail
## close to it to discover it; it's then written up in the journal.

@export var id: StringName
@export var order: int = 0
@export var region: StringName
@export var title: String
@export var lines: PackedStringArray = PackedStringArray()
## Shown in the journal before it's found.
@export var hint: String = ""
@export var reputation: int = 2
