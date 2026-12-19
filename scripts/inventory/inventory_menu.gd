class_name InventoryMenu
extends Control
## Bag, boat storage and equipment screen. Pauses the game while open.
## Select a slot to see details; move items between bag and bangka; pick bait;
## equip rods, lines, hooks and reels.

signal closed
## The Journal button was pressed (the game closes the bag and opens the journal).
signal journal_requested
## The player gave a gift: the game shows the person's reply.
signal gift_given(npc: NPC, lines: PackedStringArray)

const GIFT_REACH: float = 40.0

## How close (px) the player must be to a moored boat to reach its storage.
const BOAT_REACH: float = 40.0

var _boat: Boat = null
## Someone close enough to give a gift to.
var _friend: NPC = null
var _give_button: Button
var _selected: SlotButton = null
## Equipment slot selected in the gear row (-1 = rod), or null when a bag slot is selected.
var _selected_gear: Variant = null
var _group := ButtonGroup.new()
var _gear_buttons: Array[Button] = []

@onready var bag_grid: GridContainer = %BagGrid
@onready var boat_title: Label = %BoatTitle
@onready var boat_grid: GridContainer = %BoatGrid
@onready var detail_icon: TextureRect = %DetailIcon
@onready var detail_name: Label = %DetailName
@onready var detail_text: Label = %DetailText
@onready var detail_stats: Label = %DetailStats
@onready var move_button: Button = %MoveButton
@onready var use_bait_button: Button = %UseBaitButton
@onready var equip_button: Button = %EquipButton
@onready var gear_row: HBoxContainer = %GearRow
@onready var stats_label: Label = %StatsLabel
@onready var bait_label: Label = %BaitLabel
@onready var reputation_label: Label = %ReputationLabel
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	for i: int in InventoryManager.bag.size():
		bag_grid.add_child(_make_slot())
	for slot: int in [-1, GearData.Slot.LINE, GearData.Slot.HOOK, GearData.Slot.REEL]:
		var gear_button := Button.new()
		gear_button.custom_minimum_size = SlotButton.SIZE
		gear_button.toggle_mode = true
		gear_button.button_group = _group
		gear_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gear_button.pressed.connect(_select_gear.bind(slot))
		gear_button.focus_entered.connect(_select_gear.bind(slot))
		gear_row.add_child(gear_button)
		_gear_buttons.append(gear_button)
	move_button.pressed.connect(_on_move)
	use_bait_button.pressed.connect(_on_use_bait)
	equip_button.pressed.connect(_on_equip)
	_give_button = Button.new()
	_give_button.name = "GiveButton"
	_give_button.pressed.connect(_on_give)
	equip_button.get_parent().add_child(_give_button)
	close_button.pressed.connect(close)
	var journal_button := Button.new()
	journal_button.name = "JournalButton"
	journal_button.text = "Journal"
	journal_button.pressed.connect(func() -> void: journal_requested.emit())
	close_button.get_parent().add_child(journal_button)
	close_button.get_parent().move_child(journal_button, close_button.get_index())
	InventoryManager.bag_changed.connect(_refresh)
	InventoryManager.storage_changed.connect(func(_id: StringName) -> void: _refresh())
	InventoryManager.equipment_changed.connect(_refresh)
	UISounds.wire(self)


func open(region: Region) -> void:
	_boat = _reachable_boat(region)
	_friend = _nearby_friend(region)
	_selected = null
	_selected_gear = null
	_refresh()
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	get_tree().paused = true
	(bag_grid.get_child(0) as Button).grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	AudioManager.play_sfx(&"ui_back")
	closed.emit()


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"open_inventory") or event.is_action_pressed(&"ui_cancel") \
			or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()


func _reachable_boat(region: Region) -> Boat:
	if region == null:
		return null
	var aboard: Boat = region.player.vehicle as Boat
	if aboard != null:
		return aboard
	for boat: Boat in region.get_boats():
		if boat.global_position.distance_to(region.player.global_position) <= BOAT_REACH:
			return boat
	return null


