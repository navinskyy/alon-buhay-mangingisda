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
	# --- Isla ng Kawayan (Phase 4.1) ---
	{
		"id": "kitang", "fil": "Kitang", "en": "Spotted scat", "rarity": FishData.Rarity.COMMON,
		"desc": "A round, spotty fish that nibbles among mangrove roots. Its spines sting: handle with care.",
		"weight": Vector2(0.1, 0.9), "length": Vector2(10, 30), "price": 40,
		"baits": [&"bread", &"worm"], "habitats": [&"mangrove"], "hours": Vector2i(0, 24),
		"difficulty": 2, "behavior": FishData.Behavior.STEADY, "min_length": 12.0, "regions": [&"isla_ng_kawayan"],
	},
	{
		"id": "igat", "fil": "Igat", "en": "Mangrove eel", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A slippery eel that hunts the lagoon mud at night. It twists and dives when hooked.",
		"weight": Vector2(0.4, 3.0), "length": Vector2(40, 110), "price": 110,
		"baits": [&"worm", &"cutbait"], "habitats": [&"mangrove"], "hours": Vector2i(18, 6),
		"difficulty": 5, "behavior": FishData.Behavior.DIVING, "min_length": 40.0, "regions": [&"isla_ng_kawayan"],
	},
	{
		"id": "apahap", "fil": "Apahap", "en": "Barramundi", "rarity": FishData.Rarity.RARE,
		"desc": "The prize of the mangroves: a big-mouthed hunter waiting in the shade of the roots.",
		"weight": Vector2(1.5, 18.0), "length": Vector2(40, 120), "price": 320,
		"baits": [&"shrimp", &"cutbait"], "habitats": [&"mangrove"], "hours": Vector2i(16, 9),
		"difficulty": 7, "behavior": FishData.Behavior.DARTING, "min_length": 45.0,
		"weather": [&"cloudy", &"rain"], "regions": [&"isla_ng_kawayan"],
	},
	{
		"id": "bulan_bulan", "fil": "Bulan-bulan", "en": "Tarpon", "rarity": FishData.Rarity.RARE,
		"desc": "Silver as the moon it's named for. Famous for leaping clear of the water to throw the hook.",
		"weight": Vector2(1.0, 12.0), "length": Vector2(40, 110), "price": 260,
		"baits": [&"shrimp", &"squid"], "habitats": [&"mangrove", &"coastal"], "hours": Vector2i(5, 19),
		"difficulty": 7, "behavior": FishData.Behavior.SPRINTER, "min_length": 40.0, "regions": [&"isla_ng_kawayan"],
	},
	# --- Pulo ng Parola (Phase 4.1) ---
	{
		"id": "dalagang_bukid", "fil": "Dalagang-bukid", "en": "Redbelly yellowtail fusilier",
		"rarity": FishData.Rarity.COMMON,
		"desc": "Schools of bright blue-and-yellow fusiliers swirl around the sea stacks like confetti.",
		"weight": Vector2(0.1, 0.6), "length": Vector2(12, 30), "price": 50,
		"baits": [&"shrimp", &"bread"], "habitats": [&"coastal", &"reef", &"deep_sea"], "hours": Vector2i(5, 19),
		"difficulty": 2, "behavior": FishData.Behavior.DARTING, "min_length": 15.0, "regions": [&"pulo_ng_parola"],
	},
	{
		"id": "tanigue", "fil": "Tanigue", "en": "Spanish mackerel", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A fast, toothy hunter of the open sea. Kinilaw na tanigue is a feast-day treat.",
		"weight": Vector2(2.0, 25.0), "length": Vector2(50, 150), "price": 220,
		"baits": [&"cutbait", &"squid"], "habitats": [&"deep_sea"], "hours": Vector2i(5, 19),
		"difficulty": 6, "behavior": FishData.Behavior.SPRINTER, "min_length": 50.0, "regions": [&"pulo_ng_parola"],
	},
	{
		"id": "lamadang", "fil": "Lamadang", "en": "Mahi-mahi", "rarity": FishData.Rarity.RARE,
		"desc": "Gold and green, flashing blue when it leaps. It follows floating logs across the ocean.",
		"weight": Vector2(2.0, 20.0), "length": Vector2(50, 140), "price": 300,
		"baits": [&"squid", &"cutbait"], "habitats": [&"deep_sea"], "hours": Vector2i(6, 18),
		"difficulty": 7, "behavior": FishData.Behavior.DARTING, "min_length": 50.0, "regions": [&"pulo_ng_parola"],
	},
	{
		"id": "malasugi", "fil": "Malasugi", "en": "Blue marlin", "rarity": FishData.Rarity.LEGENDARY,
		"desc": "The legend of the deep: a giant with a spear for a nose. Few have seen one. Fewer have landed one.",
		"weight": Vector2(30.0, 150.0), "length": Vector2(150, 350), "price": 1200,
		"baits": [&"squid", &"cutbait"], "habitats": [&"deep_sea"], "hours": Vector2i(5, 19),
		"difficulty": 10, "behavior": FishData.Behavior.SPRINTER, "min_length": 0.0,
		"weather": [&"cloudy", &"storm"], "regions": [&"pulo_ng_parola"],
	},
	# --- Bahura ng Liwanag (the story's end) ---
	{
		"id": "danggit", "fil": "Danggit", "en": "Rabbitfish", "rarity": FishData.Rarity.COMMON,
		"desc": "A little reef grazer, famous split and sun-dried for breakfast with garlic rice.",
		"weight": Vector2(0.1, 0.8), "length": Vector2(12, 30), "price": 45,
		"baits": [&"bread", &"worm"], "habitats": [&"reef"], "hours": Vector2i(0, 24),
		"difficulty": 2, "behavior": FishData.Behavior.DARTING, "min_length": 14.0,
		"regions": [&"bahura_ng_liwanag"],
	},
	{
		"id": "mameng", "fil": "Mameng", "en": "Humphead wrasse", "rarity": FishData.Rarity.RARE,
		"desc": "A gentle giant with a bulging forehead and big, curious eyes. Endangered: always release it.",
		"weight": Vector2(5.0, 60.0), "length": Vector2(60, 180), "price": 0,
		"baits": [&"shrimp", &"squid"], "habitats": [&"reef"], "hours": Vector2i(6, 18),
		"difficulty": 7, "behavior": FishData.Behavior.STEADY, "min_length": 0.0, "protected": true,
		"regions": [&"bahura_ng_liwanag"],
	},
	{
		"id": "haring_liwanag", "fil": "Haring Liwanag", "en": "King of Light (mythical)",
		"rarity": FishData.Rarity.LEGENDARY,
		"desc": "The golden fish of the old stories, said to light the reef at night. "
			+ "Those who catch it must let it go.",
		"weight": Vector2(8.0, 20.0), "length": Vector2(70, 120), "price": 0,
		"baits": [&"shrimp", &"squid"], "habitats": [&"reef"], "hours": Vector2i(20, 4),
		"difficulty": 9, "behavior": FishData.Behavior.DARTING, "min_length": 0.0, "protected": true,
		"regions": [&"bahura_ng_liwanag"],
	},
	# --- Lawa ng Ulap (the misty crater lake) ---
	{
		"id": "ayungin", "fil": "Ayungin", "en": "Silver perch", "rarity": FishData.Rarity.COMMON,
		"desc": "A small striped perch of the highland lakes. Lolo Ambo says it's the sweetest fish there is.",
		"weight": Vector2(0.05, 0.3), "length": Vector2(8, 20), "price": 35,
		"baits": [&"worm", &"bread"], "habitats": [&"freshwater"], "hours": Vector2i(0, 24),
		"difficulty": 1, "behavior": FishData.Behavior.DARTING, "min_length": 10.0, "regions": [&"lawa_ng_ulap"],
	},
	{
		"id": "biya", "fil": "Biya", "en": "Goby", "rarity": FishData.Rarity.COMMON,
		"desc": "A little goby that sits on the stones of the lake bed and gulps whatever drifts by.",
		"weight": Vector2(0.03, 0.2), "length": Vector2(6, 16), "price": 25,
		"baits": [&"worm"], "habitats": [&"freshwater"], "hours": Vector2i(0, 24),
		"difficulty": 1, "behavior": FishData.Behavior.STEADY, "min_length": 8.0, "regions": [&"lawa_ng_ulap"],
	},
	{
		"id": "kanduli", "fil": "Kanduli", "en": "Lake catfish", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A whiskered catfish that prowls the muddy bottom after dark. Mind the spines!",
		"weight": Vector2(0.5, 4.0), "length": Vector2(30, 70), "price": 90,
		"baits": [&"worm", &"cut"], "habitats": [&"freshwater"], "hours": Vector2i(18, 6),
		"difficulty": 4, "behavior": FishData.Behavior.DIVING, "min_length": 30.0, "regions": [&"lawa_ng_ulap"],
	},
	{
		"id": "tawilis", "fil": "Tawilis", "en": "Freshwater sardine", "rarity": FishData.Rarity.RARE,
		"desc": "The only sardine in the world that lives in fresh water. Schools rise to the surface in the morning mist.",
		"weight": Vector2(0.02, 0.08), "length": Vector2(8, 15), "price": 160,
		"baits": [&"bread", &"shrimp"], "habitats": [&"freshwater"], "hours": Vector2i(4, 10),
		"difficulty": 3, "behavior": FishData.Behavior.SPRINTER, "min_length": 0.0, "regions": [&"lawa_ng_ulap"],
		"weather": [&"clear", &"cloudy"],
	},
	{
		"id": "haring_dalag", "fil": "Haring Dalag", "en": "King of the Mudfish (legendary)",
		"rarity": FishData.Rarity.LEGENDARY,
		"desc": "A giant golden-scaled snakehead that hunts in the dawn mist. Lolo Ambo has chased it for fifty years.",
		"weight": Vector2(6.0, 14.0), "length": Vector2(90, 130), "price": 2500,
		"baits": [&"cut", &"worm"], "habitats": [&"freshwater"], "hours": Vector2i(4, 8),
		"difficulty": 9, "behavior": FishData.Behavior.DIVING, "min_length": 0.0, "regions": [&"lawa_ng_ulap"],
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
		"desc": "An old bamboo rod from Lolo's house. Light and honest, but it struggles with big fish."},
	{"id": "rod_yantok", "name": "Pamingwit na Yantok (Rattan Rod)", "tier": 2, "cast": 68.0,
		"zone": 0.31, "power": 1.05, "max_weight": 12.0, "price": 300,
		"desc": "Bamboo wrapped tight in rattan by Mang Tomas. Casts farther and bends without breaking."},
	{"id": "rod_fiberglass", "name": "Fiberglass Rod", "tier": 3, "cast": 80.0,
		"zone": 0.33, "power": 1.12, "max_weight": 20.0, "price": 900,
		"desc": "A factory rod from Port San Isidro, light and springy. Big fish are no longer a gamble."},
	{"id": "rod_lolo", "name": "Bingwit ni Lolo (Lolo's Rod)", "tier": 4, "cast": 88.0,
		"zone": 0.34, "power": 1.18, "max_weight": 40.0, "price": 0, "legendary": 3.0, "legendary_power": 0.3,
		"desc": "Your lolo's own rod: narra wood, carabao-horn fittings, his initials burned into the grip. "
			+ "Legends seem to find it. Legendary fish bite 3x as often, and you fight them harder."},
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
	# Fiesta tournament trophies (they'll stand in your house).
	{"id": "tropeo_ginto", "name": "Gold Trophy (Paligsahan)", "price": 0, "cat": ItemData.Category.MISC,
		"desc": "First place in the fiesta fishing tournament! Kapitana Elena polished it herself."},
	{"id": "tropeo_pilak", "name": "Silver Trophy (Paligsahan)", "price": 0, "cat": ItemData.Category.MISC,
		"desc": "Second place in the fiesta fishing tournament. So close!"},
	{"id": "tropeo_tanso", "name": "Bronze Trophy (Paligsahan)", "price": 0, "cat": ItemData.Category.MISC,
		"desc": "Third place in the fiesta fishing tournament. A start!"},
	# Ingredients for the kalan (Ate Liza's store).
	{"id": "bigas", "name": "Bigas (Rice)", "price": 10, "cat": ItemData.Category.FOOD,
		"desc": "A little sack of rice. With garlic and a hot pan, it becomes sinangag."},
	{"id": "kamatis", "name": "Kamatis (Tomato)", "price": 6, "cat": ItemData.Category.FOOD,
		"desc": "Ripe and red. Every good sinigang starts with a few."},
	{"id": "sampalok", "name": "Sampalok (Tamarind)", "price": 8, "cat": ItemData.Category.FOOD,
		"desc": "Sour tamarind pods: the soul of sinigang."},
	{"id": "suka", "name": "Suka (Vinegar)", "price": 12, "cat": ItemData.Category.FOOD,
		"desc": "Sharp coconut vinegar for paksiw and kinilaw."},
	{"id": "gata", "name": "Gata (Coconut milk)", "price": 15, "cat": ItemData.Category.FOOD,
		"desc": "Freshly squeezed coconut milk, rich and sweet."},
	{"id": "kalamansi", "name": "Kalamansi", "price": 5, "cat": ItemData.Category.FOOD,
		"desc": "Tiny, fragrant limes. A squeeze makes anything better."},
]

