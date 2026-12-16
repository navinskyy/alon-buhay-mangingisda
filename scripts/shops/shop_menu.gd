class_name ShopMenu
extends Control
## One screen for every shop: Sell, Buy, Orders and Craft tabs, shown when the
## shop offers them. Pauses the game while open. All changes go through
## EconomyManager commands; this script only displays and forwards choices.

signal closed

enum Tab { SELL, BUY, ORDERS, CRAFT, HOUSE }

const TAB_NAMES: PackedStringArray = ["Sell", "Buy", "Orders", "Craft", "House"]
## The shop whose owner renovates your house.
const BUILDER_SHOP: StringName = &"workshop"
const DARK_TEXT: Color = Color("5b3a1e")
const LOCKED_TEXT: Color = Color("6b6f7d")

var shop: ShopData = null
var _tab: Tab = Tab.SELL
var _rows: Array[Dictionary] = []
var _selected: int = -1
var _quantity: int = 1
var _tab_group := ButtonGroup.new()
var _row_group := ButtonGroup.new()
var _tab_buttons: Array[Button] = []

@onready var title_label: Label = %TitleLabel
@onready var money_label: Label = %MoneyLabel
@onready var greeting_label: Label = %GreetingLabel
@onready var tab_row: HBoxContainer = %TabRow
@onready var list: VBoxContainer = %List
@onready var scroll: ScrollContainer = %Scroll
@onready var detail_icon: TextureRect = %DetailIcon
@onready var detail_name: Label = %DetailName
@onready var detail_text: Label = %DetailText
@onready var detail_info: Label = %DetailInfo
@onready var quantity_row: HBoxContainer = %QuantityRow
@onready var minus_button: Button = %MinusButton
@onready var quantity_label: Label = %QuantityLabel
@onready var plus_button: Button = %PlusButton
@onready var action_button: Button = %ActionButton
@onready var status_label: Label = %StatusLabel
@onready var footer_label: Label = %FooterLabel
@onready var sell_all_button: Button = %SellAllButton
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	for i: int in TAB_NAMES.size():
		var button := Button.new()
		button.text = TAB_NAMES[i]
		button.toggle_mode = true
		button.button_group = _tab_group
		button.pressed.connect(_switch_tab.bind(i))
		tab_row.add_child(button)
		_tab_buttons.append(button)
	minus_button.pressed.connect(_change_quantity.bind(-1))
	plus_button.pressed.connect(_change_quantity.bind(1))
	action_button.pressed.connect(_on_action)
	sell_all_button.pressed.connect(_on_sell_all)
	close_button.pressed.connect(close)
	EconomyManager.money_changed.connect(func(_amount: int, _delta: int) -> void: _refresh_money())
	UISounds.wire(self)


func open(new_shop: ShopData) -> void:
	shop = new_shop
	title_label.text = shop.display_name
	greeting_label.text = "%s: \"%s\"" % [shop.owner_name, shop.greeting]
	var tabs: Array[bool] = [shop.buys_fish or not shop.buy_prices.is_empty(), not shop.stock.is_empty(),
		shop.has_orders, not shop.recipes.is_empty(), shop.id == BUILDER_SHOP]
	var first: int = -1
	for i: int in _tab_buttons.size():
		_tab_buttons[i].visible = tabs[i]
		if tabs[i] and first < 0:
			first = i
	_refresh_money()
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	get_tree().paused = true
	_switch_tab(first)
	_tab_buttons[first].grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	AudioManager.play_sfx(&"ui_back")
	closed.emit()


func is_open() -> bool:
	return visible


func select_row(index: int) -> void:
	_select(index)


## Rows currently listed (for tests): each {"kind", "label", ...}.
func get_rows() -> Array[Dictionary]:
	return _rows


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		close()


# --- Tabs and rows -------------------------------------------------------------

func _switch_tab(tab: int) -> void:
	_tab = tab as Tab
	for i: int in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == tab)
	status_label.text = ""
	_rebuild(0)


