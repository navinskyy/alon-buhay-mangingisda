class_name SlotButton
extends Button
## One inventory slot: shows an icon, a quantity, and a freshness dot for fish.

const SIZE: Vector2 = Vector2(26, 26)
const FRESH_COLORS: Array[Color] = [Color("d8433a"), Color("f29e4c"), Color("f2c14e"), Color("6fbf55")]

var stack: ItemStack = null
var slot_index: int = -1
var inventory: Inventory = null


func _init() -> void:
	custom_minimum_size = SIZE
	toggle_mode = true
	expand_icon = false
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_ALL


func show_stack(source: Inventory, index: int) -> void:
	inventory = source
	slot_index = index
	stack = source.get_slot(index)
	icon = ContentRegistry.icon(stack.item_id) if stack != null else null
	tooltip_text = ContentRegistry.display_name(stack.item_id) if stack != null else ""
	queue_redraw()


func _draw() -> void:
	if stack == null:
		return
	var font: Font = get_theme_default_font()
	if stack.is_fish():
		var level: int = clampi(int(stack.fish.freshness * 3.999), 0, 3)
		draw_rect(Rect2(Vector2(size.x - 6, 3), Vector2(3, 3)), FRESH_COLORS[level])
	elif stack.quantity > 1:
		var text: String = str(stack.quantity)
		var width: float = font.get_string_size(text).x
		var pos := Vector2(size.x - width - 3, size.y - 3)
		draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("1a1420"))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("f4e9cf"))
