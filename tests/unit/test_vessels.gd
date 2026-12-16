extends RefCounted
## The lantsa and the basnig: bigger boats from Junjun's shed.

const BOAT: StringName = &"bangka"


func _part(id: StringName) -> BoatPartData:
	return ContentRegistry.get_item(id) as BoatPartData


func test_lantsa_then_basnig() -> String:
	BoatManager.reset()
	if BoatManager.tier(BOAT) != 0 or BoatManager.look(BOAT) != &"bangka" or BoatManager.has_motor(BOAT):
		return "you start with Lolo's paddled bangka"
	if BoatManager.install(BOAT, _part(&"boat_lantsa")) != "":
		return "couldn't get the lantsa"
	if BoatManager.look(BOAT) != &"lantsa" or not BoatManager.has_motor(BOAT) or not BoatManager.is_storm_safe(BOAT):
		return "the lantsa has its own engine and a storm-safe hull"
	if not is_equal_approx(BoatManager.get_fuel(BOAT), 35.0) \
			or not is_equal_approx(BoatManager.speed_multiplier(BOAT), 2.3):
		return "a full 35 L tank and x2.3 speed (%.1f L, x%.1f)" % [BoatManager.get_fuel(BOAT),
			BoatManager.speed_multiplier(BOAT)]
	if BoatManager.storage_capacity(BOAT) != 12:
		return "lantsa storage should be 12 (%d)" % BoatManager.storage_capacity(BOAT)
	BoatManager.install(BOAT, _part(&"boat_basnig"))
	if BoatManager.tier(BOAT) != 2 or BoatManager.storage_capacity(BOAT) != 20 \
			or not is_equal_approx(BoatManager.freshness_multiplier(BOAT), 0.4):
		return "the basnig: 20 storage and an ice hold"
	if BoatManager.install_problem(BOAT, _part(&"boat_lantsa")) == "":
		return "no going back to a smaller boat"
	BoatManager.install(BOAT, _part(&"boat_motor"))
	if not is_equal_approx(BoatManager.speed_multiplier(BOAT), 2.8):
		return "the basnig's engine beats the outboard"
	var saved: Dictionary = BoatManager.to_save_data()
	BoatManager.reset()
	BoatManager.load_save_data(saved)
	var ok: bool = BoatManager.tier(BOAT) == 2 and BoatManager.get_fuel(BOAT) > 20.0
	BoatManager.reset()
	return "" if ok else "the basnig and its big tank weren't saved"


func test_bigger_tank_holds_more_fuel() -> String:
	BoatManager.reset()
	BoatManager.install(BOAT, _part(&"boat_motor"))
	var small: String = BoatManager.install_problem(BOAT, _part(&"boat_fuel"), 30)
	BoatManager.install(BOAT, _part(&"boat_basnig"))
	BoatManager.burn_fuel(BOAT, 600.0)  # use 30 L
	var big: String = BoatManager.install_problem(BOAT, _part(&"boat_fuel"), 30)
	BoatManager.reset()
	return "" if small != "" and big == "" else "tank sizes wrong: '%s' / '%s'" % [small, big]