func _rebuild(select_index: int) -> void:
	_rows = _collect_rows()
	# Remove old rows right away: queued nodes still count as children this frame,
	# which would shift every index used by _select().
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for i: int in _rows.size():
		var row: Dictionary = _rows[i]
		var button := Button.new()
		button.text = row["label"]
		button.icon = row.get("icon")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.button_group = _row_group
		button.custom_minimum_size = Vector2(196, 20)
		button.add_theme_constant_override(&"icon_max_width", 16)
		button.clip_text = true
		if row.get("locked", false):
			button.add_theme_color_override(&"font_color", LOCKED_TEXT)
		button.pressed.connect(_select.bind(i))
		button.focus_entered.connect(_select.bind(i))
		list.add_child(button)
	UISounds.wire(list)
	sell_all_button.visible = _tab == Tab.SELL and shop.buys_fish
	footer_label.text = _footer_text()
	if _rows.is_empty():
		_selected = -1
		_show_empty()
	else:
		_select(clampi(select_index, 0, _rows.size() - 1))


func _collect_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match _tab:
		Tab.SELL:
			for source: Inventory in _inventories():
				for i: int in source.size():
					var stack: ItemStack = source.get_slot(i)
					if stack == null:
						continue
					if stack.is_fish() and shop.buys_fish:
						var species: FishData = ContentRegistry.get_fish(stack.item_id)
						var price: int = EconomyManager.fish_price(stack.fish)
						rows.append({"kind": "fish", "inventory": source, "index": i, "fish": stack.fish,
							"species": species, "price": price, "icon": species.icon if species else null,
							"label": "%s %.1fkg  %s%s" % [species.name_fil, stack.fish.weight_kg,
								Wallet.format_pesos(price), "" if source == InventoryManager.bag else " (boat)"]})
					elif not stack.is_fish() and shop.buy_prices.has(stack.item_id) and source == InventoryManager.bag:
						if rows.any(func(r: Dictionary) -> bool: return r.get("item_id") == stack.item_id):
							continue
						var unit: int = int(shop.buy_prices[stack.item_id])
						rows.append({"kind": "sell_item", "item_id": stack.item_id, "price": unit,
							"icon": ContentRegistry.icon(stack.item_id),
							"label": "%s x%d  %s each" % [ContentRegistry.display_name(stack.item_id).get_slice(" (", 0),
								source.count_item(stack.item_id), Wallet.format_pesos(unit)]})
		Tab.BUY:
			for entry: ShopEntry in shop.stock:
				var item: ItemData = ContentRegistry.get_item(entry.item_id)
				if item == null:
					continue
				var locked: bool = not ShopLogic.is_available(entry, ProgressionManager.get_level())
				var price: int = ShopLogic.unit_price(entry, item)
				var note: String = "  (Lv %d)" % entry.min_level if locked else ""
				var part := item as BoatPartData
				if part != null and part.slot != BoatPartData.Slot.FUEL \
						and BoatManager.has_part(BoatManager.PLAYER_BOAT, part.id):
					note = "  (installed)"
					locked = true
				rows.append({"kind": "buy", "entry": entry, "item": item, "price": price, "icon": item.icon,
					"locked": locked, "label": "%s  %s%s" % [item.short_name(), Wallet.format_pesos(price), note]})
		Tab.ORDERS:
			for order: Dictionary in EconomyManager.order_board.orders:
				var species: FishData = ContentRegistry.get_fish(StringName(order["species"]))
				rows.append({"kind": "order", "order": order, "icon": species.icon if species else null,
					"label": "%s  %s" % [OrderBoard.describe(order, species), Wallet.format_pesos(int(order["reward"]))]})
		Tab.CRAFT:
			for recipe: RecipeData in shop.recipes:
				var output: ItemData = ContentRegistry.get_item(recipe.output_id)
				var locked_recipe: bool = ProgressionManager.get_level() < recipe.required_level
				rows.append({"kind": "craft", "recipe": recipe, "item": output,
					"icon": output.icon if output else null, "locked": locked_recipe,
					"label": "%s%s%s" % [output.short_name() if output else String(recipe.output_id),
						" x%d" % recipe.output_quantity if recipe.output_quantity > 1 else "",
						"  (Lv %d)" % recipe.required_level if locked_recipe else ""]})
		Tab.HOUSE:
			for level: int in range(1, HouseManager.LEVELS.size()):
				var plan: Dictionary = HouseManager.LEVELS[level]
				var built: bool = level <= HouseManager.level
				rows.append({"kind": "house", "level": level, "locked": level > HouseManager.level + 1,
					"icon": load(Home.HOUSE_TEXTURES[level]), "label": "%s  %s" % [plan["name"],
						"(built)" if built else Wallet.format_pesos(int(plan["price"]))]})
	return rows


