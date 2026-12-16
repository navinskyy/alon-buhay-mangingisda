extends SceneTree
## Builds generated Godot resources from the placeholder art and map layout.
##
## Run from the project root (after `godot --headless --import`):
##   godot --headless --path . --script res://tools/build/build_world.gd
##
## Generates (and overwrites):
##   assets/tilesets/baybay_tileset.tres     TileSet with collision + water animation
##   assets/animations/*.tres                SpriteFrames for characters and the bangka
##   scenes/world/props/*.tscn               Prop scenes with collision footprints
##   data/npc/*.tres                         NPCData for the six villagers (incl. bait help)
##   assets/ui/alon_theme.tres               Project UI theme
##   default_bus_layout.tres                 Audio buses (Master, Music, SFX, Ambience)
##   scenes/world/barangay_baybay.tscn       The Phase 1 map
##
## Hand-edits to generated files will be lost on the next run. Once final art
## arrives, the map scene will be edited by hand and this script retired.

const TILE: int = 16
const TILESET_PATH: String = "res://assets/tilesets/baybay_tileset.tres"
const TILES_PNG: String = "res://assets/tilesets/baybay_tiles.png"
const FONT_PATH: String = "res://assets/fonts/alon_pixel.fnt"

## name -> [footprint size, footprint center y offset from the base]
## Props that glow at night: name -> [light offset, radius in px, energy, color].
const PROP_LIGHTS: Dictionary = {
	"lamp_post": [Vector2(0, -27), 60.0, 1.1, Color(1.0, 0.78, 0.42)],
	"nipa_hut": [Vector2(2, -22), 52.0, 0.7, Color(1.0, 0.7, 0.38)],
	"nipa_hut_b": [Vector2(2, -22), 52.0, 0.7, Color(1.0, 0.7, 0.38)],
	"sari_sari_store": [Vector2(0, -20), 60.0, 0.85, Color(1.0, 0.86, 0.55)],
	"barangay_hall": [Vector2(0, -22), 64.0, 0.75, Color(1.0, 0.86, 0.6)],
	"boat_shed": [Vector2(0, -18), 48.0, 0.6, Color(1.0, 0.75, 0.45)],
	"market_stall": [Vector2(0, -26), 40.0, 0.6, Color(1.0, 0.75, 0.45)],
}
const GLOW_PATH: String = "res://assets/lights/glow.tres"

## Prop name -> [collision size (ZERO = none), collision y offset, wind sway in px (0 = none)].
const PROPS: Dictionary = {
	"palm_tree": [Vector2(6, 4), -2.0, 1.5],
	"bush": [Vector2(14, 6), -3.0, 0.5],
	"bush_berries": [Vector2(14, 6), -3.0, 0.5],
	"hibiscus": [Vector2(14, 6), -3.0, 0.5],
	"rock": [Vector2(13, 6), -3.0, 0.0],
	"rocks_small": [Vector2(14, 5), -3.0, 0.0],
	"banana_plant": [Vector2(6, 4), -2.0, 1.2],
	"mango_tree": [Vector2(10, 6), -3.0, 0.8],
	"tall_grass": [Vector2.ZERO, 0.0, 1.0],
	"tall_grass_b": [Vector2.ZERO, 0.0, 1.0],
	"reeds": [Vector2.ZERO, 0.0, 1.2],
	"bamboo_fence": [Vector2(16, 4), -2.0, 0.0],
	"laundry_line": [Vector2(44, 3), -2.0, 0.6],
	"beached_bangka": [Vector2(44, 8), -6.0, 0.0],
	"drying_rack": [Vector2(36, 4), -2.0, 0.0],
	"coconut_pile": [Vector2(12, 5), -3.0, 0.0],
	"firewood": [Vector2(14, 5), -3.0, 0.0],
	"water_pump": [Vector2(10, 4), -3.0, 0.0],
	"basketball_hoop": [Vector2(6, 4), -2.0, 0.0],
	"flower_pot": [Vector2(8, 4), -2.0, 0.3],
	"flower_pot_b": [Vector2(8, 4), -2.0, 0.3],
	"nipa_hut": [Vector2(56, 16), -12.0, 0.0],
	"nipa_hut_b": [Vector2(56, 16), -12.0, 0.0],
	"sari_sari_store": [Vector2(56, 14), -10.0, 0.0],
	"market_stall": [Vector2(40, 10), -11.0, 0.0],
	"barangay_hall": [Vector2(68, 22), -14.0, 0.0],
	"boat_shed": [Vector2(56, 14), -11.0, 0.0],
	"sign": [Vector2(10, 4), -2.0, 0.0],
	"fish_basket": [Vector2(12, 6), -3.0, 0.0],
	"crate": [Vector2(12, 8), -4.0, 0.0],
	"net_rack": [Vector2(28, 4), -3.0, 0.0],
	"lamp_post": [Vector2(4, 4), -2.0, 0.0],
	"balete_tree": [Vector2(24, 8), -4.0, 0.4],
	"wreck_ribs": [Vector2(40, 6), -3.0, 0.0],
	"tide_pool": [Vector2.ZERO, 0.0, 0.0],
	"mangrove_tree": [Vector2(22, 10), -6.0, 0.3],
	"mangrove_tree_b": [Vector2(22, 10), -6.0, 0.3],
	"nipa_palm": [Vector2(10, 4), -2.0, 0.8],
	"bamboo_clump": [Vector2(14, 6), -3.0, 1.4],
	"seedling_rows": [Vector2(40, 6), -3.0, 0.2],
	"lighthouse": [Vector2(34, 12), -6.0, 0.0],
	"shipwreck": [Vector2(88, 14), -10.0, 0.0],
	"sea_stack": [Vector2(24, 8), -4.0, 0.0],
	"sea_stack_b": [Vector2(24, 8), -4.0, 0.0],
	"sea_cave": [Vector2(60, 8), -4.0, 0.0],
	"lolo_marker": [Vector2(18, 6), -3.0, 0.0],
	"kalan": [Vector2(18, 6), -3.0, 0.0],
	"pine_tree": [Vector2(6, 4), -2.0, 1.0],
	"pine_tree_b": [Vector2(6, 4), -2.0, 1.0],
	"old_canoe": [Vector2(36, 6), -3.0, 0.0],
	"brain_coral": [Vector2(40, 10), -5.0, 0.0],
}

