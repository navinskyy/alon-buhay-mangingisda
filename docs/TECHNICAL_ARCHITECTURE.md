# Technical Architecture

**Engine:** Godot 4.7 stable · **Language:** GDScript (typed) · **Status:** Phase 0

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

**Physics layers:** 1 world, 2 player, 3 water, 4 interactable, 5 boat.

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
| `GameManager` | Game title, version, high-level state | Phase 0 ✅ |
| `SceneManager` | Scene transitions, loading screens, region changes | Phase 1 |
| `SaveManager` | Slots, autosave, versioned saves, backups | Phase 1 |
| `AudioManager` | Music and SFX buses, crossfades | Phase 1 |
| `InventoryManager` | Player and boat inventories | Phase 2 |
| `EconomyManager` | Wallet (₱), transactions, market demand | Phase 3 |
| `TimeManager` | Clock, day/night, calendar | Phase 4 |
| `WeatherManager` | Weather state and forecasts | Phase 4 |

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

A `ContentRegistry` will scan `data/` on startup and index resources by id, so systems look things up by id and never by hard-coded path.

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

## 8. Save system (planned, Phase 1)

- Format: JSON (human-readable, easy to migrate) in `user://saves/slot_<n>.json`.
- Every save includes `save_format_version` (`GameManager.SAVE_FORMAT_VERSION`). Older versions run through ordered migration functions.
- Write safely: write to `.tmp`, then rename. Keep the previous file as `.bak`.
- Autosave on sleep and region change. Manual save from the pause menu.
- Each system exposes `to_save_data() -> Dictionary` and `load_save_data(data: Dictionary)`.

## 9. Testing

- `tests/run_tests.gd`: dependency-free headless runner.
  ```bash
  godot --headless --path . --script res://tests/run_tests.gd
  ```
- Test files: `tests/unit/test_*.gd`, extending `RefCounted`. Each `test_*` method returns `""` on success or a failure message.
- Phase 0 tests guard the core project settings (resolution, filtering, stretch, input actions, main scene).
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
