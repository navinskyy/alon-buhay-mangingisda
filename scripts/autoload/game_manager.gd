extends Node
## Global coordinator for high-level game flow and session state.
##
## Kept deliberately small: money lives in EconomyManager, files in
## SaveManager, audio in AudioManager. This node knows *which* game is being
## played (slot, region, play time) and brokers a few cross-system requests.

signal dialogue_requested(speaker: String, lines: PackedStringArray)
signal dialogue_finished
signal input_block_changed(blocked: bool)
signal shop_requested(shop: ShopData)
signal sleep_requested
signal cooking_requested
signal travel_requested(region_id: StringName, point_id: StringName)
## A short message for the HUD toast (from systems that don't know the UI).
signal notified(text: String)

const GAME_TITLE: String = "ALON: Buhay Mangingisda"

## Current save format version (defined in SaveData).
const SAVE_FORMAT_VERSION: int = SaveData.FORMAT_VERSION

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const GAME_SCENE: String = "res://scenes/main/game.tscn"
const DEFAULT_REGION: StringName = &"barangay_baybay"
const REGION_SCENES: Dictionary = {
	&"barangay_baybay": "res://scenes/world/barangay_baybay.tscn",
	&"isla_verde": "res://scenes/world/isla_verde.tscn",
	&"isla_ng_kawayan": "res://scenes/world/isla_ng_kawayan.tscn",
	&"pulo_ng_parola": "res://scenes/world/pulo_ng_parola.tscn",
	&"bahura_ng_liwanag": "res://scenes/world/bahura_ng_liwanag.tscn",
	&"lawa_ng_ulap": "res://scenes/world/lawa_ng_ulap.tscn",
}

const REGION_NAMES: Dictionary = {
	&"barangay_baybay": "Barangay Baybay", &"isla_verde": "Isla Verde", &"isla_ng_kawayan": "Isla ng Kawayan",
	&"pulo_ng_parola": "Pulo ng Parola", &"bahura_ng_liwanag": "Bahura ng Liwanag",
	&"lawa_ng_ulap": "Lawa ng Ulap",
}

var current_slot: int = -1
var current_region_id: StringName = DEFAULT_REGION
var current_region: Region = null
var play_time_seconds: float = 0.0
var in_game: bool = false
## Save data waiting to be applied once the region scene is ready.
var pending_world_data: Dictionary = {}

var _input_blocks: Dictionary = {}


func _process(delta: float) -> void:
	if in_game and not get_tree().paused:
		play_time_seconds += delta


func get_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


func get_region_scene_path(region_id: StringName) -> String:
	return REGION_SCENES.get(region_id, REGION_SCENES[DEFAULT_REGION])


# --- Game flow ---------------------------------------------------------------

func start_new_game(slot: int) -> void:
	current_slot = slot
	current_region_id = DEFAULT_REGION
	play_time_seconds = 0.0
	pending_world_data = {}
	TimeManager.reset()
	WeatherManager.reset()
	ProgressionManager.reset_for_new_game()
	EconomyManager.reset()
	BoatManager.reset()
	InventoryManager.reset_for_new_game()
	FishingManager.reset_for_new_game()
	QuestManager.reset()
	TutorialManager.reset()
	CookingManager.reset()
	FiestaManager.reset()
	FriendshipManager.reset()
	HouseManager.reset()
	PetManager.reset()
	SceneManager.change_scene(GAME_SCENE)


## Loads a slot and enters the game. Returns false if the slot can't be read.
func continue_game(slot: int) -> bool:
	var data: Dictionary = SaveManager.load_slot(slot)
	if data.is_empty():
		return false
	current_slot = slot
	apply_save_data(data)
	SceneManager.change_scene(GAME_SCENE)
	return true


func return_to_title() -> void:
	in_game = false
	current_region = null
	_input_blocks.clear()
	input_block_changed.emit(false)
	SceneManager.change_scene(MAIN_MENU_SCENE)


func to_save_data() -> Dictionary:
	return {
		"play_time": play_time_seconds,
		"region": String(current_region_id),
	}


func apply_save_data(data: Dictionary) -> void:
	play_time_seconds = float(data.get("play_time", 0.0))
	current_region_id = StringName(data.get("region", String(DEFAULT_REGION)))
	TimeManager.load_save_data(data.get("time", {}))
	WeatherManager.load_save_data(data.get("weather", {}))
	ProgressionManager.load_save_data(data.get("progression", {}))
	EconomyManager.load_save_data(data.get("economy", {}))
	BoatManager.load_save_data(data.get("boats", {}))
	InventoryManager.load_save_data(data.get("inventory", {}))
	FishingManager.load_save_data(data.get("fishing", {}))
	QuestManager.load_save_data(data.get("quests", {}))
	TutorialManager.load_save_data(data.get("tutorial", {}))
	CookingManager.load_save_data(data.get("cooking", {}))
	FiestaManager.load_save_data(data.get("fiesta", {}))
	FriendshipManager.load_save_data(data.get("friends", {}))
	HouseManager.load_save_data(data.get("house", {}))
	PetManager.load_save_data(data.get("pet", {}))
	pending_world_data = data.get("world", {})


# --- Gameplay input blocking (dialogue, cutscenes, docking...) ------------

## True when nothing blocks gameplay input. Pass `ignoring` to disregard one
## source, e.g. the fishing controller ignores its own &"fishing" block.
func is_gameplay_input_allowed(ignoring: StringName = &"") -> bool:
	if ignoring == &"":
		return _input_blocks.is_empty()
	return _input_blocks.is_empty() or (_input_blocks.size() == 1 and _input_blocks.has(ignoring))


func is_input_blocked_by(source: StringName) -> bool:
	return _input_blocks.has(source)


func push_input_block(source: StringName) -> void:
	var was_blocked: bool = not _input_blocks.is_empty()
	_input_blocks[source] = true
	if not was_blocked:
		input_block_changed.emit(true)


func pop_input_block(source: StringName) -> void:
	if not _input_blocks.erase(source):
		return
	if _input_blocks.is_empty():
		input_block_changed.emit(false)


# --- Dialogue ----------------------------------------------------------------

## Asks the UI to show lines and waits until the player closes them.
## Returns immediately if no dialogue box is listening (e.g. in tests).
func request_dialogue(speaker: String, lines: PackedStringArray) -> void:
	if lines.is_empty() or dialogue_requested.get_connections().is_empty():
		return
	dialogue_requested.emit(speaker, lines)
	await dialogue_finished


func finish_dialogue() -> void:
	dialogue_finished.emit()


func notify(text: String) -> void:
	notified.emit(text)


## Asks the game to sail the player's boat to another region.
func request_travel(region_id: StringName, point_id: StringName) -> void:
	travel_requested.emit(region_id, point_id)


## Asks the game to put the player to bed until morning.
func request_sleep() -> void:
	sleep_requested.emit()


## Asks the UI to open the cooking screen (from the kalan).
func request_cooking() -> void:
	cooking_requested.emit()


## Asks the UI to open a shop screen (from an NPC).
func request_shop(shop: ShopData) -> void:
	shop_requested.emit(shop)
