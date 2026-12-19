extends "res://tests/integration/test_phase2_fishing.gd"
## The second animation pass: footprints, the fight on the line, holding up the
## catch, the legendary celebration, and hopping on and off the boat.
##
##   godot --path . --rendering-driver opengl3 res://tests/integration/motion.tscn


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	TutorialManager.skip()
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	FishingManager.rng.seed = 21
	var player: Player = _region.player

	# Footprints on the beach.
	await _stand_at_shore(player)
	player.global_position += Vector2(0, -24)
	player.reset_physics_interpolation()
	await hold(&"move_left", 50)
	var prints: int = _count(FX.Footprint)
	check(prints >= 2, "walking on sand leaves footprints (%d)" % prints)
	await screenshot("m_01_footprints")
	await wait_frames(int(FX.Footprint.LIFE * 60.0) + 20)
	check(_count(FX.Footprint) == 0, "and they fade away")

	# The fight on the line.
	await _stand_at_shore(player)
	await _cast(0.8)
	if _fishing.state == FishingController.State.WAITING:
		_fishing._timer = 0.3
	await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 10.0)
	await press(&"cast")
	await wait_frames(4)
	var visuals: FishingVisuals = _fishing._visuals
	check(_fishing.state == FishingController.State.REELING and visuals.fighting, "the hooked fish fights under the water")
	var angler: Vector2 = player.global_position
	var start_distance: float = visuals.bobber_position.distance_to(angler)
	var positions: Array[Vector2] = []
	var rings_seen: int = 0
	for i: int in 50:
		var sim: ReelingSimulation = _fishing._simulation
		if sim == null:
			break
		send_action(&"cast", sim.zone_position + sim.zone_size / 2.0 < sim.fish_position)
		await wait_frames(2)
		positions.append(visuals.bobber_position)
		rings_seen = maxi(rings_seen, _count(FX.RippleRing))
		if i == 25:
			await screenshot("m_02_fight")
	send_action(&"cast", false)
	var spread: float = 0.0
	for point: Vector2 in positions:
		spread = maxf(spread, point.distance_to(positions[0]))
	check(spread > 3.0, "it swims from side to side (%.1f px)" % spread)
	check(visuals.tension > 0.1, "the line is under tension")
	check(rings_seen > 0, "it splashes as it fights")
	var sim_now: ReelingSimulation = _fishing._simulation
	if sim_now != null and sim_now.progress > ReelingSimulation.START_PROGRESS + 0.1:
		check(visuals.bobber_position.distance_to(angler) < start_distance, "reeling drags it closer")

	# Landing it: the catch is held up for a moment, then the card appears.
	await _reel_until_landed(40.0)
	var card: CatchResult = _game.get_node("%CatchResult")
	await wait_until(func() -> bool: return _visible_held() == 1, 3.0)
	check(_visible_held() == 1 and not card.is_open(), "you hold the catch up over your head, before the card")
	await screenshot("m_03_hold_up")
	await wait_until(func() -> bool: return card.is_open(), 3.0)
	check(card.is_open(), "then the catch card appears")
	card.keep_button.pressed.emit()
	await wait_frames(150)
	check(_count(FX.HeldCatch) == 0, "and you put the fish away")

	# A legendary moment.
	var camera: Camera2D = get_viewport().get_camera_2d()
	var zoom_before: Vector2 = camera.zoom
	FX.hold_up(_region.get_node("Entities"), player.global_position, ContentRegistry.get_fish(&"malasugi").icon, true, 0.0)
	FX.legend_burst(_region.get_node("Entities"), player.global_position + Vector2(0, -20))
	await wait_frames(14)
	check(camera.zoom.x > zoom_before.x * 1.05, "the camera punches in on a legend")
	await screenshot("m_04_legend")
	await wait_frames(90)
	check(camera.zoom.is_equal_approx(zoom_before), "and eases back")

	# Hopping on and off the bangka.
	var boat: Boat = _region.get_boat(&"bangka")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	player.global_position = mooring.get_landing_position()
	player.reset_physics_interpolation()
	await wait_frames(6)
	boat.board(player)
	await wait_frames(3)
	check(boat._dip > 0.5, "the hull dips as you step in")
	await wait_frames(60)
	check(is_zero_approx(boat._dip), "and settles")
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	var highest: float = 0.0
	for i: int in 70:  # docking glides in (0.35 s), then the hop (0.3 s)
		highest = minf(highest, player.sprite.position.y)
		await wait_frames(1)
	check(player.is_on_foot() and highest < -3.0, "you hop off onto the pier (%.0f px)" % highest)
	check(is_zero_approx(player.sprite.position.y), "and land")
	clear_dir(SaveManager.save_dir)


func _count(kind: Script) -> int:
	var total: int = 0
	for node: Node in _region.find_children("*", "", true, false):
		if node.get_script() == kind:
			total += 1
	return total


func _visible_held() -> int:
	var total: int = 0
	for node: Node in _region.find_children("*", "", true, false):
		if node is FX.HeldCatch and (node as Node2D).visible:
			total += 1
	return total


## Like _auto_reel, but returns the moment the fish lands (before its card).
func _reel_until_landed(timeout: float) -> void:
	var elapsed: float = 0.0
	while _fishing.state == FishingController.State.REELING and elapsed < timeout:
		var sim: ReelingSimulation = _fishing._simulation
		if sim != null:
			var center: float = sim.zone_position + sim.zone_size * 0.5
			if (sim.fish_position - center) * 3.0 - sim.zone_velocity * 0.8 + 0.25 > 0.0:
				Input.action_press(&"cast")
			else:
				Input.action_release(&"cast")
		await get_tree().physics_frame
		elapsed += 1.0 / 60.0
	Input.action_release(&"cast")