const NPCS: Dictionary = {
	"mang_isko": ["Mang Isko", "Veteran fisherman", [
		"Magandang umaga, anak! Finally awake, eh?",
		"Your lolo's old bangka is tied up at the pantalan, the dock south of the plaza.",
		"Walk up to her and press the action button to climb aboard. Row with the movement keys.",
		"When you're done, steer up beside the dock and press the action button again to tie up.",
		"Fishing? Face the water and hold the cast button, then let go. Wait for the bob, and hook it fast!",
		"Bread for tilapia and bangus, worms for the pond, shrimp for the reef by the islet.",
	]],
	"aling_rosa": ["Aling Rosa", "Market vendor", [
		"Isda! Sariwang isda! Fresh fish! ...Oh, it's you.",
		"When you start bringing in a catch, bring it straight to me. Aling Rosa pays fair. Mostly.",
	]],
	"ate_liza": ["Ate Liza", "Sari-sari store owner", [
		"Welcome to Liza's Sari-Sari Store!",
		"Bait, snacks, a little bit of everything. Come back when you have pesos to spend.",
	]],
	"junjun": ["Junjun", "Boat mechanic", [
		"Boss! That bangka of yours has seen better days.",
		"I can add a storage rack, an icebox, even a motor. Come see what I've got!",
	]],
	"lola_mercing": ["Lola Mercing", "Island elder", [
		"Ay, a visitor from Baybay! Come, come. I am Lola Mercing.",
		"Our reef feeds the whole island. We take only what we need and leave the coral be.",
		"If a pawikan ever takes your hook, let her go gently. She is older than this village.",
	]],
	"ka_berto": ["Ka Berto", "Mangrove warden", [
		"Ah, a visitor! Mind the bakawan roots, they'll snag your hull.",
		"I planted half these mangroves myself. Fish lay their eggs among the roots.",
	]],
	"tatay_ramon": ["Tatay Ramon", "Lighthouse keeper", [
		"Forty years I've kept this light. Ships still find their way home by it.",
		"Out here the fish are big and the sea is bigger. Respect both.",
	]],
	"lolo_ambo": ["Lolo Ambo", "Lake fisherman", [
		"Fifty years I've fished this lake. Every morning the mist, every morning the ayungin.",
		"The tawilis rise at dawn, when you can't see your own paddle. That's when to fish.",
	]],
	"apo_tala": ["Apo Tala", "Reef keeper", [
		"Few boats find this reef, child. Fewer find it on purpose.",
		"Walk softly on the sand. Everything here is alive, even the stones.",
	]],
	"dodong": ["Dodong", "Reef diver", [
		"Pare! Welcome to Isla Verde. I dive these reefs every morning.",
		"Parrotfish and surgeonfish feed on the reef by day. Fish the east, west or south reef.",
		"The talakitok? He hunts when the sky turns grey. Bring cut bait and a strong line!",
	]],
	"kapitana_elena": ["Kapitana Elena", "Barangay captain", [
		"Welcome to Barangay Baybay. I'm Kapitana Elena.",
		"Fish all you like, but protected species go back to the sea. That's the rule here.",
	]],
	"mang_tomas": ["Mang Tomas", "Equipment craftsman", [
		"Hmm? A new fisherman.",
		"A good rod is half the catch. When you're ready, I'll teach you to make one.",
	]],
}

