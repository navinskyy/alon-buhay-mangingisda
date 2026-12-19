class_name Game
extends Node
## The in-game composition root: loads the current Region into World and
## connects it to the UI (HUD, dialogue, touch controls, pause menu).
## Also owns pausing and autosaving.

## Game minutes a sea crossing takes.
const TRAVEL_MINUTES: float = 45.0
## Music for the island and the hour: each island has a day theme; nights are calm.
## Seconds between landing a fish and its card: time to see it held up.
const CATCH_CARD_DELAY: float = 1.3
const REGION_MUSIC: Dictionary = {
	&"barangay_baybay": [&"baybay_day", &"baybay_night"],
	&"isla_verde": [&"verde_day", &"islands_night"],
	&"isla_ng_kawayan": [&"kawayan_day", &"islands_night"],
	&"pulo_ng_parola": [&"parola_day", &"islands_night"],
	&"bahura_ng_liwanag": [&"bahura", &"bahura"],
	&"lawa_ng_ulap": [&"ulap", &"islands_night"],
}

var region: Region = null
var day_night: DayNight
var weather_overlay: WeatherOverlay
var journal_menu: JournalMenu
var ending_screen: EndingScreen
var cooking_menu: CookingMenu
var _ending_pending: bool = false
var _autosave_timer: float = 0.0
var _sleeping: bool = false
var _traveling: bool = false

@onready var world: Node2D = %World
@onready var hud: HUD = %HUD
@onready var touch_controls: TouchControls = %TouchControls
@onready var dialogue_box: DialogueBox = %DialogueBox
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var fishing: FishingController = %Fishing
@onready var reeling_minigame: ReelingMinigame = %ReelingMinigame
@onready var catch_result: CatchResult = %CatchResult
@onready var inventory_menu: InventoryMenu = %InventoryMenu
@onready var shop_menu: ShopMenu = %ShopMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	GameManager.dialogue_requested.connect(dialogue_box.open)
	SaveManager.game_saved.connect(_on_game_saved)
	SaveManager.save_failed.connect(_on_save_failed)
	touch_controls.pause_pressed.connect(toggle_pause)
	pause_menu.resume_requested.connect(toggle_pause)
	pause_menu.save_requested.connect(_on_save_requested)
	pause_menu.quit_requested.connect(_on_quit_requested)
	touch_controls.bag_pressed.connect(open_inventory)
	fishing.hint_changed.connect(hud.set_fishing_hint)
	fishing.hint_changed.connect(touch_controls.set_fishing_hint)
	fishing.message.connect(hud.show_toast)
	fishing.reeling_started.connect(reeling_minigame.open)
	fishing.reeling_ended.connect(reeling_minigame.close)
	fishing.catch_ready.connect(_on_catch_ready)
	catch_result.decided.connect(fishing.resolve_catch)
	GameManager.shop_requested.connect(shop_menu.open)
	ProgressionManager.level_up.connect(_on_level_up)
	TimeManager.day_changed.connect(_on_day_changed)
	GameManager.sleep_requested.connect(sleep_until_morning)
	GameManager.notified.connect(hud.show_toast)
	GameManager.travel_requested.connect(travel_to)
	WeatherManager.weather_changed.connect(_on_weather_changed)
	journal_menu = JournalMenu.new()
	journal_menu.name = "JournalMenu"
	$UI.add_child(journal_menu)
	$UI.move_child(journal_menu, pause_menu.get_index())
	inventory_menu.journal_requested.connect(_on_journal_from_bag)
	inventory_menu.gift_given.connect(_on_gift_given)
	cooking_menu = CookingMenu.new()
	cooking_menu.name = "CookingMenu"
	$UI.add_child(cooking_menu)
	$UI.move_child(cooking_menu, pause_menu.get_index())
	GameManager.cooking_requested.connect(cooking_menu.open)
	ending_screen = EndingScreen.new()
	ending_screen.name = "EndingScreen"
	add_child(ending_screen)
	ending_screen.finished.connect(_on_ending_finished)
	QuestManager.quest_completed.connect(_on_quest_completed)
	dialogue_box.closed.connect(_on_dialogue_closed)
	day_night = DayNight.new()
	world.add_child(day_night)
	weather_overlay = WeatherOverlay.new()
	add_child(weather_overlay)
	move_child(weather_overlay, world.get_index() + 1)
	load_region(GameManager.current_region_id)
	GameManager.in_game = true


func _exit_tree() -> void:
	if GameManager.current_region == region:
		GameManager.current_region = null
	GameManager.in_game = false


