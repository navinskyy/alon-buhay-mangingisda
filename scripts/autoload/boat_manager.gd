extends Node
## Upgrades installed on each boat, and the motor's fuel.
## Junjun installs parts through EconomyManager.buy(); boats read their stats here.

signal boat_changed(boat_id: StringName)
signal fuel_changed(boat_id: StringName, liters: float)

const PLAYER_BOAT: StringName = &"bangka"
const TANK_LITERS: float = 20.0
## Liters burned per second of motoring (a full tank lasts about 6-7 real minutes).
const FUEL_PER_SECOND: float = 0.05
const BASE_STORAGE: Dictionary = {&"bangka": 6}

## boat_id -> {slot name (String): part id (StringName)}
var installed: Dictionary = {}
## boat_id -> liters
var fuel: Dictionary = {}


func reset() -> void:
	installed.clear()
	fuel.clear()
	boat_changed.emit(PLAYER_BOAT)


func get_part(boat_id: StringName, slot: BoatPartData.Slot) -> BoatPartData:
	var parts: Dictionary = installed.get(boat_id, {})
	var part_id: StringName = parts.get(_slot_key(slot), &"")
	return ContentRegistry.get_item(part_id) as BoatPartData if part_id != &"" else null


func has_part(boat_id: StringName, part_id: StringName) -> bool:
	return (installed.get(boat_id, {}) as Dictionary).values().has(part_id)


func get_fuel(boat_id: StringName) -> float:
	return float(fuel.get(boat_id, 0.0))


## The bigger boat you've bought (lantsa or basnig), or null for Lolo's bangka.
func vessel(boat_id: StringName) -> BoatPartData:
	return get_part(boat_id, BoatPartData.Slot.VESSEL)


## 0 = the wooden bangka, 1 = lantsa, 2 = basnig.
func tier(boat_id: StringName) -> int:
	var hull: BoatPartData = vessel(boat_id)
	return hull.vessel_tier if hull != null else 0


## Which sprite set the boat uses.
func look(boat_id: StringName) -> StringName:
	return [&"bangka", &"lantsa", &"basnig"][tier(boat_id)]


func tank_size(boat_id: StringName) -> float:
	var hull: BoatPartData = vessel(boat_id)
	return hull.tank_liters if hull != null and hull.tank_liters > 0.0 else TANK_LITERS


func has_motor(boat_id: StringName) -> bool:
	return get_part(boat_id, BoatPartData.Slot.MOTOR) != null or vessel(boat_id) != null


func motor_running(boat_id: StringName) -> bool:
	return has_motor(boat_id) and get_fuel(boat_id) > 0.0


func speed_multiplier(boat_id: StringName) -> float:
	if not motor_running(boat_id):
		return 1.0
	var best: float = 1.0
	for slot: BoatPartData.Slot in [BoatPartData.Slot.MOTOR, BoatPartData.Slot.VESSEL]:
		var part: BoatPartData = get_part(boat_id, slot)
		if part != null:
			best = maxf(best, part.speed_multiplier)
	return best


func storage_capacity(boat_id: StringName) -> int:
	var part: BoatPartData = get_part(boat_id, BoatPartData.Slot.STORAGE)
	var hull: BoatPartData = vessel(boat_id)
	return int(BASE_STORAGE.get(boat_id, 6)) + (part.extra_storage if part != null else 0) \
			+ (hull.extra_storage if hull != null else 0)


func freshness_multiplier(boat_id: StringName) -> float:
	var part: BoatPartData = get_part(boat_id, BoatPartData.Slot.COOLER)
	var hull: BoatPartData = vessel(boat_id)
	return minf(part.freshness_multiplier if part != null else 1.0, hull.freshness_multiplier if hull != null else 1.0)


func is_storm_safe(boat_id: StringName) -> bool:
	var part: BoatPartData = get_part(boat_id, BoatPartData.Slot.HULL)
	var hull: BoatPartData = vessel(boat_id)
	return (part != null and part.storm_safe) or (hull != null and hull.storm_safe)


