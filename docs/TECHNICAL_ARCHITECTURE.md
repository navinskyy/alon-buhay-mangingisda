# Technical Architecture

**Engine:** Godot 4.7 stable · **Language:** GDScript (typed) · **Status:** Phase 2

---

## 1. Goals

- **Maintainable.** Small, single-purpose scripts and scenes. No god objects.
- **Data-driven.** Content (fish, items, rods, boats, recipes, locations, quests, NPCs) lives in Resources under `data/`, not in code.
- **Decoupled.** Systems talk through signals and narrow APIs, not by reaching into each other's nodes.
- **Testable.** Pure logic (fish generation, pricing, inventory math) lives in plain classes that can run headless.
- **Multiplayer-ready, not multiplayer-built.** Important game actions go through a single command path so authority can later move to a server.
- **Offline-first.** No external services.

## 2. Project settings (Phase 0)

| Setting | Value | Why |
|---|---|---|
| Viewport | 640 × 360 | Base resolution. Scales cleanly to 1280×720, 1920×1080, 2560×1440 |
| Window override | 1280 × 720 | Comfortable default window on PC |
| Stretch mode | `viewport` | Renders at 640×360 then upscales, for true pixel-perfect output |
| Stretch aspect | `expand` | Wider phones see slightly more world instead of black bars |
| Scale mode | `integer` | No uneven pixel sizes |
| Texture filter | Nearest | Crisp pixels |
| Snap 2D transforms/vertices | On | Avoids sub-pixel shimmer |
| Renderer | Compatibility (desktop and mobile) | Widest Android/iOS device support. 2D needs no Forward+ features |
| Orientation (mobile) | Sensor landscape | Landscape only, either way up |
| Physics | 60 ticks/s | |

**Physics layers** (constants in `scripts/systems/physics_layers.gd`): 1 world (buildings, trees, map bounds), 2 player, 3 water (blocks walkers), 4 interactable, 5 boat, 6 shore (land and docks, blocks boats). People collide with world + water. Boats collide with world + shore.

**Input actions:** `move_up/down/left/right`, `interact`, `cast`, `open_inventory`, `open_map`, `open_journal`, `pause`. Code must only use action names, never raw keys. Touch controls (Phase 1) inject the same actions.

## 3. Folder structure

```
assets/      Imported art and audio only (sprites, animations, tilesets, audio, fonts)
scenes/      .tscn files grouped by feature (main, player, world, boats, fishing, ...)
scripts/     .gd files grouped by feature; autoload/ for global managers
data/        Content as .tres Resources (fish, items, rods, boats, recipes, ...)
resources/   Resource *class* definitions shared across features (e.g. FishData)
tests/       Headless test runner and unit tests
docs/        Design and technical documentation
```

**Naming conventions**
- Files and folders: `snake_case` (`fishing_rod.gd`, `barangay_baybay.tscn`).
- Classes: `PascalCase` via `class_name` (`FishData`, `InventoryItem`).
- Constants: `UPPER_SNAKE_CASE`. Signals: past tense (`fish_caught`, `money_changed`).
- Private members are prefixed with `_`.
- Every variable, parameter and return value has a type annotation.

## 4. Autoloads (global managers)

Autoloads are added **only when a system needs them**, not all at once.

| Manager | Responsibility | Added in |
|---|---|---|
| `GameManager` | Game flow (new/continue/title), current slot and region, play time, gameplay input blocking, dialogue requests | Phase 0 ✅ |
| `SceneManager` | Fade transitions between scenes | Phase 1 ✅ |
| `AudioManager` | SFX voice pool, ambience loop, bus volumes | Phase 1 ✅ |
| `SettingsManager` | Volumes, fullscreen, touch-controls mode (`user://settings.cfg`) | Phase 1 ✅ |
| `EconomyManager` | Wallet (₱), market demand, orders, shop/craft/sell commands, transaction log | Phase 1 ✅ (wallet), Phase 3 ✅ |
| `SaveManager` | Slots, autosave, versioned saves, backups | Phase 1 ✅ |
| `ContentRegistry` | Indexes `data/` Resources by id (fish, bait, rods, materials, gear, shops). Handles `.remap` in exports | Phase 2 ✅ |
| `TimeManager` | Game clock (day, hour), drives fish hours and freshness | Phase 2 ✅ |
| `ProgressionManager` | Reputation points and levels (`Reputation`), `level_up` signal | Phase 3 ✅ |
| `InventoryManager` | Bag, per-boat storage, equipped rod, gear (line, hook, reel) and bait, combined `FishingStats`, fish freshness | Phase 2 ✅ |
| `FishingManager` | Catch log, catch reputation rewards (via `ProgressionManager`), shared RNG | Phase 2 ✅ |
| `WeatherManager` | Current weather, when it next changes, the `wind` global shader parameter | Phase 4 ✅ |
| `BoatManager` | Boat parts installed per boat, fuel, storage capacity, cooler and storm safety | Phase 4 ✅ |
| `QuestManager` | Quest offers, turn-ins and progress from game events; the HUD tracker text | Phase 4 ✅ |

