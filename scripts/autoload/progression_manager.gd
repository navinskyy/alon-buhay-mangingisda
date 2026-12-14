extends Node
## Reputation points and levels. Levels unlock shop goods and recipes.
##
## Sources: first catch of a species (+1), releasing protected (+3) or
## undersized (+1) fish, completing orders (+2..+10), and every ₱250 of sales (+1).

signal reputation_changed(points: int, level: int)
signal level_up(new_level: int)

var points: int = 0


func get_level() -> int:
	return Reputation.level_for(points)


func add(amount: int) -> void:
	if amount <= 0:
		return
	var old_level: int = get_level()
	points += amount
	reputation_changed.emit(points, get_level())
	if get_level() > old_level:
		level_up.emit(get_level())


func reset_for_new_game() -> void:
	points = 0
	reputation_changed.emit(points, 0)


func to_save_data() -> Dictionary:
	return {"reputation": points}


func load_save_data(data: Dictionary) -> void:
	points = maxi(0, int(data.get("reputation", 0)))
	reputation_changed.emit(points, get_level())
