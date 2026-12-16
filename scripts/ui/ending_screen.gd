class_name EndingScreen
extends CanvasLayer
## The ending: shown once, after Mang Isko hears about the Reef of Light
## (quest q_pag_uwi). The world fades out to a night beach scene drawn in code;
## a short epilogue plays, then the credits roll to the ending theme. The game
## carries on afterwards: the sea is still yours.
##
## Press the action button to move on faster, or Skip to jump to the end.

signal finished

const STORY_QUEST: StringName = &"q_pag_uwi"
const EPILOGUE: Array[String] = [
	"That night, Barangay Baybay held a fiesta on the beach.",
	"Mang Isko told the story of the Haring Liwanag three times.\nIt got a little bigger every time.",
	"Lola Mercing lit a candle for your lolo.\nTatay Ramon's light swept the sea until dawn.",
	"Far to the east, the Reef of Light shone brighter\nthan it had in forty years.",
	"And your lolo's bangka rocked gently at the pantalan,\nwaiting for the morning tide.",
]
const CREDITS: Array[String] = [
	"ALON",
	"Buhay Mangingisda",
	"",
	"A game by navinskyy",
	"",
	"Made together with Claude (Anthropic):",
	"code, pixel art, music and sound",
	"",
	"Built with the Godot Engine",
	"",
	"— The people of the islands —",
	"Mang Isko · Aling Rosa · Junjun · Kapitana Elena",
	"Ate Liza · Mang Tomas · Lola Mercing · Dodong",
	"Ka Berto · Tatay Ramon · Apo Tala",
	"",
	"— The islands —",
	"Barangay Baybay · Isla Verde · Isla ng Kawayan",
	"Pulo ng Parola · Bahura ng Liwanag",
	"",
	"For every lolo who taught a child to fish,",
	"and every child who let the little ones go.",
	"",
	"Salamat sa paglalaro!",
	"Thank you for playing.",
]
const LINE_TIME: float = 4.2
const CREDIT_SPEED: float = 18.0  # pixels per second

var playing: bool = false
var stage: StringName = &""  # &"epilogue", &"credits", &"end"
var _backdrop: EndingBackdrop
var _fade: ColorRect
var _text: Label
var _credits: VBoxContainer
var _the_end: VBoxContainer
var _skip: Button
var _line: int = -1
var _line_timer: float = 0.0
var _hurry: float = 1.0


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_backdrop = EndingBackdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_text = _make_label("EpilogueText", 14)
	_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_text.offset_top = 78
	_text.custom_minimum_size = Vector2(560, 0)
	_text.offset_left = -280
	_text.offset_right = 280
	add_child(_text)
	_credits = VBoxContainer.new()
	_credits.name = "Credits"
	_credits.add_theme_constant_override(&"separation", 2)
	for i: int in CREDITS.size():
		var label: Label = _make_label("", 20 if i == 0 else 10)
		label.text = CREDITS[i] if CREDITS[i] != "" else " "
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.theme_type_variation = &"KeyLabel" if i <= 1 else &"LightLabel"
		_credits.add_child(label)
	add_child(_credits)
	_credits.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_the_end = VBoxContainer.new()
	_the_end.name = "TheEnd"
	_the_end.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = _make_label("", 20)
	title.text = "Wakas"
	title.theme_type_variation = &"KeyLabel"
	_the_end.add_child(title)
	var note: Label = _make_label("", 10)
	note.text = "The End... but the sea is still yours.\nKeep fishing, finish your journal, and visit your friends."
	_the_end.add_child(note)
	var keep := Button.new()
	keep.name = "KeepFishing"
	keep.text = "Keep fishing"
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.pressed.connect(close)
	_the_end.add_child(keep)
	_the_end.custom_minimum_size = Vector2(420, 0)
	_the_end.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_the_end.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_the_end.grow_vertical = Control.GROW_DIRECTION_BOTH
	_the_end.visible = false
	add_child(_the_end)
	_skip = Button.new()
	_skip.name = "Skip"
	_skip.text = "Skip"
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -60
	_skip.offset_top = 8
	_skip.offset_right = -8
	_skip.pressed.connect(skip)
	add_child(_skip)
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func play() -> void:
	if playing:
		return
	playing = true
	visible = true
	get_tree().paused = true
	AudioManager.play_music(&"ending", 2.0)
	_backdrop.time = 0.0
	_text.text = ""
	_text.modulate.a = 0.0
	_credits.visible = false
	_the_end.visible = false
	_skip.visible = true
	_fade.modulate.a = 1.0
	_line = -1
	_line_timer = 0.0
	_hurry = 1.0
	stage = &"epilogue"


## Jumps straight to the end card.
func skip() -> void:
	if not playing:
		return
	_text.modulate.a = 0.0
	_credits.visible = false
	_show_end()


func close() -> void:
	if not playing:
		return
	playing = false
	visible = false
	stage = &""
	get_tree().paused = false
	finished.emit()


func _show_end() -> void:
	stage = &"end"
	_skip.visible = false
	_the_end.visible = true
	UIAnim.pop_in(_the_end)
	(_the_end.get_node("KeepFishing") as Button).grab_focus.call_deferred()