`ProgressionManager` also owns achievements and visited regions (Phase 4), and discoveries (Phase 4.1). Autoload order matters for loading saves: time, weather, progression, economy, boats, inventory, fishing, quests.

Rules:
- Managers own **state and rules**, not presentation. UI listens to their signals.
- Managers do not call UI nodes directly.
- Anything that could be a local component (for example an `Interactable`) stays a component, not a global.

## 5. Data layer

Content is defined as custom `Resource` classes (in `resources/`) and authored as `.tres` files (in `data/`).

```gdscript
# resources/fish_data.gd (Phase 2, illustrative of the planned shape)
class_name FishData
extends Resource

@export var id: StringName
@export var name_fil: String
@export var name_en: String
@export var rarity: Rarity
@export var sprite: Texture2D
@export var weight_kg: Vector2          # x = min, y = max
@export var length_cm: Vector2
@export var base_price: int             # pesos
@export var preferred_baits: Array[StringName]
@export var locations: Array[StringName]
@export var active_hours: Vector2i      # x = start hour, y = end hour
@export var weather: Array[StringName]
@export_range(1, 10) var difficulty: int
@export var protected: bool
```

**Static data vs instances.** A `FishData` is the species definition and is shared and read-only. A caught fish is a `FishInstance` (weight, size, quality, freshness, catch time and place) that references its `FishData` by id. Save files only store ids and instance values, never whole resources.

`ContentRegistry` scans `data/fish`, `data/items`, `data/rods`, `data/gear` and `data/shops` on startup (recipes are reached through their shop) and indexes them by id, so systems look things up by id and never by hard-coded path.

**Data classes:** `FishData`, `ItemData` → `BaitData`, `RodData`, `GearData` (Phase 2–3), plus `RecipeData`, `ShopData` and `ShopEntry` (Phase 3), all in `resources/`. They were first generated by `tools/build/build_content.gd`, which never overwrites existing files without `--force`, so tune them in the inspector.

## 5b. Scene structure (Phase 1)

```
scenes/main/main.tscn          Boot → main menu
scenes/ui/main_menu.tscn       Title, slots, settings
scenes/main/game.tscn          In-game composition root (scripts/main/game.gd)
├── World                      Region instanced here (pausable)
│   └── BarangayBaybay         Region: Ground/Edges/Foam TileMapLayers, Entities (y-sorted),
│                              InfoPoints, Docks, Bounds, Camera
├── Fishing                    FishingController (draws through FishingVisuals in the region)
└── UI (CanvasLayer)           HUD, TouchControls, DialogueBox, ReelingMinigame, CatchResult,
                               InventoryMenu, PauseMenu
```

- **Region** (`scripts/world/region.gd`) owns its map, player, boats and camera, and saves/loads its own state. It emits `prompt_changed`; it never touches UI.
- **Game** wires the region to the UI, handles pause and autosave (every 120 s, on quit, on app pause/close).
- **Interactable** (`scripts/systems/interactable.gd`) is the one interaction component. NPCs, signs (`InfoPoint`) and the boat's boarding area are all Interactables. The player's `InteractionDetector` picks the nearest one in front.
- **Boat** (`scripts/boats/boat.gd`) has states MOORED → PILOTED → DOCKING. Docking only happens inside a `Dock` area, at its nearest `MooringPoint`.
- **Dialogue** goes through `GameManager.request_dialogue()`, which the `DialogueBox` listens to. While dialogue is open, gameplay input is blocked with `GameManager.push_input_block()`.

## 6. Communication patterns

- **Signals up, calls down.** Children emit signals, parents call children.
- **Event-style signals on managers** (`EconomyManager.money_changed(new_amount)`) for cross-system updates.
- **No `get_node("../../..")` chains.** Use exported node references or groups.