## NPC hours (from, to) and their rain and evening lines.
const NPC_LIFE: Dictionary = {
	"mang_isko": [Vector2(4, 21), "Rain brings the fish up, anak. Don't waste it indoors!",
		"The sun's going down. The dalag in the sapa wake up about now."],
	"aling_rosa": [Vector2(5, 18), "Ay, the rain! At least the fish stay cool.",
		"I'm closing up soon. Sell now if you want my prices!"],
	"ate_liza": [Vector2(6, 21), "Come in, come in, out of the rain!", "Still open! Need bait for night fishing?"],
	"kapitana_elena": [Vector2(7, 19), "Mind the storm drains, everyone!", "Long day at the barangay hall."],
	"junjun": [Vector2(6, 20), "Rain means leaks. Leaks mean business, boss!", "Almost done for the day, boss."],
	"mang_tomas": [Vector2(7, 18), "Wet wood is bad wood. I'm working inside today.", "My eyes are tired. Quickly now."],
	"lola_mercing": [Vector2(5, 21), "The reef drinks the rain too, apo.", "Sit with me and watch the sun set."],
	"dodong": [Vector2(5, 19), "Grey sky! Talakitok weather, pare!", "Last dive of the day was a good one."],
	"tatay_ramon": [Vector2(5, 22), "Rain on the glass, but the light still shines.",
		"Time to climb the tower and light the lamp."],
	"lolo_ambo": [Vector2(5, 20), "Rain on the lake! The kanduli love it. So do my knees... not.",
		"The mist is coming back up. Go carefully on the paths, anak."],
	"apo_tala": [Vector2(0, 24), "The reef drinks the rain and glows all the brighter after.",
		"Stay for the night, child. That's when the reef wakes up."],
	"ka_berto": [Vector2(5, 20), "The lagoon loves the rain. So do the apahap.",
		"Stay till dark. The fireflies are worth it."],
}

## Extra NPC data: what they give a player who has run out of bait.
const NPC_HELP: Dictionary = {
	"mang_isko": ["bait_bulate", 5, [
		"Out of bait already? Hah! Every fisherman runs dry sometimes.",
		"Here, take some of my bulate. Ate Liza will sell you more once her store's stocked up.",
	]],
}

## NPC id -> shop data file they run.
const NPC_SHOPS: Dictionary = {
	"aling_rosa": "res://data/shops/palengke.tres",
	"ate_liza": "res://data/shops/sari_sari.tres",
	"mang_tomas": "res://data/shops/workshop.tres",
	"junjun": "res://data/shops/boat_shop.tres",
	"ka_berto": "res://data/shops/bamboo_stall.tres",
	"tatay_ramon": "res://data/shops/parola_store.tres",
}

const DIRECTIONS: Array[String] = ["down", "up", "left", "right"]
const HEADINGS: Array[String] = ["east", "south", "west", "north"]

var _errors: int = 0


func _initialize() -> void:
	_build_tileset()
	_build_character_frames("res://assets/sprites/player/player.png", "res://assets/animations/player_frames.tres", true)
	for npc_id: String in NPCS.keys():
		_build_character_frames("res://assets/sprites/npcs/%s.png" % npc_id,
				"res://assets/animations/npcs/%s_frames.tres" % npc_id)
	_build_boat_frames()
	_build_props()
	_build_npc_data()  # needs data/shops from build_content.gd
	_build_theme()
	_build_bus_layout()
	_build_region("res://tools/maps/barangay_baybay.json", "res://scenes/world/barangay_baybay.tscn")
	_build_region("res://tools/maps/isla_verde.json", "res://scenes/world/isla_verde.tscn")
	_build_region("res://tools/maps/isla_ng_kawayan.json", "res://scenes/world/isla_ng_kawayan.tscn")
	_build_region("res://tools/maps/pulo_ng_parola.json", "res://scenes/world/pulo_ng_parola.tscn")
	_build_region("res://tools/maps/bahura_ng_liwanag.json", "res://scenes/world/bahura_ng_liwanag.tscn")
	_build_region("res://tools/maps/lawa_ng_ulap.json", "res://scenes/world/lawa_ng_ulap.tscn")
	print("build_world: done with %d error(s)" % _errors)
	quit(0 if _errors == 0 else 1)


# --- Helpers ----------------------------------------------------------------