func _nearby_friend(region: Region) -> NPC:
	if region == null or not region.player.is_on_foot():
		return null
	var best: NPC = null
	for node: Node in region.get_tree().get_nodes_in_group(&"npcs"):
		var npc := node as NPC
		if npc == null or not region.is_ancestor_of(npc) or not npc.is_around() or npc.data == null \
				or not FriendshipManager.PEOPLE.has(npc.data.id):
			continue
		var distance: float = npc.global_position.distance_to(region.player.global_position)
		if distance <= GIFT_REACH and (best == null or distance < best.global_position.distance_to(
				region.player.global_position)):
			best = npc
	return best


func _on_give() -> void:
	if _friend == null or _selected == null or _selected.stack == null or _selected.inventory != InventoryManager.bag:
		return
	var result: Dictionary = FriendshipManager.give(_friend.data.id, _selected.slot_index)
	if not bool(result["ok"]):
		detail_stats.text += "\n" + "\n".join(result["lines"])
		return
	var friend: NPC = _friend
	close()
	gift_given.emit(friend, result["lines"])


func _make_slot() -> SlotButton:
	var slot := SlotButton.new()
	slot.button_group = _group
	slot.pressed.connect(func() -> void: _select(slot))
	slot.focus_entered.connect(func() -> void: _select(slot))
	return slot


func _refresh() -> void:
	if not is_node_ready():
		return
	while bag_grid.get_child_count() < InventoryManager.bag.size():  # the bag grows with the house
		bag_grid.add_child(_make_slot())
	for i: int in bag_grid.get_child_count():
		(bag_grid.get_child(i) as SlotButton).show_stack(InventoryManager.bag, i)
	boat_title.visible = _boat != null
	boat_grid.visible = _boat != null
	if _boat != null:
		var storage: Inventory = InventoryManager.get_storage(_boat.boat_id)
		while boat_grid.get_child_count() < storage.size():
			boat_grid.add_child(_make_slot())
		for i: int in boat_grid.get_child_count():
			(boat_grid.get_child(i) as SlotButton).show_stack(storage, i)
		boat_title.text = "Bangka storage"
	var gear_items: Array[ItemData] = [InventoryManager.get_rod(), InventoryManager.get_gear(GearData.Slot.LINE),
		InventoryManager.get_gear(GearData.Slot.HOOK), InventoryManager.get_gear(GearData.Slot.REEL)]
	var slot_names: PackedStringArray = ["Rod", "Line", "Hook", "Reel"]
	for i: int in _gear_buttons.size():
		_gear_buttons[i].icon = gear_items[i].icon if gear_items[i] != null else null
		var empty_text: String = "No %s" % slot_names[i].to_lower()
		_gear_buttons[i].tooltip_text = gear_items[i].display_name if gear_items[i] != null else empty_text
	stats_label.text = InventoryManager.get_fishing_stats().summary().replace(" · Max", "\nMax")  # two lines fit
	stats_label.clip_text = false
	stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats_label.add_theme_constant_override(&"line_spacing", -1)
	var bait: BaitData = InventoryManager.get_bait()
	bait_label.text = "Bait: %s x%d" % [bait.display_name.get_slice(" (", 0), InventoryManager.bait_count()] \
			if bait != null else "Bait: none"
	reputation_label.text = "Reputation %s" % Reputation.describe(ProgressionManager.points)
	_show_details()


func _select(slot: SlotButton) -> void:
	_selected = slot
	_selected_gear = null
	slot.set_pressed_no_signal(true)
	_show_details()


func _select_gear(slot: int) -> void:
	_selected = null
	_selected_gear = slot
	_show_details()


