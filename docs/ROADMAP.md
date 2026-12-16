# Roadmap

Development follows milestones. Each phase ends with a runnable project, passing tests and an updated CHANGELOG. The next phase starts only after review.

---

## Phase 0 — Project foundation ✅ (v0.0.1)
- [x] Inspect the development environment
- [x] Create the Godot 4.7 project (640×360, nearest filtering, integer scaling, Compatibility renderer)
- [x] Define input actions for PC controls
- [x] Establish the folder structure
- [x] Write the documentation set (README, GDD, architecture, systems, art guide, roadmap, changelog)
- [x] Add a headless test runner and project-settings tests
- [x] Initialize Git with a Godot `.gitignore`
- [x] Publish to a private GitHub repository (navinskyy/alon-buhay-mangingisda)
- [x] Import the project in Godot 4.7.2, boot it, and run the tests (5/5 passing)

## Phase 1 — Barangay Baybay, first playable ✅ (v0.1.0)
- [x] Placeholder tileset and the Barangay Baybay map (village, beach, dock, shallow water)
- [x] Player movement, collision, animation
- [x] Camera follow with map limits
- [x] Interaction system (`Interactable` component, context button)
- [x] Basic HUD (money, time placeholder, context prompt)
- [x] Bangka: boarding, rowing, disembarking at the dock
- [x] Mobile touch controls (virtual joystick, interact button)
- [x] SceneManager, SaveManager (slots, autosave, versioning), AudioManager
- [x] Main menu, pause menu, settings
- [x] Six villagers with greetings (Mang Isko, Aling Rosa, Ate Liza, Junjun, Kapitana Elena, Mang Tomas)

## Phase 2 — Fishing ✅ (v0.2.0)
- [x] `FishData` resource and the 8 initial species (+ bait and rod data)
- [x] Fishing spots: water-tile habitats, `FishingZone` reef, village pond
- [x] Casting, bite detection, reeling minigame (balanced with a simulation tool)
- [x] Fish generation (weight, size, quality)
- [x] Catch results, keep/release, protected and undersized fish, reputation
- [x] Inventory, boat storage, bait selection, freshness
- [x] Game clock (needed for fish hours and freshness)

## Phase 3 — Economy ✅ (v0.3.0)
- [x] Aling Rosa's fish market: selling, market demand, fish of the day, sell from the bangka
- [x] Daily NPC orders with rewards and reputation
- [x] Shops: Ate Liza (bait, twine, buys shells) and Mang Tomas (materials, gear)
- [x] Crafting at Mang Tomas's workshop (rods, lines, hooks, reels, cut bait)
- [x] Equipment: rod, line, hook and reel slots that change fishing stats
- [x] Reputation levels 0–10 that unlock shop stock and recipes
- [x] Debris catches at sea (free crafting materials)
- [x] Transaction log, save format 3 with migration
- Moved to Phase 4: Junjun's shop (boat parts and fuel), which belongs with boat upgrades

## Phase 4 — Expansion (v0.4.0, first slice ✅)
- [x] Visual upgrade: baked detailed region art, animated water, 18 new props, swaying plants, critters, redrawn villagers
- [x] Day/night cycle with night lights; weather (clear, cloudy, rain, storm) with visuals, sound and fishing effects; sleeping
- [x] Junjun's boat shed: motor and fuel, storage rack, icebox, reinforced outrigger
- [x] Isla Verde, the sea route to it, two islanders and five island species
- [x] Quests (7-quest storyline), HUD tracker, villager hours and moods
- [x] Journal: fish, quests, map, achievements
- [x] Smooth animation pass (v0.5.0): interpolated motion and camera, 8-frame walks, breathing idles, effects, wildlife, menu motion
- [x] Discoveries: 14 places to find across the islands (v0.5.0)
- [x] Isla ng Kawayan (mangroves, motor route) and Pulo ng Parola (lighthouse, deep sea) (v0.5.0)
- [ ] Walking NPC schedules (villagers currently appear and disappear at their hours)

## Phase 5 — The story and life in the islands ✅ (v0.6.0)
- [x] Original soundtrack: a track per island, day and night, plus title, fiesta and ending
- [x] First-time tutorial with Mang Isko
- [x] Main story: Lolo's logbook, the three lights, Bahura ng Liwanag, the Haring Liwanag, epilogue and credits
- [x] Cooking at the kalan: 6 dishes, ingredients, meal buffs
- [x] Fiesta every 7th day and the Paligsahan fishing tournament
- [x] Friendships: hearts, daily chats, gifts, thank-you presents, journal Friends tab
- [x] House renovations (porch, bahay na bato) and the trophy shelf
- [x] Bantay, the adoptable aspin
- [x] Lawa ng Ulap: the misty crater-lake island with freshwater fish and Lolo Ambo
- [x] Bigger boats: the lantsa and the basnig

## Phase 6 — Polish and release
- [ ] Playtesting and balance (prices, rival catches, bite odds)
- [ ] Android export and touch polish

## Later
- Android export and touch polish, then iOS
- Filipino language option
- Soundtrack and ambient audio pass
- Multiplayer exploration (shared islands, co-op, trading, tournaments), only after single-player is complete