## Cooked at the kalan beside your house; eaten for a buff (one meal at a time).
const DISHES: Array[Dictionary] = [
	{"id": "inihaw_na_isda", "name": "Inihaw na Isda (Grilled fish)", "price": 20, "fish": 1,
		"ingredients": {&"kalamansi": 1}, "buff": DishData.Buff.HOOK, "strength": 0.15, "hours": 4.0,
		"desc": "Fish grilled whole over coconut husks, with a squeeze of kalamansi. Sharpens the reflexes."},
	{"id": "sinangag", "name": "Sinangag (Garlic fried rice)", "price": 25, "fish": 0,
		"ingredients": {&"bigas": 2}, "buff": DishData.Buff.SPEED, "strength": 0.2, "hours": 8.0,
		"desc": "Yesterday's rice fried with lots of garlic. Breakfast of every fisherman. Puts a spring in your step."},
	{"id": "kinilaw", "name": "Kinilaw (Fish ceviche)", "price": 35, "fish": 1,
		"ingredients": {&"suka": 1, &"kalamansi": 1}, "buff": DishData.Buff.ZONE, "strength": 0.04, "hours": 6.0,
		"desc": "Raw fish 'cooked' in vinegar and kalamansi. Cool and clean. Steadies the hands."},
	{"id": "paksiw_na_isda", "name": "Paksiw na Isda (Fish in vinegar)", "price": 45, "fish": 2,
		"ingredients": {&"suka": 1}, "buff": DishData.Buff.LUCK, "strength": 0.5, "hours": 6.0,
		"desc": "Fish simmered in vinegar with garlic and ginger, like Lolo made it. They say it brings luck."},
	{"id": "sinigang_na_isda", "name": "Sinigang na Isda (Sour fish soup)", "price": 50, "fish": 2,
		"ingredients": {&"kamatis": 1, &"sampalok": 1}, "buff": DishData.Buff.REEL, "strength": 0.2,
		"hours": 6.0, "desc": "Sour tamarind soup with fish and tomatoes. Warms the belly, strengthens the arms."},
	{"id": "ginataang_isda", "name": "Ginataang Isda (Fish in coconut milk)", "price": 55, "fish": 2,
		"ingredients": {&"gata": 1}, "buff": DishData.Buff.PATIENCE, "strength": 0.25, "hours": 6.0,
		"desc": "Fish gently cooked in coconut milk. Rich and calming: you won't rush a fighting fish."},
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
	{"id": "boat_lantsa", "name": "Lantsa (Motor boat)", "slot": BoatPartData.Slot.VESSEL, "price": 6000,
		"tier": 1, "speed": 2.3, "storage": 6, "storm": true, "tank": 35.0,
		"desc": "A long motor banca with a striped awning and a proper inboard engine. Junjun trades in Lolo's "
			+ "bangka... no, he'd never. He builds it around her."},
	{"id": "boat_basnig", "name": "Basnig (Deep-sea boat)", "slot": BoatPartData.Slot.VESSEL, "price": 15000,
		"tier": 2, "speed": 2.8, "storage": 14, "storm": true, "tank": 60.0, "fresh": 0.4,
		"desc": "A deep-sea fishing boat with a wheelhouse, a mast lamp and an ice hold. The open sea is yours."},
	{"id": "boat_fuel", "name": "Gasolina (1 L)", "slot": BoatPartData.Slot.FUEL, "price": 15,
		"fuel": 1.0, "desc": "Fuel for the outboard motor, poured straight into the tank."},
]

