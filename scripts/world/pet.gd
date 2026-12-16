class_name Pet
extends Node2D
## Bantay in the world. As a stray he waits by Aling Rosa's stall; once
## adopted he trots after you, hops into the bangka when you sail (and out
## again when you land), and barks when a fish bites.

const SHEET: String = "res://assets/sprites/pets/bantay.png"
const FRAME: Vector2i = Vector2i(16, 16)
## Where the stray hangs around in Barangay Baybay (by Aling Rosa's stall).
const STRAY_SPOT: Vector2 = Vector2(36 * 16, 20 * 16 + 8)
const FOLLOW_DISTANCE: float = 18.0
const SPEED: float = 90.0

var stray: bool = true
var player: Player = null
var _sprite: AnimatedSprite2D
var _talk: Interactable
var _bark_timer: float = 0.0
var _wander_target: Vector2
var _wander_timer: float = 0.0
var _home: Vector2


func _ready() -> void:
	y_sort_enabled = true
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = _frames()
	_sprite.offset = Vector2(0, -7)
	add_child(_sprite)
	_talk = Interactable.new()
	_talk.name = "Talk"
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	_talk.add_child(shape)
	add_child(_talk)
	_talk.interacted.connect(_on_interacted)
	PetManager.barked.connect(_on_barked)
	PetManager.changed.connect(_refresh)
	_home = position
	_wander_target = position
	_refresh()
	_sprite.play(&"idle_down")


func _refresh() -> void:
	stray = not PetManager.adopted
	if not stray and player == null and GameManager.current_region != null:
		player = GameManager.current_region.player  # just adopted: from now on, he follows you
	_talk.prompt = "Pet %s" % PetManager.PET_NAME if PetManager.adopted else "Feed the stray puppy"


func _on_interacted(_actor: Node) -> void:
	var lines: PackedStringArray = PetManager.pet()
	_bark_timer = 0.8
	GameManager.request_dialogue(PetManager.PET_NAME if PetManager.adopted else "Stray puppy", lines)


func _on_barked() -> void:
	_bark_timer = 1.0


func _process(delta: float) -> void:
	_bark_timer = maxf(0.0, _bark_timer - delta)
	var velocity := Vector2.ZERO
	if stray or player == null:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(2.0, 5.0)
			_wander_target = _home + Vector2(randf_range(-24, 24), randf_range(-10, 10))
		if position.distance_to(_wander_target) > 2.0:
			velocity = position.direction_to(_wander_target) * 30.0
	else:
		visible = player.is_on_foot()
		if not visible:  # riding in the bangka: wait at the player's side
			global_position = player.global_position
		else:
			var behind: Vector2 = player.global_position - player.facing * FOLLOW_DISTANCE
			var gap: float = global_position.distance_to(behind)
			if gap > 160.0:  # left far behind (a cutscene, a jump): catch up at once
				global_position = behind
			elif gap > 4.0:
				velocity = global_position.direction_to(behind) * minf(SPEED, gap * 4.0)
	if _bark_timer > 0.0 and visible:
		velocity = Vector2.ZERO  # he stops to bark
	global_position += velocity * delta
	_animate(velocity)


func _animate(velocity: Vector2) -> void:
	var dir: String = "down"
	if velocity.length() > 1.0:
		dir = "side" if absf(velocity.x) > absf(velocity.y) else ("down" if velocity.y > 0 else "up")
		_sprite.flip_h = velocity.x < 0
	else:
		dir = String(_sprite.animation).get_slice("_", 1)
	var action: String = "walk" if velocity.length() > 1.0 else ("bark" if _bark_timer > 0.0 else "idle")
	var animation := StringName("%s_%s" % [action, dir])
	if _sprite.animation != animation:
		_sprite.play(animation)


static func _frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var sheet: Texture2D = load(SHEET)
	var rows: Array[String] = ["down", "up", "side"]
	for row: int in rows.size():
		for action: String in ["idle", "walk", "bark"]:
			var animation := StringName("%s_%s" % [action, rows[row]])
			frames.add_animation(animation)
			frames.set_animation_speed(animation, {"idle": 3.0, "walk": 10.0, "bark": 8.0}[action])
			var columns: Array = {"idle": [0, 1], "walk": [2, 3, 4, 5], "bark": [6, 7]}[action]
			for column: int in columns:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(column * FRAME.x, row * FRAME.y, FRAME.x, FRAME.y)
				frames.add_frame(animation, atlas)
	return frames
