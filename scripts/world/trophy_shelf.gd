class_name TrophyShelf
extends InfoPoint
## A bamboo shelf by your door (once the porch is built): your tournament
## trophies and your heaviest fish, mounted on boards. Using it puts any
## trophies from your bag on display and reads out your records.

const SHELF_WIDTH: int = 40


func _ready() -> void:
	super._ready()
	HouseManager.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = HouseManager.has_shelf()
	enabled = visible
	queue_redraw()


func _on_interact(_actor: Node) -> void:
	if not HouseManager.has_shelf():
		return
	var lines: PackedStringArray = []
	var placed: int = HouseManager.display_trophies()
	if placed > 0:
		lines.append("You put %d new troph%s on the shelf." % [placed, "y" if placed == 1 else "ies"])
	var counts: Dictionary = {}
	for trophy: StringName in HouseManager.trophies:
		counts[trophy] = int(counts.get(trophy, 0)) + 1
	if counts.is_empty():
		lines.append("An empty shelf, waiting for trophies. Win one at the fiesta Paligsahan!")
	else:
		var parts: PackedStringArray = []
		for trophy: StringName in counts.keys():
			parts.append("%s x%d" % [ContentRegistry.display_name(trophy).get_slice(" (", 0), counts[trophy]])
		lines.append("Trophies: " + ", ".join(parts))
	var best: Array[Dictionary] = HouseManager.best_catches()
	if not best.is_empty():
		var parts: PackedStringArray = []
		for entry: Dictionary in best:
			parts.append("%s %.2f kg" % [ContentRegistry.get_fish(entry["species"]).name_fil, float(entry["weight"])])
		lines.append("Mounted on the wall, your heaviest catches: " + ", ".join(parts) + ".")
	GameManager.request_dialogue(speaker, lines)


func _draw() -> void:
	if not HouseManager.has_shelf():
		return
	var left: float = -SHELF_WIDTH / 2.0
	draw_rect(Rect2(left, -2, SHELF_WIDTH, 3), Color("7d5530"))  # the planks
	draw_rect(Rect2(left, -16, SHELF_WIDTH, 2), Color("7d5530"))
	for x: float in [left, left + SHELF_WIDTH - 2]:
		draw_rect(Rect2(x, -18, 2, 20), Color("5a3a1e"))
	var shown: int = 0
	for trophy: StringName in HouseManager.trophies.slice(0, 6):
		var icon: Texture2D = ContentRegistry.icon(trophy)
		if icon != null:
			draw_texture_rect(icon, Rect2(left + 2 + shown * 6, -30, 12, 12), false)
		shown += 1
	var best: Array[Dictionary] = HouseManager.best_catches(2)
	for i: int in best.size():
		var fish: FishData = ContentRegistry.get_fish(best[i]["species"])
		if fish != null and fish.icon != null:
			draw_rect(Rect2(left + 4 + i * 18, -15, 14, 12), Color("a8723e"))
			draw_texture_rect(fish.icon, Rect2(left + 5 + i * 18, -15, 12, 12), false)
