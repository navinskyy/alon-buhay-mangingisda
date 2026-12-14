class_name Region
extends Node2D
## A playable area (island, village, lake...). Owns its map, player, boats
## and camera, and knows how to save and restore its own state.
##
## The Game scene wires a Region to the HUD; the Region does not touch UI.

## Emitted whenever the contextual action prompt changes ("" = hide).
signal prompt_changed(prompt: String)

## Water tile (atlas coords) -> [habitat, location id suffix, location name].
const WATER_TILES: Dictionary = {
	Vector2i(0, 1): [&"coastal", "shallows", "the shallows"],
	Vector2i(4, 1): [&"deep_sea", "open_sea", "the open sea"],
	Vector2i(8, 1): [&"freshwater", "pond", "the village pond"],
}

@export var region_id: StringName = &"region"
@export var display_name: String = "Region"
@export var map_size: Vector2i = Vector2i(640, 360)

var _focused: Interactable = null
var _boat_prompt: String = ""

@onready var player: Player = %Player
@onready var camera: FollowCamera = %Camera
@onready var player_spawn: Marker2D = %PlayerSpawn


func _ready() -> void:
	camera.set_bounds(Rect2i(Vector2i.ZERO, map_size))
	camera.target = player
	player.global_position = player_spawn.global_position
	player.focus_changed.connect(_on_player_focus_changed)
	for boat: Boat in get_boats():
		boat.boarded.connect(_on_boat_boarded.bind(boat))
		boat.disembarked.connect(_on_boat_disembarked)
		boat.prompt_changed.connect(_on_boat_prompt_changed)
	camera.snap_to_target()


func get_boats() -> Array[Boat]:
	var result: Array[Boat] = []
	for node: Node in get_tree().get_nodes_in_group(&"boats"):
		if node is Boat and is_ancestor_of(node):
			result.append(node as Boat)
	return result


func get_boat(boat_id: StringName) -> Boat:
	for boat: Boat in get_boats():
		if boat.boat_id == boat_id:
			return boat
	return null


func get_ground() -> TileMapLayer:
	return get_node(^"Ground") as TileMapLayer


## "grass", "path", "sand", "dock" or "water" under a point (for footsteps and dust).
func ground_kind(world_position: Vector2) -> String:
	var ground: TileMapLayer = get_ground()
	var coords: Vector2i = ground.get_cell_atlas_coords(ground.local_to_map(ground.to_local(world_position)))
	if coords.y != 0:
		return "water"
	if coords.x <= 5:
		return "grass"
	if coords.x <= 7:
		return "path"
	if coords.x <= 12:
		return "sand"
	return "dock"


func is_water_at(world_position: Vector2) -> bool:
	var ground: TileMapLayer = get_ground()
	var coords: Vector2i = ground.local_to_map(ground.to_local(world_position))
	return WATER_TILES.has(ground.get_cell_atlas_coords(coords))


## Describes the fishing spot at a point:
## {"habitat": StringName, "location_id": StringName, "name": String}, or {} if it isn't water.
func get_fishing_spot(world_position: Vector2) -> Dictionary:
	var ground: TileMapLayer = get_ground()
	var coords: Vector2i = ground.local_to_map(ground.to_local(world_position))
	var tile: Array = WATER_TILES.get(ground.get_cell_atlas_coords(coords), [])
	if tile.is_empty():
		return {}
	var best_zone: FishingZone = null
	for node: Node in get_tree().get_nodes_in_group(&"fishing_zones"):
		var zone: FishingZone = node as FishingZone
		if zone != null and is_ancestor_of(zone) and zone.contains(world_position):
			if best_zone == null or zone.priority > best_zone.priority:
				best_zone = zone
	if best_zone != null and tile[0] != &"freshwater":
		return {"habitat": best_zone.habitat, "location_id": best_zone.zone_id, "name": best_zone.display_name}
	return {
		"habitat": tile[0],
		"location_id": StringName("%s_%s" % [region_id, tile[1]]),
		"name": tile[2],
	}


func current_prompt() -> String:
	if not player.is_on_foot():
		return _boat_prompt
	if _focused != null and is_instance_valid(_focused):
		return _focused.get_prompt(player)
	return ""


func to_save_data() -> Dictionary:
	var boats: Dictionary = {}
	for boat: Boat in get_boats():
		boats[String(boat.boat_id)] = boat.to_save_data()
	return {
		"region_id": String(region_id),
		"player": player.to_save_data(),
		"boats": boats,
	}


func load_save_data(data: Dictionary) -> void:
	if data.has("player"):
		player.load_save_data(data["player"])
	var boats: Dictionary = data.get("boats", {})
	for boat_id: String in boats.keys():
		var boat: Boat = get_boat(StringName(boat_id))
		if boat == null:
			continue
		var boat_data: Dictionary = boats[boat_id]
		boat.load_save_data(boat_data)
		if bool(boat_data.get("piloted", false)):
			boat.board(player)
	camera.snap_to_target()


func _on_player_focus_changed(target: Interactable) -> void:
	_focused = target
	prompt_changed.emit(current_prompt())


func _on_boat_boarded(_pilot: Player, boat: Boat) -> void:
	camera.target = boat
	_boat_prompt = boat.get_prompt()
	prompt_changed.emit(current_prompt())


func _on_boat_disembarked(pilot: Player) -> void:
	camera.target = pilot
	_boat_prompt = ""
	prompt_changed.emit(current_prompt())


func _on_boat_prompt_changed(prompt: String) -> void:
	_boat_prompt = prompt
	prompt_changed.emit(current_prompt())
