class_name FishingController
extends Node
## Runs a fishing attempt from the shore, the dock or the bangka:
## charge -> cast -> wait -> bite -> reel -> result.
##
## Uses the "cast" action (Space / left click / the touch Fish button).
## Game logic lives in FishSpawner, FishGenerator and ReelingSimulation; this
## node only sequences them and drives FishingVisuals and the UI via signals.

signal hint_changed(hint: String)
signal message(text: String)
signal reeling_started(simulation: ReelingSimulation, species: FishData)
signal reeling_ended
signal catch_ready(species: FishData, fish: FishInstance, info: Dictionary)
signal state_changed(state: State)

enum State { IDLE, CHARGING, CASTING, WAITING, BITE, REELING, RESULT }

const CHARGE_PERIOD: float = 1.1
const MIN_CAST: float = 14.0
const CAST_FLIGHT_TIME: float = 0.45
const NIBBLE_INTERVAL: Vector2 = Vector2(1.5, 3.5)

var state: State = State.IDLE
var region: Region = null

var _visuals: FishingVisuals = null
var _charge_time: float = 0.0
var _landing: Vector2 = Vector2.ZERO
var _spot: Dictionary = {}
var _timer: float = 0.0
var _nibble_timer: float = 0.0
var _species: FishData = null
var _debris: StringName = &""
var _fish: FishInstance = null
var _simulation: ReelingSimulation = null
var _reel_tick: float = 0.0
## Counts down to the next splash while the fish fights.
var _thrash_timer: float = 0.0
var _hint_timer: float = 0.0
var _last_hint: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func set_region(new_region: Region) -> void:
	cancel()
	region = new_region
	if _visuals != null and is_instance_valid(_visuals):
		_visuals.queue_free()
	_visuals = FishingVisuals.new()
	_visuals.name = "FishingVisuals"
	region.add_child(_visuals)


func is_busy() -> bool:
	return state != State.IDLE


# --- Input ---------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if region == null:
		return
	if event.is_action_pressed(&"cast"):
		match state:
			State.IDLE:
				if _try_start_charging():
					get_viewport().set_input_as_handled()
			State.WAITING:
				get_viewport().set_input_as_handled()
				_reel_in_empty()
			State.BITE:
				get_viewport().set_input_as_handled()
				_hook_fish()
	elif event.is_action_released(&"cast") and state == State.CHARGING:
		get_viewport().set_input_as_handled()
		_release_cast()


func _process(delta: float) -> void:
	if region == null:
		return
	match state:
		State.IDLE:
			_hint_timer -= delta
			if _hint_timer <= 0.0:
				_hint_timer = 0.2
				_set_hint(_idle_hint())
		State.CHARGING:
			_charge_time += delta
			_visuals.power = FishingController.charge_power(_charge_time)
			_visuals.meter_anchor = _angler_position()
		State.WAITING:
			_update_line()
			_timer -= delta
			_nibble_timer -= delta
			if _nibble_timer <= 0.0:
				_nibble_timer = FishingManager.rng.randf_range(NIBBLE_INTERVAL.x, NIBBLE_INTERVAL.y)
				_visuals.start_ripple()
			if _timer <= 0.0:
				_start_bite()
		State.BITE:
			_update_line()
			_timer -= delta
			if _timer <= 0.0:
				_lose("It nibbled the bait and swam off...")
		State.REELING:
			_update_line()
			_step_reeling(delta)


## Ping-pongs 0 -> 1 -> 0 while the cast button is held.
static func charge_power(held_seconds: float) -> float:
	var phase: float = fmod(held_seconds, CHARGE_PERIOD * 2.0) / CHARGE_PERIOD
	return phase if phase <= 1.0 else 2.0 - phase


# --- Steps ----------------------------------------------------------------------

func _try_start_charging() -> bool:
	if not _can_fish():
		return false
	var rod: RodData = InventoryManager.get_rod()
	if rod == null:
		message.emit("You need a fishing rod.")
		return true
	if InventoryManager.get_bait() == null:
		message.emit("No bait! Mang Isko might spare you some.")
		return true
	if _find_landing(InventoryManager.get_fishing_stats().cast_distance) == Vector2.INF:
		message.emit("Face the water to fish.")
		return true
	_stop_angler()
	GameManager.push_input_block(&"fishing")
	_charge_time = 0.0
	_set_pose(&"cast")
	_set_state(State.CHARGING)
	_set_hint("Release to cast")
	return true


