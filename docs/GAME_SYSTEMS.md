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

## Boats — Phase 1 (basic ✅), Phase 4 (upgrades)
| Boat | Speed | Storage | Fuel | Notes |
|---|---|---|---|---|
| Wooden bangka | Slow (paddle) | 6 slots | None | Starting boat |
| Motorized bangka | Medium | 12 | Small tank | Reaches mangroves and the lake |
| Fishing vessel | Medium-fast | 24 | Medium | Handles rough weather |
| Deep-sea boat | Fast | 40 | Large | Reaches the deep ocean |
- Durability drops in storms and on reefs. Repairs at Junjun's.
- Docking only at dock points. The boat persists where it was left.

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

## World — Phase 1 (base), Phase 2 (clock), Phase 4 (day/night and weather)
- `TimeManager` (Phase 2): game clock starting at Day 1, 6:00 AM. One game minute is 0.75 real seconds, so a day is about 18 minutes. The clock pauses on menus, in dialogue and while paused. It drives fish active hours and freshness.
- Each region is its own scene, loaded by `SceneManager` with a transition.
- `FishingZone` areas mark where and what can be fished.
- **Day/night:** a `CanvasModulate` color curve plus light sources (lamps, windows, lanterns on boats).
- **Weather:** clear, cloudy, rain, storm. It changes fish tables, boat handling and visuals.

## NPCs and quests — Phase 1 (dialogue), Phase 4 (quests)
- `NPCData` Resource: id, name, portrait, schedule, dialogue sets.
- Dialogue runs from data, with a simple condition system based on flags, reputation and items.
- `QuestData` Resource: steps (talk, catch X, deliver Y, reach place), rewards and prerequisites.
- Quest tracker in the HUD and a quest log in the journal.

## Progression — Phase 3 ✅ (reputation), Phase 4 (journal, achievements)
- `ProgressionManager` holds reputation points. `Reputation` turns them into **levels 0–10** (thresholds 0, 10, 25, 50, 80, 120, 170, 230, 300, 380, 470).
- Earned from: first catch of a species (+1), releasing protected (+3) or undersized (+1) fish, orders (+2 to +10), and every ₱250 of sales (+1).
- Unlocks so far: shop stock and recipes. Later: boats, regions and story.
- A "Reputation level N!" message appears on level-up. The level is shown in shops, the inventory screen and save slots.
- Fish journal: species discovered, records, locations.
- Achievements: data-defined, checked on signals.

## Save — Phase 1 ✅ (format 3 in Phase 3)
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
