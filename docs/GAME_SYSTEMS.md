# Game Systems

How each system is meant to work, which other systems it depends on, and when it is built. Systems are independent: each owns its state and talks to others through signals or command methods (see TECHNICAL_ARCHITECTURE.md §6–7).

---

## Player — Phase 1 ✅
- `CharacterBody2D` with 4-direction movement and optional 8-direction input normalization.
- Collision on the `player` layer against `world` and `water`.
- `Camera2D` follows the player with limits set per region and no sub-pixel smoothing.
- **Interaction:** an `InteractionArea` finds the nearest `Interactable` in front of the player. `interact` triggers it. Mobile uses a context-sensitive button whose label changes ("Talk", "Board", "Fish").
- **Animation:** idle, walk, cast, reel and carry, for 4 directions.
- **Boarding:** at a dock `Interactable`, the player node is reparented to the boat and control passes to the boat controller.

## Boats — Phase 1 (basic ✅), Phase 4 (upgrades ✅ for the bangka)
**Junjun's Boat Shed (Phase 4).** Parts are installed on your bangka straight away (`BoatPartData`, `BoatManager`):

| Part | Effect | Price | Level |
|---|---|---|---|
| Gasolina (1 L) | Fuel for the motor; 20 L tank | ₱15 | 0 |
| Storage Rack | +4 boat storage slots (6 → 10) | ₱350 | 0 |
| Icebox | Fish aboard lose freshness half as fast | ₱450 | 1 |
| Outboard Motor | ×1.9 top speed while it has fuel (~0.05 L/s), comes with 5 L | ₱1,500 | 2 |
| Reinforced Outrigger | Storms no longer shove the boat around | ₱800 | 3 |

- With the motor the bangka shows an engine at the stern, a foam wake and a putt-putt sound; when the tank runs dry you're back to rowing.
- In a storm, a boat without the reinforced outrigger gets pushed by random gusts.

Planned boat tiers (later):

| Boat | Speed | Storage | Fuel | Notes |
|---|---|---|---|---|
| Wooden bangka | Slow (paddle) | 6 slots | None | Starting boat |
| Motorized bangka | Medium | 12 | Small tank | Reaches mangroves and the lake |
| Fishing vessel | Medium-fast | 24 | Medium | Handles rough weather |
| Deep-sea boat | Fast | 40 | Large | Reaches the deep ocean |
- Docking only at dock points. The boat persists where it was left.
- Not built yet: boat durability and repairs (open question in the GDD).

## Fishing — Phase 2 ✅
Code: `scripts/fishing/`. The flow is run by `FishingController` (a node in the Game scene). The rules live in pure classes that are unit tested.

1. **Cast:** face water (on foot) or point the bangka, then hold **cast** (Space / left click / the touch Fish button). A meter swings 0→1→0; release to cast up to the rod's `cast_distance`. The bobber lands on the farthest water along the line. Casting onto land is refused.
2. **Spot:** `Region.get_fishing_spot()` maps the water tile to a habitat (shallows → coastal, deep → deep_sea, pond → freshwater). `FishingZone` areas override it (the islet reef).
3. **Wait:** `FishSpawner.build_table()` keeps species that live in that habitat and are active at this hour, then weights them by rarity (100/35/8/2/0.5), bait (preferred ×2.5, other ×0.6) and weather (×0.3 off-preference). One fish is picked. Bite delay is 2.5–9 s divided by the bait's attraction. Pressing cast again reels in early **without** losing bait.
   At sea there is an 8% chance the "bite" is **debris** instead: twine, bamboo, wire or a shell. Hooking it lands the item straight into the bag with no minigame. This is a free trickle of crafting materials.
4. **Bite:** the bobber dips, a "!" appears, and one bait is used. The player has 0.7–1.3 s (harder fish = shorter) to press cast and hook it.
5. **Reel** (`ReelingSimulation`): holding cast lifts the green catch zone, and letting go lets it sink. The catch meter fills while the fish is inside the zone and drains outside. Fish movement depends on difficulty and style (steady, darting, diving, sprinter). Your equipment (`FishingStats`, see Equipment below) sets zone size, reel power and line strength, and fish heavier than your `max_weight_kg` shrink the zone.
6. **Result:** `FishGenerator` rolls weight and length (skewed toward smaller fish). Quality (Ordinary, Fine, Excellent, Perfect) mixes size and how cleanly it was reeled. A flawless reel can give Perfect. The catch card offers **Keep** or **Release**.

**Balance** (simulated players; see `tools/balance/`): common fish take about 3–5 s, reef fish about 5–8 s.

