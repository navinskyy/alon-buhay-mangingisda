class_name CookingMenu
extends Control
## The kalan's cooking screen: pick a dish on the left; the right shows what it
## needs (and what you have), what it does, and Cook / Eat buttons. Pauses the
## game while open. Fish for the pot are taken least valuable first, and never
## legendary or protected ones.

signal closed

const DARK_TEXT: Color = Color("5b3a1e")
const MISSING_TEXT: Color = Color("a8402a")

var _dishes: Array[DishData] = []
var _selected: int = 0
var _group := ButtonGroup.new()
var _list: VBoxContainer
var _icon: TextureRect
var _name: Label
var _desc: Label
var _needs: Label
var _buff: Label
var _status: Label
var _meal: Label
var _cook_button: Button
var _eat_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(480, 270)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var root := VBoxContainer.new()
	panel.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "Kalan · Cooking"
	title.theme_type_variation = &"HeaderLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Close"
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 8)
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(170, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var name_row := HBoxContainer.new()
	detail.add_child(name_row)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(32, 32)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name_row.add_child(_icon)
	_name = _label("DishName", detail)
	_name.reparent(name_row)
	_desc = _label("DishText", detail)
	_needs = _label("DishNeeds", detail)
	_buff = _label("DishBuff", detail)
	_buff.add_theme_color_override(&"font_color", Color("2f7a4a"))
	var buttons := HBoxContainer.new()
	detail.add_child(buttons)
	_cook_button = Button.new()
	_cook_button.name = "CookButton"
	_cook_button.text = "Cook"
	_cook_button.pressed.connect(_on_cook)
	buttons.add_child(_cook_button)
	_eat_button = Button.new()
	_eat_button.name = "EatButton"
	_eat_button.pressed.connect(_on_eat)
	buttons.add_child(_eat_button)
	_status = _label("Status", detail)
	_meal = _label("MealLabel", root)
	hide()
	UISounds.wire(self)


func open() -> void:
	_dishes = CookingManager.all_dishes()
	for child: Node in _list.get_children():
		child.queue_free()
	for i: int in _dishes.size():
		var button := Button.new()
		button.text = _dishes[i].display_name.get_slice(" (", 0)
		button.icon = _dishes[i].icon
		button.toggle_mode = true
		button.button_group = _group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(select.bind(i))
		_list.add_child(button)
	_status.text = ""
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	get_tree().paused = true
	select(clampi(_selected, 0, _dishes.size() - 1))
	(_list.get_child(_selected) as Button).grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	AudioManager.play_sfx(&"ui_back")
	closed.emit()


func is_open() -> bool:
	return visible


func select(index: int) -> void:
	if _dishes.is_empty():
		return
	_selected = index
	(_list.get_child(index) as Button).button_pressed = true
	_refresh()


func selected_dish() -> DishData:
	return _dishes[_selected] if _selected < _dishes.size() else null


func _refresh() -> void:
	var dish: DishData = selected_dish()
	_icon.texture = dish.icon
	_name.text = dish.display_name
	_desc.text = dish.description
	var parts: PackedStringArray = []
	for item_id: StringName in dish.ingredients.keys():
		var item: ItemData = ContentRegistry.get_item(item_id)
		parts.append("%s %d/%d" % [item.display_name.get_slice(" (", 0), InventoryManager.bag.count_item(item_id),
			int(dish.ingredients[item_id])])
	if dish.fish_needed > 0:
		parts.append("Any fish %d/%d" % [mini(Cooking.pot_fish(InventoryManager.bag).size(), 99), dish.fish_needed])
	_needs.text = "Needs: " + ", ".join(parts)
	var ready: bool = Cooking.missing(dish, InventoryManager.bag).is_empty()
	_needs.add_theme_color_override(&"font_color", DARK_TEXT if ready else MISSING_TEXT)
	_buff.text = dish.buff_text()
	_cook_button.disabled = not ready
	var have: int = InventoryManager.bag.count_item(dish.id)
	_eat_button.text = "Eat (%d)" % have
	_eat_button.disabled = have <= 0
	var meal: DishData = CookingManager.active_meal()
	_meal.text = "Eating: none" if meal == null else "Eating: %s · %s left" % [
		meal.display_name.get_slice(" (", 0), _hours_text(CookingManager.minutes_left())]


static func _hours_text(minutes: float) -> String:
	return "%dh %02dm" % [floori(minutes / 60.0), int(minutes) % 60]


func _on_cook() -> void:
	var error: String = CookingManager.cook(selected_dish())
	_status.text = "Cooked %s!" % selected_dish().display_name.get_slice(" (", 0) if error == "" else error
	_refresh()


func _on_eat() -> void:
	var error: String = CookingManager.eat(selected_dish().id)
	_status.text = "Masarap! " + selected_dish().buff_text() if error == "" else error
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		close()


func _label(label_name: String, parent: Control) -> Label:
	var label := Label.new()
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(260, 0)
	label.add_theme_color_override(&"font_color", DARK_TEXT)
	parent.add_child(label)
	return label
