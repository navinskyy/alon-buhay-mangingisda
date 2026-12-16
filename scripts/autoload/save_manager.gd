extends Node
## Save slots on disk: JSON, versioned, written safely with a backup.
##
## Layout: user://saves/slot_<n>.json (+ .bak of the previous save).
## Every save carries "save_format_version"; older saves are upgraded by
## SaveData.migrate() before anything reads them.

signal game_saved(slot: int, is_autosave: bool)
signal save_failed(slot: int, reason: String)

const SLOT_COUNT: int = 3
const DEFAULT_SAVE_DIR: String = "user://saves"
const AUTOSAVE_INTERVAL: float = 120.0

## Overridable so tests can use a scratch folder.
var save_dir: String = DEFAULT_SAVE_DIR


func slot_path(slot: int) -> String:
	return save_dir.path_join("slot_%d.json" % slot)


func is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT


func has_save(slot: int) -> bool:
	return is_valid_slot(slot) and (FileAccess.file_exists(slot_path(slot))
			or FileAccess.file_exists(slot_path(slot) + ".bak"))


func has_any_save() -> bool:
	for slot: int in SLOT_COUNT:
		if has_save(slot):
			return true
	return false


## Slot with the newest save, or -1 when there are none.
func most_recent_slot() -> int:
	var best_slot: int = -1
	var best_time: float = -1.0
	for slot: int in SLOT_COUNT:
		var summary: Dictionary = get_slot_summary(slot)
		if summary.get("exists", false) and float(summary.get("saved_at", 0.0)) > best_time:
			best_time = float(summary.get("saved_at", 0.0))
			best_slot = slot
	return best_slot


# --- Saving ------------------------------------------------------------------

## Collects state from every system and writes it to the slot.
func save_game(slot: int, is_autosave: bool = false) -> bool:
	var ok: bool = write_slot(slot, collect_save_data())
	if ok:
		game_saved.emit(slot, is_autosave)
	return ok


func collect_save_data() -> Dictionary:
	var data: Dictionary = {
		"save_format_version": SaveData.FORMAT_VERSION,
		"game_version": GameManager.get_version(),
		"saved_at": Time.get_unix_time_from_system(),
		"economy": EconomyManager.to_save_data(),
		"time": TimeManager.to_save_data(),
		"weather": WeatherManager.to_save_data(),
		"boats": BoatManager.to_save_data(),
		"quests": QuestManager.to_save_data(),
		"tutorial": TutorialManager.to_save_data(),
		"cooking": CookingManager.to_save_data(),
		"fiesta": FiestaManager.to_save_data(),
		"friends": FriendshipManager.to_save_data(),
		"house": HouseManager.to_save_data(),
		"pet": PetManager.to_save_data(),
		"inventory": InventoryManager.to_save_data(),
		"fishing": FishingManager.to_save_data(),
		"progression": ProgressionManager.to_save_data(),
	}
	data.merge(GameManager.to_save_data())
	if GameManager.current_region != null:
		data["world"] = GameManager.current_region.to_save_data()
	return data


func write_slot(slot: int, data: Dictionary) -> bool:
	if not is_valid_slot(slot):
		save_failed.emit(slot, "invalid slot")
		return false
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(save_dir)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		save_failed.emit(slot, "cannot create save folder")
		return false
	var path: String = slot_path(slot)
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		save_failed.emit(slot, "cannot write file (%d)" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		var bak_path: String = path + ".bak"
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_path)
		DirAccess.rename_absolute(path, bak_path)
	if DirAccess.rename_absolute(tmp_path, path) != OK:
		save_failed.emit(slot, "cannot finalize save")
		return false
	return true


# --- Loading -----------------------------------------------------------------

## Reads a slot, falling back to its backup if the main file is unreadable.
## Returns migrated data, or {} if neither file can be read.
func load_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	var data: Dictionary = _read_json(slot_path(slot))
	if data.is_empty():
		data = _read_json(slot_path(slot) + ".bak")
	if data.is_empty():
		return {}
	return SaveData.migrate(data)


func get_slot_summary(slot: int) -> Dictionary:
	return SaveData.summarize(load_slot(slot))


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_warning("SaveManager: unreadable save at %s" % path)
	return {}