func _select(index: int) -> void:
	if index < 0 or index >= _rows.size():
		return
	_selected = index
	# set_pressed_no_signal() doesn't release the other buttons in the group.
	for i: int in list.get_child_count():
		(list.get_child(i) as Button).set_pressed_no_signal(i == index)
	var row: Dictionary = _rows[index]
	_quantity = 1
	detail_icon.texture = row.get("icon")
	quantity_row.visible = false
	action_button.disabled = false
	match String(row["kind"]):
		"fish":
			_show_fish(row)
		"sell_item":
			_show_sell_item(row)
		"buy":
			_show_buy(row)
		"order":
			_show_order(row)
		"craft":
			_show_craft(row)
		"house":
			_show_house(row)


func _show_empty() -> void:
	detail_icon.texture = null
	detail_name.text = {Tab.SELL: "Nothing to sell", Tab.BUY: "Nothing for sale", Tab.ORDERS: "No orders today",
		Tab.CRAFT: "Nothing to craft", Tab.HOUSE: "Your house"}[_tab]
	detail_text.text = "Bring fish from your bag, or tie up your bangka at the pantalan." if _tab == Tab.SELL \
			else "Come back tomorrow." if _tab == Tab.ORDERS else ""
	detail_info.text = ""
	quantity_row.visible = false
	action_button.text = "-"
	action_button.disabled = true


func _show_fish(row: Dictionary) -> void:
	var fish: FishInstance = row["fish"]
	var species: FishData = row["species"]
	detail_name.text = species.get_display_name()
	detail_text.text = EconomyManager.market.demand_label(species.id)
	detail_info.text = "%.2f kg · %.1f cm\n%s · %s (%d%%)" % [fish.weight_kg, fish.length_cm,
		fish.get_quality_name(), fish.get_freshness_label(), roundi(fish.freshness * 100.0)]
	action_button.text = "Sell for %s" % Wallet.format_pesos(int(row["price"]))
	action_button.disabled = int(row["price"]) <= 0


func _show_sell_item(row: Dictionary) -> void:
	var item_id: StringName = row["item_id"]
	var item: ItemData = ContentRegistry.get_item(item_id)
	detail_name.text = item.display_name if item else String(item_id)
	detail_text.text = item.description if item else ""
	detail_info.text = "You have %d" % InventoryManager.bag.count_item(item_id)
	quantity_row.visible = true
	_update_quantity()


func _show_buy(row: Dictionary) -> void:
	var item: ItemData = row["item"]
	detail_name.text = item.display_name
	detail_text.text = item.description
	var info: String = "You have %d" % InventoryManager.bag.count_item(item.id)
	if item is GearData or item is RodData:
		info += "\n" + _gear_stats_text(item)
	var part := item as BoatPartData
	if part != null:
		info = part.effect_text()
		if part.slot == BoatPartData.Slot.FUEL:
			info += "\nTank: %.1f / %.0f L" % [BoatManager.get_fuel(BoatManager.PLAYER_BOAT),
				BoatManager.tank_size(BoatManager.PLAYER_BOAT)]
		var problem: String = BoatManager.install_problem(BoatManager.PLAYER_BOAT, part)
		if problem != "" and not row.get("locked", false):
			info += "\n" + problem
		elif BoatManager.has_part(BoatManager.PLAYER_BOAT, part.id):
			info += "\nInstalled on your bangka"
	if row.get("locked", false) and not (part != null and BoatManager.has_part(BoatManager.PLAYER_BOAT, part.id)):
		info += "\nNeeds reputation level %d" % (row["entry"] as ShopEntry).min_level
	detail_info.text = info
	quantity_row.visible = item.max_stack > 1
	_update_quantity()
	action_button.disabled = row.get("locked", false)


