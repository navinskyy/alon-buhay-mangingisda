class_name InventoryMenu
extends Control
## Bag and boat storage screen. Pauses the game while open.
## Select a slot to see details; move items between bag and bangka; pick bait.

signal closed

## How close (px) the player must be to a moored boat to reach its storage.
const BOAT_REACH: float = 40.0

var _boat: Boat = null
var _selected: SlotButton = null
var _group := ButtonGroup.new()

@onready var bag_grid: GridContainer = %BagGrid
@onready var boat_title: Label = %BoatTitle
@onready var boat_grid: GridContainer = %BoatGrid
@onready var detail_icon: TextureRect = %DetailIcon
@onready var detail_name: Label = %DetailName
@onready var detail_text: Label = %DetailText
@onready var detail_stats: Label = %DetailStats
@onready var move_button: Button = %MoveButton
@onready var use_bait_button: Button = %UseBaitButton
@onready var rod_label: Label = %RodLabel
@onready var bait_label: Label = %BaitLabel
@onready var reputation_label: Label = %ReputationLabel
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	for i: int in InventoryManager.BAG_SIZE:
		bag_grid.add_child(_make_slot())
	move_button.pressed.connect(_on_move)
	use_bait_button.pressed.connect(_on_use_bait)
	close_button.pressed.connect(close)
	InventoryManager.bag_changed.connect(_refresh)
	InventoryManager.storage_changed.connect(func(_id: StringName) -> void: _refresh())
	InventoryManager.equipment_changed.connect(_refresh)
	UISounds.wire(self)


func open(region: Region) -> void:
	_boat = _reachable_boat(region)
	_selected = null
	_refresh()
	show()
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


func _make_slot() -> SlotButton:
	var slot := SlotButton.new()
	slot.button_group = _group
	slot.pressed.connect(func() -> void: _select(slot))
	slot.focus_entered.connect(func() -> void: _select(slot))
	return slot


func _refresh() -> void:
	if not is_node_ready():
		return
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
	var rod: RodData = InventoryManager.get_rod()
	rod_label.text = "Rod: %s" % (rod.display_name.get_slice(" (", 0) if rod != null else "none")
	var bait: BaitData = InventoryManager.get_bait()
	bait_label.text = "Bait: %s x%d" % [bait.display_name.get_slice(" (", 0), InventoryManager.bait_count()] \
			if bait != null else "Bait: none"
	reputation_label.text = "Reputation %d" % FishingManager.reputation
	_show_details()


func _select(slot: SlotButton) -> void:
	_selected = slot
	slot.set_pressed_no_signal(true)
	_show_details()


func _show_details() -> void:
	var stack: ItemStack = _selected.stack if _selected != null else null
	move_button.visible = false
	use_bait_button.visible = false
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


func _on_use_bait() -> void:
	if _selected != null and _selected.stack != null:
		InventoryManager.equip_bait(_selected.stack.item_id)
