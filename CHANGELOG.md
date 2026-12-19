# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- **Bingwit ni Lolo:** after you relight the lighthouse, Mang Isko brings out Lolo's real rod. Mang Tomas mends it for 3 hardwood and 3 twine. It's the best rod in the islands. Legendary fish bite 3× as often, and while you fight one you get +0.30 reel power and a wider catch zone.
- **Animation pass 2:**
  - The hooked fish fights under the surface: it swings, is dragged closer as you reel, and splashes, while the line goes taut and the rod tip bends.
  - You hold your catch up over your head before its card appears. Legendary fish get a golden burst, a flash and a camera punch-in.
  - Footprints in the sand. You hop off the boat, and the hull dips as you step in and out.
- **Tests:** a 16-check motion playthrough.

### Fixed
- The ending theme was replaced by the island music moments after the credits began.

### Changed
- Quest order numbers after the lighthouse shift by one, so Mang Isko offers the rod before the malasugi hunt.

## [0.6.0] — 2026-12-16 — The story, and life in the islands

### Added
- **Music:** an original soundtrack, one track per island for day and night, plus title, Bahura, Lawa ng Ulap, fiesta and ending themes, with crossfades.
- **Tutorial:** Mang Isko's step-by-step tips for new players (walk, talk, cast, hook, reel, keep, quest, sell, boat, journal). They show keyboard or touch controls and can be skipped; old saves don't show them.
- **Main story and ending:** five quests from Lolo's logbook through the three lights (fireflies, lighthouse, dolphins) to **Bahura ng Liwanag**. That's a new coral islet whose reef glows at night, with Apo Tala the reef keeper, Lolo's marker and three discoveries. Catch and release the mythical **Haring Liwanag**, then tell Mang Isko. An epilogue over a hand-drawn night beach and rolling credits follow, and the game carries on.
- **Cooking:** a kalan beside your house, 6 ingredients at Ate Liza's store, and 6 dishes (inihaw, sinangag, kinilaw, paksiw, sinigang, ginataan). Each gives a buff for some hours, one meal at a time, shown in the HUD.
- **Fiesta:** every 7th day. Banderitas go up, the fiesta music plays, and Kapitana Elena runs the Paligsahan fishing tournament against three rivals, with prizes and gold, silver and bronze trophies.
- **Friendships:** 0–10 hearts with everyone. Daily chats count, and so do gifts from your bag (one a day, with each person's loves and dislikes). Friends give presents at 2, 5 and 8 hearts. The journal has a Friends tab.
- **House:** Mang Tomas renovates your hut into a Bahay Kubo na may Balkonahe, then a Bahay na Bato. You get bigger bags, longer-lasting meals and a trophy shelf showing trophies and your heaviest catches.
- **Bantay:** a stray aspin to adopt with three days of fish. He follows you to every island, rides in the boat, barks at bites (more time to hook) and digs up little gifts.
- **Lawa ng Ulap:** a misty highland island with a crater lake (reputation Lv 4 and the motor). It has 5 freshwater fish, including the legendary Haring Dalag, Lolo Ambo and his quest, pine forests, dawn mist and 3 discoveries.
- **Bigger boats:** the lantsa (Lv 5) and the basnig (Lv 7), with their own engines, holds, tanks and sprites.
- Quest objectives for discoveries. Quests can be handed in to the next person in the story, and sea routes can wait for a quest.
- 9 new achievements, the ♥/♡ font glyphs, and many new sprites and sounds (sizzle, eating, barking).
- **Tests:** 142 unit tests, plus new tutorial (19), story (40) and life (71) playthroughs.

### Changed
- Fish that an active quest asks for bite 12× more often.
- The journal map lists every island you've visited.

### Fixed
- Starting a new game after renovating in the same session kept the bigger bag.
- Shop row icons are capped at 16 px.

## [0.5.0] — 2026-12-14 — Smooth animation, discoveries, two new islands

### Added
- **Smooth animation:**
  - Physics interpolation and a camera that blends between physics steps (with a little look-ahead), so movement glides on 120 Hz screens.
  - 8-frame walk cycles, and idles that breathe and blink. Villagers glance around.
  - Dust puffs, splashes and ripples; your catch leaps from the water to you.
  - The bangka bobs on the swell. Fish and dolphins leap.
  - Menus pop in and messages slide up.
- **Discoveries:** 14 special places across the islands. Walk or sail close to find them; each tells a story and gives reputation. They have their own journal tab and map stars, plus 2 achievements.
- **Isla ng Kawayan:** bamboo hills and a mangrove lagoon to weave through by boat, reached once your bangka has a motor. There's Ka Berto and his Bamboo Stall, 4 mangrove fish (kitang, igat, apahap, bulan-bulan), herons, fireflies, 4 discoveries and a quest.
- **Pulo ng Parola:** a lighthouse island far out at sea (reputation 3 plus a reinforced outrigger). Tatay Ramon keeps the light. There are 4 deep-sea fish, including the legendary malasugi, plus sea stacks, a sea cave, the wreck of the San Rafael, dolphins, 4 discoveries, and 2 quests, one of which relights the lighthouse.
- Sea routes can require a boat part. Each island can have its own water colors.
- `tools/maps/maplib.py` for writing island layouts.
- **Tests:** 113 unit tests and a 138-check Phase 4 playthrough.

### Changed
- Character sheets: columns 0–7 idle, 8–15 walk, 16–17 the player's rod poses.

## [0.4.0] — 2026-12-14 — Phase 4: Expansion (first slice)

### Added
- **Detailed visuals:** each region's ground is baked into one detailed image with organic shorelines, wet sand, worn dirt paths, flowers, pebbles, shells, seagrass and coral. Water is a single animated shader with see-through shallows, depth colors, caustics, swell, foam rolling onto the beach and sun glints. There are 18 new props with wind sway, plus chickens, butterflies and seagulls. The villagers are redrawn.
- **Day and night:** warm dawns and dusks, blue nights, and lamps and windows that light up. **Sleep at home** from 6 PM to wake at 6 AM (with an autosave).
- **Weather:** clear, cloudy, rain and storm, with drifting cloud shadows, rain, lightning and thunder, and rain and night ambience. It changes fish bites and which fish appear, roughens the sea, bends the plants and shoves unprotected boats in storms. A weather icon sits in the HUD.
- **Junjun's Boat Shed:** an outboard motor (×1.9 speed, fuel), a storage rack, an icebox and a reinforced outrigger, all installed straight onto your bangka.
- **Isla Verde:** a coral-reef island reached by sailing past the red buoy (reputation 1). It has Lola Mercing and Dodong, a spring and three reefs, plus five species found only there: bisugo, isdang loro, labahita, talakitok and the protected pawikan.
- **Quests:** a seven-quest storyline across both islands, a HUD quest tracker, and rewards of money, reputation, items or a boat part.
- **Villager hours and moods:** shops open and close, everyone goes home at night, and they mention the rain and the evening.
- **Journal** (J / M / Journal button in the bag): a fish collection with records, quests, a map of each island, and 13 achievements.
- **Tests:** 106 unit tests (35 new) and a 102-check Phase 4 playthrough.

### Changed
- Save format 4 (weather, boats, quests, achievements, visited regions) with migration from format 3.
- The economy playthrough starts at 9 AM, when every shop is open.
- Fish weather preferences in content are now actually loaded (they were silently ignored before).

### Fixed
- Python bytecode caches are no longer tracked in git.

## [0.3.0] — 2026-12-14 — Phase 3: Economy

### Added
- **Aling Rosa's fish stall:** sell fish one by one or all at once, from the bag or from your docked bangka. Prices follow **market demand**: each sale lowers that species' price (down to 50%), it recovers every morning, and a daily **fish of the day** pays +30%.
- **Orders:** Aling Rosa posts 2 requests each morning (such as "2 × Bangus, 0.8 kg+") that last 2 days and pay extra money and reputation.
- **Ate Liza's sari-sari store:** buy bait (squid unlocks at reputation level 1) and abaca twine, and sell shells.
- **Mang Tomas's workshop:** buy materials and better gear (nylon line and steel hook at level 2; metal reel and fiberglass rod at level 3), and **craft** a rattan rod, abaca line, wire hook, wooden reel, and cut bait from galunggong.
- **Equipment:** rod, line, hook and reel slots in the inventory screen, with an Equip/Unequip button and a stats line. Gear changes cast distance, the catch zone, reel power, line strength, the hook window and rare-fish odds.
- **Reputation levels 0–10:** earned by discovering species, releasing fish, filling orders and selling (every ₱250). Level-ups unlock shop goods and show a message.
- **Debris:** at sea you sometimes hook twine, bamboo, wire or a shell instead of a fish.
- **New items:** Rattan and Fiberglass rods, two lines, two hooks, two reels, six materials, and cut bait (loved by reef fish and tuna), all with original icons.
- **Data:** `GearData`, `RecipeData`, `ShopData` and `ShopEntry` resources; `data/gear`, `data/recipes`, `data/shops`.
- **Code:** `ProgressionManager`; pure `Market`, `OrderBoard`, `ShopLogic`, `Crafting`, `Reputation` and `FishingStats` classes; `ShopMenu` scene.
- **Tests:** 71 unit tests (19 new) and a 55-check economy playthrough. Phase 1 (50/50) and Phase 2 (54/54) playthroughs still pass.

### Changed
- `EconomyManager` now runs the market, orders, shops, crafting and a transaction log, not just the wallet.
- Reputation moved from `FishingManager` to `ProgressionManager`. First catches of a species now give +1.
- Save format 3. Older saves are migrated (reputation moves over and the gear slots start empty).
- Fishing uses the combined stats of all equipped gear. The balance tool compares three setups.
- Talking to Aling Rosa, Ate Liza or Mang Tomas opens their shop.
- The inventory screen is wider, with the gear row at the bottom and bait in the header.

### Fixed
- Market demand is rounded to avoid tiny floating-point drift in prices.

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