func _save(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = ResourceSaver.save(resource, path)
	if error != OK:
		_errors += 1
		push_error("Could not save %s (%d)" % [path, error])
	else:
		print("saved ", path)


## Sets the owner of every descendant (but not inside instanced sub-scenes)
## so PackedScene.pack() saves them.
func _own(node: Node, owner_node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_node
		if child.scene_file_path.is_empty():
			_own(child, owner_node)


func _atlas(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	return atlas


func _full_square(source: TileSetAtlasSource, coords: Vector2i, physics_layer: int) -> void:
	var data: TileData = source.get_tile_data(coords, 0)
	data.add_collision_polygon(physics_layer)
	data.set_collision_polygon_points(physics_layer, 0, PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))


# --- TileSet ----------------------------------------------------------------

func _build_tileset() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, PhysicsLayers.WATER)
	tile_set.set_physics_layer_collision_mask(0, 0)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(1, PhysicsLayers.SHORE)
	tile_set.set_physics_layer_collision_mask(1, 0)

	var source := TileSetAtlasSource.new()
	source.texture = load(TILES_PNG)
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)

	for x: int in 15:  # land, sand, path and dock tiles block boats
		source.create_tile(Vector2i(x, 0))
		_full_square(source, Vector2i(x, 0), 1)
	for start: int in [0, 4, 8]:  # shallow sea, deep sea, fresh water: 4 animation frames each
		var coords := Vector2i(start, 1)
		source.create_tile(coords)
		source.set_tile_animation_frames_count(coords, 4)
		for frame: int in 4:
			source.set_tile_animation_frame_duration(coords, frame, 0.45)
		_full_square(source, coords, 0)
	for row: int in [2, 3, 4]:  # overlays: foam, grass fringe, deep-water edge
		for mask: int in 16:
			source.create_tile(Vector2i(mask, row))
	_save(tile_set, TILESET_PATH)


# --- SpriteFrames -------------------------------------------------------------

func _build_character_frames(png: String, out: String, with_rod: bool = false) -> void:
	var texture: Texture2D = load(png)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row: int in DIRECTIONS.size():
		var idle: StringName = StringName("idle_" + DIRECTIONS[row])
		frames.add_animation(idle)
		frames.set_animation_speed(idle, 3.0)
		for col: int in range(0, 8):  # breathing, with a blink on the last frame
			frames.add_frame(idle, _atlas(texture, Rect2(col * 16, row * 32, 16, 32)))
		var walk: StringName = StringName("walk_" + DIRECTIONS[row])
		frames.add_animation(walk)
		frames.set_animation_speed(walk, 12.0)  # 8 frames: one stride per 0.67 s at walking speed
		for col: int in range(8, 16):
			frames.add_frame(walk, _atlas(texture, Rect2(col * 16, row * 32, 16, 32)))
		if with_rod:  # column 16: rod raised to cast, column 17: holding the line out
			for pose: Array in [["cast_", 16], ["fish_", 17]]:
				var anim: StringName = StringName(String(pose[0]) + DIRECTIONS[row])
				frames.add_animation(anim)
				frames.add_frame(anim, _atlas(texture, Rect2(int(pose[1]) * 16, row * 32, 16, 32)))
	_save(frames, out)


func _build_boat_frames() -> void:
	_build_hull_frames("res://assets/sprites/boats/bangka_wooden.png", 48, "res://assets/animations/bangka_frames.tres")
	_build_hull_frames("res://assets/sprites/boats/lantsa.png", 64, "res://assets/animations/lantsa_frames.tres")
	_build_hull_frames("res://assets/sprites/boats/basnig.png", 64, "res://assets/animations/basnig_frames.tres")


## One boat's sheet: columns moored / idle / under way, rows by heading.
func _build_hull_frames(sheet_path: String, cell: int, out: String) -> void:
	var texture: Texture2D = load(sheet_path)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row: int in HEADINGS.size():
		var heading: String = HEADINGS[row]
		var moored: StringName = StringName("moored_" + heading)
		frames.add_animation(moored)
		frames.add_frame(moored, _atlas(texture, Rect2(0, row * cell, cell, cell)))
		var idle: StringName = StringName("idle_" + heading)
		frames.add_animation(idle)
		frames.add_frame(idle, _atlas(texture, Rect2(cell, row * cell, cell, cell)))
		var rowing: StringName = StringName("row_" + heading)
		frames.add_animation(rowing)
		frames.set_animation_speed(rowing, 3.4)
		for col: int in [1, 2]:
			frames.add_frame(rowing, _atlas(texture, Rect2(col * cell, row * cell, cell, cell)))
	_save(frames, out)


# --- Props and NPC data -------------------------------------------------------

func _build_glow() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 64
	glow.height = 64
	DirAccess.make_dir_recursive_absolute(GLOW_PATH.get_base_dir())
	_save(glow, GLOW_PATH)


