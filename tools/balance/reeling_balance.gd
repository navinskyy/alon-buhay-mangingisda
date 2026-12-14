extends Node
## Reeling minigame balance report: simulates a "casual" and a "good" player
## (reaction delay + aiming noise) against every fish, with the starting setup
## and with an upgraded one (rattan rod, nylon line, metal reel).
##
##   godot --headless --path . res://tools/balance/reeling_balance.tscn
func _ready() -> void:
	var setups: Dictionary = {
		"bamboo": FishingStats.from_gear(ContentRegistry.get_rod(&"rod_kawayan"), []),
		"rattan+abaca+wood": FishingStats.from_gear(ContentRegistry.get_rod(&"rod_yantok"), [
			ContentRegistry.get_item(&"line_abaca") as GearData, ContentRegistry.get_item(&"reel_kahoy") as GearData]),
		"fiberglass+nylon+metal": FishingStats.from_gear(ContentRegistry.get_rod(&"rod_fiberglass"), [
			ContentRegistry.get_item(&"line_nylon") as GearData, ContentRegistry.get_item(&"reel_metal") as GearData]),
	}
	for setup_name: String in setups.keys():
		print("--- %s: %s" % [setup_name, (setups[setup_name] as FishingStats).summary()])
		_report(setups[setup_name])
	get_tree().quit()


func _report(rod: FishingStats) -> void:
	for fish: FishData in ContentRegistry.all_fish():
		for skill: Array in [["casual", 0.32, 0.10], ["good", 0.2, 0.05]]:
			var wins: int = 0
			var total_time: float = 0.0
			var rng := RandomNumberGenerator.new()
			rng.seed = 42
			for trial: int in 200:
				var weight: float = lerpf(fish.weight_kg.x, fish.weight_kg.y, pow(rng.randf(), 1.8))
				var sim := ReelingSimulation.new(fish, rod, weight, rng)
				var delay: float = skill[1]
				var history: Array[float] = []
				var steps: int = 0
				while sim.outcome == ReelingSimulation.Outcome.ONGOING and steps < 60 * 60:
					history.append(sim.fish_position + rng.randfn(0.0, skill[2]))
					var seen: float = history[maxi(0, history.size() - 1 - int(delay * 60))]
					var center: float = sim.zone_position + sim.zone_size * 0.5
					var holding: bool = (seen - center) * 3.0 - sim.zone_velocity * 0.8 + 0.25 > 0.0
					sim.step(1.0 / 60.0, holding)
					steps += 1
				if sim.outcome == ReelingSimulation.Outcome.CAUGHT:
					wins += 1
				total_time += steps / 60.0
			print("%-10s d%d %-6s win %3d%%  avg %.1fs" % [fish.id, fish.difficulty, skill[0], wins / 2, total_time / 200.0])