func _show_order(row: Dictionary) -> void:
	var order: Dictionary = row["order"]
	var species: FishData = ContentRegistry.get_fish(StringName(order["species"]))
	detail_name.text = "Order: " + OrderBoard.describe(order, species)
	var days_left: int = int(order["expires_day"]) - TimeManager.get_day()
	var due: String = "Due today!" if days_left <= 0 else "%d day%s left." % [days_left, "" if days_left == 1 else "s"]
	detail_text.text = "Pays %s and +%d reputation. %s" % [Wallet.format_pesos(int(order["reward"])),
		int(order["reputation"]), due]
	var have: int = 0
	for source: Inventory in _inventories():
		for fish: FishInstance in source.all_fish():
			if OrderBoard.fish_matches(order, fish):
				have += 1
	detail_info.text = "You have %d of %d" % [have, int(order["count"])]
	action_button.text = "Deliver"
	action_button.disabled = not EconomyManager.can_deliver(int(order["id"]), _inventories())


func _show_craft(row: Dictionary) -> void:
	var recipe: RecipeData = row["recipe"]
	var output: ItemData = row["item"]
	detail_name.text = output.display_name if output else String(recipe.output_id)
	var lines: PackedStringArray = []
	for item_id: StringName in recipe.inputs.keys():
		lines.append("%s %d/%d" % [ContentRegistry.display_name(item_id).get_slice(" (", 0),
			InventoryManager.bag.count_item(item_id), int(recipe.inputs[item_id])])
	for species_id: StringName in recipe.fish_inputs.keys():
		lines.append("%s (fish) %d/%d" % [ContentRegistry.display_name(species_id).get_slice(" (", 0),
			InventoryManager.bag.count_fish(species_id), int(recipe.fish_inputs[species_id])])
	if recipe.fee > 0:
		lines.append("Work: %s" % Wallet.format_pesos(recipe.fee))
	if ProgressionManager.get_level() < recipe.required_level:
		lines.append("Needs reputation level %d" % recipe.required_level)
	detail_text.text = output.description if output else ""
	detail_info.text = "  ".join(lines)
	if output is GearData or output is RodData:
		detail_info.text += "\n" + _gear_stats_text(output)
	action_button.text = "Craft"
	action_button.disabled = not Crafting.can_craft(recipe, InventoryManager.bag, EconomyManager.wallet,
			ProgressionManager.get_level())


func _show_house(row: Dictionary) -> void:
	var level: int = row["level"]
	var plan: Dictionary = HouseManager.LEVELS[level]
	detail_name.text = plan["name"]
	detail_text.text = plan["desc"]
	var lines: PackedStringArray = ["Cost: %s" % Wallet.format_pesos(int(plan["price"]))]
	for item_id: StringName in (plan["materials"] as Dictionary).keys():
		lines.append("%s %d/%d" % [ContentRegistry.display_name(item_id).get_slice(" (", 0),
			InventoryManager.bag.count_item(item_id), int(plan["materials"][item_id])])
	lines.append("Reputation Lv %d" % int(plan["reputation"]))
	detail_info.text = "  ".join(lines)
	action_button.text = "Build"
	if level <= HouseManager.level:
		detail_info.text = "Built! Mang Tomas is proud of this one."
		action_button.disabled = true
	elif level > HouseManager.level + 1:
		detail_info.text += "\nBuild the %s first." % HouseManager.LEVELS[level - 1]["name"]
		action_button.disabled = true
	else:
		var reasons: PackedStringArray = HouseManager.problems()
		action_button.disabled = not reasons.is_empty()
		if not reasons.is_empty():
			detail_info.text += "\n" + reasons[0]


# --- Actions --------------------------------------------------------------------------

func _on_action() -> void:
	if _selected < 0 or _selected >= _rows.size():
		return
	var row: Dictionary = _rows[_selected]
	var result: Dictionary = {}
	var level_before: int = ProgressionManager.get_level()
	match String(row["kind"]):
		"fish":
			result = EconomyManager.sell_fish(row["inventory"], int(row["index"]))
			_report(result, "Sold for %s" % Wallet.format_pesos(int(result.get("price", 0))))
		"sell_item":
			result = EconomyManager.sell_item(shop, InventoryManager.bag, row["item_id"], _quantity)
			_report(result, "Sold for %s" % Wallet.format_pesos(int(result.get("total", 0))))
		"buy":
			result = EconomyManager.buy(row["entry"], _quantity)
			_report(result, "Bought %d %s" % [_quantity, (row["item"] as ItemData).short_name()])
		"order":
			result = EconomyManager.deliver_order(int((row["order"] as Dictionary)["id"]), _inventories())
			_report(result, "Order delivered! +%s, +%d reputation" % [Wallet.format_pesos(int(result.get("reward", 0))),
				int(result.get("reputation", 0))])
		"craft":
			result = EconomyManager.craft(row["recipe"])
			_report(result, "Crafted %s!" % (row["item"] as ItemData).short_name())
		"house":
			var error: String = HouseManager.upgrade()
			_report({"ok": error == "", "reason": error}, "Mang Tomas and his crew rebuilt your house!")
	if ProgressionManager.get_level() > level_before:
		status_label.text += "\nReputation level %d! New goods unlocked." % ProgressionManager.get_level()
	_rebuild(_selected)