## Places to discover, per region. [id, region, title, lines, hint, reputation]
const DISCOVERIES: Array[Array] = [
	["baybay_balete", "barangay_baybay", "Lolo Andres's Balete", [
		"An ancient balete tree, its roots hanging like curtains.",
		"Children say a diwata lives inside. Your lolo carved his initials here when he was your age: A.D. + L."],
		"A very old tree north of the plaza.", 2],
	["baybay_tide_pools", "barangay_baybay", "The Tide Pools", [
		"Pools of warm seawater trapped between the rocks.",
		"A starfish, a sea urchin and tiny darting fry. Mang Isko learned to fish right here."],
		"Rocks on the east end of the beach.", 2],
	["baybay_islet_wreck", "barangay_baybay", "Wreck on the Islet", [
		"The bleached ribs of an old bangka, half buried in the sand.",
		"Her name is still on the bow: 'Bituin'. She ran aground in the great storm of '98."],
		"Something on the little islet south-east of the dock.", 3],
	["verde_balete", "isla_verde", "The Heart of the Island", [
		"A balete so old that Lola Mercing says the island grew around it.",
		"Offerings of flowers and rice cakes rest between its roots."],
		"The middle of Isla Verde, past the hamlet.", 3],
	["verde_spring", "isla_verde", "The Bukal", [
		"Cold, clear water bubbling up from deep under the island.",
		"It never runs dry, not even in summer. Dalag hide in the reeds at night."],
		"Fresh water on a salty island?", 2],
	["verde_giant_clam", "isla_verde", "The Taklobo Garden", [
		"Through the clear water: giant clams, wider than your arms can reach!",
		"Their mantles glow blue and green. They're protected; the islanders guard them."],
		"Something big and blue on the east reef. Best seen from a boat.", 3],
	["kawayan_fireflies", "isla_ng_kawayan", "The Alitaptap Tree", [
		"Hundreds of fireflies live in this old tree, blinking together after dark.",
		"Ka Berto says the island's ancestors read the seasons by them."],
		"An old tree west of the clearing. Come back after sunset.", 3],
	["kawayan_nursery", "isla_ng_kawayan", "The Bakawan Nursery", [
		"Rows of mangrove seedlings in bamboo pots, each tagged with a child's name.",
		"Every family on the island plants one a year. Someday they'll shelter the fish."],
		"Something growing in neat rows, east of the clearing.", 2],
	["kawayan_singing_grove", "isla_ng_kawayan", "The Singing Grove", [
		"When the wind blows through this bamboo, it creaks and hums like a song.",
		"Old fishermen say it sings louder before a storm."],
		"Listen for the bamboo west along the path.", 2],
	["kawayan_herons", "isla_ng_kawayan", "The Heron Shallows", [
		"A colony of white egrets wading through the lagoon, spearing tiny fish.",
		"Where the herons hunt, the bigger fish aren't far behind."],
		"White birds in the lagoon. Best reached by boat.", 3],
	["parola_lighthouse", "pulo_ng_parola", "Parola ng Liwanag", [
		"The old lighthouse, built in 1892. Its lamp could once be seen from three islands away.",
		"The brass door plaque reads: 'Para sa mga mangingisdang umuuwi.' For the fishers coming home."],
		"The tower on the hill. You can't miss it.", 3],
	["parola_shipwreck", "pulo_ng_parola", "The San Rafael", [
		"A sailing ship from another century, lying on her side in the shallows.",
		"Tatay Ramon says the light was built because of her. Fish shelter in her broken hull now."],
		"A dark shape in the water off the west shore. Best seen from a boat.", 4],
	["parola_sea_cave", "pulo_ng_parola", "Yungib ng Alon", [
		"A cave the waves have carved into the cliff. The sea booms inside it like a drum.",
		"Swallows nest in the ceiling. On calm days you can hear water dripping deep inside."],
		"The south cliffs. Listen for the booming.", 3],
	["parola_dolphins", "pulo_ng_parola", "Dolphin Point", [
		"A pod of dolphins playing in the deep water, leaping and spinning in the sun.",
		"The old fishers say they bring luck to anyone who sees them."],
		"Far out in the deep water south-east of the island.", 4],
	["bahura_lolo_marker", "bahura_ng_liwanag", "Marka ni Lolo (Lolo's Marker)", [
		"A cairn of beach stones with an old paddle standing in it. Carved on the blade: your lolo's name.",
		"Under it, a line in his hand: 'Dito ko siya pinakawalan.' Here is where I let him go."],
		"A cairn on the sandbar west of the islet.", 5],
	["bahura_glowing_reef", "bahura_ng_liwanag", "Ang Kumikinang na Bahura (The Glowing Reef)", [
		"Under the water, the coral is speckled with tiny living lights.",
		"In the dark they wake up and the whole lagoon shines blue and green, like a sky full of stars."],
		"The lagoon south-west of the islet. Come after dark.", 4],
	["bahura_coral_garden", "bahura_ng_liwanag", "Hardin ng Korales (The Coral Garden)", [
		"A brain coral bigger than a bangka, older than any village in the islands.",
		"Apo Tala says it was already old when the first fishers sailed here."],
		"Something huge breaks the surface east of the islet.", 4],
	["ulap_dagat_ng_ulap", "lawa_ng_ulap", "Dagat ng Ulap (The Sea of Clouds)", [
		"From the ridge you look down on a white sea of clouds, the lake hidden somewhere beneath.",
		"For a moment it feels like you could step off and walk across it."],
		"The high ridge north-east of the lake, best at dawn.", 4],
	["ulap_lumang_bangka", "lawa_ng_ulap", "Ang Lumang Bangka (The Old Dugout)", [
		"A dugout canoe carved from a single trunk, green with moss, pulled up on the lakeshore.",
		"Lolo Ambo's father carved it. 'It caught more ayungin than any boat on the lake,' he says."],
		"On the east shore of the lake.", 3],
	["ulap_bukal", "lawa_ng_ulap", "Ang Bukal (The Spring)", [
		"Cold, clear water bubbles up between mossy stones and runs down to the lake.",
		"The whole lake starts here, one bubble at a time."],
		"A spring among the pines, south-west of the lake.", 3],
]

