# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.2.0] — 2026-12-06 — Phase 2: Fishing

### Added
- **Fishing** from the beach, the dock, the village pond and the bangka: hold to charge a cast, wait for a bite, hook it in time, then win the reeling minigame.
- **8 species** as data (`data/fish/`): Tilapia, Bangus, Galunggong, Dalag, Lapu-lapu, Maya-maya, Tambakol and the protected Kugtong. Each has habitats, active hours, preferred bait, size and weight ranges, difficulty and fighting style.
- **Fish generation:** every catch has its own weight, length and quality, plus freshness that drops over time.
- **Catch card:** Keep or Release. Protected species can only be released (+3 reputation), and undersized fish earn +1 for release. NEW badge for first catches.
- **Inventory:** 16-slot bag, 6-slot bangka storage, item details, move between bag and boat, change bait (I key or the touch bag button).
- **Bait:** Tinapay, Bulate, Hipon and Pusit, with a starting kit. Mang Isko gives you worms if you run out.
- **Map:** village pond (sapa) and the islet reef fishing zone. New pond water tiles and sign.
- **Game clock:** "Day 1 · 6:00 AM" in the HUD, about 18 real minutes per day. Drives fish hours and freshness.
- **HUD:** bait counter and fishing hints. Touch: a big Fish button and a bag button.
- **Managers:** `ContentRegistry`, `TimeManager`, `InventoryManager`, `FishingManager`.
- **Art and sound:** 8 fish icons, bait and rod icons, bobber, ripple, bite bubble, player cast/hold-rod poses, cast/splash/bite/reel/catch/escape sounds. All original and generated.
- **Tools:** `tools/build/build_content.gd` (creates data files without overwriting edits) and `tools/balance/reeling_balance.tscn` (minigame balance report).
- **Tests:** 52 unit tests (25 new) and a 54-check fishing playthrough. Phase 1 playthrough still 50/50.

### Changed
- Save format version 2 (time, inventory, fishing). Older saves are migrated automatically and get the starting kit.
- Slot list shows the day number.
- Mang Isko now explains how to fish.
- `GameManager.is_gameplay_input_allowed()` can ignore one block source.
- Integration tests share a base class (`tests/integration/integration_test.gd`).

### Fixed
- Saved catch-log numbers come back as whole numbers after loading.

## [0.1.0] — 2026-11-20 — Phase 1: Barangay Baybay, first playable

### Added
- **Barangay Baybay** (80×50 tiles): village with a plaza and market, beach, the pantalan (dock), shallow and deep water, and an islet. Animated water, shore foam, grass and deep-water edges.
- **Player:** 4-direction walking with acceleration, collision against buildings, trees and water, walk/idle animations.
- **Bangka:** board at the dock, row with drag and momentum, 4-direction sprites with paddle animation, can't run aground, moor at the nearest mooring point to disembark.
- **Interaction system:** `Interactable` component, `InteractionDetector` on the player, context prompt in the HUD.
- **Six villagers** with greetings, and signs/doors that show text, all through a typewriter dialogue box.
- **HUD:** money (₱), day/time placeholder, region banner, action prompt with key hint, save toasts.
- **Mobile controls:** floating joystick, context action button, pause button. Automatic on touchscreens, or forced on/off in Settings.
- **Menus:** title screen (Continue, New Game, Load Game, Settings, Quit), 3 save slots with overwrite confirmation, pause menu, settings (volumes, fullscreen, touch controls).
- **Managers:** `SceneManager` (fades), `AudioManager` (SFX pool, ambience, buses), `SettingsManager`, `EconomyManager` (wallet), `SaveManager` (3 slots, JSON, versioned, `.tmp` + `.bak` safe writes, autosave every 2 minutes and on quit/app pause).
- **Original placeholder content generators** in `tools/`: pixel art, the "ALON Pixel" bitmap font (with ₱ and ñ), sound effects, the map layout, and a Godot build script for tilesets, animations, props, NPC data, theme and audio buses.
- **Tests:** 27 unit tests (wallet, save format and migration, movement and joystick math, project settings) and a 50-check gameplay playthrough with simulated keyboard and touch input.

### Changed
- `scenes/main/main.tscn` is now the boot scene and goes straight to the title screen. The Phase 0 placeholder text screen is replaced.
- The test runner now runs as a scene (`res://tests/run_tests.tscn`) so game scripts that use autoloads compile.
- Added physics layer 6 "shore" so boats stay in the water.

## [0.0.1] — 2026-11-19 — Phase 0: Project foundation

### Added
- Godot 4.7 project configured for pixel art: 640×360 base resolution, viewport stretch with integer scaling, nearest texture filtering, 2D pixel snapping, Compatibility renderer.
- Input actions for PC controls: movement (WASD/arrows), interact (E), cast (left click/Space), inventory (I), map (M), journal (J), pause (Esc).
- Physics layer names: world, player, water, interactable, boat.
- `GameManager` autoload with game title, version and save format version.
- Placeholder boot scene (`scenes/main/main.tscn`).
- Headless test runner (`tests/run_tests.gd`) and project-settings tests.
- Full folder structure for assets, scenes, scripts, data, resources, tests and docs.
- Documentation: README, Game Design Document, Technical Architecture, Game Systems, Art Style Guide, Roadmap.
- Placeholder pixel-art icon.
- `.gitignore`, `.gitattributes` and `.editorconfig`.
- `LICENSE` (all rights reserved) and `assets/CREDITS.md` for tracking third-party asset licenses.
- Godot-generated `.uid` and `.import` files, committed as recommended for Godot 4.4+.

### Verified
- Imports cleanly in Godot 4.7.2 stable, boots the main scene with no errors, renders at 640×360, and all 5 tests pass headless.
