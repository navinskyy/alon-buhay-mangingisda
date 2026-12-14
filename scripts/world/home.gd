class_name Home
extends InfoPoint
## The player's bahay kubo. From 6 PM to 5 AM you can sleep until morning;
## in the daytime it just shows its description lines.

const BEDTIME_HOUR: float = 18.0
const LATEST_SLEEP_HOUR: float = 5.0


static func can_sleep_at(hour: float) -> bool:
	return hour >= BEDTIME_HOUR or hour < LATEST_SLEEP_HOUR


func _on_interact(_actor: Node) -> void:
	if can_sleep_at(TimeManager.get_hour_float()):
		GameManager.request_sleep()
	else:
		var day_lines := PackedStringArray(lines)
		day_lines.append("It's too early to sleep. Come back after 6 PM.")
		GameManager.request_dialogue(speaker, day_lines)
