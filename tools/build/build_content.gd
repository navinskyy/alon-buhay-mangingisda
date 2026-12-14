extends SceneTree
## Creates the initial content Resources (fish, bait, rods) in data/.
##
##   godot --headless --path . --script res://tools/build/build_content.gd
##   godot --headless --path . --script res://tools/build/build_content.gd -- --force
##
## Existing .tres files are left alone unless --force is given, so the data can
## be tuned by hand in the Godot inspector after the first run.

const FISH: Array[Dictionary] = [
	{
		"id": "tilapia", "fil": "Tilapia", "en": "Nile tilapia", "rarity": FishData.Rarity.COMMON,
		"desc": "A hardy freshwater fish of ponds and lakes. Easy to catch and delicious fried.",
		"weight": Vector2(0.15, 1.2), "length": Vector2(12, 35), "price": 30,
		"baits": [&"bread", &"worm"], "habitats": [&"freshwater"], "hours": Vector2i(5, 20),
		"difficulty": 2, "behavior": FishData.Behavior.STEADY, "min_length": 12.0,
	},
	{
		"id": "bangus", "fil": "Bangus", "en": "Milkfish", "rarity": FishData.Rarity.COMMON,
		"desc": "The national fish of the Philippines. Silvery and quick, it loves calm, shallow water.",
		"weight": Vector2(0.3, 2.5), "length": Vector2(25, 65), "price": 55,
		"baits": [&"bread", &"shrimp"], "habitats": [&"coastal", &"mangrove"], "hours": Vector2i(6, 18),
		"difficulty": 3, "behavior": FishData.Behavior.DARTING, "min_length": 25.0,
	},
	{
		"id": "galunggong", "fil": "Galunggong", "en": "Round scad", "rarity": FishData.Rarity.COMMON,
		"desc": "A small schooling fish and the everyday ulam of many Filipino homes.",
		"weight": Vector2(0.06, 0.3), "length": Vector2(10, 25), "price": 15,
		"baits": [&"shrimp", &"worm"], "habitats": [&"coastal", &"reef"], "hours": Vector2i(0, 24),
		"difficulty": 1, "behavior": FishData.Behavior.STEADY, "min_length": 0.0,
	},
	{
		"id": "dalag", "fil": "Dalag", "en": "Mudfish", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A tough snakehead of ponds and swamps that hunts from dusk until morning. It pulls hard.",
		"weight": Vector2(0.3, 3.0), "length": Vector2(25, 70), "price": 70,
		"baits": [&"worm"], "habitats": [&"freshwater", &"mangrove"], "hours": Vector2i(17, 7),
		"difficulty": 5, "behavior": FishData.Behavior.DIVING, "min_length": 25.0,
	},
	{
		"id": "lapu_lapu", "fil": "Lapu-lapu", "en": "Orange-spotted grouper", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A reef grouper freckled with orange. It dives for cover the moment it is hooked.",
		"weight": Vector2(0.6, 6.0), "length": Vector2(25, 70), "price": 180,
		"baits": [&"shrimp", &"squid", &"cutbait"], "habitats": [&"reef"], "hours": Vector2i(0, 24),
		"difficulty": 6, "behavior": FishData.Behavior.DIVING, "min_length": 30.0,
	},
	{
		"id": "maya_maya", "fil": "Maya-maya", "en": "Red snapper", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A prized red reef fish and the star of many fiesta tables. Livelier from late afternoon.",
		"weight": Vector2(0.5, 5.0), "length": Vector2(25, 70), "price": 160,
		"baits": [&"shrimp", &"squid", &"cutbait"], "habitats": [&"reef", &"deep_sea"], "hours": Vector2i(15, 7),
		"difficulty": 5, "behavior": FishData.Behavior.DARTING, "min_length": 30.0,
	},
	{
		"id": "tambakol", "fil": "Tambakol", "en": "Yellowfin tuna", "rarity": FishData.Rarity.RARE,
		"desc": "A powerful open-ocean sprinter with bright yellow fins. Landing one on bamboo is a feat.",
		"weight": Vector2(3.0, 30.0), "length": Vector2(50, 120), "price": 650,
		"baits": [&"squid", &"cutbait", &"shrimp"], "habitats": [&"deep_sea"], "hours": Vector2i(5, 19),
		"difficulty": 8, "behavior": FishData.Behavior.SPRINTER, "min_length": 55.0,
	},
	{
		"id": "kugtong", "fil": "Kugtong", "en": "Giant grouper", "rarity": FishData.Rarity.VERY_RARE,
		"desc": "An enormous, slow-growing grouper of deep reefs. Protected: if you catch one, let it go.",
		"weight": Vector2(20.0, 120.0), "length": Vector2(100, 200), "price": 0,
		"baits": [&"squid", &"cutbait"], "habitats": [&"reef", &"deep_sea"], "hours": Vector2i(0, 24),
		"difficulty": 9, "behavior": FishData.Behavior.DIVING, "min_length": 0.0, "protected": true,
	},
	# --- Isla Verde (Phase 4) ---
	{
		"id": "bisugo", "fil": "Bisugo", "en": "Threadfin bream", "rarity": FishData.Rarity.COMMON,
		"desc": "A rosy little bream with yellow stripes, common over sandy patches between the coral.",
		"weight": Vector2(0.1, 0.8), "length": Vector2(12, 30), "price": 45,
		"baits": [&"shrimp", &"worm"], "habitats": [&"coastal", &"reef"], "hours": Vector2i(0, 24),
		"difficulty": 2, "behavior": FishData.Behavior.STEADY, "min_length": 15.0, "regions": [&"isla_verde"],
	},
	{
		"id": "isdang_loro", "fil": "Isdang Loro", "en": "Parrotfish", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "Bright as a parrot, it crunches coral all day and turns it into the island's white sand.",
		"weight": Vector2(0.5, 4.0), "length": Vector2(25, 60), "price": 120,
		"baits": [&"shrimp", &"squid"], "habitats": [&"reef"], "hours": Vector2i(6, 18),
		"difficulty": 4, "behavior": FishData.Behavior.DARTING, "min_length": 25.0, "regions": [&"isla_verde"],
	},
	{
		"id": "labahita", "fil": "Labahita", "en": "Surgeonfish", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "Careful of the sharp blade by its tail! Grazes on algae in schools along the reef wall.",
		"weight": Vector2(0.4, 3.0), "length": Vector2(20, 50), "price": 95,
		"baits": [&"shrimp", &"bread"], "habitats": [&"reef"], "hours": Vector2i(6, 18),
		"difficulty": 4, "behavior": FishData.Behavior.DIVING, "min_length": 20.0, "regions": [&"isla_verde"],
	},
	{
		"id": "talakitok", "fil": "Talakitok", "en": "Giant trevally", "rarity": FishData.Rarity.RARE,
		"desc": "A silver bully of the reef edge that hunts in grey weather. Every fisherman has a story about one.",
		"weight": Vector2(3.0, 40.0), "length": Vector2(50, 150), "price": 380,
		"baits": [&"cutbait", &"squid"], "habitats": [&"reef", &"deep_sea"], "hours": Vector2i(0, 24),
		"difficulty": 8, "behavior": FishData.Behavior.SPRINTER, "min_length": 50.0,
		"weather": [&"cloudy", &"rain", &"storm"], "regions": [&"isla_verde"],
	},
	{
		"id": "pawikan", "fil": "Pawikan", "en": "Green sea turtle", "rarity": FishData.Rarity.VERY_RARE,
		"desc": "An endangered sea turtle that grazes on seagrass. Protected by law: if one bites, set it free.",
		"weight": Vector2(40.0, 150.0), "length": Vector2(60, 110), "price": 0,
		"baits": [&"squid", &"shrimp"], "habitats": [&"reef", &"coastal"], "hours": Vector2i(0, 24),
		"difficulty": 6, "behavior": FishData.Behavior.STEADY, "min_length": 0.0, "protected": true,
		"regions": [&"isla_verde"],
	},
]

