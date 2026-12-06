class_name BaitData
extends ItemData
## Bait: matched against FishData.preferred_baits by tag.

@export var bait_tag: StringName
## Multiplies how quickly something bites (higher = faster).
@export_range(0.1, 3.0) var attraction: float = 1.0
