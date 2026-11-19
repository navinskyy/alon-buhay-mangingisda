# ALON: Buhay Mangingisda 🎣

> *Alon* — wave. *Buhay mangingisda* — the life of a fisherman.

**ALON: Buhay Mangingisda** is a Filipino-inspired 2D pixel-art open-world fishing and exploration simulator built with Godot.

You start in Barangay Baybay with ₱100, a bamboo rod and an old wooden bangka. You fish the reefs, lakes, mangroves and open sea of a fictional Philippine archipelago, sell your catch at the palengke, improve your gear and boats, and work toward becoming one of the most respected fishermen in the islands.

---

## Features (planned)

- **Fishing minigame.** Cast, wait for the bite, then reel against each fish's own behavior.
- **Data-driven fish.** Filipino and English names, rarity, size and weight ranges, bait, location, time of day and weather preferences.
- **Conservation rules.** Protected species must be released, and catching them carries consequences.
- **Living economy.** Prices in Philippine pesos (₱), market demand that shifts over time, and NPC orders.
- **Crafting and upgrades.** Rods, lines, hooks, reels, bait, and four classes of boat from the wooden bangka to a deep-sea vessel.
- **An archipelago to explore.** Seven regions, each with its own fish, NPCs, quests and atmosphere.
- **Day/night cycle and weather** that change which fish appear.
- **A fish journal, reputation and achievements.**
- **Save system.** Multiple slots, autosave, versioned save data and backups.
- **PC and mobile controls.** Keyboard and mouse, plus a touch layout with a virtual joystick.

## Technology

| | |
|---|---|
| Engine | Godot 4.7 (stable) |
| Language | GDScript (fully type-annotated) |
| Renderer | Compatibility (OpenGL) for broad PC and mobile support |
| Base resolution | 640 × 360, 16 × 16 tiles, integer scaling, nearest filtering |
| Targets | Windows (first), Android (second), iOS (later) |
| Dependencies | None beyond Godot. Runs fully offline. |

## Getting started

1. Install **Godot 4.7** (standard build, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Clone the repository:
   ```bash
   git clone https://github.com/navinskyy/alon-buhay-mangingisda.git
   ```
3. Open Godot, choose **Import**, and select `project.godot` in the cloned folder.
4. Press **F5** to run.

### Running the tests

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The runner exits with code `0` when every test passes, so it can be used in CI.

### Controls (PC)

| Key | Action |
|---|---|
| W A S D / arrows | Move |
| E | Interact |
| Left click / Space | Cast and fishing actions |
| I | Inventory |
| M | Map |
| J | Fish journal |
| Esc | Pause |

All input goes through Godot InputMap actions, so controls can be remapped.

## Development status

**Phase 0 — Project foundation (complete).** Project setup, rendering configuration, folder structure, documentation and test runner. Verified on Godot 4.7.2: the project imports cleanly, boots without errors, and all tests pass. Nothing is playable yet beyond a boot screen.

## Roadmap

| Phase | Focus |
|---|---|
| 0 | Project foundation ✅ |
| 1 | Barangay Baybay: movement, collision, camera, HUD, interaction, boarding the bangka |
| 2 | Fishing: fish data, casting, bites, reeling, catch results, inventory |
| 3 | Economy: market, selling, shops, crafting, upgrades |
| 4 | Expansion: new regions, day/night, weather, NPCs, quests, boat upgrades |

See [docs/ROADMAP.md](docs/ROADMAP.md) for the full milestone list.

## Documentation

- [Game Design Document](docs/GDD.md)
- [Technical Architecture](docs/TECHNICAL_ARCHITECTURE.md)
- [Game Systems](docs/GAME_SYSTEMS.md)
- [Art Style Guide](docs/ART_STYLE_GUIDE.md)
- [Roadmap](docs/ROADMAP.md)
- [Changelog](CHANGELOG.md)

## Screenshots

*Coming in Phase 1.*

## Credits

- Game design and direction: the ALON team
- Built with [Godot Engine](https://godotengine.org) (MIT license)

The setting, characters and places are fictional and inspired by Filipino coastal communities. Real-world conservation rules are simplified for gameplay.

## License

**All rights reserved.** © 2026 navinskyy. This is a private project. No part of it may be copied, modified or distributed without written permission. See [LICENSE](LICENSE).
