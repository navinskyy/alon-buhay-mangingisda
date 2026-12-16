class_name BoatPartData
extends ItemData
## An upgrade Junjun installs on your boat (never goes in the bag), or fuel.

enum Slot { MOTOR, STORAGE, COOLER, HULL, FUEL, VESSEL }

@export var slot: Slot = Slot.MOTOR
## Top speed multiplier while the motor runs (MOTOR).
@export var speed_multiplier: float = 1.0
## Extra storage slots (STORAGE).
@export var extra_storage: int = 0
## Freshness loss multiplier for fish stored on the boat; below 1 keeps them fresh longer (COOLER).
@export var freshness_multiplier: float = 1.0
## Liters per unit bought (FUEL).
@export var fuel_liters: float = 0.0
## Safe to take out in storms (HULL). Storms push unprotected boats around.
@export var storm_safe: bool = false
## VESSEL only: a whole new boat around the same name. 1 = lantsa, 2 = basnig.
## Its own engine (speed_multiplier), hold (extra_storage), ice (freshness_multiplier),
## storm-safe hull and a bigger tank.
@export var vessel_tier: int = 0
@export var tank_liters: float = 0.0


func get_slot_name() -> String:
	return ["Motor", "Storage", "Cooler", "Hull", "Fuel", "Boat"][slot]


## One line describing what the part does.
func effect_text() -> String:
	match slot:
		Slot.MOTOR:
			return "Top speed x%.1f while it has fuel" % speed_multiplier
		Slot.STORAGE:
			return "+%d boat storage slots" % extra_storage
		Slot.COOLER:
			return "Fish in the boat stay fresh %d%% longer" % roundi((1.0 / freshness_multiplier - 1.0) * 100.0)
		Slot.HULL:
			return "Steady in storms" if storm_safe else "Sturdier hull"
		Slot.VESSEL:
			var ice: String = ", ice hold" if freshness_multiplier < 1.0 else ""
			return "A new boat: engine x%.1f, +%d storage, %d L tank, storm-safe%s" % [speed_multiplier, extra_storage,
				roundi(tank_liters), ice]
		Slot.FUEL:
			return "%.0f L of fuel for the motor" % fuel_liters
	return ""
