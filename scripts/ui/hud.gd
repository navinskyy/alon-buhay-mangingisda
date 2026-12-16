class_name HUD
extends Control
## In-game heads-up display: money, time, region banner, action prompt, toasts.

const WEATHER_ICONS: Dictionary = {
	"sun": preload("res://assets/ui/icon_sun.png"),
	"moon": preload("res://assets/ui/icon_moon.png"),
	"cloud": preload("res://assets/ui/icon_cloud.png"),
	"rain": preload("res://assets/ui/icon_rain.png"),
	"storm": preload("res://assets/ui/icon_storm.png"),
}

var quest_panel: PanelContainer
var quest_label: Label
var tip_panel: PanelContainer
var meal_badge: PanelContainer
var meal_icon: TextureRect
var meal_label: Label
var tip_label: Label
var _banner_tween: Tween
var _toast_tween: Tween
var _fishing_hint_raw: String = ""

@onready var money_label: Label = %MoneyLabel
@onready var time_label: Label = %TimeLabel
@onready var region_banner: Label = %RegionBanner
@onready var prompt_panel: PanelContainer = %PromptPanel
@onready var prompt_key: Label = %PromptKey
@onready var prompt_label: Label = %PromptLabel
@onready var toast_label: Label = %ToastLabel
@onready var bait_icon: TextureRect = %BaitIcon
@onready var bait_label: Label = %BaitLabel
@onready var fishing_hint: Label = %FishingHint
@onready var weather_icon: TextureRect = $TimePanel/Row/Sun



func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EconomyManager.money_changed.connect(_on_money_changed)
	SettingsManager.settings_changed.connect(_refresh_key_hint)
	TimeManager.minute_changed.connect(_on_minute_changed)
	WeatherManager.weather_changed.connect(_on_weather_changed)
	_build_quest_tracker()
	QuestManager.tracker_changed.connect(refresh_quest_tracker)
	_build_tutorial_tip()
	_build_meal_badge()
	CookingManager.meal_changed.connect(refresh_meal_badge)
	TutorialManager.step_changed.connect(func(_step: int) -> void: refresh_tutorial_tip())
	InventoryManager.equipment_changed.connect(_refresh_bait)
	InventoryManager.bag_changed.connect(_refresh_bait)
	_on_money_changed(EconomyManager.get_money(), 0)
	_on_minute_changed(TimeManager.total_minutes)
	_refresh_bait()
	set_fishing_hint("")
	region_banner.modulate.a = 0.0
	toast_label.modulate.a = 0.0
	set_prompt("")
	_refresh_key_hint()


func _build_quest_tracker() -> void:
	quest_panel = PanelContainer.new()
	quest_panel.name = "QuestTracker"
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_panel.position = Vector2(4, 48)
	quest_panel.modulate = Color(1, 1, 1, 0.92)
	quest_label = Label.new()
	quest_label.name = "QuestLabel"
	quest_label.add_theme_constant_override(&"line_spacing", 0)
	quest_panel.add_child(quest_label)
	add_child(quest_panel)
	refresh_quest_tracker()


## A small badge under the bait counter: the meal you ate and its time left.
func _build_meal_badge() -> void:
	meal_badge = PanelContainer.new()
	meal_badge.name = "MealBadge"
	meal_badge.theme_type_variation = &"DarkPanel"
	meal_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 2)
	meal_badge.add_child(row)
	meal_icon = TextureRect.new()
	meal_icon.custom_minimum_size = Vector2(12, 12)
	meal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	meal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(meal_icon)
	meal_label = Label.new()
	meal_label.name = "MealLabel"
	meal_label.theme_type_variation = &"LightLabel"
	row.add_child(meal_label)
	add_child(meal_badge)
	refresh_meal_badge()


func refresh_meal_badge() -> void:
	var meal: DishData = CookingManager.active_meal()
	meal_badge.visible = meal != null
	if meal == null:
		return
	meal_icon.texture = meal.icon
	var minutes: float = CookingManager.minutes_left()
	meal_label.text = "%s %dh%02d" % [meal.display_name.get_slice(" (", 0), floori(minutes / 60.0), int(minutes) % 60]
	meal_badge.position = Vector2(4, quest_panel.position.y + (quest_panel.size.y + 2 if quest_panel.visible else 0))


