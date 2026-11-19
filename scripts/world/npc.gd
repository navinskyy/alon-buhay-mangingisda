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
	await GameManager.request_dialogue(data.display_name, data.greeting_lines)
	facing = _home_facing
	_play_idle()


func _play_idle() -> void:
	if sprite.sprite_frames != null:
		sprite.play(StringName("idle_" + String(facing)))