const BAITS: Array[Dictionary] = [
	{"id": "bait_tinapay", "name": "Tinapay (Bread)", "tag": &"bread", "attraction": 1.0, "price": 2,
		"desc": "Little balls of pandesal. Tilapia and bangus can't resist them."},
	{"id": "bait_bulate", "name": "Bulate (Worms)", "tag": &"worm", "attraction": 1.1, "price": 3,
		"desc": "Wriggly earthworms dug from the garden. Freshwater fish love them."},
	{"id": "bait_hipon", "name": "Hipon (Shrimp)", "tag": &"shrimp", "attraction": 1.25, "price": 6,
		"desc": "Small fresh shrimp. Reef fish come running."},
	{"id": "bait_pusit", "name": "Pusit (Squid)", "tag": &"squid", "attraction": 1.3, "price": 10,
		"desc": "Strips of squid for the big fish of the deep."},
	{"id": "bait_hiwa", "name": "Hiwang Isda (Cut bait)", "tag": &"cutbait", "attraction": 1.35, "price": 8,
		"desc": "Chunks of galunggong. Groupers, snappers and tuna follow the scent."},
]

const RODS: Array[Dictionary] = [
	{"id": "rod_kawayan", "name": "Kawayang Pamingwit (Bamboo Rod)", "tier": 1, "cast": 56.0,
		"zone": 0.3, "power": 1.0, "max_weight": 8.0, "price": 0,
		"desc": "Your lolo's old bamboo rod. Light and honest, but it struggles with big fish."},
	{"id": "rod_yantok", "name": "Pamingwit na Yantok (Rattan Rod)", "tier": 2, "cast": 68.0,
		"zone": 0.31, "power": 1.05, "max_weight": 12.0, "price": 300,
		"desc": "Bamboo wrapped tight in rattan by Mang Tomas. Casts farther and bends without breaking."},
	{"id": "rod_fiberglass", "name": "Fiberglass Rod", "tier": 3, "cast": 80.0,
		"zone": 0.33, "power": 1.12, "max_weight": 20.0, "price": 900,
		"desc": "A factory rod from Port San Isidro, light and springy. Big fish are no longer a gamble."},
]