func _on_sell_all() -> void:
	var result: Dictionary = EconomyManager.sell_all_fish(_inventories())
	var total: String = Wallet.format_pesos(int(result.get("total", 0)))
	_report(result, "Sold %d fish for %s" % [int(result.get("count", 0)), total])
	_rebuild(0)


func _report(result: Dictionary, success_text: String) -> void:
	if result.get("ok", false):
		AudioManager.play_sfx(&"save")
		status_label.text = success_text
	else:
		AudioManager.play_sfx(&"ui_back")
		status_label.text = String(result.get("reason", "Can't do that"))


func _change_quantity(delta: int) -> void:
	_quantity = clampi(_quantity + delta, 1, 99)
	_update_quantity()


func _update_quantity() -> void:
	quantity_label.text = "x%d" % _quantity
	if _selected < 0:
		return
	var row: Dictionary = _rows[_selected]
	var total: int = int(row.get("price", 0)) * _quantity
	match String(row["kind"]):
		"buy":
			var part := row["item"] as BoatPartData
			var verb: String = "Install" if part != null and part.slot != BoatPartData.Slot.FUEL else "Buy"
			action_button.text = "%s for %s" % [verb, Wallet.format_pesos(total)]
		"sell_item":
			action_button.text = "Sell for %s" % Wallet.format_pesos(total)


# --- Helpers ---------------------------------------------------------------------------

## The bag, plus the storage of any boat that's tied up (not being rowed).
func _inventories() -> Array[Inventory]:
	var result: Array[Inventory] = [InventoryManager.bag]
	var region: Region = GameManager.current_region
	if region != null:
		for boat: Boat in region.get_boats():
			if not boat.is_piloted():
				result.append(InventoryManager.get_storage(boat.boat_id))
	return result


func _refresh_money() -> void:
	money_label.text = Wallet.format_pesos(EconomyManager.get_money())


func _footer_text() -> String:
	var parts: PackedStringArray = []
	if shop.buys_fish and EconomyManager.market.featured != &"":
		var featured: FishData = ContentRegistry.get_fish(EconomyManager.market.featured)
		if featured != null:
			parts.append("Fish of the day: %s (+30%%)" % featured.name_fil)
	parts.append("Reputation %s" % Reputation.describe(ProgressionManager.points))
	return "   ".join(parts)


static func _gear_stats_text(item: ItemData) -> String:
	if item is RodData:
		var rod: RodData = item
		return "Cast %d · Zone %d%% · Reel %.1f · Max %d kg" % [roundi(rod.cast_distance), roundi(rod.catch_zone * 100),
			rod.reel_power, roundi(rod.max_weight_kg)]
	var gear: GearData = item as GearData
	var parts: PackedStringArray = ["%s slot" % gear.get_slot_name()]
	if gear.max_weight_bonus > 0.0:
		parts.append("+%d kg" % roundi(gear.max_weight_bonus))
	if gear.tension_bonus > 0.0:
		parts.append("-%d%% slip" % roundi(gear.tension_bonus * 100))
	if gear.hook_window_bonus > 0.0:
		parts.append("+%.2fs to hook" % gear.hook_window_bonus)
	if gear.reel_power_bonus > 0.0:
		parts.append("+%.2f reel" % gear.reel_power_bonus)
	if gear.rare_multiplier > 1.0:
		parts.append("+%d%% rare fish" % roundi((gear.rare_multiplier - 1.0) * 100))
	return " · ".join(parts)