## Why `quantity` of `part` can't be put on the boat right now ("" = it can).
func install_problem(boat_id: StringName, part: BoatPartData, quantity: int = 1) -> String:
	if part == null:
		return "Nothing to install"
	if part.slot == BoatPartData.Slot.FUEL:
		if not has_motor(boat_id):
			return "You need a motor first"
		if get_fuel(boat_id) + part.fuel_liters * quantity > tank_size(boat_id) + 0.01:
			return "The tank only holds %.0f L" % tank_size(boat_id)
		return ""
	if quantity != 1:
		return "Junjun installs one at a time"
	if has_part(boat_id, part.id):
		return "Already installed"
	var current: BoatPartData = get_part(boat_id, part.slot)
	if current != null and current.base_price >= part.base_price:
		return "Your %s is already as good" % part.get_slot_name().to_lower()
	return ""


## Installs a part (replacing a weaker one in the same slot) or adds fuel.
func install(boat_id: StringName, part: BoatPartData, quantity: int = 1) -> String:
	var problem: String = install_problem(boat_id, part, quantity)
	if problem != "":
		return problem
	if part.slot == BoatPartData.Slot.FUEL:
		add_fuel(boat_id, part.fuel_liters * quantity)
		return ""
	if not installed.has(boat_id):
		installed[boat_id] = {}
	installed[boat_id][_slot_key(part.slot)] = part.id
	if part.slot == BoatPartData.Slot.MOTOR and get_fuel(boat_id) <= 0.0:
		add_fuel(boat_id, 5.0)  # Junjun tops it up so you can try it out
	if part.slot == BoatPartData.Slot.VESSEL:
		add_fuel(boat_id, part.tank_liters)  # a new boat comes with a full tank
		GameManager.notify("Your new %s is waiting at the pantalan!" % part.short_name())
	boat_changed.emit(boat_id)
	return ""


func add_fuel(boat_id: StringName, liters: float) -> void:
	fuel[boat_id] = clampf(get_fuel(boat_id) + liters, 0.0, tank_size(boat_id))
	fuel_changed.emit(boat_id, get_fuel(boat_id))


## Burns fuel for `seconds` of motoring. Returns true if the tank just ran dry.
func burn_fuel(boat_id: StringName, seconds: float) -> bool:
	var before: float = get_fuel(boat_id)
	if before <= 0.0:
		return false
	fuel[boat_id] = maxf(0.0, before - FUEL_PER_SECOND * seconds)
	fuel_changed.emit(boat_id, get_fuel(boat_id))
	return get_fuel(boat_id) <= 0.0


func _slot_key(slot: BoatPartData.Slot) -> String:
	return ["motor", "storage", "cooler", "hull", "fuel", "vessel"][slot]


func to_save_data() -> Dictionary:
	var parts: Dictionary = {}
	for boat_id: StringName in installed.keys():
		var slots: Dictionary = {}
		for key: String in installed[boat_id].keys():
			slots[key] = String(installed[boat_id][key])
		parts[String(boat_id)] = slots
	var tanks: Dictionary = {}
	for boat_id: StringName in fuel.keys():
		tanks[String(boat_id)] = fuel[boat_id]
	return {"installed": parts, "fuel": tanks}


func load_save_data(data: Dictionary) -> void:
	installed.clear()
	fuel.clear()
	var parts: Dictionary = data.get("installed", {})
	for boat_id: String in parts.keys():
		var slots: Dictionary = {}
		for key: String in (parts[boat_id] as Dictionary).keys():
			if ContentRegistry.get_item(StringName(parts[boat_id][key])) is BoatPartData:
				slots[key] = StringName(parts[boat_id][key])
		installed[StringName(boat_id)] = slots
	var tanks: Dictionary = data.get("fuel", {})
	for boat_id: String in tanks.keys():
		fuel[StringName(boat_id)] = clampf(float(tanks[boat_id]), 0.0, tank_size(StringName(boat_id)))
	boat_changed.emit(PLAYER_BOAT)