const MATERIALS: Array[Dictionary] = [
	{"id": "kawayan", "name": "Kawayan (Bamboo)", "price": 12, "cat": ItemData.Category.MATERIAL,
		"desc": "A straight, seasoned bamboo pole."},
	{"id": "yantok", "name": "Yantok (Rattan)", "price": 15, "cat": ItemData.Category.MATERIAL,
		"desc": "Flexible rattan strips for wrapping and binding."},
	{"id": "lubid", "name": "Lubid (Abaca twine)", "price": 8, "cat": ItemData.Category.MATERIAL,
		"desc": "Strong twine of abaca fiber. Sometimes the sea gives you some for free."},
	{"id": "alambre", "name": "Alambre (Wire)", "price": 20, "cat": ItemData.Category.MATERIAL,
		"desc": "Stiff steel wire for hooks and reel axles."},
	{"id": "matigas_na_kahoy", "name": "Matigas na Kahoy (Hardwood)", "price": 25, "cat": ItemData.Category.MATERIAL,
		"desc": "A dense block of hardwood, good for carving reels."},
	{"id": "kabibe", "name": "Kabibe (Shell)", "price": 8, "cat": ItemData.Category.MISC,
		"desc": "A pretty shell from the seabed. Ate Liza buys them for her trinkets."},
]