func _release_cast() -> void:
	var stats: FishingStats = InventoryManager.get_fishing_stats()
	var power: float = FishingController.charge_power(_charge_time)
	_visuals.power = -1.0
	var landing: Vector2 = _find_landing(lerpf(MIN_CAST, stats.cast_distance, power))
	if landing == Vector2.INF:
		message.emit("The line fell short of the water.")
		_finish()
		return
	_landing = landing
	_spot = region.get_fishing_spot(landing)
	_set_pose(&"fish")
	_set_state(State.CASTING)
	_set_hint("")
	AudioManager.play_sfx(&"cast")
	_visuals.show_line = true
	_visuals.rod_tip = _rod_tip()
	var start: Vector2 = _rod_tip()
	var tween: Tween = create_tween()
	tween.tween_method(_fly_bobber.bind(start, landing), 0.0, 1.0, CAST_FLIGHT_TIME)
	await tween.finished
	if state != State.CASTING:
		return
	AudioManager.play_sfx(&"bobber_land", 0.1)
	FX.splash(_fx_parent(), _landing)
	_visuals.start_ripple()
	_begin_waiting()


func _fly_bobber(k: float, start: Vector2, landing: Vector2) -> void:
	_visuals.bobber_position = start.lerp(landing, k)
	_visuals.bobber_height = sin(k * PI) * 18.0 + (1.0 - k) * 6.0


func _begin_waiting() -> void:
	_visuals.bobber_height = 0.0
	_visuals.bobber_position = _landing
	var bait: BaitData = InventoryManager.get_bait()
	var habitat: StringName = _spot.get("habitat", &"")
	var table: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), habitat,
			TimeManager.get_hour(), WeatherManager.get_id(), bait.bait_tag if bait != null else &"",
			InventoryManager.get_fishing_stats().rare_multiplier, GameManager.current_region_id)
	FishSpawner.boost(table, QuestManager.sought_species(), FishSpawner.QUEST_BOOST)
	FishSpawner.boost_rarity(table, FishData.Rarity.LEGENDARY, InventoryManager.get_fishing_stats().legendary_multiplier)
	_species = FishSpawner.pick(table, FishingManager.rng)
	_debris = FishSpawner.roll_debris(FishingManager.rng, habitat) if _species != null else &""
	# Nothing biting here and now: wait "forever" (the player can reel in).
	_timer = INF if _species == null else FishSpawner.bite_delay(
			FishingManager.rng, bait.attraction * WeatherManager.bite_speed())
	_nibble_timer = 1.0
	_set_state(State.WAITING)
	_set_hint("Waiting for a bite...  (press again to reel in)")


func _start_bite() -> void:
	InventoryManager.consume_bait()
	_timer = FishSpawner.hook_window(_species, InventoryManager.get_fishing_stats().hook_window_bonus)
	_visuals.bobber_dip = true
	FX.splash(_fx_parent(), _landing)
	_visuals.show_bubble = true
	_visuals.bubble_anchor = _angler_position()
	AudioManager.play_sfx(&"bite")
	PetManager.on_bite()
	_set_state(State.BITE)
	_set_hint("BITE! Press now!")


func _hook_fish() -> void:
	_visuals.show_bubble = false
	_visuals.bobber_dip = false
	if _debris != &"":
		_land_debris()
		return
	_fish = FishGenerator.generate(_species, FishingManager.rng, 0.0, TimeManager.total_minutes,
			_spot.get("location_id", &""))
	var fight: FishingStats = InventoryManager.get_fishing_stats().for_species(_species)
	_simulation = ReelingSimulation.new(_species, fight, _fish.weight_kg,
			FishingManager.rng)
	_reel_tick = 0.0
	_thrash_timer = 0.0
	_visuals.fighting = true
	_visuals.fish_size = clampf(3.0 + sqrt(_fish.weight_kg) * 2.2, 3.0, 12.0)
	_set_state(State.REELING)
	_set_hint("Hold to reel. Keep the fish inside the green zone!")
	reeling_started.emit(_simulation, _species)