func _build_props() -> void:
	_build_glow()
	var glow: Texture2D = load(GLOW_PATH)
	var sway_shader: Shader = load("res://shaders/sway.gdshader")
	for prop_name: String in PROPS.keys():
		var texture: Texture2D = load("res://assets/sprites/props/%s.png" % prop_name)
		var root := StaticBody2D.new()
		root.name = prop_name.to_pascal_case()
		root.collision_layer = PhysicsLayers.WORLD
		root.collision_mask = 0
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = texture
		sprite.offset = Vector2(0, -texture.get_height() / 2.0)
		var sway: float = PROPS[prop_name][2]
		if sway > 0.0:
			var material := ShaderMaterial.new()
			material.shader = sway_shader
			material.set_shader_parameter(&"strength", sway)
			sprite.material = material
			sprite.add_to_group(&"swaying", true)
		root.add_child(sprite)
		if PROP_LIGHTS.has(prop_name):
			var info: Array = PROP_LIGHTS[prop_name]
			var light := PointLight2D.new()
			light.name = "NightLight"
			light.texture = glow
			light.position = info[0]
			light.texture_scale = float(info[1]) / 32.0
			light.energy = 0.0
			light.set_meta(&"night_energy", info[2])
			light.color = info[3]
			light.enabled = false
			light.add_to_group(&"night_lights", true)
			root.add_child(light)
		var size: Vector2 = PROPS[prop_name][0]
		if size != Vector2.ZERO:
			var shape_node := CollisionShape2D.new()
			shape_node.name = "Collision"
			var shape := RectangleShape2D.new()
			shape.size = size
			shape_node.shape = shape
			shape_node.position = Vector2(0, PROPS[prop_name][1])
			root.add_child(shape_node)
		_own(root, root)
		var packed := PackedScene.new()
		packed.pack(root)
		_save(packed, "res://scenes/world/props/%s.tscn" % prop_name)
		root.free()


func _build_npc_data() -> void:
	var script: Script = load("res://resources/npc_data.gd")
	for npc_id: String in NPCS.keys():
		var info: Array = NPCS[npc_id]
		var data: Resource = script.new()
		data.set(&"id", StringName(npc_id))
		data.set(&"display_name", info[0])
		data.set(&"role", info[1])
		data.set(&"sprite_frames", load("res://assets/animations/npcs/%s_frames.tres" % npc_id))
		data.set(&"greeting_lines", PackedStringArray(info[2]))
		if NPC_SHOPS.has(npc_id):
			data.set(&"shop", load(NPC_SHOPS[npc_id]))
		if NPC_LIFE.has(npc_id):
			data.set(&"hours", NPC_LIFE[npc_id][0])
			data.set(&"rain_line", NPC_LIFE[npc_id][1])
			data.set(&"evening_line", NPC_LIFE[npc_id][2])
		if NPC_HELP.has(npc_id):
			data.set(&"help_item_id", StringName(NPC_HELP[npc_id][0]))
			data.set(&"help_amount", int(NPC_HELP[npc_id][1]))
			data.set(&"help_lines", PackedStringArray(NPC_HELP[npc_id][2]))
		_save(data, "res://data/npc/%s.tres" % npc_id)


# --- Theme ----------------------------------------------------------------------

func _texture_box(path: String, margin: int, content: Vector4) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(path)
	box.texture_margin_left = margin
	box.texture_margin_top = margin
	box.texture_margin_right = margin
	box.texture_margin_bottom = margin
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	return box