| Big fish, win rate (casual / skilled player) | Tambakol | Kugtong |
|---|---|---|
| Bamboo rod | 0% / 19% | 0% / 23% |
| Rattan rod + abaca line + wooden reel | 2% / 71% | 18% / 72% |
| Fiberglass rod + nylon line + metal reel | 87% / 100% | 82% / 96% |

## Fish — Phase 2 ✅
- `FishData` resource per species in `data/fish/` (see GDD §6).
- A caught fish is a `FishInstance`: species id, weight, length, quality, freshness, catch time and place.
- Estimated value = base price × (weight ÷ average weight)^0.7 × quality multiplier (1, 1.25, 1.5, 2) × freshness factor (30–100%). Protected fish are worth ₱0.

## Inventory — Phase 2 ✅
- `Inventory` (pure class): fixed slots, items stack up to `max_stack`, fish never stack, all-or-nothing removal, slot transfers, JSON round-trip.
- `InventoryManager`: a 16-slot bag, per-boat storage (wooden bangka: 6 slots), equipped rod and bait.
- **Fish caught from the boat go to boat storage first**, then the bag.
- **Freshness** drops from 100% to 0% over 36 in-game hours (about 27 real minutes). An ice box upgrade will slow it later.
- **Starting kit:** bamboo rod, 10 tinapay (bread), 10 bulate (worms), 3 hipon (shrimp). When bait runs out, the next bait in the bag is equipped automatically.
- **Safety net:** if you have no bait at all, Mang Isko gives you 5 worms. It's still there in Phase 3, in case you're broke.
- **Inventory screen** (I / the touch bag button): bag grid, boat storage when aboard or next to the moored bangka, item details, move between bag and boat, change bait. It pauses the game.

## Economy — Phase 3 ✅
Code: `scripts/economy/` (pure rules) and `EconomyManager` (state and commands). You start with ₱100.

- **Sell price** = the fish's value (base × size × quality × freshness, see Fish) × the species' **demand**, rounded to whole pesos.
- **Market demand** (`Market`): each species starts at 100%. Every sale drops it 5% (to a floor of 50%), and it recovers 15 points each morning up to 115%. Each day one **fish of the day** gets +30%. This rewards variety over farming one fish.
- **Orders** (`OrderBoard`): Aling Rosa posts 2 orders every morning (at most 3 open), such as "2 × Bangus (0.8 kg+)". They last 2 days and pay 1.5–2× the base price (×1.25 more when a minimum weight is asked) plus 2–10 reputation. Protected species are never ordered. Delivering uses the lightest fish that qualify.
- **Where fish come from:** selling and orders use the bag *and* the storage of any bangka you aren't rowing, so you can sell straight from the boat after docking.
- **Transactions** are logged (the last 50), with lifetime sales. Every ₱250 sold earns +1 reputation.
- Every command (`sell_fish`, `sell_all_fish`, `sell_item`, `buy`, `craft`, `deliver_order`) returns `{ok, reason, ...}` and changes nothing when it fails.

### Shops
Talking to a shopkeeper opens their shop (`ShopMenu`, which pauses the game). Tabs appear according to the shop's `ShopData`.

| Shop | Owner | Tabs | Sells |
|---|---|---|---|
| Fish stall (palengke) | Aling Rosa | Sell, Orders | — (buys all fish) |
| Sari-sari store | Ate Liza | Sell (shells, ₱8), Buy | Tinapay, Bulate, Hipon, Pusit (Lv 1), abaca twine |
| Workshop | Mang Tomas | Buy, Craft | Materials; Nylon line and Steel hook (Lv 2); Metal reel and Fiberglass rod (Lv 3) |

Items above your reputation level are listed in grey with their required level. Junjun's boat parts and fuel come with boat upgrades in Phase 4.

## Crafting — Phase 3 ✅
- `RecipeData` Resource: material inputs, optional fish inputs, output and quantity, a workshop fee and a required reputation level. Mang Tomas does the crafting.
- `Crafting` checks everything first and changes nothing if something is missing. If the output doesn't fit in the bag, it is undone.

| Recipe | Needs | Fee | Level |
|---|---|---|---|
| Rattan rod | 2 bamboo, 2 rattan, 2 abaca twine | ₱60 | 1 |
| Abaca line | 3 abaca twine | ₱20 | 0 |
| Wire hook | 1 wire | ₱10 | 0 |
| Wooden reel | 2 hardwood, 1 wire | ₱40 | 1 |
| Cut bait ×4 | 1 galunggong | — | 0 |

- Materials come from the workshop, the sari-sari store, and debris you hook at sea.

