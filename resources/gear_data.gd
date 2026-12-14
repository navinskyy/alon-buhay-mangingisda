class_name GearData
extends ItemData
## Tackle that goes in an equipment slot next to the rod: line, hook or reel.
## Every bonus stacks on top of the rod's own stats (see FishingStats).

enum Slot { LINE, HOOK, REEL }

const SLOT_NAMES: PackedStringArray = ["Line", "Hook", "Reel"]

@export var slot: Slot = Slot.LINE
## Extra kilograms the setup handles before heavy fish shrink the catch zone.
@export var max_weight_bonus: float = 0.0
## 0..0.6: how much slower the catch meter drains while the fish is outside the zone.
@export_range(0.0, 0.6) var tension_bonus: float = 0.0
## Extra seconds to hook a fish after a bite.
@export var hook_window_bonus: float = 0.0
## Added to the rod's reel power (catch meter fill speed).
@export var reel_power_bonus: float = 0.0
## Multiplies the odds of uncommon and rarer fish (1.0 = no change).
@export var rare_multiplier: float = 1.0


func get_slot_name() -> String:
	return SLOT_NAMES[slot]