func _flat_box(color: Color, vertical: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.anti_aliasing = false
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box


func _build_theme() -> void:
	var ink := Color("3a2412")
	var cream := Color("f4e9cf")
	var shadow := Color("1a1420")
	var yellow := Color("f2c14e")
	var theme := Theme.new()
	theme.default_font = load(FONT_PATH)
	theme.default_font_size = 10

	var panel: StyleBoxTexture = _texture_box("res://assets/ui/panel.png", 6, Vector4(8, 6, 8, 6))
	theme.set_stylebox(&"panel", &"PanelContainer", panel)
	theme.set_stylebox(&"panel", &"Panel", panel)
	theme.set_type_variation(&"DarkPanel", &"PanelContainer")
	theme.set_stylebox(&"panel", &"DarkPanel",
			_texture_box("res://assets/ui/panel_dark.png", 6, Vector4(6, 4, 6, 3)))

	theme.set_color(&"font_color", &"Label", ink)
	for variation: StringName in [&"LightLabel", &"HeaderLabel", &"KeyLabel"]:
		theme.set_type_variation(variation, &"Label")
		theme.set_color(&"font_color", variation, yellow if variation == &"KeyLabel" else cream)
		theme.set_color(&"font_shadow_color", variation, shadow)
		theme.set_constant(&"shadow_offset_x", variation, 1)
		theme.set_constant(&"shadow_offset_y", variation, 1)
	theme.set_font_size(&"font_size", &"HeaderLabel", 20)

	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		theme.set_stylebox(StringName(state), &"Button",
				_texture_box("res://assets/ui/button_%s.png" % state, 4, Vector4(8, 4, 8, 5)))
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		theme.set_color(color_name, &"Button", ink)
	theme.set_color(&"font_disabled_color", &"Button", Color("6b6f7d"))

	theme.set_stylebox(&"slider", &"HSlider", _flat_box(Color("5b3a1e"), 2))
	theme.set_stylebox(&"grabber_area", &"HSlider", _flat_box(Color("c9a26a"), 2))
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", _flat_box(yellow, 2))
	theme.set_icon(&"grabber", &"HSlider", load("res://assets/ui/slider_grabber.png"))
	theme.set_icon(&"grabber_highlight", &"HSlider", load("res://assets/ui/slider_grabber_highlight.png"))

	var scroll_track: StyleBoxFlat = _flat_box(Color("5b3a1e"), 0)
	scroll_track.content_margin_left = 2
	scroll_track.content_margin_right = 2
	theme.set_stylebox(&"scroll", &"VScrollBar", scroll_track)
	theme.set_stylebox(&"scroll_focus", &"VScrollBar", scroll_track)
	for state: Array in [[&"grabber", "c9a26a"], [&"grabber_highlight", "f2c14e"], [&"grabber_pressed", "8a5a2b"]]:
		var grabber: StyleBoxFlat = _flat_box(Color(state[1]), 0)
		grabber.content_margin_left = 2
		grabber.content_margin_right = 2
		theme.set_stylebox(state[0], &"VScrollBar", grabber)
	theme.set_constant(&"separation", &"VBoxContainer", 4)
	theme.set_constant(&"separation", &"HBoxContainer", 4)
	theme.set_constant(&"h_separation", &"GridContainer", 8)
	theme.set_constant(&"v_separation", &"GridContainer", 4)
	_save(theme, "res://assets/ui/alon_theme.tres")


# --- Audio buses ----------------------------------------------------------------

func _build_bus_layout() -> void:
	for bus_name: String in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var index: int = AudioServer.bus_count
			AudioServer.add_bus(index)
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, &"Master")
	_save(AudioServer.generate_bus_layout(), "res://default_bus_layout.tres")


# --- Region ---------------------------------------------------------------------

func _ground_tile(ch: String, x: int, y: int) -> Vector2i:
	var v: int = (x * 7 + y * 13) % 4
	match ch:
		"f":
			return Vector2i(4 + (x + y) % 2, 0)
		"p":
			return Vector2i(6 + (x * 3 + y) % 2, 0)
		"s":
			return Vector2i(8 + v, 0)
		"h":
			return Vector2i(12, 0)
		"d":
			return Vector2i(13, 0)
		"D":
			return Vector2i(14, 0)
		"w":
			return Vector2i(0, 1)
		"W":
			return Vector2i(4, 1)
		"F":
			return Vector2i(8, 1)
	return Vector2i(v, 0)


