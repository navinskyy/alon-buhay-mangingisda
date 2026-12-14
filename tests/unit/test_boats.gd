extends RefCounted
## BoatManager: parts, fuel, storage and freshness rules.


func _fresh() -> void:
	BoatManager.reset()


func _part(id: StringName) -> BoatPartData:
	return ContentRegistry.get_item(id) as BoatPartData


func test_fuel_needs_a_motor_and_fits_the_tank() -> String:
	_fresh()
	if BoatManager.install_problem(&"bangka", _part(&"boat_fuel")) == "":
		return "fuel allowed without a motor"
	BoatManager.install(&"bangka", _part(&"boat_motor"))
	var problem: String = BoatManager.install_problem(&"bangka", _part(&"boat_fuel"), 30)
	BoatManager.reset()
	return "" if problem != "" else "tank overflow allowed"


func test_motor_speed_depends_on_fuel() -> String:
	_fresh()
	BoatManager.install(&"bangka", _part(&"boat_motor"))
	var with_fuel: float = BoatManager.speed_multiplier(&"bangka")
	BoatManager.fuel[&"bangka"] = 0.0
	var dry: float = BoatManager.speed_multiplier(&"bangka")
	BoatManager.reset()
	return "" if with_fuel > 1.5 and dry == 1.0 else "speed %.2f / %.2f" % [with_fuel, dry]


func test_burning_fuel_runs_dry() -> String:
	_fresh()
	BoatManager.install(&"bangka", _part(&"boat_motor"))
	var dry: bool = false
	for i: int in 10000:
		if BoatManager.burn_fuel(&"bangka", 0.1):
			dry = true
			break
	BoatManager.reset()
	return "" if dry else "never ran dry"


func test_parts_install_once() -> String:
	_fresh()
	var first: String = BoatManager.install(&"bangka", _part(&"boat_rack"))
	var again: String = BoatManager.install_problem(&"bangka", _part(&"boat_rack"))
	var capacity: int = BoatManager.storage_capacity(&"bangka")
	BoatManager.reset()
	return "" if first == "" and again != "" and capacity == 10 else "rack: %s / %s / %d" % [first, again, capacity]


func test_icebox_slows_spoilage() -> String:
	_fresh()
	BoatManager.install(&"bangka", _part(&"boat_icebox"))
	var rate: float = BoatManager.freshness_multiplier(&"bangka")
	BoatManager.reset()
	return "" if rate < 1.0 else "icebox does nothing"


func test_save_round_trip() -> String:
	_fresh()
	BoatManager.install(&"bangka", _part(&"boat_motor"))
	BoatManager.install(&"bangka", _part(&"boat_icebox"))
	BoatManager.add_fuel(&"bangka", 3.5)
	var data: Dictionary = JSON.parse_string(JSON.stringify(BoatManager.to_save_data()))
	BoatManager.reset()
	BoatManager.load_save_data(data)
	var ok: bool = BoatManager.has_motor(&"bangka") and BoatManager.has_part(&"bangka", &"boat_icebox") \
			and is_equal_approx(BoatManager.get_fuel(&"bangka"), 8.5)
	BoatManager.reset()
	return "" if ok else "round trip lost data"


func test_inventory_grow_never_shrinks() -> String:
	var inv := Inventory.new(4)
	inv.add_item(&"x", 1)
	inv.grow(8)
	inv.grow(2)
	return "" if inv.size() == 8 and inv.count_item(&"x") == 1 else "size %d" % inv.size()