## 7. Command path (multiplayer readiness)

State-changing actions (catch fish, sell item, buy item, craft, upgrade boat) are expressed as small command methods on the owning manager. For example, `EconomyManager.sell(item_id, quantity) -> TransactionResult`. Each one:
1. validates input,
2. mutates state,
3. emits a signal,
4. returns a result object.

UI never mutates state directly. Later, these commands can be routed through an RPC layer with a server validating them, without rewriting game logic. **No networking code is written until multiplayer is scheduled.**

## 8. Save system (Phase 1 ✅)

- Format: JSON (human-readable, easy to migrate) in `user://saves/slot_<n>.json`.
- Every save includes `save_format_version` (`GameManager.SAVE_FORMAT_VERSION`). Older versions run through ordered migration functions.
- Write safely: write to `.tmp`, then rename. Keep the previous file as `.bak`.
- Autosave on sleep and region change. Manual save from the pause menu.
- Each system exposes `to_save_data() -> Dictionary` and `load_save_data(data: Dictionary)`.
- Pure format logic (version, migrations, slot summaries) lives in `scripts/systems/save_data.gd` so it is unit tested.
- Format 4 (Phase 4) adds `weather {current, next_change}`, `boats {installed {boat: {slot: part}}, fuel {boat: liters}}`, `quests {log {id: {state, progress[]}}, tracked}` and, in `progression`, `achievements[]` and `visited[]`. Migration 3→4 fills them with empty defaults.
- Format 3 shape: `save_format_version`, `game_version`, `saved_at`, `play_time`, `region`, `economy {money, market {day, featured, demand}, orders {next_id, orders[]}, transactions[], lifetime_sales}`, `progression {reputation}`, `time {total_minutes}`, `inventory {bag[], storages{boat_id: []}, rod, bait, gear {line, hook, reel}}`, `fishing {catch_log}`, `world {region_id, player {...}, boats {...}}`. Slots are `null`, `{item, quantity}` or `{fish: {species, weight, length, quality, freshness, caught_at, location}}`.
- Migration 1→2 gives v0.1 saves the new-game starting kit and clock. Migration 2→3 moves `fishing.reputation` to `progression.reputation` and adds empty gear slots. A v0.2 save with no market data gets a fresh market and orders for its current day.
- Load order matters: time, weather, progression, economy, boats, inventory (boat storage sizes come from boat parts), fishing, quests.

## 9. Testing

- **Unit tests:** `tests/run_tests.tscn` runs every `tests/unit/test_*.gd` (each extends `RefCounted`; each `test_*` method returns `""` on success or a failure message).
  ```bash
  godot --headless --path . res://tests/run_tests.tscn
  ```
- **Integration playthroughs** (both extend `tests/integration/integration_test.gd`):
  - `phase1_playthrough.tscn`: 50 checks (menus, walking, dialogue, boat, docking, save/load, pause, touch).
  - `phase2_fishing.tscn`: 54 checks (cast, bite, a simulated player for the minigame, keep/release, protected species, pond/reef/boat fishing, inventory screen, freshness, bait help, save/load).
  - `phase3_economy.tscn`: 55 checks (talk to each shopkeeper, sell and demand, orders, buy with quantities, level locks, sell shells, buy materials and craft, equip gear and check stats, a debris catch, a new market day, save/load of money, reputation, gear, orders and market).
  - `phase4_world.tscn`: 102 checks (day/night tint and lights, rain and storm visuals and effects, sleeping, weather saves, Junjun's shop and every boat part, motor speed and fuel, storm gusts, the locked and open sea route, arriving at Isla Verde, island fish, Lola Mercing, saving on the island, sailing home, quests from offer to reward, villager hours and rain greetings, the journal tabs and map, achievements, J/M keys and the bag's Journal button).
  - Phase 4.1 extends `phase4_world.tscn` to 138 checks: discoveries on foot and by boat, the Kawayan crossing (motor), mangroves, lagoon fish, Ka Berto's quest and stall, fireflies, the Parola crossing (level and outrigger), the San Rafael, dolphins, the lighthouse lamp quest and its beam at night.
  - Without `--headless` they also save screenshots.
- `tests/unit/test_visuals.gd` checks that every tile center agrees with the baked art (water where boats float, land where you walk), so the drawn shoreline can't drift from collision.
- Tests run as **scenes**, not with `--script`: a `--script` main loop compiles before autoload names exist, so any script using `GameManager` etc. would fail to compile.
- Every major system gets unit tests for its pure logic, plus a manual test checklist in its PR.

