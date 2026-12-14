extends Node
## The first-time guide: a short series of tips that advance as the player
## actually does each thing (walk, meet Mang Isko, cast, hook, reel, keep,
## finish his quest, sell, board the bangka, open the journal).
##
## The Game calls check() a few times a second with itself as context;
## the HUD shows current_text(). Skippable, and saved.

signal step_changed(step: int)

const STEPS: Array[Dictionary] = [
	{"id": &"move", "keys": "Walk around with WASD or the arrow keys.",
		"touch": "Walk around with the joystick on the left."},
	{"id": &"talk_isko", "keys": "Mang Isko is waiting on the beach. Walk up to him and press E to talk.",
		"touch": "Mang Isko is waiting on the beach. Walk up to him and tap the action button."},
	{"id": &"cast", "keys": "Face the water, then hold Space and let go to cast your line.",
		"touch": "Face the water, then hold the fish button and let go to cast."},
	{"id": &"hook", "keys": "Wait for the bobber to dip... then press Space to hook the fish!",
		"touch": "Wait for the bobber to dip... then tap the fish button to hook it!"},
	{"id": &"reel", "keys": "Hold Space to lift the green bar. Keep the fish inside it to reel it in.",
		"touch": "Hold the fish button to lift the green bar. Keep the fish inside it."},
	{"id": &"keep", "keys": "Nice catch! Keep it, or release it if it's small or protected.",
		"touch": "Nice catch! Keep it, or release it if it's small or protected."},
	{"id": &"quest", "keys": "Keep 3 fish, then bring them to Mang Isko (top left shows your quest).",
		"touch": "Keep 3 fish, then bring them to Mang Isko (top left shows your quest)."},
	{"id": &"sell", "keys": "Sell some fish to Aling Rosa at the market stalls north of the beach.",
		"touch": "Sell some fish to Aling Rosa at the market stalls north of the beach."},
	{"id": &"boat", "keys": "Your lolo's bangka is tied up at the dock. Walk up to it and press E to board.",
		"touch": "Your lolo's bangka is tied up at the dock. Walk up to it and tap the action button."},
	{"id": &"journal", "keys": "Press J to open your journal: fish, quests, maps and more.",
		"touch": "Open your bag and tap Journal: fish, quests, maps and more."},
]

## Index into STEPS; STEPS.size() means finished.
var step: int = 0
var skipped: bool = false
var _start_position: Vector2 = Vector2.INF


func is_active() -> bool:
	return not skipped and step < STEPS.size()


func current_id() -> StringName:
	return STEPS[step]["id"] if is_active() else &""


func current_text() -> String:
	if not is_active():
		return ""
	var touch: bool = SettingsManager.touch_controls_visible()
	return "%s  (%d/%d)" % [STEPS[step]["touch" if touch else "keys"], step + 1, STEPS.size()]


func skip() -> void:
	skipped = true
	step_changed.emit(step)


func reset() -> void:
	step = 0
	skipped = false
	_start_position = Vector2.INF
	step_changed.emit(step)


## Advances past every step whose goal is already met.
func check(game: Game) -> void:
	while is_active() and _is_done(current_id(), game):
		step += 1
		_start_position = Vector2.INF
		step_changed.emit(step)
		if step >= STEPS.size():
			GameManager.notify("That's the basics! You're a real mangingisda now.")
			AudioManager.play_sfx(&"catch")


func _is_done(id: StringName, game: Game) -> bool:
	var region: Region = game.region
	if region == null:
		return false
	var done: bool = true
	match id:
		&"move":
			if _start_position == Vector2.INF:
				_start_position = region.player.global_position
			done = region.player.global_position.distance_to(_start_position) > 40.0
		&"talk_isko":
			done = QuestManager.log.get_state(&"q_unang_huli") != QuestLog.State.NOT_STARTED
		&"cast":
			done = game.fishing.state in [FishingController.State.WAITING, FishingController.State.BITE,
				FishingController.State.REELING, FishingController.State.RESULT]
		&"hook":
			done = game.fishing.state in [FishingController.State.REELING, FishingController.State.RESULT]
		&"reel":
			done = game.fishing.state == FishingController.State.RESULT or not FishingManager.catch_log.is_empty()
		&"keep":
			done = not FishingManager.catch_log.is_empty()
		&"quest":
			done = QuestManager.is_done(&"q_unang_huli")
		&"sell":
			done = EconomyManager.transactions.any(func(e: Dictionary) -> bool: return e.get("kind", "") == "sell")
		&"boat":
			var boat: Boat = region.get_boat(BoatManager.PLAYER_BOAT)
			done = boat != null and boat.is_piloted()
		&"journal":
			done = game.journal_menu != null and game.journal_menu.is_open()
	return done

func to_save_data() -> Dictionary:
	return {"step": step, "skipped": skipped}


## Saves from before the tutorial existed count as finished.
func load_save_data(data: Dictionary) -> void:
	if data.is_empty():
		step = STEPS.size()
		skipped = false
	else:
		step = clampi(int(data.get("step", 0)), 0, STEPS.size())
		skipped = bool(data.get("skipped", false))
	_start_position = Vector2.INF
	step_changed.emit(step)