const GEAR: Array[Dictionary] = [
	{"id": "line_abaca", "name": "Abaca Line", "slot": GearData.Slot.LINE, "price": 60,
		"max_weight": 3.0, "tension": 0.04, "hook": 0.0, "reel": 0.0, "rare": 1.0,
		"desc": "Hand-twisted abaca. Holds a heavier fish and gives you a little more time when it pulls away."},
	{"id": "line_nylon", "name": "Nylon Line", "slot": GearData.Slot.LINE, "price": 250,
		"max_weight": 8.0, "tension": 0.08, "hook": 0.0, "reel": 0.0, "rare": 1.0,
		"desc": "Thin, strong monofilament. Big fish strain it far less."},
	{"id": "hook_kawad", "name": "Wire Hook", "slot": GearData.Slot.HOOK, "price": 40,
		"max_weight": 0.0, "tension": 0.0, "hook": 0.2, "reel": 0.0, "rare": 1.0,
		"desc": "A hook bent from wire. Fish stay on a moment longer after a bite."},
	{"id": "hook_steel", "name": "Steel Hook", "slot": GearData.Slot.HOOK, "price": 180,
		"max_weight": 0.0, "tension": 0.0, "hook": 0.35, "reel": 0.0, "rare": 1.25,
		"desc": "A barbed steel hook. More time to hook, and choosier fish take the bait."},
	{"id": "reel_kahoy", "name": "Wooden Reel", "slot": GearData.Slot.REEL, "price": 120,
		"max_weight": 0.0, "tension": 0.0, "hook": 0.0, "reel": 0.08, "rare": 1.0,
		"desc": "A carved hardwood reel. Winds the line in faster than bare hands."},
	{"id": "reel_metal", "name": "Metal Reel", "slot": GearData.Slot.REEL, "price": 400,
		"max_weight": 2.0, "tension": 0.0, "hook": 0.0, "reel": 0.15, "rare": 1.0,
		"desc": "A smooth geared reel. Fights end much sooner."},
]

## Crafted at Mang Tomas's workshop.
const RECIPES: Array[Dictionary] = [
	{"id": "craft_rod_yantok", "output": "rod_yantok", "qty": 1, "fee": 60, "level": 1,
		"inputs": {&"kawayan": 2, &"yantok": 2, &"lubid": 2}, "fish": {}},
	{"id": "craft_line_abaca", "output": "line_abaca", "qty": 1, "fee": 20, "level": 0,
		"inputs": {&"lubid": 3}, "fish": {}},
	{"id": "craft_hook_kawad", "output": "hook_kawad", "qty": 1, "fee": 10, "level": 0,
		"inputs": {&"alambre": 1}, "fish": {}},
	{"id": "craft_reel_kahoy", "output": "reel_kahoy", "qty": 1, "fee": 40, "level": 1,
		"inputs": {&"matigas_na_kahoy": 2, &"alambre": 1}, "fish": {}},
	{"id": "craft_bait_hiwa", "output": "bait_hiwa", "qty": 4, "fee": 0, "level": 0,
		"inputs": {}, "fish": {&"galunggong": 1}},
]

## Boat upgrades Junjun installs (Phase 4).
const BOAT_PARTS: Array[Dictionary] = [
	{"id": "boat_motor", "name": "Outboard Motor", "slot": BoatPartData.Slot.MOTOR, "price": 1500,
		"speed": 1.9, "desc": "A secondhand 6 hp engine Junjun rebuilt himself. Putt-putt-putt!"},
	{"id": "boat_rack", "name": "Storage Rack", "slot": BoatPartData.Slot.STORAGE, "price": 350,
		"storage": 4, "desc": "Bamboo shelves under the seats. Room for four more catches."},
	{"id": "boat_icebox", "name": "Icebox", "slot": BoatPartData.Slot.COOLER, "price": 450,
		"fresh": 0.5, "desc": "A foam cooler packed with ice. Fish stored aboard keep twice as long."},
	{"id": "boat_outrigger", "name": "Reinforced Outrigger", "slot": BoatPartData.Slot.HULL, "price": 800,
		"storm": true, "desc": "Thick bamboo floats lashed with steel wire. Steady even in a storm."},
	{"id": "boat_fuel", "name": "Gasolina (1 L)", "slot": BoatPartData.Slot.FUEL, "price": 15,
		"fuel": 1.0, "desc": "Fuel for the outboard motor, poured straight into the tank."},
]