## The tutorial tip: Mang Isko's advice at the top of the screen, with a skip button.
func _build_tutorial_tip() -> void:
	tip_panel = PanelContainer.new()
	tip_panel.name = "TutorialTip"
	tip_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tip_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tip_panel.position.y = 28
	tip_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	tip_panel.add_child(row)
	var who := Label.new()
	who.text = "Mang Isko:"
	who.add_theme_color_override(&"font_color", Color(0.184, 0.498, 0.816))
	row.add_child(who)
	tip_label = Label.new()
	tip_label.name = "TipLabel"
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_label.custom_minimum_size = Vector2(210, 0)
	row.add_child(tip_label)
	var skip := Button.new()
	skip.name = "SkipTips"
	skip.text = "Skip tips"
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(TutorialManager.skip)
	row.add_child(skip)
	add_child(tip_panel)
	refresh_tutorial_tip()


func refresh_tutorial_tip() -> void:
	var text: String = TutorialManager.current_text()
	tip_panel.visible = not text.is_empty()
	if text.is_empty():
		return
	tip_label.text = text
	tip_panel.reset_size()
	# Centered, but clear of the money/quest panels on the left and the clock on the right.
	var view_w: float = get_viewport_rect().size.x
	tip_panel.position.x = clampf((view_w - tip_panel.size.x) / 2.0, 160.0, maxf(160.0, view_w - tip_panel.size.x - 110.0))
	UIAnim.slide_in(tip_panel, -6.0)


func refresh_quest_tracker() -> void:
	var lines: PackedStringArray = QuestManager.tracker_lines()
	quest_panel.visible = not lines.is_empty()
	quest_label.text = "\n".join(lines)
	quest_panel.reset_size()
	if meal_badge != null:
		refresh_meal_badge.call_deferred()


func set_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_panel.visible = not text.is_empty()


func set_time_text(text: String) -> void:
	time_label.text = text


func set_fishing_hint(text: String) -> void:
	_fishing_hint_raw = text
	var touch: bool = SettingsManager.touch_controls_visible()
	if text.begins_with("Hold to cast") and not touch:
		text = "[%s] %s" % [HUD.action_key_text(&"cast"), text]
	fishing_hint.text = text


func show_region_name(region_name: String) -> void:
	region_banner.text = region_name
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(region_banner, ^"modulate:a", 1.0, 0.4)
	_banner_tween.tween_interval(2.0)
	_banner_tween.tween_property(region_banner, ^"modulate:a", 0.0, 0.6)


func show_toast(text: String) -> void:
	toast_label.text = text
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = UIAnim.slide_in(toast_label, 6.0)
	_toast_tween.set_parallel(false)
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(toast_label, ^"modulate:a", 0.0, 0.4)


func _on_minute_changed(total_minutes: float) -> void:
	set_time_text(TimeManager.format_time(total_minutes))
	_refresh_weather_icon()
	if meal_badge != null and meal_badge.visible:
		refresh_meal_badge()


func _on_weather_changed(_kind: Weather.Kind) -> void:
	_refresh_weather_icon()


## The icon key for the sky right now: storm, rain, cloud, or sun by day / moon by night.
static func weather_icon_key(kind: Weather.Kind, hour: float) -> String:
	match kind:
		Weather.Kind.STORM:
			return "storm"
		Weather.Kind.RAIN:
			return "rain"
		Weather.Kind.CLOUDY:
			return "cloud"
	return "sun" if Weather.daylight(hour) >= 0.3 else "moon"


func _refresh_weather_icon() -> void:
	var key: String = weather_icon_key(WeatherManager.current, TimeManager.get_hour_float())
	weather_icon.texture = WEATHER_ICONS[key]
	weather_icon.tooltip_text = Weather.display_name(WeatherManager.current)


func _refresh_bait() -> void:
	var bait: BaitData = InventoryManager.get_bait()
	bait_icon.texture = bait.icon if bait != null else null
	bait_label.text = "x%d" % InventoryManager.bait_count() if bait != null else "No bait"


func _on_money_changed(new_amount: int, _delta: int) -> void:
	money_label.text = Wallet.format_pesos(new_amount)


func _refresh_key_hint() -> void:
	var touch: bool = SettingsManager.touch_controls_visible()
	prompt_key.visible = not touch
	prompt_key.text = HUD.action_key_text(&"interact")
	set_fishing_hint(_fishing_hint_raw)


## Human-readable key for the first keyboard binding of an action, e.g. "E".
static func action_key_text(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			return OS.get_keycode_string(code)
	return "?"
