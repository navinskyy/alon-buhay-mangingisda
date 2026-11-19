extends Node
## Global coordinator for high-level game state.
##
## Kept deliberately small. Domain logic (inventory, economy, time, weather,
## saving, audio) lives in its own manager so systems stay independent and
## can later be moved behind a server-authoritative layer for multiplayer.

const GAME_TITLE: String = "ALON: Buhay Mangingisda"

## Bumped whenever the shape of save data changes. SaveManager (Phase 1+)
## uses this to run migrations on older save files.
const SAVE_FORMAT_VERSION: int = 1


func get_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