## [id, name, owner, greeting, buys_fish, has_orders, buy_prices, stock [[item, price, level]], recipes]
const SHOPS: Array[Array] = [
	["palengke", "Aling Rosa's Fish Stall", "Aling Rosa",
		"Let's see what you've brought me. Fresh fish, fair price!", true, true, {}, [], false],
	["sari_sari", "Liza's Sari-Sari Store", "Ate Liza",
		"Welcome! Bait, twine, a little bit of everything.", false, false, {&"kabibe": 8},
		[["bait_tinapay", 0, 0], ["bait_bulate", 0, 0], ["bait_hipon", 0, 0], ["bait_pusit", 0, 1],
		["lubid", 0, 0]], false],
	["workshop", "Mang Tomas's Workshop", "Mang Tomas",
		"Bring me materials and I'll make you something that lasts.", false, false, {},
		[["kawayan", 0, 0], ["yantok", 0, 0], ["lubid", 0, 0], ["alambre", 0, 0], ["matigas_na_kahoy", 0, 0],
		["line_nylon", 0, 2], ["hook_steel", 0, 2], ["reel_metal", 0, 3], ["rod_fiberglass", 0, 3]], true],
	["boat_shop", "Junjun's Boat Shed", "Junjun",
		"Kuya! Your lolo's bangka is a good boat. Let's make her better.", false, false, {},
		[["boat_fuel", 0, 0], ["boat_rack", 0, 0], ["boat_icebox", 0, 1], ["boat_motor", 0, 2],
		["boat_outrigger", 0, 3]], false],
]

var _force: bool = false
var _errors: int = 0


func _initialize() -> void:
	_force = OS.get_cmdline_user_args().has("--force")
	for entry: Dictionary in FISH:
		_make_fish(entry)
	for entry: Dictionary in BAITS:
		_make_bait(entry)
	for entry: Dictionary in RODS:
		_make_rod(entry)
	for entry: Dictionary in MATERIALS:
		_make_material(entry)
	for entry: Dictionary in GEAR:
		_make_gear(entry)
	for entry: Dictionary in BOAT_PARTS:
		_make_boat_part(entry)
	for entry: Dictionary in RECIPES:
		_make_recipe(entry)
	for entry: Array in SHOPS:
		_make_shop(entry)
	print("build_content: done with %d error(s)" % _errors)
	quit(0 if _errors == 0 else 1)


func _should_write(path: String) -> bool:
	if FileAccess.file_exists(path) and not _force:
		print("kept     ", path)
		return false
	return true


