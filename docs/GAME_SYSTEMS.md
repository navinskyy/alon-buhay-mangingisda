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
4. **Bite:** the bobber dips, a "!" appears, and one bait is used. The player has 0.7–1.3 s (harder fish = shorter) to press cast and hook it.
5. **Reel** (`ReelingSimulation`): holding cast lifts the green catch zone, and letting go lets it sink. The catch meter fills while the fish is inside the zone and drains outside. Fish movement depends on difficulty and style (steady, darting, diving, sprinter). The rod sets zone size and reel power, and fish heavier than the rod's `max_weight_kg` shrink the zone.
6. **Result:** `FishGenerator` rolls weight and length (skewed toward smaller fish). Quality (Ordinary, Fine, Excellent, Perfect) mixes size and how cleanly it was reeled. A flawless reel can give Perfect. The catch card offers **Keep** or **Release**.

**Balance** (simulated players, bamboo rod; see `tools/balance/`): common fish take about 3–5 s, reef fish about 5–8 s. Tambakol and Kugtong are landed about 20% of the time by a skilled player: a feat on bamboo, easier with Phase 3 rods.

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
- **Safety net:** if you have no bait at all, Mang Isko gives you 5 worms (until shops open in Phase 3).
- **Inventory screen** (I / the touch bag button): bag grid, boat storage when aboard or next to the moored bangka, item details, move between bag and boat, change bait. It pauses the game.

## Economy — Phase 3
- `EconomyManager` holds the wallet (₱, int) and records transactions.
- **Sell price** = base × quality multiplier × freshness multiplier × demand multiplier.
- **Market demand** per species falls as you sell and recovers daily.
- **NPC orders:** time-limited requests with a premium reward.
- **Shops:** Ate Liza (bait and supplies), Mang Tomas (gear), Junjun (boat parts and fuel).

## Crafting — Phase 3
- `RecipeData` Resource: inputs (item id × quantity), output, required station and reputation.
- Categories: rods, lines, hooks, bait, reels, boat upgrades, materials.
- Materials come from fishing (scales, bones), foraging (bamboo, rattan, coconut husk) and shops.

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

## Progression — Phase 3–4
- Reputation 0–10, earned from sales, orders, quests and conservation.
- Unlocks: gear tiers, boats, regions, recipes.
- Fish journal: species discovered, records, locations.
- Achievements: data-defined, checked on signals.

## Save — Phase 1 ✅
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
| Shop, crafting | 3 |
| Quest tracker, fish journal, map | 4 |
| Boat upgrade screen | 4 |
