extends RefCounted
## The Phase 4 art layers: baked region art, the water shader, props and critters.

const REGIONS: Array[String] = ["res://scenes/world/barangay_baybay.tscn", "res://scenes/world/isla_verde.tscn",
	"res://scenes/world/isla_ng_kawayan.tscn", "res://scenes/world/pulo_ng_parola.tscn",
	"res://scenes/world/bahura_ng_liwanag.tscn", "res://scenes/world/lawa_ng_ulap.tscn"]
const WATER_CHARS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(4, 1), Vector2i(8, 1)]


func _region(path: String) -> Node:
	return (load(path) as PackedScene).instantiate()


func test_region_has_art_layers() -> String:
	for path: String in REGIONS:
		var region: Node = _region(path)
		var ground: TileMapLayer = region.get_node("Ground")
		var art: Sprite2D = region.get_node_or_null("GroundArt")
		var water: Sprite2D = region.get_node_or_null("Water")
		var overlay: Sprite2D = region.get_node_or_null("WaterOverlay")
		var size: Vector2i = region.get(&"map_size")
		var problem: String = ""
		if ground.visible:
			problem = "the collision tiles should be hidden"
		elif art == null or Vector2i(art.texture.get_size()) != size:
			problem = "ground art missing or not map-sized"
		elif water == null or not (water.material is ShaderMaterial):
			problem = "water has no shader"
		elif overlay == null:
			problem = "no water overlay"
		region.free()
		if problem != "":
			return "%s: %s" % [path, problem]
	return ""


## Every tile's center must look like what it is: water where boats float and
## fish swim, land where you walk. The baked shoreline may only round corners.
func test_baked_shore_matches_tiles() -> String:
	for path: String in REGIONS:
		var region: Node = _region(path)
		var ground: TileMapLayer = region.get_node("Ground")
		var water: Sprite2D = region.get_node("Water")
		var image: Image = water.texture.get_image()
		var mismatches: int = 0
		var total: int = 0
		for cell: Vector2i in ground.get_used_cells():
			var is_water: bool = WATER_CHARS.has(ground.get_cell_atlas_coords(cell))
			var dock: bool = ground.get_cell_atlas_coords(cell) in [Vector2i(13, 0), Vector2i(14, 0)]
			if dock:
				continue
			var pixel: Color = image.get_pixel(cell.x * 16 + 8, cell.y * 16 + 8)
			total += 1
			if (pixel.r > 0.5) != is_water:
				mismatches += 1
		region.free()
		# Only tiny convex corners of the coast may disagree.
		if mismatches > total / 200:
			return "%s: %d of %d tile centers disagree with the art" % [path, mismatches, total]
	return ""


func test_swaying_props_have_wind_shader() -> String:
	for prop_name: String in ["palm_tree", "bush", "banana_plant", "tall_grass", "reeds", "mango_tree"]:
		var prop: Node = (load("res://scenes/world/props/%s.tscn" % prop_name) as PackedScene).instantiate()
		var sprite: Sprite2D = prop.get_node("Sprite")
		var ok: bool = sprite.material is ShaderMaterial and sprite.is_in_group(&"swaying")
		prop.free()
		if not ok:
			return "%s doesn't sway" % prop_name
	return ""


func test_walk_through_decor_has_no_collision() -> String:
	for prop_name: String in ["tall_grass", "tall_grass_b", "reeds"]:
		var prop: Node = (load("res://scenes/world/props/%s.tscn" % prop_name) as PackedScene).instantiate()
		var blocked: bool = prop.get_node_or_null("Collision") != null
		prop.free()
		if blocked:
			return "%s blocks the player" % prop_name
	return ""


func test_region_has_critters() -> String:
	var region: Node = _region(REGIONS[0])
	var counts: Dictionary = {}
	for child: Node in region.get_node("Entities").get_children():
		if child is Critter:
			counts[(child as Critter).kind] = int(counts.get((child as Critter).kind, 0)) + 1
	region.free()
	for kind: int in [Critter.Kind.CHICKEN, Critter.Kind.BUTTERFLY, Critter.Kind.SEAGULL]:
		if int(counts.get(kind, 0)) == 0:
			return "no critters of kind %d" % kind
	return ""
