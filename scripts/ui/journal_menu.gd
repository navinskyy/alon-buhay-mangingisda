class_name JournalMenu
extends Control
## The fisher's journal: discovered fish and records, quests, a map of each
## island, and achievements. Opens with J (or from the bag); pauses the game.

signal closed

enum Tab { FISH, QUESTS, MAP, ACHIEVEMENTS, FINDS, FRIENDS }

const TAB_NAMES: Array[String] = ["Fish", "Quests", "Map", "Awards", "Finds", "Friends"]
const PANEL_SIZE: Vector2 = Vector2(470, 318)
const MAP_SIZE: Vector2 = Vector2(400, 250)
const INK: Color = Color(0.357, 0.227, 0.118)
const FADED: Color = Color(0.55, 0.45, 0.35)
## Short names for the map's island buttons.
const MAP_TABS: Dictionary = {
	&"barangay_baybay": "Baybay", &"isla_verde": "Verde", &"isla_ng_kawayan": "Kawayan",
	&"pulo_ng_parola": "Parola", &"bahura_ng_liwanag": "Bahura", &"lawa_ng_ulap": "Ulap",
}

var current_tab: Tab = Tab.FISH
## Region shown on the map tab.
var map_region: StringName = &""
var selected_fish: StringName = &""

var _tab_buttons: Array[Button] = []
var _content: Control
var _title: Label
var _close: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.051, 0.063, 0.122, 0.6)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = PANEL_SIZE
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -PANEL_SIZE.x / 2.0
	panel.offset_top = -PANEL_SIZE.y / 2.0
	panel.offset_right = PANEL_SIZE.x / 2.0
	panel.offset_bottom = PANEL_SIZE.y / 2.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.clip_contents = true
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	_title = Label.new()
	_title.text = "Journal"
	_title.add_theme_color_override(&"font_color", INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	for i: int in TAB_NAMES.size():
		var button := Button.new()
		button.text = TAB_NAMES[i]
		button.toggle_mode = true
		button.pressed.connect(switch_tab.bind(i))
		header.add_child(button)
		_tab_buttons.append(button)
	_close = Button.new()
	_close.text = "Close"
	_close.pressed.connect(close)
	header.add_child(_close)
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_content)
	hide()
	UISounds.wire(self)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"open_journal") \
			or event.is_action_pressed(&"open_map"):
		get_viewport().set_input_as_handled()
		close()


func open(tab: Tab = Tab.FISH) -> void:
	map_region = GameManager.current_region_id
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	get_tree().paused = true
	switch_tab(tab)
	_tab_buttons[tab].grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	AudioManager.play_sfx(&"ui_back")
	closed.emit()


func is_open() -> bool:
	return visible


func switch_tab(tab: int) -> void:
	current_tab = tab as Tab
	for i: int in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == tab)
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match current_tab:
		Tab.FISH:
			_build_fish()
		Tab.QUESTS:
			_build_quests()
		Tab.MAP:
			_build_map()
		Tab.ACHIEVEMENTS:
			_build_achievements()
		Tab.FINDS:
			_build_finds()
		Tab.FRIENDS:
			_build_friends()


# --- Fish ------------------------------------------------------------------------

func discovered_count() -> int:
	var count: int = 0
	for fish: FishData in ContentRegistry.all_fish():
		if FishingManager.catch_log.has(String(fish.id)):
			count += 1
	return count


func _build_fish() -> void:
	var all_fish: Array[FishData] = ContentRegistry.all_fish()
	_title.text = "Fish  %d / %d discovered" % [discovered_count(), all_fish.size()]
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(row)
	var grid := GridContainer.new()
	grid.name = "FishGrid"
	grid.columns = 5
	row.add_child(grid)
	for fish: FishData in all_fish:
		var known: bool = FishingManager.catch_log.has(String(fish.id))
		var button := Button.new()
		button.icon = fish.icon
		button.custom_minimum_size = Vector2(34, 30)
		button.expand_icon = false
		button.tooltip_text = fish.get_display_name() if known else "???"
		if not known:
			button.modulate = Color(0.1, 0.1, 0.15, 0.75)
		button.pressed.connect(_show_fish.bind(fish.id))
		grid.add_child(button)
	var details := Label.new()
	details.name = "FishDetails"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size = Vector2(220, 0)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	details.add_theme_color_override(&"font_color", INK)
	row.add_child(details)
	_show_fish(selected_fish if selected_fish != &"" else all_fish[0].id)