func load_region(region_id: StringName) -> void:
	if region != null:
		region.queue_free()
	var scene: PackedScene = load(GameManager.get_region_scene_path(region_id)) as PackedScene
	region = scene.instantiate() as Region
	world.add_child(region)
	GameManager.current_region = region
	GameManager.current_region_id = region.region_id
	ProgressionManager.visit_region.call_deferred(region.region_id)
	if not GameManager.pending_world_data.is_empty():
		region.load_save_data(GameManager.pending_world_data)
		GameManager.pending_world_data = {}
	region.prompt_changed.connect(_on_prompt_changed)
	fishing.set_region(region)
	_spawn_pet()
	_on_prompt_changed(region.current_prompt())
	hud.show_region_name(region.display_name)
	_update_ambience()


## Bantay: the stray at Aling Rosa's stall, or (once adopted) at your heels on every island.
func _spawn_pet() -> void:
	if not PetManager.adopted and region.region_id != &"barangay_baybay":
		return
	var pet := Pet.new()
	pet.name = "Bantay"
	var entities: Node = region.get_node_or_null(^"Entities")
	(entities if entities != null else region).add_child(pet)
	if PetManager.adopted:
		pet.player = region.player
		pet.global_position = region.player.global_position + Vector2(-14, 6)
	else:
		pet.position = Pet.STRAY_SPOT


## Which ambience loop fits the moment: rain, night crickets, or daytime waves.
func ambience_id() -> StringName:
	if WeatherManager.is_raining():
		return &"rain"
	if Weather.daylight(TimeManager.get_hour_float()) < 0.3:
		return &"night"
	return &"waves"



func music_id() -> StringName:
	if ending_screen != null and ending_screen.playing:
		return &"ending"  # the credits keep their own theme
	var tracks: Array = REGION_MUSIC.get(GameManager.current_region_id, REGION_MUSIC[&"barangay_baybay"])
	var daytime: bool = Weather.daylight(TimeManager.get_hour_float()) >= 0.3
	if daytime and FiestaManager.is_today() and GameManager.current_region_id == &"barangay_baybay":
		return &"fiesta"
	return tracks[1] if Weather.daylight(TimeManager.get_hour_float()) < 0.3 else tracks[0]


func _update_ambience() -> void:
	AudioManager.play_ambience(ambience_id())
	AudioManager.play_music(music_id())