func _step_reeling(delta: float) -> void:
	var holding: bool = Input.is_action_pressed(&"cast")
	var outcome: ReelingSimulation.Outcome = _simulation.step(delta, holding)
	_visuals.bobber_dip = _simulation.is_fish_in_zone()
	_animate_fight(delta, holding)
	if holding:
		_reel_tick -= delta
		if _reel_tick <= 0.0:
			_reel_tick = 0.12
			AudioManager.play_sfx(&"reel_tick", 0.1)
	match outcome:
		ReelingSimulation.Outcome.CAUGHT:
			reeling_ended.emit()
			_land_fish()
		ReelingSimulation.Outcome.ESCAPED:
			reeling_ended.emit()
			_lose("The %s got away!" % _species.name_fil)


## Where the hooked fish is and how hard it pulls: reeling drags it toward you,
## it swings from side to side as it fights the zone, and it splashes when it
## breaks free of your control.
func _animate_fight(delta: float, holding: bool) -> void:
	var angler: Vector2 = _angler_position()
	var reeled: float = clampf(inverse_lerp(ReelingSimulation.START_PROGRESS, 1.0, _simulation.progress), 0.0, 1.0)
	var toward: Vector2 = _landing.lerp(angler, reeled * 0.55)
	var cast_dir: Vector2 = (_landing - angler).normalized()
	var side := Vector2(-cast_dir.y, cast_dir.x)
	var target: Vector2 = toward + side * (_simulation.fish_position - 0.5) * 28.0
	if not _is_water(target):
		target = toward
	var before: Vector2 = _visuals.bobber_position
	_visuals.bobber_position = before.move_toward(target, delta * 60.0)
	var moved: Vector2 = _visuals.bobber_position - before
	if moved.length() > 0.05:
		_visuals.fish_heading = _visuals.fish_heading.lerp(moved.normalized(), 0.2)
	var in_zone: bool = _simulation.is_fish_in_zone()
	var pull: float = (0.45 if in_zone else 1.0) * (1.0 if holding else 0.7)
	_visuals.tension = move_toward(_visuals.tension, pull, delta * 4.0)
	_visuals.rod_tip = _rod_tip()
	_thrash_timer -= delta
	if _thrash_timer <= 0.0:
		_thrash_timer = 0.8 if in_zone else 0.3
		FX.splash(_fx_parent(), _visuals.bobber_position, not in_zone and _visuals.fish_size > 6.0)


func _is_water(point: Vector2) -> bool:
	return region == null or not region.get_fishing_spot(point).is_empty()


func _land_fish() -> void:
	var size_roll: float = inverse_lerp(_species.weight_kg.x, _species.weight_kg.y, _fish.weight_kg)
	_fish.quality = FishGenerator.quality_for(size_roll, _simulation.get_performance())
	_visuals.show_line = false
	_visuals.fighting = false
	_set_pose(&"")
	_set_state(State.RESULT)
	_set_hint("")
	AudioManager.play_sfx(&"catch")
	FX.fish_leap(_fx_parent(), _visuals.bobber_position, _angler_position() + Vector2(0, -12), _species.icon)
	var legendary: bool = _species.rarity == FishData.Rarity.LEGENDARY
	FX.hold_up(_fx_parent(), _angler_position(), _species.icon, legendary)
	if legendary:
		FX.legend_burst(_fx_parent(), _angler_position() + Vector2(0, -20))
	var boat_id: StringName = _boat_id()
	catch_ready.emit(_species, _fish, {
		"new_species": not FishingManager.is_discovered(_species.id),
		"protected": _species.protected,
		"undersized": FishGenerator.is_undersized(_species, _fish),
		"has_room": InventoryManager.has_room_for_fish(boat_id),
		"spot_name": _spot.get("name", ""),
		"value": _fish.estimate_value(_species),
	})


func _land_debris() -> void:
	var item_name: String = ContentRegistry.display_name(_debris)
	if InventoryManager.bag.add_item(_debris, 1) == 0:
		AudioManager.play_sfx(&"bobber_land")
		message.emit("You reeled in some %s!" % item_name.get_slice(" (", 0))
	else:
		message.emit("You hooked some %s, but your bag is full." % item_name.get_slice(" (", 0))
	_finish()