func _process(delta: float) -> void:
	if not playing:
		return
	delta *= _hurry
	_backdrop.time += delta
	_fade.modulate.a = move_toward(_fade.modulate.a, 0.0, delta / 2.0)
	match stage:
		&"epilogue":
			_line_timer -= delta
			if _line_timer <= 0.0:
				_line += 1
				if _line >= EPILOGUE.size():
					stage = &"credits"
					_credits.visible = true
					_credits.reset_size()
					_credits.size.x = _backdrop.size.x
					_credits.position.y = _backdrop.size.y
					_text.modulate.a = 0.0
				else:
					_text.text = EPILOGUE[_line]
					_line_timer = LINE_TIME
			var t: float = LINE_TIME - _line_timer  # fade each line in and out
			_text.modulate.a = clampf(minf(t, _line_timer) / 0.8, 0.0, 1.0)
		&"credits":
			_credits.position.y -= CREDIT_SPEED * delta
			if _credits.position.y + _credits.size.y < 40.0:
				_credits.visible = false
				_show_end()


func _unhandled_input(event: InputEvent) -> void:
	if not playing or stage == &"end":
		return
	if event.is_action(&"interact") or event.is_action(&"ui_accept") or event is InputEventScreenTouch:
		_hurry = 4.0 if event.is_pressed() else 1.0
		get_viewport().set_input_as_handled()


func _make_label(label_name: String, font_size: int) -> Label:
	var label := Label.new()
	if label_name != "":
		label.name = label_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = &"LightLabel"
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


## A night beach drawn in code: stars, the moon, the glowing reef on the horizon,
## the sea with the moon's path, and a bangka at the dock with a lantern.
class EndingBackdrop:
	extends Control

	var time: float = 0.0
	var _stars: Array[Vector3] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 1892
		for i: int in 90:
			_stars.append(Vector3(rng.randf(), rng.randf() * 0.55, rng.randf() * TAU))

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var horizon: float = round(h * 0.58)
		var bands: int = 12
		for i: int in bands:  # sky: deep blue to a warm glow at the horizon
			var k: float = float(i) / bands
			var color: Color = Color(0.03, 0.05, 0.14).lerp(Color(0.14, 0.12, 0.3), k * k)
			draw_rect(Rect2(0, round(horizon * k), w, ceil(horizon / bands) + 1), color)
		for star: Vector3 in _stars:
			var twinkle: float = 0.5 + 0.5 * sin(time * 1.7 + star.z)
			draw_rect(Rect2(round(star.x * w), round(star.y * h), 1, 1), Color(1, 1, 0.9, 0.35 + 0.65 * twinkle))
		var moon := Vector2(round(w * 0.84), round(h * 0.1))
		draw_circle(moon, 14, Color(1.0, 0.96, 0.82))
		draw_circle(moon + Vector2(-4, -3), 3, Color(0.92, 0.88, 0.74))
		draw_circle(moon + Vector2(5, 4), 2, Color(0.92, 0.88, 0.74))
		var glow: float = 0.6 + 0.4 * sin(time * 0.8)  # the Reef of Light, far away
		for r: int in [40, 26, 14]:
			draw_rect(Rect2(round(w * 0.2) - r * 2, horizon - r * 0.25, r * 4, r * 0.5),
					Color(0.35, 1.0, 0.9, 0.06 * glow))
		draw_rect(Rect2(0, horizon, w, h - horizon), Color(0.04, 0.1, 0.2))
		for row: int in range(int(horizon) + 2, int(h * 0.86), 4):  # the moon's path on the water
			var spread: float = (row - horizon) * 0.35 + 4.0
			var wobble: float = sin(time * 2.0 + row * 0.7) * 3.0
			draw_rect(Rect2(round(moon.x - spread / 2 + wobble), row, round(spread), 1),
					Color(1.0, 0.95, 0.75, 0.5 - (row - horizon) / h))
			if row % 8 == 0:
				draw_rect(Rect2(round(w * 0.2 - spread + wobble), row, round(spread * 2), 1), Color(0.35, 1.0, 0.9, 0.18))
		var shore: float = round(h * 0.86)
		draw_rect(Rect2(0, shore, w, h - shore), Color(0.2, 0.18, 0.2))
		var bob: float = round(sin(time * 1.4) * 1.5)
		var boat := Vector2(round(w * 0.42), round(h * 0.8) + bob)  # the bangka, in silhouette
		draw_rect(Rect2(boat.x - 34, boat.y, 68, 6), Color(0.08, 0.06, 0.08))
		draw_rect(Rect2(boat.x - 40, boat.y - 3, 8, 4), Color(0.08, 0.06, 0.08))
		draw_rect(Rect2(boat.x + 32, boat.y - 3, 8, 4), Color(0.08, 0.06, 0.08))
		draw_rect(Rect2(boat.x - 46, boat.y + 8, 92, 2), Color(0.08, 0.06, 0.08))
		draw_rect(Rect2(boat.x - 1, boat.y - 22, 2, 22), Color(0.08, 0.06, 0.08))
		var flicker: float = 0.85 + 0.15 * sin(time * 9.0)
		draw_rect(Rect2(boat.x - 3, boat.y - 28, 6, 6), Color(1.0, 0.75, 0.35, flicker))
		draw_circle(boat + Vector2(0, -25), 12, Color(1.0, 0.7, 0.3, 0.12 * flicker))
		for x: int in range(0, int(w), 6):  # bonfires of the fiesta along the beach
			if x % 120 == 30:
				var fire: float = 0.7 + 0.3 * sin(time * 7.0 + x)
				draw_circle(Vector2(x, shore + 10), 10, Color(1.0, 0.55, 0.2, 0.15 * fire))
				draw_rect(Rect2(x - 2, shore + 6 - round(fire * 3), 4, 4 + round(fire * 3)), Color(1.0, 0.65, 0.25))
