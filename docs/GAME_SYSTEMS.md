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

## Fishing — Phase 2
1. **Equip** a rod, line, hook and bait.
2. **Cast:** hold to charge distance, release to cast. The bobber lands in a `FishingZone`.
3. **Wait:** the zone rolls for a bite based on location, time, weather, bait and rod tier.
4. **Bite:** the bobber dips and the player has a short window to hook.
5. **Reel minigame:** keep a tension marker inside a moving "sweet spot". The fish's difficulty sets its speed, erratic movement and burst pulls. Line strength sets the failure threshold.
6. **Result:** caught (generates a `FishInstance`) or escaped.
- Location restrictions: freshwater species only in freshwater zones, and so on.
- Protected species trigger a "Release" prompt (see Conservation in GDD.md).

## Fish — Phase 2
- `FishData` Resource per species (see TECHNICAL_ARCHITECTURE.md §5).
- **Generation:** weight is rolled within range, skewed toward smaller fish, and size is derived from weight with small variance. Quality comes from size percentile and how cleanly it was reeled.
- **Spawn table:** per `FishingZone`, filtered by hour, weather and bait, and weighted by rarity.

## Inventory — Phase 2
- Slot-based containers: player bag, boat storage, home storage.
- **Stackable items** (bait, materials) have a max stack size per item.
- **Fish are unique instances** that never stack. Each has weight, size, quality and freshness.
- **Freshness** goes from 100% down to 0% over in-game time. An ice box (upgrade) slows the decay.
- **Equipment slots:** rod, line, hook, reel, bait.
- Every item has a description shown in the UI.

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

## World — Phase 1 (base), Phase 4 (time and weather)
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
| Fishing UI (cast meter, reel minigame) | 2 |
| Inventory | 2 |
| Shop, crafting | 3 |
| Quest tracker, fish journal, map | 4 |
| Boat upgrade screen | 4 |