## Called by the catch result UI once the player chooses.
func resolve_catch(keep: bool) -> void:
	if state != State.RESULT or _fish == null:
		return
	var kept: bool = keep and not _species.protected
	var stored: StringName = &""
	if kept:
		stored = InventoryManager.store_fish(_fish, _boat_id())
		kept = stored != &""
	var result: Dictionary = FishingManager.record_catch(_fish, kept)
	var bonus: String = " (+%d reputation)" % result["reputation_gained"] if int(result["reputation_gained"]) > 0 else ""
	if kept:
		message.emit("%s stored in your %s.%s" % [_species.name_fil, "bangka" if stored == &"boat" else "bag", bonus])
	elif int(result["reputation_gained"]) > 0:
		message.emit("Released. Reputation +%d" % result["reputation_gained"])
	else:
		message.emit("Released back to the sea." if _spot.get("habitat") != &"freshwater" else "Released.")
	_finish()


func cancel() -> void:
	if state == State.IDLE:
		return
	if state == State.REELING:
		reeling_ended.emit()
	_finish()


func _reel_in_empty() -> void:
	_set_hint("")
	_finish()


func _lose(text: String) -> void:
	AudioManager.play_sfx(&"escape")
	message.emit(text)
	_finish()


func _finish() -> void:
	_species = null
	_debris = &""
	_fish = null
	_simulation = null
	if _visuals != null:
		_visuals.show_line = false
		_visuals.show_bubble = false
		_visuals.bobber_dip = false
		_visuals.fighting = false
		_visuals.tension = 0.0
		_visuals.power = -1.0
	_set_pose(&"")
	GameManager.pop_input_block(&"fishing")
	_set_state(State.IDLE)
	_hint_timer = 0.0


# --- Helpers ----------------------------------------------------------------------

func _can_fish() -> bool:
	if not GameManager.is_gameplay_input_allowed() or region == null:
		return false
	var player: Player = region.player
	if player.is_on_foot():
		return true
	var boat: Boat = player.vehicle as Boat
	return boat != null and boat.is_piloted()


func _boat() -> Boat:
	return region.player.vehicle as Boat if region != null else null


func _boat_id() -> StringName:
	var boat: Boat = _boat()
	return boat.boat_id if boat != null else &""


func _fx_parent() -> Node:
	return region.get_node_or_null(^"Entities") if region != null else null


func _angler_position() -> Vector2:
	var boat: Boat = _boat()
	return boat.global_position if boat != null else region.player.global_position


func _cast_direction() -> Vector2:
	var boat: Boat = _boat()
	if boat != null:
		match boat.heading:
			&"north":
				return Vector2.UP
			&"east":
				return Vector2.RIGHT
			&"west":
				return Vector2.LEFT
		return Vector2.DOWN
	return region.player.facing


func _rod_tip() -> Vector2:
	var boat: Boat = _boat()
	if boat != null:
		return boat.global_position + _cast_direction() * 10.0 + Vector2(0, -8)
	return region.player.get_rod_tip()


## Farthest water point along the cast direction, up to `distance`. INF if none.
func _find_landing(distance: float) -> Vector2:
	var origin: Vector2 = _angler_position()
	var direction: Vector2 = _cast_direction()
	var d: float = distance
	while d >= MIN_CAST:
		var point: Vector2 = origin + direction * d
		if region.is_water_at(point):
			return point
		d -= 4.0
	return Vector2.INF


func _idle_hint() -> String:
	if not _can_fish() or InventoryManager.get_rod() == null:
		return ""
	if _find_landing(InventoryManager.get_fishing_stats().cast_distance) == Vector2.INF:
		return ""
	var bait: BaitData = InventoryManager.get_bait()
	if bait == null:
		return "No bait"
	return "Hold to cast  ·  %s x%d" % [bait.display_name.get_slice(" (", 0), InventoryManager.bait_count()]


func _update_line() -> void:
	if _visuals != null:
		_visuals.rod_tip = _rod_tip()


func _set_pose(new_pose: StringName) -> void:
	if region != null and region.player.is_on_foot():
		region.player.set_pose(new_pose)


func _stop_angler() -> void:
	var boat: Boat = _boat()
	if boat != null:
		boat.velocity = Vector2.ZERO
	else:
		region.player.velocity = Vector2.ZERO


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)


func _set_hint(hint: String) -> void:
	if hint != _last_hint:
		_last_hint = hint
		hint_changed.emit(hint)