func _save(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = ResourceSaver.save(resource, path)
	if error != OK:
		_errors += 1
		push_error("Could not save %s (%d)" % [path, error])
	else:
		print("saved    ", path)


func _make_fish(entry: Dictionary) -> void:
	var path: String = "res://data/fish/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var fish := FishData.new()
	fish.id = StringName(entry["id"])
	fish.name_fil = entry["fil"]
	fish.name_en = entry["en"]
	fish.description = entry["desc"]
	fish.rarity = entry["rarity"]
	fish.icon = load("res://assets/sprites/fish/fish_%s.png" % entry["id"])
	fish.weight_kg = entry["weight"]
	fish.length_cm = entry["length"]
	fish.base_price = entry["price"]
	fish.preferred_baits.assign(entry["baits"])
	fish.habitats.assign(entry["habitats"])
	fish.active_hours = entry["hours"]
	fish.difficulty = entry["difficulty"]
	fish.behavior = entry["behavior"]
	fish.min_legal_length_cm = entry["min_length"]
	fish.protected = entry.get("protected", false)
	fish.weather.assign(entry.get("weather", []))
	fish.regions.assign(entry.get("regions", []))
	_save(fish, path)


func _make_bait(entry: Dictionary) -> void:
	var path: String = "res://data/items/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var bait := BaitData.new()
	bait.id = StringName(entry["id"])
	bait.display_name = entry["name"]
	bait.description = entry["desc"]
	bait.category = ItemData.Category.BAIT
	bait.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	bait.max_stack = 99
	bait.base_price = entry["price"]
	bait.bait_tag = entry["tag"]
	bait.attraction = entry["attraction"]
	_save(bait, path)


func _make_rod(entry: Dictionary) -> void:
	var path: String = "res://data/rods/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var rod := RodData.new()
	rod.id = StringName(entry["id"])
	rod.display_name = entry["name"]
	rod.description = entry["desc"]
	rod.category = ItemData.Category.ROD
	rod.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	rod.max_stack = 1
	rod.base_price = entry["price"]
	rod.tier = entry["tier"]
	rod.cast_distance = entry["cast"]
	rod.catch_zone = entry["zone"]
	rod.reel_power = entry["power"]
	rod.max_weight_kg = entry["max_weight"]
	_save(rod, path)


func _make_material(entry: Dictionary) -> void:
	var path: String = "res://data/items/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var item := ItemData.new()
	item.id = StringName(entry["id"])
	item.display_name = entry["name"]
	item.description = entry["desc"]
	item.category = entry["cat"]
	item.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	item.max_stack = 99
	item.base_price = entry["price"]
	_save(item, path)


func _make_gear(entry: Dictionary) -> void:
	var path: String = "res://data/gear/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var gear := GearData.new()
	gear.id = StringName(entry["id"])
	gear.display_name = entry["name"]
	gear.description = entry["desc"]
	gear.category = ItemData.Category.GEAR
	gear.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	gear.max_stack = 1
	gear.base_price = entry["price"]
	gear.slot = entry["slot"]
	gear.max_weight_bonus = entry["max_weight"]
	gear.tension_bonus = entry["tension"]
	gear.hook_window_bonus = entry["hook"]
	gear.reel_power_bonus = entry["reel"]
	gear.rare_multiplier = entry["rare"]
	_save(gear, path)


func _make_boat_part(entry: Dictionary) -> void:
	var path: String = "res://data/boat_parts/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var part := BoatPartData.new()
	part.id = StringName(entry["id"])
	part.display_name = entry["name"]
	part.description = entry["desc"]
	part.category = ItemData.Category.BOAT_PART
	part.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	part.max_stack = 99 if entry["slot"] == BoatPartData.Slot.FUEL else 1
	part.base_price = entry["price"]
	part.slot = entry["slot"]
	part.speed_multiplier = entry.get("speed", 1.0)
	part.extra_storage = entry.get("storage", 0)
	part.freshness_multiplier = entry.get("fresh", 1.0)
	part.fuel_liters = entry.get("fuel", 0.0)
	part.storm_safe = entry.get("storm", false)
	_save(part, path)


func _make_recipe(entry: Dictionary) -> void:
	var path: String = "res://data/recipes/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var recipe := RecipeData.new()
	recipe.id = StringName(entry["id"])
	recipe.output_id = StringName(entry["output"])
	recipe.output_quantity = entry["qty"]
	recipe.inputs = entry["inputs"]
	recipe.fish_inputs = entry["fish"]
	recipe.fee = entry["fee"]
	recipe.required_level = entry["level"]
	_save(recipe, path)


func _make_shop(entry: Array) -> void:
	var path: String = "res://data/shops/%s.tres" % entry[0]
	if not _should_write(path):
		return
	var shop := ShopData.new()
	shop.id = StringName(entry[0])
	shop.display_name = entry[1]
	shop.owner_name = entry[2]
	shop.greeting = entry[3]
	shop.buys_fish = entry[4]
	shop.has_orders = entry[5]
	shop.buy_prices = entry[6]
	for stock_row: Array in entry[7]:
		var stock := ShopEntry.new()
		stock.item_id = StringName(stock_row[0])
		stock.price = stock_row[1]
		stock.min_level = stock_row[2]
		shop.stock.append(stock)
	if entry[8]:
		for recipe_entry: Dictionary in RECIPES:
			shop.recipes.append(load("res://data/recipes/%s.tres" % recipe_entry["id"]))
	_save(shop, path)