## The Phase 4 storyline. Objectives: [kind, target, count, text, region, min_weight].
const QUESTS: Array[Dictionary] = [
	{"id": "q_unang_huli", "order": 1, "title": "Unang Huli (First Catch)", "giver": "mang_isko",
		"summary": "Mang Isko wants to see you keep three fish.",
		"objectives": [[QuestObjective.Kind.CATCH, "", 3, "Catch and keep 3 fish"]],
		"offer": ["Your lolo would be proud to see you out here, anak.",
			"Catch three fish and keep them. Show me you remember what he taught you."],
		"waiting": ["Three fish, anak. Cast from the dock or the beach. Patience!"],
		"done": ["Hah! You've got his hands. Here, a little something to start you off."],
		"money": 50, "reputation": 2, "items": {&"bait_hipon": 5}},
	{"id": "q_palengke", "order": 2, "title": "Para sa Palengke (For the Market)", "giver": "aling_rosa",
		"requires": ["q_unang_huli"], "summary": "Aling Rosa needs a steady supplier for her stall.",
		"objectives": [[QuestObjective.Kind.SELL, "", 200, "Sell fish worth"]],
		"offer": ["You're Isko's apprentice, ha? Good. My stall needs a steady supplier.",
			"Sell ₱200 worth of fish and I'll know you're serious."],
		"done": ["Ay, that's a good haul! Here's a bonus. Don't tell the others."],
		"money": 80, "reputation": 3},
	{"id": "q_lumang_bangka", "order": 3, "title": "Ang Lumang Bangka (The Old Bangka)", "giver": "junjun",
		"requires": ["q_unang_huli"], "summary": "Junjun will build you a storage rack from twine and bamboo.",
		"objectives": [[QuestObjective.Kind.DELIVER, "lubid", 3, "Bring 3 abaca twine"],
			[QuestObjective.Kind.DELIVER, "kawayan", 2, "Bring 2 bamboo poles"]],
		"offer": ["Boss, your bangka's seats are falling apart.",
			"Bring me 3 abaca twine and 2 bamboo poles and I'll build you a storage rack. Free!"],
		"done": ["Perfect! Give me a minute... There! Four more slots for your catch."],
		"reputation": 3, "boat_parts": [&"boat_rack"]},
	{"id": "q_ulam", "order": 4, "title": "Ulam para sa Barangay (Food for the Barangay)",
		"giver": "kapitana_elena", "requires": ["q_unang_huli"],
		"summary": "The barangay feeding program needs two tilapia from the village pond.",
		"objectives": [[QuestObjective.Kind.DELIVER, "tilapia", 2, "Bring 2 tilapia from the sapa"]],
		"offer": ["The barangay feeding program is short this week.",
			"Could you bring two tilapia from the sapa? It's the village pond, west of the plaza."],
		"waiting": ["Two tilapia from the sapa, hijo. The children are counting on us."],
		"done": ["Salamat! The barangay won't forget this."],
		"money": 120, "reputation": 4},
	{"id": "q_kabilang_isla", "order": 5, "title": "Sa Kabilang Isla (To the Other Island)", "giver": "mang_isko",
		"requires": ["q_unang_huli"], "min_level": 1,
		"summary": "Sail to Isla Verde and pay your respects to Lola Mercing.",
		"objectives": [[QuestObjective.Kind.TALK, "lola_mercing", 1, "Talk to Lola Mercing on Isla Verde"]],
		"offer": ["You're making a name for yourself. Time to see more of the sea.",
			"Sail south-east past the red buoy to Isla Verde. Pay your respects to Lola Mercing for me."],
		"waiting": ["The red buoy, south-east of the dock. Lola Mercing is waiting."],
		"done": ["She's still as sharp as a hook, isn't she? Salamat for visiting her."],
		"money": 100, "reputation": 3},
	{"id": "q_bantay_dagat", "order": 6, "title": "Bantay-Dagat (Guardian of the Sea)", "giver": "lola_mercing",
		"requires": ["q_kabilang_isla"], "summary": "Lola Mercing asks you to let young and protected creatures go.",
		"objectives": [[QuestObjective.Kind.RELEASE, "", 3, "Release 3 young or protected fish"]],
		"offer": ["Isko sent you? Then listen well, apo.",
			"The sea gives to those who give back. Release three young or protected creatures, then tell me."],
		"waiting": ["Let the little ones grow, apo. Three of them."],
		"done": ["You have a good heart. Take this squid; the big ones love it."],
		"money": 150, "reputation": 6, "items": {&"bait_pusit": 8}},
	{"id": "q_apahap", "order": 8, "title": "Ang Apahap ng Bakawan (The Mangrove Barramundi)",
		"giver": "ka_berto",
		"summary": "Ka Berto wants proof the lagoon is healthy: a barramundi of 3 kg or more.",
		"objectives": [[QuestObjective.Kind.CATCH, "apahap", 1, "Catch an apahap of 3 kg or more",
			"isla_ng_kawayan", 3.0]],
		"offer": ["Ten years ago these mangroves were cut for charcoal. We replanted them, root by root.",
			"If an apahap over three kilos lives in my lagoon again, then we did it right. Catch me one?",
			"Try at dusk or in the rain, near the roots. Shrimp or cut bait."],
		"waiting": ["Dusk, rain, roots. The apahap waits in the shade."],
		"done": ["Look at her! The lagoon is alive again. Salamat, salamat!"],
		"money": 300, "reputation": 8, "items": {&"bait_hiwa": 8}},
	{"id": "q_parola_ilaw", "order": 9, "title": "Ilaw sa Dilim (Light in the Dark)", "giver": "tatay_ramon",
		"summary": "Tatay Ramon's lighthouse lamp is broken. Bring wire and twine to fix it.",
		"objectives": [[QuestObjective.Kind.DELIVER, "alambre", 3, "Bring 3 wire"],
			[QuestObjective.Kind.DELIVER, "lubid", 2, "Bring 2 abaca twine"]],
		"offer": ["The storm last month cracked the lamp's frame. Forty years and it's never been dark this long.",
			"Bring me three wire and two twine and we'll have her shining again by nightfall."],
		"waiting": ["Three wire, two twine. Mang Tomas in Baybay has both."],
		"done": ["There! Come back after sunset and look at her sweep the sea. Salamat, anak."],
		"money": 250, "reputation": 6},
	{"id": "q_malasugi", "order": 11, "title": "Alamat ng Malasugi (Legend of the Marlin)", "giver": "tatay_ramon",
		"requires": ["q_parola_ilaw"], "summary": "Land the legendary blue marlin of the Parola deep.",
		"objectives": [[QuestObjective.Kind.CATCH, "malasugi", 1, "Catch a malasugi", "pulo_ng_parola"]],
		"offer": ["Now that the light is back, I'll tell you a secret: a malasugi hunts these waters.",
			"I've hooked her twice in forty years. Both times she won. Will you try? Grey skies, deep water, squid."],
		"waiting": ["The malasugi feeds when clouds roll in. Your best rod, your strongest line."],
		"done": ["...You did it. You actually did it. The whole archipelago will hear this story!"],
		"money": 800, "reputation": 12, "items": {&"reel_metal": 1}},
	# --- The main story: Lolo's logbook and the Reef of Light ---
	# Each step is handed in to the next person, who carries the story straight on.
	{"id": "q_talaan", "order": 12, "title": "Ang Talaan ni Lolo (Lolo's Logbook)", "giver": "mang_isko",
		"turn_in": "lola_mercing", "requires": ["q_malasugi"],
		"summary": "Mang Isko gave you your lolo's old logbook. Lola Mercing knew him longest.",
		"objectives": [[QuestObjective.Kind.TALK, "lola_mercing", 1, "Show the logbook to Lola Mercing (Isla Verde)"]],
		"offer": ["The whole archipelago is talking about your malasugi, anak. Your lolo would be bursting.",
			"He left this with me before he passed. His talaan, his logbook. He said: 'When the child is ready.'",
			"The last pages talk about a reef that shines at night. Bahura ng Liwanag.",
			"I always thought it was a story. Lola Mercing knew him longest. Show it to her."],
		"waiting": ["Lola Mercing, on Isla Verde. She'll know what his last pages mean."],
		"done": ["Is that... Ay. His handwriting. I'd know it anywhere, apo.",
			"So he really did find it. He never told a soul, not even me."],
		"money": 200, "reputation": 4},
	{"id": "q_tatlong_ilaw", "order": 13, "title": "Ang Tatlong Ilaw (The Three Lights)", "giver": "lola_mercing",
		"turn_in": "tatay_ramon", "requires": ["q_talaan"],
		"summary": "Lolo's logbook says the way to the reef is marked by three lights.",
		"objectives": [[QuestObjective.Kind.DISCOVER, "kawayan_fireflies", 1, "See the fireflies of Kawayan"],
			[QuestObjective.Kind.DISCOVER, "parola_lighthouse", 1, "Visit the lighthouse of Parola"],
			[QuestObjective.Kind.DISCOVER, "parola_dolphins", 1, "Find the dolphins of Parola"]],
		"offer": ["Listen: 'The way to the Reef of Light is shown by three lights.",
			"The light that lives in a tree, the light that men made, and the light that leaps from the sea.'",
			"Fireflies, the lighthouse and the dolphins, I think. Find all three, apo.",
			"Then go to Tatay Ramon. He has watched that sea for forty years."],
		"waiting": ["The tree's light, the tower's light, the sea's light. Then Tatay Ramon, apo."],
		"done": ["Lola Mercing sent you? With HIS logbook? Let me see...",
			"'From the leaping light, sail toward the sunrise.' The dolphins play east of here...",
			"Some nights I see a glow out there, past them. I never dared sail to it."],
		"money": 250, "reputation": 5},
	{"id": "q_bahura", "order": 14, "title": "Bahura ng Liwanag (The Reef of Light)", "giver": "tatay_ramon",
		"turn_in": "apo_tala", "requires": ["q_tatlong_ilaw"],
		"summary": "Sail east from Pulo ng Parola's east buoy and find the Reef of Light.",
		"objectives": [[QuestObjective.Kind.TALK, "apo_tala", 1, "Find whoever lives at the Reef of Light",
			"bahura_ng_liwanag"]],
		"offer": ["Your lolo sailed out there once. He came back quiet and never told anyone what he saw.",
			"I'll mark the way on your chart: the east buoy, past the dolphins. Take fuel. It's far."],
		"waiting": ["The east buoy, past the dolphins. Whatever's out there, come back and tell me."],
		"done": ["...A visitor. And with that face. You have his eyes, child.",
			"I am Tala. I keep this reef. I've been waiting a long time for someone from his family."],
		"money": 300, "reputation": 6, "items": {&"boat_fuel": 2}},
	{"id": "q_haring_liwanag", "order": 15, "title": "Ang Haring Liwanag (The King of Light)",
		"giver": "apo_tala", "requires": ["q_bahura"],
		"summary": "Apo Tala asks you to do what your lolo did: catch the King of Light, then let it go.",
		"objectives": [[QuestObjective.Kind.RELEASE, "haring_liwanag", 1, "Catch and release the Haring Liwanag",
			"bahura_ng_liwanag"]],
		"offer": ["Forty years ago your lolo sat on that sandbar and cried like a baby.",
			"He'd fought the Haring Liwanag all night, the golden fish that lights this reef.",
			"When he finally landed it, he understood: if he took it, the reef would go dark. So he let it go.",
			"He made me promise to wait for whoever came after him. It swims in the glowing lagoon after dark.",
			"Catch it, child. Then give it back to the sea."],
		"waiting": ["After dark, in the glowing lagoon. Shrimp or squid. And when you have it... let it go."],
		"done": ["Look at the reef. Brighter than I've seen it in years. He'd be so proud of you."],
		"money": 1000, "reputation": 15},
	{"id": "q_pag_uwi", "order": 16, "title": "Pag-uwi (Homecoming)", "giver": "apo_tala",
		"turn_in": "mang_isko", "requires": ["q_haring_liwanag"],
		"summary": "Go home and tell Mang Isko what you found at the Reef of Light.",
		"objectives": [[QuestObjective.Kind.TALK, "mang_isko", 1, "Tell Mang Isko everything (Barangay Baybay)"]],
		"offer": ["Now go home. Tell Isko. Tell all of them. The sea is in good hands.",
			"And come back and visit an old woman sometimes, hm?"],
		"waiting": ["Go home, child. They'll want to hear it from you."],
		"done": ["Anak! You're back! Your face... you found it, didn't you?",
			"...Hah. Ha ha! He let it go. Of course he did. That stubborn, beautiful old man.",
			"And so did you. You're his grandchild through and through.",
			"The whole barangay should hear this. Tonight, we celebrate!"],
		"money": 500, "reputation": 10},
	{"id": "q_ayungin", "order": 17, "title": "Ang Ayungin ni Lolo Ambo", "giver": "lolo_ambo", "min_level": 4,
		"summary": "Lolo Ambo's hands are too stiff for the morning catch. He needs ayungin for his sinigang.",
		"objectives": [[QuestObjective.Kind.DELIVER, "ayungin", 5, "Bring 5 ayungin", "lawa_ng_ulap"]],
		"offer": ["Ah, a visitor from the sea! Welcome to Lawa ng Ulap. The mist brought you, eh?",
			"My hands are too stiff for the morning catch now. Five ayungin would make an old man very happy.",
			"Worms or bread, anywhere in the lake. They're quick little things."],
		"waiting": ["Five ayungin, anak. Worms or bread."],
		"done": ["Look at them, shining like coins! Sinigang na ayungin tonight.",
			"Come back at dawn sometime. In the mist, the tawilis rise... and something bigger, too."],
		"money": 400, "reputation": 6, "items": {&"bait_bulate": 10}},
	{"id": "q_bingwit", "order": 10, "title": "Ang Bingwit ni Lolo (Lolo's Rod)", "giver": "mang_isko",
		"turn_in": "mang_tomas", "requires": ["q_parola_ilaw"],
		"summary": "Lolo's own rod cracked long ago. Mang Tomas can mend it with narra and twine.",
		"objectives": [[QuestObjective.Kind.DELIVER, "matigas_na_kahoy", 3, "Bring 3 hardwood (narra)"],
			[QuestObjective.Kind.DELIVER, "lubid", 3, "Bring 3 twine"]],
		"offer": ["The lighthouse burns again... and you're going after the deep ones now. Then you need this.",
			"Your lolo's rod. His real one, not that bamboo stick. Narra, with carabao-horn fittings.",
			"It cracked in the storm the year before he passed, and I never had the heart to fix it.",
			"Take it to Mang Tomas with good narra and twine. Your lolo always said it could smell a legend."],
		"waiting": ["Narra and twine, then Mang Tomas. He'll know what to do with it."],
		"done": ["Isko kept this all these years? ...Hah. I remember your lolo swinging it at the fiesta.",
			"There: new narra for the crack, a fresh wrap, the old horn polished. She's ready again.",
			"Take care of her. Every legend in these waters knows that rod."],
		"money": 0, "reputation": 5, "items": {&"rod_lolo": 1}},
	{"id": "q_talakitok", "order": 7, "title": "Ang Talakitok (The Giant Trevally)", "giver": "dodong",
		"requires": ["q_kabilang_isla"], "summary": "Dodong dares you to land a talakitok over 8 kg.",
		"objectives": [[QuestObjective.Kind.CATCH, "talakitok", 1, "Catch a talakitok of 8 kg or more",
			"isla_verde", 8.0]],
		"offer": ["You fish? Then here's a real challenge, pare.",
			"Land a talakitok over 8 kilos. He feeds at the reef edge when the sky is grey. Use cut bait!"],
		"waiting": ["Grey sky, cut bait, strong line. Good luck, pare!"],
		"done": ["WOW! Look at that monster! You're a real mangingisda now."],
		"money": 500, "reputation": 10, "items": {&"hook_steel": 1}},
]

