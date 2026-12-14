class_name NPC
extends StaticBody2D
## A villager who stands in place, turns toward the player and talks.

@export var data: NPCData
@export var facing: StringName = Direction.DOWN

var _home_facing: StringName

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var talk_interactable: Interactable = $TalkInteractable


func _ready() -> void:
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	_home_facing = facing
	if data != null:
		sprite.sprite_frames = data.sprite_frames
		talk_interactable.prompt = "Talk to %s" % data.display_name
	talk_interactable.interacted.connect(_on_talk)
	_play_idle()


func _on_talk(actor: Node) -> void:
	if data == null:
		return
	var actor_2d: Node2D = actor as Node2D
	if actor_2d != null:
		facing = Direction.facing_name(actor_2d.global_position - global_position)
		_play_idle()
		var player: Player = actor as Player
		if player != null:
			player.face(global_position - player.global_position)
	if _should_help():
		await GameManager.request_dialogue(data.display_name, data.help_lines)
		InventoryManager.bag.add_item(data.help_item_id, data.help_amount)
		InventoryManager.equip_bait(data.help_item_id)
		AudioManager.play_sfx(&"catch")
	elif data.shop != null:
		AudioManager.play_sfx(&"ui_confirm")
		GameManager.request_shop(data.shop)
	else:
		await GameManager.request_dialogue(data.display_name, data.greeting_lines)
	facing = _home_facing
	_play_idle()


func _should_help() -> bool:
	return data.help_item_id != &"" and data.help_amount > 0 and not InventoryManager.has_any_bait()


func _play_idle() -> void:
	if sprite.sprite_frames != null:
		sprite.play(StringName("idle_" + String(facing)))