func _show_details() -> void:
	var stack: ItemStack = _selected.stack if _selected != null else null
	move_button.visible = false
	use_bait_button.visible = false
	equip_button.visible = false
	_give_button.visible = _friend != null and stack != null and _selected.inventory == InventoryManager.bag \
			and ContentRegistry.get_item(stack.item_id) is not RodData
	if _give_button.visible:
		_give_button.text = "Give to %s" % _friend.data.display_name
		_give_button.disabled = not FriendshipManager.can_gift_today(_friend.data.id)
	if _selected_gear != null:
		_show_gear_details(int(_selected_gear))
		return
	if stack == null:
		detail_icon.texture = null
		detail_name.text = "Your bag" if _selected == null else "Empty slot"
		detail_text.text = "Select an item to see more."
		detail_stats.text = ""
		return
	detail_icon.texture = ContentRegistry.icon(stack.item_id)
	if stack.is_fish():
		var species: FishData = ContentRegistry.get_fish(stack.item_id)
		var fish: FishInstance = stack.fish
		detail_name.text = species.get_display_name() if species != null else String(stack.item_id)
		detail_text.text = species.description if species != null else ""
		detail_stats.text = "%.2f kg · %.1f cm\n%s · %s (%d%%)\nWorth about %s" % [
			fish.weight_kg, fish.length_cm, fish.get_quality_name(), fish.get_freshness_label(),
			roundi(fish.freshness * 100.0), Wallet.format_pesos(fish.estimate_value(species))]
	else:
		var item: ItemData = ContentRegistry.get_item(stack.item_id)
		detail_name.text = item.display_name if item != null else String(stack.item_id)
		detail_text.text = item.description if item != null else ""
		detail_stats.text = "Quantity %d" % stack.quantity
		if ContentRegistry.get_bait(stack.item_id) != null and stack.item_id != InventoryManager.equipped_bait:
			use_bait_button.visible = true
		if item is DishData:
			detail_stats.text += "\n" + (item as DishData).buff_text()
			if _selected.inventory == InventoryManager.bag:
				equip_button.visible = true
				equip_button.text = "Eat"
		if InventoryManager.is_equippable(stack.item_id) and _selected.inventory == InventoryManager.bag:
			equip_button.visible = true
			equip_button.text = "Equip"
			detail_stats.text += "\n" + ShopMenu._gear_stats_text(item)
	if _boat != null:
		move_button.visible = true
		move_button.text = "Move to bag" if _selected.inventory != InventoryManager.bag else "Move to bangka"


func _on_move() -> void:
	if _selected == null or _selected.stack == null or _boat == null:
		return
	var storage: Inventory = InventoryManager.get_storage(_boat.boat_id)
	var source: Inventory = _selected.inventory
	var target: Inventory = storage if source == InventoryManager.bag else InventoryManager.bag
	if not source.transfer_slot(_selected.slot_index, target):
		detail_stats.text += "\nNo room there."
	_refresh()


func _show_gear_details(slot: int) -> void:
	var item: ItemData = InventoryManager.get_rod() if slot < 0 else InventoryManager.get_gear(slot as GearData.Slot)
	if item == null:
		detail_icon.texture = null
		detail_name.text = "No %s equipped" % GearData.SLOT_NAMES[slot].to_lower()
		detail_text.text = "Buy or craft one at Mang Tomas's workshop."
		detail_stats.text = ""
		return
	detail_icon.texture = item.icon
	detail_name.text = item.display_name
	detail_text.text = item.description
	detail_stats.text = "Equipped\n" + ShopMenu._gear_stats_text(item)
	if slot >= 0:
		equip_button.visible = true
		equip_button.text = "Unequip"


func _on_equip() -> void:
	var error: String = ""
	if _selected_gear != null:
		error = InventoryManager.unequip_gear(int(_selected_gear) as GearData.Slot)
	elif _selected != null and _selected.stack != null and ContentRegistry.get_item(_selected.stack.item_id) is DishData:
		error = CookingManager.eat(_selected.stack.item_id)
		if error.is_empty():
			_selected = null
			_refresh()
			return
	elif _selected != null and _selected.stack != null:
		error = InventoryManager.equip(_selected.stack.item_id)
	if not error.is_empty():
		detail_stats.text += "\n" + error
	else:
		AudioManager.play_sfx(&"board")
		_selected = null
		_selected_gear = null
	_refresh()


func _on_use_bait() -> void:
	if _selected != null and _selected.stack != null:
		InventoryManager.equip_bait(_selected.stack.item_id)