## 10. Performance guidelines

- Use `TileMapLayer` for terrain, one layer per purpose (ground, decoration, collision).
- Pool frequently spawned objects (splashes, ripples, fish shadows).
- Avoid per-frame allocations in `_process`. Prefer signals and timers to polling.
- Keep draw calls low: atlas textures per region.

## 11. Architecture decision log

| # | Decision | Reason |
|---|---|---|
| ADR-001 | Godot 4.7 with GDScript | Native 2D, small exports, Android/iOS support, no extra toolchain |
| ADR-002 | Compatibility renderer | Best device coverage for a 2D pixel game |
| ADR-003 | Viewport stretch + integer scale + expand | Pixel-perfect on every display while using wide phone screens |
| ADR-004 | Content as custom Resources | Editable in the Godot inspector, typed, no external database |
| ADR-005 | JSON save files with versioning | Readable, diffable, migration-friendly |
| ADR-006 | Custom minimal test runner | Avoids external dependencies. Can switch to GUT later if needed |
| ADR-007 | Command-style state changes | Keeps a path open to server authority for future multiplayer |
| ADR-008 | Placeholder content generated by scripts in `tools/` | 100% original, reproducible, and easy to swap for final art with the same file layouts |
| ADR-009 | Original bitmap font ("ALON Pixel", BMFont) | Crisp at 640×360, supports ₱ and ñ, no third-party license |
| ADR-010 | Tests run as scenes | Autoload globals are only available to scripts compiled after the scene tree starts |
| ADR-011 | `TouchJoystick` name | Godot 4.7 ships a native `VirtualJoystick` class; ours is a floating stick that drives InputMap actions |
| ADR-012 | Fishing rules as pure classes (`FishSpawner`, `FishGenerator`, `ReelingSimulation`) | Deterministic with a seeded RNG, unit-testable, and could later run server-side |
| ADR-013 | Habitat from water tiles + `FishingZone` overrides | Fishing spots follow the map automatically; special areas (reef) are a single node |
| ADR-014 | Input blocks with an "ignore my own block" option | Fishing blocks walking, rowing and interacting without blocking itself |
| ADR-015 | Minimal `TimeManager` in Phase 2 | Fish active hours and freshness need a clock; day/night visuals still come in Phase 4 |
| ADR-016 | Shops are data (`ShopData` on `NPCData`) shown by one `ShopMenu` | New shops and stock need no code; tabs appear from what the shop offers |
| ADR-017 | Economy rules as pure classes (`Market`, `OrderBoard`, `ShopLogic`, `Crafting`, `Reputation`) | Same reasons as ADR-012: seeded, testable, server-ready. Commands are all-or-nothing |
| ADR-018 | Reputation in its own `ProgressionManager` | Fishing, the economy and later quests all award it; none of them should own it |
| ADR-019 | Equipment folds into one `FishingStats` value | Fishing code reads one object and never needs to know which gear exists |
| ADR-020 | Bake region art to images; keep the tile map hidden for logic | Organic shores and rich detail that tiles can't give, with tile-accurate collision and fishing; a unit test keeps them in agreement |
| ADR-021 | One water shader driven by a baked data map (shore distance, fresh, deep) | Animated, depth-aware water for a whole region in one draw call, tunable by weather |
| ADR-022 | Weather and quests as pure rule classes plus thin managers | Same as ADR-012/017: deterministic, unit-tested, server-ready |
| ADR-023 | Regions travel by sea routes (`TravelPoint`) and load in-place behind a fade | Keeps the Game scene, HUD and managers alive; the boat comes along |
| ADR-024 | Boat parts are items Junjun installs, not bag items | Upgrades can't be lost, sold or dropped; buying uses the normal shop flow |
| ADR-025 | Physics interpolation on; the camera blends its own physics samples | Smooth motion on high-refresh screens without giving up fixed-step physics; Godot 4.7 has no 2D interpolated-transform getter, so the camera keeps two samples |
| ADR-026 | Discoveries found by proximity, defined as data | No buttons to press: exploring is the action; content lives in `data/discoveries`, placement in the map generators; a test keeps them in sync |
| ADR-027 | `tools/maps/maplib.py` shared by island generators | Each new island is a short, readable layout script |