func _process(delta: float) -> void:
	if Engine.get_process_frames() % 30 == 0:
		_update_ambience()
	if Engine.get_process_frames() % 8 == 0 and TutorialManager.is_active():
		TutorialManager.check(self)
	if get_tree().paused or GameManager.current_slot < 0:
		return
	_autosave_timer += delta
	if _autosave_timer >= SaveManager.AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		SaveManager.save_game(GameManager.current_slot, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not pause_menu.is_settings_open() and not inventory_menu.is_open() \
			and not shop_menu.is_open() and not journal_menu.is_open() and not cooking_menu.is_open():
		get_viewport().set_input_as_handled()
		toggle_pause()
	elif event.is_action_pressed(&"open_inventory") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open_inventory()
	elif event.is_action_pressed(&"open_journal") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open_journal()
	elif event.is_action_pressed(&"open_map") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open_journal(JournalMenu.Tab.MAP)


func open_journal(tab: JournalMenu.Tab = JournalMenu.Tab.FISH) -> void:
	if get_tree().paused or fishing.is_busy() or not GameManager.is_gameplay_input_allowed():
		return
	AudioManager.play_sfx(&"ui_confirm")
	journal_menu.open(tab)


func _on_journal_from_bag() -> void:
	inventory_menu.close()
	open_journal()


func open_inventory() -> void:
	if get_tree().paused or fishing.is_busy() or not GameManager.is_gameplay_input_allowed():
		return
	AudioManager.play_sfx(&"ui_confirm")
	inventory_menu.open(region)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			if GameManager.current_slot >= 0 and region != null:
				SaveManager.save_game(GameManager.current_slot, true)


func toggle_pause() -> void:
	var paused: bool = not get_tree().paused
	get_tree().paused = paused
	if paused:
		AudioManager.play_sfx(&"ui_confirm")
		pause_menu.open()
	else:
		AudioManager.play_sfx(&"ui_back")
		pause_menu.close()


## The fish leaps into your hands and you hold it up for a moment before the card appears.
func _on_catch_ready(species: FishData, fish: FishInstance, info: Dictionary) -> void:
	await get_tree().create_timer(CATCH_CARD_DELAY).timeout
	if fishing.state == FishingController.State.RESULT:
		catch_result.open(species, fish, info)


func _on_gift_given(npc: NPC, lines: PackedStringArray) -> void:
	var hearts: int = FriendshipManager.hearts(npc.data.id)
	hud.show_toast("%s  %s" % [npc.data.display_name, "♥".repeat(hearts) if hearts > 0 else "♡"])
	await GameManager.request_dialogue(npc.data.display_name, lines)


func _on_quest_completed(quest: QuestData) -> void:
	if quest.id == EndingScreen.STORY_QUEST:
		_ending_pending = true  # rolls once Mang Isko has finished talking


func _on_dialogue_closed() -> void:
	if _ending_pending:
		_ending_pending = false
		ending_screen.play()


func _on_ending_finished() -> void:
	_update_ambience()
	if GameManager.current_slot >= 0:
		SaveManager.save_game(GameManager.current_slot, true)
	hud.show_toast("Story complete! The sea is still yours.")


func _on_level_up(level: int) -> void:
	AudioManager.play_sfx(&"catch")
	hud.show_toast("Reputation level %d! New goods at the shops." % level)


func _on_day_changed(day: int) -> void:
	if not _sleeping:
		hud.show_toast("Day %d. Aling Rosa has new orders." % day)


func _on_weather_changed(kind: Weather.Kind) -> void:
	var messages: Array[String] = ["The sky clears up.", "Clouds roll in.", "It starts to rain. Fish bite more!",
		"A storm is coming! Stay close to shore."]
	if GameManager.in_game and not _sleeping:
		hud.show_toast(messages[kind])


## Sails to another region: fade out, load it, arrive by boat at `point_id`, autosave.
func travel_to(region_id: StringName, point_id: StringName) -> void:
	if _traveling:
		return
	_traveling = true
	GameManager.push_input_block(&"travel")
	await SceneManager.fade_through(_arrive.bind(region_id, point_id))
	GameManager.pop_input_block(&"travel")
	_traveling = false


func _arrive(region_id: StringName, point_id: StringName) -> void:
	TimeManager.advance(TRAVEL_MINUTES)
	load_region(region_id)
	await get_tree().process_frame
	var boat: Boat = region.get_boat(BoatManager.PLAYER_BOAT)
	var point: TravelPoint = null
	for node: Node in get_tree().get_nodes_in_group(&"travel_points"):
		if node is TravelPoint and region.is_ancestor_of(node) and (node as TravelPoint).travel_id == point_id:
			point = node
	if boat != null:
		if point != null:
			boat.global_position = point.arrival_position(Vector2(region.map_size))
			boat.reset_physics_interpolation()
		boat.board(region.player)
		region.camera.snap_to_target()
	if GameManager.current_slot >= 0:
		SaveManager.save_game(GameManager.current_slot, true)


## Fades out, skips to 6 AM, autosaves and fades back in (from the Home bed).
func sleep_until_morning() -> void:
	if _sleeping:
		return
	_sleeping = true
	GameManager.push_input_block(&"sleep")
	await SceneManager.fade_through(_pass_the_night)
	GameManager.pop_input_block(&"sleep")
	_sleeping = false
	hud.show_toast("Good morning! Day %d. %s." % [TimeManager.get_day(), Weather.display_name(WeatherManager.current)])


func _pass_the_night() -> void:
	TimeManager.advance(minutes_until_morning(TimeManager.total_minutes))
	WeatherManager.set_weather(Weather.next(WeatherManager.current, WeatherManager.rng))
	if GameManager.current_slot >= 0:
		SaveManager.save_game(GameManager.current_slot, true)
	await get_tree().create_timer(0.6, true).timeout


## Game minutes from `total_minutes` until the next 6:00 AM.
static func minutes_until_morning(total_minutes: float) -> float:
	var of_day: float = fmod(total_minutes, TimeManager.MINUTES_PER_DAY)
	var wake: float = TimeManager.START_MINUTE
	return wake - of_day if of_day < wake else TimeManager.MINUTES_PER_DAY - of_day + wake


func _on_prompt_changed(prompt: String) -> void:
	hud.set_prompt(prompt)
	touch_controls.set_prompt(prompt)


func _on_save_requested() -> void:
	if SaveManager.save_game(GameManager.current_slot):
		pause_menu.set_status("Saved to slot %d." % (GameManager.current_slot + 1))


func _on_quit_requested() -> void:
	SaveManager.save_game(GameManager.current_slot, true)
	GameManager.return_to_title()


func _on_game_saved(_slot: int, is_autosave: bool) -> void:
	_autosave_timer = 0.0
	AudioManager.play_sfx(&"save")
	hud.show_toast("Autosaved" if is_autosave else "Game saved")


func _on_save_failed(_slot: int, reason: String) -> void:
	hud.show_toast("Save failed: %s" % reason)