## Equipment — Phase 3 ✅
- Four slots: **rod**, **line**, **hook**, **reel**. Equip from the inventory screen (the gear row and the Equip/Unequip button). The old item goes back to the bag.
- `FishingStats.from_gear(rod, gear)` combines them. Lines add weight capacity and lower the catch-meter drain (tension). Hooks widen the hook window, and the steel hook makes rare fish 25% more likely. Reels add reel power.

| Rod | Cast | Catch zone | Reel power | Max weight | Price |
|---|---|---|---|---|---|
| Bamboo | 56 | 30% | 1.00 | 8 kg | starting rod |
| Rattan | 68 | 31% | 1.05 | 12 kg | crafted, or ₱300 value |
| Fiberglass | 80 | 33% | 1.12 | 20 kg | ₱900, Lv 3 |

| Gear | Effect | Source |
|---|---|---|
| Abaca line | +3 kg, −4% drain | crafted |
| Nylon line | +8 kg, −8% drain | ₱250, Lv 2 |
| Wire hook | +0.2 s hook window | crafted |
| Steel hook | +0.35 s hook window, rare fish ×1.25 | ₱180, Lv 2 |
| Wooden reel | +0.08 reel power | crafted |
| Metal reel | +0.15 reel power, +2 kg | ₱400, Lv 3 |

## World — Phase 1 (base), Phase 2 (clock), Phase 4 (day/night, weather, regions) ✅
- `TimeManager` (Phase 2): game clock starting at Day 1, 6:00 AM. One game minute is 0.75 real seconds, so a day is about 18 minutes. The clock pauses on menus, in dialogue and while paused. It drives fish active hours and freshness.
- `FishingZone` areas mark where and what can be fished.
- **Day/night** (`DayNight`, a `CanvasModulate`): night blue, warm dawn (4:30–8:00) and dusk (16:30–20:30). Lamp posts, house windows, the sari-sari store and market stalls glow (`PointLight2D`, group `night_lights`) from dusk to dawn and during storms.
- **Weather** (`Weather` rules, `WeatherManager`): clear, cloudy, rain, storm. It changes every 3–7 game hours (a seeded Markov chain), and is saved.

| Weather | Bites | Look and feel |
|---|---|---|
| Clear | normal | sun glints on the water, light breeze |
| Cloudy | 10% faster | drifting cloud shadows |
| Rain | 25% faster | slanted rain, grey light, cloudy water, rain ambience |
| Storm | 15% slower | heavy rain, lightning and thunder, rough sea, strong wind, lamps on, boats pushed around |

- Some fish prefer weather (talakitok: cloudy, rain, storm); out of their weather they're 70% rarer.
- Wind drives plant sway through the global shader parameter `wind`.
- **Sleeping:** use your house from 6 PM to 5 AM to sleep until 6 AM. The night passes, the weather rolls, and the game autosaves.
- **Regions:** Barangay Baybay and **Isla Verde**. Red-and-white buoys (`TravelPoint`) mark sea routes. Sail up and press the action button: the route to Isla Verde opens at reputation level 1. The crossing takes 45 game minutes; you arrive aboard by the island's buoy, and the game autosaves.

### Isla Verde (Phase 4)
A coral-reef island south-east of Baybay: white beaches, a lush forest, a freshwater spring (*bukal*), a hamlet with two homes, a north dock and three reefs (east, west, south).
- **Islanders:** Lola Mercing (elder) and Dodong (reef diver).
- **Fish found only here:** Bisugo (common), Isdang Loro / parrotfish and Labahita / surgeonfish (uncommon, reef, daytime), Talakitok / giant trevally (rare, difficulty 8, grey weather) and the protected Pawikan / green sea turtle.
- Fish without a region limit (galunggong, lapu-lapu, maya-maya, tambakol, kugtong, and tilapia and dalag at the spring) live here too.

### Isla ng Kawayan (Phase 4.1)
A long island of bamboo hills east of Baybay, reached through Baybay's **east buoy once your bangka has an outboard motor**. Its south shore is a mangrove lagoon: about 70 bakawan stand in the water, and boats have to weave between them. The lagoon water is greener and the shores muddy.
- **Islander:** Ka Berto, the mangrove warden, who runs a Bamboo Stall (cheaper bamboo, rattan and twine; he buys shells).
- **Fish found only here:** Kitang (common), Igat / mangrove eel (night), Apahap / barramundi (rare, dusk to morning, likes grey weather) and Bulan-bulan / tarpon (rare, a leaper).
- Herons wade in the lagoon; fireflies glow around the Alitaptap Tree at night.

