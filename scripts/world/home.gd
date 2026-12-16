class_name Home
extends InfoPoint
## The player's bahay kubo. From 6 PM to 5 AM you can sleep until morning;
## in the daytime it just shows its description lines.

const BEDTIME_HOUR: float = 18.0
const LATEST_SLEEP_HOUR: float = 5.0


const HOUSE_TEXTURES: Array[String] = ["res://assets/sprites/props/nipa_hut.png",
	"res://assets/sprites/props/house_porch.png", "res://assets/sprites/props/house_bato.png"]


func _ready() -> void:
	super._ready()
	HouseManager.changed.connect(refresh_look)
	refresh_look.call_deferred()


## Shows the house as it is now (the map's "PlayerHome" prop).
func refresh_look() -> void:
	var region: Node = owner if owner != null else get_parent()
	var house: Node = region.find_child("PlayerHome", true, false) if region != null else null
	var sprite: Sprite2D = house.get_node_or_null(^"Sprite") as Sprite2D if house != null else null
	if sprite != null:
		sprite.texture = load(HOUSE_TEXTURES[HouseManager.level])


static func can_sleep_at(hour: float) -> bool:
	return hour >= BEDTIME_HOUR or hour < LATEST_SLEEP_HOUR


func _on_interact(_actor: Node) -> void:
	if can_sleep_at(TimeManager.get_hour_float()):
		GameManager.request_sleep()
	else:
		var day_lines := PackedStringArray(lines)
		day_lines.append("It's too early to sleep. Come back after 6 PM.")
		GameManager.request_dialogue(speaker, day_lines)