func _show_fish(fish_id: StringName) -> void:
	selected_fish = fish_id
	var details: Label = _content.find_child("FishDetails", true, false) as Label
	if details != null:
		details.text = fish_text(fish_id)


## The journal entry for a species (hidden details until you've caught one).
func fish_text(fish_id: StringName) -> String:
	var fish: FishData = ContentRegistry.get_fish(fish_id)
	var entry: Dictionary = FishingManager.catch_log.get(String(fish_id), {})
	if entry.is_empty():
		var where: String = "around Barangay Baybay"
		if not fish.regions.is_empty():
			where = "at " + String(GameManager.REGION_NAMES.get(fish.regions[0], fish.regions[0]))
		return "???\n\nNot caught yet. Lives in %s waters %s." % [", ".join(fish.habitats).replace("_", " "), where]
	var lines: PackedStringArray = [fish.get_display_name(), "", fish.description, ""]
	if fish.protected:
		lines.append("PROTECTED — always release.")
	lines.append("Caught %d · Released %d" % [int(entry.get("caught", 0)), int(entry.get("released", 0))])
	var best_weight: float = float(entry.get("best_weight", 0.0))
	var best_length: float = float(entry.get("best_length", 0.0))
	lines.append("Record: %.2f kg · %.0f cm" % [best_weight, best_length])
	lines.append("Waters: %s" % ", ".join(fish.habitats))
	lines.append("Bites %d:00-%d:00 · likes %s" % [fish.active_hours.x, fish.active_hours.y,
		", ".join(fish.preferred_baits)])
	if not fish.weather.is_empty():
		lines.append("Weather: %s" % ", ".join(fish.weather))
	return "\n".join(lines)


# --- Quests -----------------------------------------------------------------------

func _build_quests() -> void:
	_title.text = "Quests"
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var label := Label.new()
	label.name = "QuestText"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override(&"font_color", INK)
	label.text = quests_text()
	scroll.add_child(label)


func quests_text() -> String:
	var lines: PackedStringArray = []
	var active: Array[QuestData] = QuestManager.active_quests()
	lines.append("In progress" if not active.is_empty() else "No quests in progress. Talk to people around the island!")
	for quest: QuestData in active:
		lines.append("★ %s" % quest.title)
		lines.append("   %s" % quest.summary)
		var inventories: Array[Inventory] = [InventoryManager.bag]
		for i: int in quest.objectives.size():
			lines.append("   · " + QuestManager.log.describe(quest, i, inventories))
	var done: PackedStringArray = []
	for quest: QuestData in QuestManager.all_quests():
		if QuestManager.is_done(quest.id):
			done.append("✓ %s" % quest.title)
	if not done.is_empty():
		lines.append("")
		lines.append("Completed")
		lines.append_array(done)
	return "\n".join(lines)


# --- Map ----------------------------------------------------------------------------

func _build_map() -> void:
	var regions: Array[StringName] = []
	for region_id: StringName in GameManager.REGION_SCENES.keys():
		if region_id == &"barangay_baybay" or ProgressionManager.visited_regions.has(region_id) \
				or GameManager.current_region_id == region_id:
			regions.append(region_id)
	if not regions.has(map_region):
		map_region = GameManager.current_region_id
	var bar := HBoxContainer.new()
	_content.add_child(bar)
	for region_id: StringName in regions:
		var button := Button.new()
		button.text = MAP_TABS.get(region_id, String(region_id))
		button.toggle_mode = true
		button.set_pressed_no_signal(region_id == map_region)
		button.pressed.connect(_show_region.bind(region_id))
		bar.add_child(button)
	_title.text = "Map"
	var map := JournalMap.new()
	map.name = "Map"
	map.custom_minimum_size = MAP_SIZE
	map.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map.show_region(map_region)
	_content.add_child(map)
	var legend := Label.new()
	legend.text = "Yellow: you · White: boat · Red: people · Rings: reefs · Stars: finds · Buoys: routes"
	legend.add_theme_color_override(&"font_color", FADED)
	_content.add_child(legend)