## [id, name, owner, greeting, buys_fish, has_orders, buy_prices, stock [[item, price, level]], recipes]
const SHOPS: Array[Array] = [
	["palengke", "Aling Rosa's Fish Stall", "Aling Rosa",
		"Let's see what you've brought me. Fresh fish, fair price!", true, true, {}, [], false],
	["sari_sari", "Liza's Sari-Sari Store", "Ate Liza",
		"Welcome! Bait, twine, a little bit of everything.", false, false, {&"kabibe": 8},
		[["bait_tinapay", 0, 0], ["bait_bulate", 0, 0], ["bait_hipon", 0, 0], ["bait_pusit", 0, 1],
		["lubid", 0, 0], ["bigas", 0, 0], ["kamatis", 0, 0], ["sampalok", 0, 0], ["suka", 0, 0], ["gata", 0, 0],
		["kalamansi", 0, 0]], false],
	["workshop", "Mang Tomas's Workshop", "Mang Tomas",
		"Bring me materials and I'll make you something that lasts.", false, false, {},
		[["kawayan", 0, 0], ["yantok", 0, 0], ["lubid", 0, 0], ["alambre", 0, 0], ["matigas_na_kahoy", 0, 0],
		["line_nylon", 0, 2], ["hook_steel", 0, 2], ["reel_metal", 0, 3], ["rod_fiberglass", 0, 3]], true],
	["bamboo_stall", "Ka Berto's Bamboo Stall", "Ka Berto",
		"Bamboo, rattan and twine, all from this island. Fair prices!", false, false, {&"kabibe": 10},
		[["kawayan", 8, 0], ["yantok", 11, 0], ["lubid", 6, 0], ["bait_bulate", 0, 0], ["bait_hipon", 0, 0]], false],
	["parola_store", "Keeper's Supplies", "Tatay Ramon",
		"Out here, fuel and bait are worth their weight in gold. But I'm fair.", false, false, {},
		[["boat_fuel", 25, 0], ["bait_pusit", 12, 0], ["bait_hiwa", 10, 0], ["alambre", 0, 0]], false],
	["boat_shop", "Junjun's Boat Shed", "Junjun",
		"Kuya! Your lolo's bangka is a good boat. Let's make her better.", false, false, {},
		[["boat_fuel", 0, 0], ["boat_rack", 0, 0], ["boat_icebox", 0, 1], ["boat_motor", 0, 2],
		["boat_outrigger", 0, 3], ["boat_lantsa", 0, 5], ["boat_basnig", 0, 7]], false],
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
	for entry: Dictionary in DISHES:
		_make_dish(entry)
	for entry: Dictionary in QUESTS:
		_make_quest(entry)
	for i: int in DISCOVERIES.size():
		_make_discovery(DISCOVERIES[i], i)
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
	rod.legendary_multiplier = entry.get("legendary", 1.0)
	rod.legendary_power = entry.get("legendary_power", 0.0)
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


func _make_dish(entry: Dictionary) -> void:
	var path: String = "res://data/dishes/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var dish := DishData.new()
	dish.id = StringName(entry["id"])
	dish.display_name = entry["name"]
	dish.description = entry["desc"]
	dish.category = ItemData.Category.FOOD
	dish.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	dish.max_stack = 10
	dish.base_price = entry["price"]
	dish.ingredients = entry["ingredients"]
	dish.fish_needed = entry["fish"]
	dish.buff = entry["buff"]
	dish.strength = entry["strength"]
	dish.hours = entry["hours"]
	_save(dish, path)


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
	part.vessel_tier = entry.get("tier", 0)
	part.tank_liters = entry.get("tank", 0.0)
	_save(part, path)


func _make_discovery(entry: Array, order: int) -> void:
	var path: String = "res://data/discoveries/%s.tres" % entry[0]
	if not _should_write(path):
		return
	var discovery := DiscoveryData.new()
	discovery.id = StringName(entry[0])
	discovery.order = order
	discovery.region = StringName(entry[1])
	discovery.title = entry[2]
	discovery.lines = PackedStringArray(entry[3])
	discovery.hint = entry[4]
	discovery.reputation = entry[5]
	_save(discovery, path)


func _make_quest(entry: Dictionary) -> void:
	var path: String = "res://data/quests/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var quest := QuestData.new()
	quest.id = StringName(entry["id"])
	quest.order = entry["order"]
	quest.title = entry["title"]
	quest.giver = StringName(entry["giver"])
	quest.turn_in = StringName(entry.get("turn_in", ""))
	quest.summary = entry["summary"]
	for raw: String in entry.get("requires", []):
		quest.requires.append(StringName(raw))
	quest.min_level = entry.get("min_level", 0)
	for row: Array in entry.get("objectives", []):
		var objective := QuestObjective.new()
		objective.kind = row[0]
		objective.target = StringName(row[1])
		objective.count = row[2]
		objective.text = row[3]
		objective.region = StringName(row[4]) if row.size() > 4 else &""
		objective.min_weight = row[5] if row.size() > 5 else 0.0
		quest.objectives.append(objective)
	quest.offer_lines = PackedStringArray(entry["offer"])
	quest.waiting_lines = PackedStringArray(entry.get("waiting", []))
	quest.done_lines = PackedStringArray(entry["done"])
	quest.reward_money = entry.get("money", 0)
	quest.reward_reputation = entry.get("reputation", 0)
	quest.reward_items = entry.get("items", {})
	for part_id: StringName in entry.get("boat_parts", []):
		quest.reward_boat_parts.append(part_id)
	_save(quest, path)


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
