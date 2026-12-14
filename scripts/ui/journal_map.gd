class_name JournalMap
extends Control
## A small map of one region for the journal: its baked ground art, scaled
## down, with markers for you, your boat, villagers, reefs, docks and sea routes.
## Reads the live region if it's the current one, otherwise its scene file.

const YOU: Color = Color(1.0, 0.84, 0.3)
const BOAT: Color = Color(1.0, 1.0, 1.0)
const VILLAGER: Color = Color(0.85, 0.26, 0.23)
const REEF: Color = Color(0.5, 1.0, 0.92, 0.85)
const DOCK: Color = Color(0.36, 0.23, 0.12)
const ROUTE: Color = Color(0.95, 0.3, 0.25)

var region_id: StringName = &""
var markers: Array[Dictionary] = []
var _texture: Texture2D
var _map_size: Vector2 = Vector2(1280, 800)


func show_region(id: StringName) -> void:
	region_id = id
	_texture = load("res://assets/regions/%s/minimap.png" % id) as Texture2D
	markers = collect_markers(id)
	queue_redraw()


## [{"kind": "you"|"boat"|"npc"|"reef"|"dock"|"route", "position": Vector2, "radius": float, "name": String}]
func collect_markers(id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var live: Region = GameManager.current_region if GameManager.current_region_id == id else null
	var root: Node = live
	if root == null:
		root = (load(GameManager.get_region_scene_path(id)) as PackedScene).instantiate()
	_map_size = Vector2(root.get(&"map_size"))
	for zone: Node in root.get_node("FishingZones").get_children():
		if zone is FishingZone and (zone as FishingZone).habitat == &"reef":
			result.append({"kind": "reef", "position": (zone as Node2D).position, "radius": (zone as FishingZone).radius})
	for dock: Node in root.get_node("Docks").get_children():
		if dock is Dock:
			result.append({"kind": "dock", "position": (dock as Node2D).position, "name": (dock as Dock).display_name})
	for child: Node in root.get_node("Entities").get_children():
		if child is DiscoverySpot:
			if ProgressionManager.has_discovery((child as DiscoverySpot).discovery_id):
				result.append({"kind": "find", "position": (child as Node2D).position})
		elif child is TravelPoint:
			var point := child as TravelPoint
			result.append({"kind": "route", "position": point.position, "name": point.label})
		elif child is NPC and (child as NPC).data != null:
			var npc := child as NPC
			result.append({"kind": "npc", "position": npc.position, "name": npc.data.display_name})
		elif child is Boat:
			var boat := child as Boat
			result.append({"kind": "boat", "position": boat.global_position if live else boat.position})
	if live != null:
		result.append({"kind": "you", "position": live.player.global_position})
	else:
		root.free()
	return result


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area.grow(2), DOCK)
	if _texture != null:
		draw_texture_rect(_texture, area, false)
	var k: Vector2 = size / _map_size
	for marker: Dictionary in markers:
		var p: Vector2 = (marker["position"] as Vector2) * k
		match String(marker["kind"]):
			"reef":
				draw_arc(p, float(marker["radius"]) * k.x, 0.0, TAU, 24, REEF, 1.0)
			"dock":
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), DOCK)
			"route":
				draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 5)), ROUTE)
				draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 1)), Color.WHITE)
			"npc":
				draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), VILLAGER)
			"boat":
				draw_rect(Rect2(p - Vector2(2, 1), Vector2(5, 3)), BOAT)
			"find":
				var star := Color(1.0, 0.85, 0.3)
				draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), star)
				draw_rect(Rect2(p - Vector2(2, 0), Vector2(5, 1)), star)
			"you":
				draw_circle(p, 3.0, Color(0.1, 0.08, 0.1))
				draw_circle(p, 2.0, YOU)
