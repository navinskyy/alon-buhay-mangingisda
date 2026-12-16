class_name NPC
extends StaticBody2D
## A villager who stands at their post during their hours, turns toward the
## player and talks. Quests come first, then help, then their shop or greeting.

const FADE_TIME: float = 0.6

@export var data: NPCData
@export var facing: StringName = Direction.DOWN

var _home_facing: StringName
var _around: bool = true
var _fade: Tween
var _talking: bool = false
## Seconds until they next glance around, and until they look back.
var _glance_timer: float = 0.0
var _glancing: float = 0.0
var _rng := RandomNumberGenerator.new()

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var talk_interactable: Interactable = $TalkInteractable


func _ready() -> void:
	add_to_group(&"npcs")
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	_home_facing = facing
	if data != null:
		sprite.sprite_frames = data.sprite_frames
		talk_interactable.prompt = "Talk to %s" % data.display_name
	talk_interactable.interacted.connect(_on_talk)
	TimeManager.minute_changed.connect(_on_minute_changed)
	_set_around(is_around(), true)
	_rng.seed = hash(position)
	_glance_timer = _rng.randf_range(2.0, 6.0)
	sprite.frame = _rng.randi() % 8  # don't breathe in sync with everyone else
	_play_idle()


## Now and then they glance to the side, then back to what they were doing.
func _process(delta: float) -> void:
	if _talking or not _around:
		return
	if _glancing > 0.0:
		_glancing -= delta
		if _glancing <= 0.0:
			facing = _home_facing
			_play_idle()
		return
	_glance_timer -= delta
	if _glance_timer <= 0.0:
		_glance_timer = _rng.randf_range(4.0, 9.0)
		_glancing = _rng.randf_range(1.0, 2.2)
		var options: Array[StringName] = [Direction.LEFT, Direction.RIGHT, Direction.DOWN, Direction.UP]
		options.erase(_home_facing)
		facing = options[_rng.randi() % options.size()]
		_play_idle()


## Whether they're out at their post right now.
func is_around() -> bool:
	return data == null or data.is_around_at(TimeManager.get_hour_float())


func _on_minute_changed(_total_minutes: float) -> void:
	var around: bool = is_around()
	if around != _around:
		_set_around(around, false)


func _set_around(around: bool, instant: bool) -> void:
	_around = around
	talk_interactable.enabled = around
	collision_layer = PhysicsLayers.WORLD if around else 0
	if _fade != null:
		_fade.kill()
	if instant or not is_inside_tree():
		visible = around
		modulate.a = 1.0
		return
	visible = true
	_fade = create_tween()
	_fade.tween_property(self, ^"modulate:a", 1.0 if around else 0.0, FADE_TIME)
	if not around:
		_fade.tween_callback(hide)


func _on_talk(actor: Node) -> void:
	if data == null or not _around:
		return
	_talking = true
	_glancing = 0.0
	var actor_2d: Node2D = actor as Node2D
	if actor_2d != null:
		facing = Direction.facing_name(actor_2d.global_position - global_position)
		_play_idle()
		var player: Player = actor as Player
		if player != null:
			player.face(global_position - player.global_position)
	# Out of bait? Helping comes before any quest talk.
	if _should_help():
		await GameManager.request_dialogue(data.display_name, data.help_lines)
		InventoryManager.bag.add_item(data.help_item_id, data.help_amount)
		InventoryManager.equip_bait(data.help_item_id)
		AudioManager.play_sfx(&"catch")
		facing = _home_facing
		_talking = false
		_play_idle()
		return
	FriendshipManager.on_talk(data.id)
	var quest_talk: Dictionary = QuestManager.talk_to(data.id)
	var quest_event: String = quest_talk.get("event", "")
	var fiesta_talk: PackedStringArray = FiestaManager.talk_to(data.id)
	if quest_event == "offer" or quest_event == "done" or (quest_event == "waiting" and data.shop == null):
		await GameManager.request_dialogue(data.display_name, quest_talk["lines"])
	elif not fiesta_talk.is_empty():
		await GameManager.request_dialogue(data.display_name, fiesta_talk)
	elif data.shop != null:
		AudioManager.play_sfx(&"ui_confirm")
		GameManager.request_shop(data.shop)
	else:
		await GameManager.request_dialogue(data.display_name, greeting())
	facing = _home_facing
	_talking = false
	_play_idle()


## Their greeting, opening with a word about the rain or the evening.
func greeting() -> PackedStringArray:
	var lines := PackedStringArray(data.greeting_lines)
	if FiestaManager.is_today() and GameManager.current_region_id == &"barangay_baybay":
		lines.insert(0, "Maligayang pista! Happy fiesta! Kapitana Elena is running the Paligsahan today.")
	elif WeatherManager.is_raining() and data.rain_line != "":
		lines.insert(0, data.rain_line)
	elif TimeManager.get_hour_float() >= 17.0 and data.evening_line != "":
		lines.insert(0, data.evening_line)
	return lines


func _should_help() -> bool:
	return data.help_item_id != &"" and data.help_amount > 0 and not InventoryManager.has_any_bait()


func _play_idle() -> void:
	if sprite.sprite_frames != null:
		var anim := StringName("idle_" + String(facing))
		if sprite.animation != anim:
			var frame: int = sprite.frame
			sprite.play(anim)
			sprite.frame = frame  # keep breathing in step when turning