func _build_region(json_path: String, out_path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	var rows := PackedStringArray(data["ground"])
	var width: int = int(data["width"])
	var height: int = int(data["height"])
	var tile_set: TileSet = load(TILESET_PATH)

	var root := Node2D.new()
	root.name = String(data["id"]).to_pascal_case()
	root.set_script(load("res://scripts/world/region.gd"))
	root.set(&"region_id", StringName(data["id"]))
	root.set(&"display_name", data["display_name"])
	root.set(&"map_size", Vector2i(width * TILE, height * TILE))

	# The tile layer is the source of truth for collision and fishing spots. It is
	# hidden: the detailed baked art (tools/art/bake_region.py) is drawn instead.
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tile_set
	ground.visible = false
	root.add_child(ground)
	for y: int in height:
		for x: int in width:
			ground.set_cell(Vector2i(x, y), 0, _ground_tile(String(rows[y][x]), x, y))

	var art_dir: String = "res://assets/regions/%s/" % data["id"]
	var ground_art := Sprite2D.new()
	ground_art.name = "GroundArt"
	ground_art.texture = load(art_dir + "ground.png")
	ground_art.centered = false
	root.add_child(ground_art)
	var water := Sprite2D.new()
	water.name = "Water"
	water.texture = load(art_dir + "water.png")
	water.centered = false
	var water_material := ShaderMaterial.new()
	water_material.shader = load("res://shaders/water.gdshader")
	water.material = water_material
	var palette: Dictionary = data.get("water", {})
	for key: String in palette.keys():  # per-island water colors (e.g. greener mangrove water)
		var rgb: Array = palette[key]
		water_material.set_shader_parameter(StringName(key), Color(rgb[0], rgb[1], rgb[2]))
	water.unique_name_in_owner = true
	root.add_child(water)
	var overlay := Sprite2D.new()
	overlay.name = "WaterOverlay"
	overlay.texture = load(art_dir + "overlay.png")
	overlay.centered = false
	root.add_child(overlay)

	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	root.add_child(entities)
	var info_points := Node2D.new()
	info_points.name = "InfoPoints"
	root.add_child(info_points)
	var docks := Node2D.new()
	docks.name = "Docks"
	root.add_child(docks)

	var zones := Node2D.new()
	zones.name = "FishingZones"
	root.add_child(zones)
	var zone_script: Script = load("res://scripts/world/fishing_zone.gd")

	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var boat_scene: PackedScene = load("res://scenes/boats/bangka.tscn")
	var npc_scene: PackedScene = load("res://scenes/npcs/npc.tscn")
	var info_script: Script = load("res://scripts/world/info_point.gd")
	var home_script: Script = load("res://scripts/world/home.gd")
	var dock_script: Script = load("res://scripts/boats/dock.gd")
	var mooring_script: Script = load("res://scripts/boats/mooring_point.gd")
	var prop_counts: Dictionary = {}

	for object: Dictionary in data["objects"]:
		var pos := Vector2(float(object.get("x", 0)), float(object.get("y", 0)))
		match String(object["type"]):
			"prop":
				var prop_name: String = object["prop"]
				var prop: Node2D = (load("res://scenes/world/props/%s.tscn" % prop_name) as PackedScene).instantiate()
				prop_counts[prop_name] = int(prop_counts.get(prop_name, 0)) + 1
				prop.name = "%s%d" % [prop_name.to_pascal_case(), prop_counts[prop_name]]
				if object.has("node_name"):  # a prop the game looks for by name (e.g. your house)
					prop.name = String(object["node_name"])
				prop.position = pos
				entities.add_child(prop)
			"travel":
				var travel := Node2D.new()
				travel.set_script(load("res://scripts/world/travel_point.gd"))
				travel.name = String(object["id"]).to_pascal_case()
				travel.position = pos
				travel.set(&"travel_id", StringName(object["id"]))
				travel.set(&"target_region", StringName(object["target_region"]))
				travel.set(&"target_point", StringName(object["target_point"]))
				travel.set(&"label", object["label"])
				travel.set(&"min_level", int(object.get("min_level", 0)))
				travel.set(&"required_part", StringName(object.get("required_part", "")))
				travel.set(&"required_quest", StringName(object.get("required_quest", "")))
				travel.set(&"quest_hint", String(object.get("quest_hint", "")))
				travel.set(&"radius", float(object.get("radius", 56.0)))
				entities.add_child(travel)
			"discovery":
				var spot := Node2D.new()
				spot.set_script(load("res://scripts/world/discovery_spot.gd"))
				spot.name = "Discovery" + String(object["id"]).to_pascal_case()
				spot.position = pos
				spot.set(&"discovery_id", StringName(object["id"]))
				spot.set(&"radius", float(object.get("radius", 40.0)))
				entities.add_child(spot)
			"beacon":
				var beacon := Node2D.new()
				beacon.set_script(load("res://scripts/world/lighthouse_beacon.gd"))
				beacon.name = "LighthouseBeacon"
				beacon.position = pos
				entities.add_child(beacon)
			"mist":
				var mist := Node2D.new()
				mist.set_script(load("res://scripts/world/mist.gd"))
				mist.name = "Mist"
				mist.set(&"area", Vector2(float(object["w"]), float(object["h"])))
				entities.add_child(mist)
			"bunting":
				var bunting := Node2D.new()
				bunting.set_script(load("res://scripts/world/bunting.gd"))
				prop_counts["bunting"] = int(prop_counts.get("bunting", 0)) + 1
				bunting.name = "Bunting%d" % prop_counts["bunting"]
				var corners := PackedVector2Array()
				for corner: Array in object["points"]:
					corners.append(Vector2(float(corner[0]), float(corner[1])))
				bunting.set(&"points", corners)
				entities.add_child(bunting)
			"glow":
				var glow := Node2D.new()
				glow.set_script(load("res://scripts/world/reef_glow.gd"))
				prop_counts["glow"] = int(prop_counts.get("glow", 0)) + 1
				glow.name = "ReefGlow%d" % prop_counts["glow"]
				glow.position = pos
				glow.set(&"radius", float(object.get("radius", 80.0)))
				glow.set(&"count", int(object.get("count", 40)))
				entities.add_child(glow)
			"decal":
				pass  # baked into the ground art by tools/art/bake_region.py
			"critter":
				var critter := Node2D.new()
				critter.set_script(load("res://scripts/world/critter.gd"))
				prop_counts["critter"] = int(prop_counts.get("critter", 0)) + 1
				critter.name = "Critter%d" % prop_counts["critter"]
				critter.position = pos
				critter.set(&"kind", ["chicken", "butterfly", "seagull", "fish", "heron", "firefly", "dolphin"].find(
						String(object["kind"])))
				critter.set(&"roam_radius", float(object.get("radius", 40.0)))
				entities.add_child(critter)
			"npc":
				var npc: Node2D = npc_scene.instantiate()
				npc.name = String(object["id"]).to_pascal_case()
				npc.position = pos
				npc.set(&"data", load("res://data/npc/%s.tres" % object["id"]))
				npc.set(&"facing", StringName(object.get("facing", "down")))
				entities.add_child(npc)
			"info":
				var info := Area2D.new()
				match String(object.get("script", "")):
					"home":
						info.set_script(home_script)
					"kalan":
						info.set_script(load("res://scripts/world/kalan.gd"))
					"trophy_shelf":
						info.set_script(load("res://scripts/world/trophy_shelf.gd"))
					_:
						info.set_script(info_script)
				info.name = "Info%d" % info_points.get_child_count()
				info.position = pos
				info.set(&"prompt", object["prompt"])
				info.set(&"speaker", object["speaker"])
				info.set(&"lines", PackedStringArray(object["lines"]))
				info.collision_layer = PhysicsLayers.INTERACTABLE
				info.collision_mask = 0
				info.monitoring = false
				var shape_node := CollisionShape2D.new()
				shape_node.name = "Shape"
				var rect := RectangleShape2D.new()
				rect.size = Vector2(float(object["w"]), float(object["h"]))
				shape_node.shape = rect
				info.add_child(shape_node)
				info_points.add_child(info)
			"zone":
				var zone := Node2D.new()
				zone.set_script(zone_script)
				zone.name = String(object["id"]).to_pascal_case()
				zone.position = pos
				zone.set(&"zone_id", StringName(object["id"]))
				zone.set(&"display_name", object["name"])
				zone.set(&"habitat", StringName(object["habitat"]))
				zone.set(&"radius", float(object["radius"]))
				zones.add_child(zone)
			"player_spawn":
				var spawn := Marker2D.new()
				spawn.name = "PlayerSpawn"
				spawn.position = pos
				root.add_child(spawn)
				spawn.unique_name_in_owner = true
				var player: Node2D = player_scene.instantiate()
				player.name = "Player"
				player.position = pos
				entities.add_child(player)
				player.unique_name_in_owner = true
			"boat":
				var boat: Node2D = boat_scene.instantiate()
				boat.name = String(object["id"]).to_pascal_case()
				boat.position = pos
				boat.set(&"heading", StringName(object.get("heading", "south")))
				entities.add_child(boat)
			"dock":
				var dock := Area2D.new()
				dock.set_script(dock_script)
				dock.name = String(object["id"]).to_pascal_case()
				dock.set(&"dock_id", StringName(object["id"]))
				dock.set(&"display_name", "the pantalan")
				dock.collision_layer = 0
				dock.collision_mask = PhysicsLayers.BOAT
				dock.monitorable = false
				var zone := CollisionShape2D.new()
				zone.name = "Zone"
				var zone_rect := RectangleShape2D.new()
				zone_rect.size = Vector2(float(object["w"]), float(object["h"]))
				zone.shape = zone_rect
				zone.position = pos + zone_rect.size * 0.5
				dock.add_child(zone)
				var index: int = 0
				for mooring_data: Dictionary in object["moorings"]:
					var mooring := Marker2D.new()
					mooring.set_script(mooring_script)
					mooring.name = "Mooring%d" % index
					index += 1
					mooring.position = Vector2(float(mooring_data["x"]), float(mooring_data["y"]))
					mooring.set(&"heading", StringName(mooring_data["heading"]))
					var landing := Vector2(float(mooring_data["land_x"]), float(mooring_data["land_y"]))
					mooring.set(&"landing_offset", landing - mooring.position)
					dock.add_child(mooring)
				docks.add_child(dock)

	var bounds := StaticBody2D.new()
	bounds.name = "Bounds"
	bounds.collision_layer = PhysicsLayers.WORLD
	bounds.collision_mask = 0
	var map_px := Vector2(width * TILE, height * TILE)
	var walls: Array[Rect2] = [
		Rect2(-32, -32, map_px.x + 64, 32), Rect2(-32, map_px.y, map_px.x + 64, 32),
		Rect2(-32, 0, 32, map_px.y), Rect2(map_px.x, 0, 32, map_px.y)]
	for i: int in walls.size():
		var wall := CollisionShape2D.new()
		wall.name = "Wall%d" % i
		var wall_shape := RectangleShape2D.new()
		wall_shape.size = walls[i].size
		wall.shape = wall_shape
		wall.position = walls[i].get_center()
		bounds.add_child(wall)
	root.add_child(bounds)

	var camera := Camera2D.new()
	camera.set_script(load("res://scripts/world/follow_camera.gd"))
	camera.name = "Camera"
	root.add_child(camera)
	camera.unique_name_in_owner = true

	_own(root, root)
	var packed := PackedScene.new()
	var error: Error = packed.pack(root)
	if error != OK:
		_errors += 1
		push_error("Could not pack region (%d)" % error)
	else:
		_save(packed, out_path)
	root.free()
