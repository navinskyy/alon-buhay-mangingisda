# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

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