### Pulo ng Parola (Phase 4.1)
A small windswept rock far out at sea, reached through **Isla Verde's south buoy at reputation 3 with a reinforced outrigger**. It has grey shingle, a lighthouse on the hill, sea stacks with nesting birds, a sea cave, the wreck of the San Rafael, and deep water all around with clearer blue water colors.
- **Islander:** Tatay Ramon, the lighthouse keeper (Keeper's Supplies: fuel ₱25/L, squid, cut bait, wire).
- **The lighthouse:** dark until you help repair the lamp. After that it glows and sweeps a long beam around the sea from dusk to dawn and in storms.
- **Fish found only here:** Dalagang-bukid (common), Tanigue / Spanish mackerel, Lamadang / mahi-mahi and the legendary **Malasugi / blue marlin** (30–150 kg, difficulty 10, cloudy or stormy weather).
- Dolphins leap in the deep water.

### Sea routes
| From | Buoy | To | Needs |
|---|---|---|---|
| Barangay Baybay | south-east | Isla Verde | reputation 1 |
| Barangay Baybay | east | Isla ng Kawayan | outboard motor |
| Isla Verde | south | Pulo ng Parola | reputation 3 + reinforced outrigger |

## Discoveries — Phase 4.1 ✅
Special places that you find by walking or sailing close. Until then, a soft twinkle marks each one. Finding one tells its story, gives reputation, and adds it to the journal's **Finds** tab (with hints for the rest) and as a star on the map. There are 14 in all:

| Island | Discoveries |
|---|---|
| Barangay Baybay | Lolo Andres's Balete, the Tide Pools, the Wreck on the Islet (by boat) |
| Isla Verde | the Heart of the Island (a balete), the Bukal, the Taklobo Garden (giant clams, by boat) |
| Isla ng Kawayan | the Alitaptap Tree, the Bakawan Nursery, the Singing Grove, the Heron Shallows (by boat) |
| Pulo ng Parola | Parola ng Liwanag, the San Rafael (by boat), Yungib ng Alon (sea cave), Dolphin Point (by boat) |

## Animation — Phase 4.1 smooth pass ✅
- **Smooth motion:** 2D physics interpolation draws moving things between the 60 Hz physics steps. The camera blends its last two samples every rendered frame, with a gentle look-ahead, so movement glides on 120 Hz screens.
- **Characters:** 8-frame walk cycles (stepping feet, stride, arm swing, a bob timed to the steps) at 12 fps, and 8-frame idles that breathe and blink. Villagers breathe out of step with each other and glance around now and then.
- **Effects** (`FX`): dust puffs at your feet (sand, path or grass), splashes and ripple rings where the bobber lands and when a fish bites, paddle splashes, and your catch leaping from the water to you.
- **Boats** bob on the swell (more in rough weather), with the motor riding the hull.
- **Wildlife:** fish leap out of the sea, dolphins in the deep, herons wading, fireflies at night.
- **Menus** pop in with a small overshoot, and messages slide up. Closing is instant.

## Look and art — Phase 4 visual upgrade ✅
- Each region's ground is **baked** into one detailed image (`tools/art/bake_region.py`). It has dithered grass with light and dark patches, tufts and flower clusters, sand with wet sand at the waterline, dirt paths worn lighter in the middle, pebbles, shells, starfish, washed-up seaweed and footprints. Underwater there's sea floor, seagrass and coral gardens at the reefs. Shorelines are smoothed and noise-warped instead of following 16-pixel steps. The tile map is still there, hidden, as the source of truth for collision and fishing.
- **Water** is one animated shader over the sea floor: see-through shallows, depth colors, caustic light, a moving swell, foam bands rolling onto the beach and washing up the sand, and sun glints. Weather changes it.
- **Props:** a detailed palm, bushes, rocks, and 18 new pieces: banana plants, mango trees, hibiscus, reeds, tall grass, bamboo fences, laundry lines, beached bangkas, fish-drying racks, coconuts, firewood, a water pump, a basketball hoop and flower pots. Plants sway in the wind.
- **Critters:** chickens peck around the houses, butterflies flutter over the meadows, seagulls glide over the beach (with shadows). They go home at night and in bad weather.
- **Villagers** are redrawn with rounded heads, faces, shading, collars and better hats.

## NPCs and quests — Phase 1 (dialogue), Phase 4 (quests, hours) ✅
- `NPCData`: id, name, role, greeting, optional shop and bait help, **hours** (they go home outside them), a **rain line** and an **evening line** they open with.

| Villager | Hours |
|---|---|
| Mang Isko | 4 AM – 9 PM |
| Aling Rosa | 5 AM – 6 PM |
| Ate Liza | 6 AM – 9 PM |
| Kapitana Elena | 7 AM – 7 PM |
| Junjun | 6 AM – 8 PM |
| Mang Tomas | 7 AM – 6 PM |
| Lola Mercing (Isla Verde) | 5 AM – 9 PM |
| Dodong (Isla Verde) | 5 AM – 7 PM |
| Ka Berto (Isla ng Kawayan) | 5 AM – 8 PM |
| Tatay Ramon (Pulo ng Parola) | 5 AM – 10 PM |

- Talking to someone, in order: bait help if you have none → a quest turn-in or offer → their shop → "still waiting" quest lines → their greeting.
- `QuestData` + `QuestObjective` (`catch`, `sell`, `deliver`, `talk`, `release`) with money, reputation, item and boat-part rewards and prerequisites; `QuestLog` (pure) holds state and progress; `QuestManager` feeds it events and runs offers and turn-ins. Deliveries are taken from the bag and boat storage on turn-in.
- The **HUD tracker** (top left) shows the current quest and its objectives, then "Return to …".

| # | Quest | From | Do | Reward |
|---|---|---|---|---|
| 1 | Unang Huli (First Catch) | Mang Isko | Keep 3 fish | ₱50, +2, 5 shrimp |
| 2 | Para sa Palengke | Aling Rosa | Sell ₱200 of fish | ₱80, +3 |
| 3 | Ang Lumang Bangka | Junjun | Bring 3 twine, 2 bamboo | Storage rack (or its value), +3 |
| 4 | Ulam para sa Barangay | Kapitana Elena | Bring 2 tilapia | ₱120, +4 |
| 5 | Sa Kabilang Isla (Lv 1) | Mang Isko | Talk to Lola Mercing on Isla Verde | ₱100, +3 |
| 6 | Bantay-Dagat | Lola Mercing | Release 3 young or protected fish | ₱150, +6, 8 squid |
| 7 | Ang Talakitok | Dodong | Catch a talakitok of 8 kg+ on Isla Verde | ₱500, +10, steel hook |
| 8 | Ang Apahap ng Bakawan | Ka Berto | Catch an apahap of 3 kg+ on Isla ng Kawayan | ₱300, +8, 8 cut bait |
| 9 | Ilaw sa Dilim | Tatay Ramon | Bring 3 wire, 2 twine (lights the lighthouse) | ₱250, +6 |
| 10 | Alamat ng Malasugi | Tatay Ramon | Catch a malasugi | ₱800, +12, metal reel |

## Progression — Phase 3 ✅ (reputation), Phase 4 (journal, achievements)
- `ProgressionManager` holds reputation points. `Reputation` turns them into **levels 0–10** (thresholds 0, 10, 25, 50, 80, 120, 170, 230, 300, 380, 470).
- Earned from: first catch of a species (+1), releasing protected (+3) or undersized (+1) fish, orders (+2 to +10), and every ₱250 of sales (+1).
- Unlocks: shop stock and recipes, boat parts, the sea route to Isla Verde (Lv 1) and quests.
- A "Reputation level N!" message appears on level-up. The level is shown in shops, the inventory screen and save slots.
- **Journal** (J, M for the map, or the bag's Journal button): **Fish**, the species you've discovered (21 species), with silhouettes for the rest, records, waters, hours, favorite baits and weather. **Quests**, active and completed. **Map**, each island you've been to, with you, your boat, villagers, docks, reefs and sea routes. **Achievements.**
- **Achievements** (`Achievements` rules, checked by `ProgressionManager` on catches, money, boat parts, quests, level-ups and region visits), 13 of them: first catch, 25 and 100 fish, every Baybay species, every Isla Verde species, a 10 kg fish, release 10 fish, free a pawikan, have ₱5,000, get the motor, sail to Isla Verde, finish 4 quests, beat Dodong's challenge, make 5 discoveries, make all of them (15 in all).

## Save — Phase 1 ✅ (format 4 in Phase 4)
- See TECHNICAL_ARCHITECTURE.md §8. Multiple slots, autosave and manual save, versioned format, `.bak` backup.

## UI — across phases
| Screen | Phase |
|---|---|
| Main menu (new game, continue, settings) | 1 |
| Pause menu, settings | 1 |
| HUD (money, time, gear, context button) | 1 |
| Mobile touch controls (joystick, interact, fish) | 1 |
| Fishing UI (cast meter, reel minigame, catch card) | 2 ✅ |
| Inventory (bag, boat storage, bait) | 2 ✅ |
| Shop: sell, buy, orders, crafting; equipment row in the inventory | 3 ✅ |
| Quest tracker, fish journal, map | 4 |
| Boat upgrade screen | 4 |
