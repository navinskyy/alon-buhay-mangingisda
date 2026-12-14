# Tools

Scripts that generate ALON's placeholder content. Everything they produce is original and committed, so you only need to run them when changing the placeholder art, sound or map.

| Script | Needs | Produces |
|---|---|---|
| `art/generate_art.py` | Python 3 + Pillow | Tiles, props, characters, bangka, UI images, the "ALON Pixel" bitmap font |
| `art/font_glyphs.py` | (data) | Glyph shapes for the font |
| `art/generate_audio.py` | Python 3 + NumPy | Sound effects and the wave ambience |
| `maps/barangay_baybay.py` | Python 3 | `maps/barangay_baybay.json` (ground grid + object placements) |
| `build/build_world.gd` | Godot 4.7 | TileSet, SpriteFrames, prop scenes, NPC data, UI theme, audio buses, and `scenes/world/barangay_baybay.tscn` |
| `build/build_content.gd` | Godot 4.7 | Fish, bait, rod, material, gear, recipe and shop data in `data/`. **Skips files that already exist** unless run with `-- --force` |
| `balance/reeling_balance.tscn` | Godot 4.7 | Prints catch rates and fight lengths per fish for a casual and a good simulated player, with three equipment setups |

## Full rebuild

From the repository root:

```bash
python3 tools/art/generate_art.py
python3 tools/art/generate_audio.py
python3 tools/maps/barangay_baybay.py
godot --headless --path . --import
godot --headless --path . --script res://tools/build/build_content.gd
godot --headless --path . --script res://tools/build/build_world.gd
godot --headless --path . --import

# Optional: reeling minigame balance report
godot --headless --path . res://tools/balance/reeling_balance.tscn
```

## Important

- `build_world.gd` **overwrites** the files it generates (listed at the top of the script). Don't hand-edit those files until this pipeline is retired.
- When final hand-drawn art arrives, keep the same file names and frame layouts (documented in `generate_art.py`) and the game picks it up without code changes. The map will then be edited directly in the Godot editor.
