# Art Style Guide

ALON should look like a warm 16-bit game set on Philippine shores: readable first, atmospheric second, detailed third.

---

## 1. Technical standards

| Rule | Value |
|---|---|
| Base resolution | 640 × 360 |
| Tile size | 16 × 16 px |
| Character size | 16 × 24 px body on a 16 × 32 canvas (head can overlap the tile above) |
| Small fish icons | 16 × 16 |
| Large fish art (journal) | 32 × 32 or 48 × 32 |
| Filtering | Nearest only. No smoothing, no mipmaps |
| Scaling | Integer only. Never scale sprites by non-integer factors in scenes |
| Rotation | Avoid rotating pixel art at runtime. Draw rotated frames instead |
| Format | PNG, indexed or RGBA, no compression artifacts |

**Never** mix 3D renders, photos, vector art or emoji into final game art. Placeholders are allowed during development but must live in `assets/**/placeholder/` so they're easy to find and replace.

## 2. Perspective

Top-down with a slight 3/4 view: you see the tops and the south-facing fronts of objects. Light comes from the **top-left**. Shadows fall to the bottom-right and are drawn as a soft, darker, desaturated shape, not black.

## 3. Palette

A shared master palette keeps everything consistent. Draft swatches:

| Group | Colors |
|---|---|
| Deep sea | `#0d3f57` `#14607a` |
| Reef / turquoise | `#1b8a9a` `#3fb3c0` `#7fe0d6` |
| Sand | `#e8d39a` `#d4b574` `#b8955a` |
| Palm and foliage | `#2e6b3a` `#3f8f45` `#6fbf55` |
| Wood (bangka, docks, huts) | `#3a2412` `#5b3a1e` `#8a5a2b` `#c9a26a` |
| Nipa / thatch | `#a88a4a` `#d4b06a` |
| Accent (boat paint, flags) | `#d8433a` `#f2c14e` `#2f7fd0` |
| Sunset sky | `#e0724a` `#f29e4c` `#ffd56b` |
| Night | `#141a33` `#232a52` |
| Highlights / ink | `#f4e9cf` `#1a1420` |

Rules: at most 4–5 shades per material ramp. Shift hue as you go darker (toward blue or purple) and lighter (toward yellow), not just darker and lighter.

## 4. Outlines

- Characters, fish and interactive objects get a 1 px dark outline (a dark color from the sprite's own ramp, not pure black) so they read against busy backgrounds.
- Terrain tiles are unoutlined. Large props (huts, trees) use selective outlines.

## 5. Filipino visual identity

- **Bangka:** a narrow hull with bamboo **katig** (outriggers) on both sides, painted bands (red, yellow, blue), and a small sail or engine depending on tier.
- **Nipa hut (bahay kubo):** raised on stilts, thatched roof, woven sawali walls.
- **Docks:** rough planks and bamboo poles, lanterns.
- **Palengke:** striped tarps, ice trays of fish, hand-painted signs.
- **Sari-sari store:** a small window counter with hanging snack packets.
- **Nature:** coconut palms, mangroves, coral, quiet coves dotted with bangkas.
- **Signs and UI text** may use Filipino words. Keep them short and readable at 1× scale.

## 6. Animation

| Animation | Frames | FPS |
|---|---|---|
| Player walk (per direction) | 4 | 8 |
| Player idle | 2 | 3 |
| Cast | 4 | 10 |
| Reel loop | 2 | 6 |
| Water tiles | 4 | 4 |
| Palm sway | 3 | 3 |
| Fish (journal idle) | 2–4 | 4 |

Prefer a few strong frames over many weak ones.

## 7. Lighting and atmosphere

- Time of day uses a full-screen color tint (`CanvasModulate`) with soft light sources for lamps, windows and boat lanterns.
- Sunsets are a signature moment: warm oranges on water and sand.
- Rain darkens and desaturates slightly, with pixel rain particles.

## 8. UI

- Pixel fonts at their native size (8 px or 16 px), scaled by integers only.
- Panels use 9-slice textures with a wood-and-rattan frame inspired by woven banig patterns.
- Peso amounts always display with the ₱ symbol.
- Touch targets on mobile: at least 48 × 48 real screen points.

## 9. File organization

```
assets/sprites/player/        player_walk.png, player_cast.png ...
assets/sprites/fish/          fish_bangus.png ...
assets/sprites/npcs/          npc_mang_isko.png ...
assets/sprites/boats/         bangka_wooden.png ...
assets/tilesets/              baybay_ground.png, baybay_props.png ...
assets/animations/            SpriteFrames .tres files
assets/fonts/                 pixel fonts (check licenses)
assets/audio/music|sfx/
```
Name files `category_subject_variant.png` in snake_case. Every third-party asset must have its license recorded in `assets/CREDITS.md`.