func _show_region(region_id: StringName) -> void:
	map_region = region_id
	switch_tab(Tab.MAP)


# --- Achievements ---------------------------------------------------------------------

func _build_achievements() -> void:
	_title.text = "Achievements  %d / %d" % [ProgressionManager.achievements.size(), Achievements.LIST.size()]
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "AchievementList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for def: Dictionary in Achievements.LIST:
		var earned: bool = ProgressionManager.has_achievement(def["id"])
		var label := Label.new()
		label.text = "%s %s — %s" % ["★" if earned else "·", def["title"], def["desc"]]
		label.add_theme_color_override(&"font_color", INK if earned else FADED)
		list.add_child(label)


# --- Discoveries ---------------------------------------------------------------------

func _build_finds() -> void:
	var all: Array[DiscoveryData] = ContentRegistry.all_discoveries()
	_title.text = "Discoveries  %d / %d" % [ProgressionManager.discoveries.size(), all.size()]
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var label := Label.new()
	label.name = "FindsText"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override(&"font_color", INK)
	label.text = finds_text()
	scroll.add_child(label)


# --- Friends -------------------------------------------------------------------------

func _build_friends() -> void:
	_title.text = "Friends"
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var label := Label.new()
	label.name = "FriendsText"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override(&"font_color", INK)
	label.text = friends_text()
	scroll.add_child(label)


## Everyone you've met, their hearts, and (from 3 hearts) what they love.
static func friends_text() -> String:
	var lines: PackedStringArray = []
	for npc_id: StringName in FriendshipManager.PEOPLE.keys():
		if not FriendshipManager.knows(npc_id):
			continue
		var data: NPCData = load("res://data/npc/%s.tres" % npc_id)
		var hearts: int = FriendshipManager.hearts(npc_id)
		lines.append("%s  %s%s" % [data.display_name, "♥".repeat(hearts),
			"♡".repeat(FriendshipManager.MAX_HEARTS - hearts)])
		if hearts >= 3:
			var loves: PackedStringArray = []
			for tag: StringName in FriendshipManager.PEOPLE[npc_id]["loved"]:
				loves.append(_gift_name(tag))
			lines.append("   Loves: " + ", ".join(loves))
	if lines.is_empty():
		return "Talk to people around the islands, and give them gifts from your bag, to make friends."
	lines.append("")
	lines.append("Talk to friends every day, and give one gift a day from your bag.")
	return "\n".join(lines)


static func _gift_name(tag: StringName) -> String:
	match tag:
		&"fish":
			return "any fish"
		&"dish":
			return "home cooking"
		&"trophy":
			return "trophies"
	var fish: FishData = ContentRegistry.get_fish(tag)
	if fish != null:
		return fish.name_fil
	var item: ItemData = ContentRegistry.get_item(tag)
	return item.display_name.get_slice(" (", 0) if item != null else String(tag)


## Found places with their story; the rest as hints, grouped by island.
func finds_text() -> String:
	var lines: PackedStringArray = []
	var region: StringName = &""
	for discovery: DiscoveryData in ContentRegistry.all_discoveries():
		if discovery.region != region:
			region = discovery.region
			if not lines.is_empty():
				lines.append("")
			lines.append(String(GameManager.REGION_NAMES.get(region, region)))
		if ProgressionManager.has_discovery(discovery.id):
			lines.append("★ %s — %s" % [discovery.title, discovery.lines[0]])
		else:
			lines.append("· ??? — %s" % discovery.hint)
	return "\n".join(lines)
