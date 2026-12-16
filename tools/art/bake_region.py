"""Bakes detailed, hand-painted-style art for a region map (Phase 4 visual upgrade).

Run from the repository root after the map generator:
    python3 tools/art/bake_region.py tools/maps/barangay_baybay.json

Reads the region's tile map (tools/maps/<id>.json) and writes, to
assets/regions/<id>/:
  ground.png   Land and the sea floor in full detail: dithered grass, sand,
               wet sand, dirt paths, flowers, pebbles, shells, seagrass, coral.
               Shorelines are organic (blurred and noise-warped tile edges).
  water.png    A data texture for shaders/water.gdshader (not meant to be seen):
               R = signed distance to the shore (0.5 = shore, >0.5 water),
               G = fresh water, B = deep sea.
  overlay.png  Things above the water: the dock planks and its shadow, lily pads.
  minimap.png  The ground with the water tinted by depth, for the journal map.

The tile map stays the source of truth for collision and fishing spots; the
baked edges never move more than a few pixels from the tile edges.
All art is original and generated here.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
T = 16
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0


def hexc(c: str) -> np.ndarray:
    c = c.lstrip("#")
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


THEMES = {
    "baybay": {
        "grass": ["#24502f", "#2e6b3a", "#3a8442", "#4b9a48", "#66b252", "#86c862"],
        "sand": ["#c7a76c", "#d6ba80", "#e4cd95", "#efdcaa", "#f6e9c4"],
        "wet": ["#9f8352", "#ae915d", "#bc9f69"],
        "dirt": ["#7a5834", "#8f6a3e", "#a57d4b", "#b8925c", "#c8a46c"],
        "mud": ["#4e3d26", "#5f4a2e", "#6f5835"],
        "seabed": ["#9c8a5c", "#ad9a68", "#bfab78", "#cfbc88"],
        "seagrass": ["#2d5a3c", "#3b7048", "#4f8a52"],
        "coral": ["#e86a5a", "#f29e4c", "#c95a9a", "#f2c14e", "#7fd0c8"],
        "flowers": ["#f4e9cf", "#f2c14e", "#e8574a", "#c86ad0", "#ffffff"],
        "coral_density": 0.35,
    },
    "kawayan": {  # Isla ng Kawayan: deep greens, muddy shores, seagrass instead of coral
        "grass": ["#1c4a28", "#255e32", "#2f763c", "#3d8c44", "#55a450", "#74bc5c"],
        "sand": ["#a89068", "#b8a076", "#c6ae84", "#d2bc92", "#dccaa2"],
        "wet": ["#7a6440", "#86704a", "#927c54"],
        "dirt": ["#6a4c2c", "#7a5834", "#8f6a3e", "#a57d4b", "#b8925c"],
        "mud": ["#3e3020", "#4e3d26", "#5f4a2e"],
        "seabed": ["#6a5a3a", "#7a6a44", "#8a7a50", "#9a8a5c"],
        "seagrass": ["#2a5a34", "#36703e", "#468a4a"],
        "coral": ["#c86a4a", "#a8a060"],
        "flowers": ["#f4e9cf", "#f2c14e", "#e8574a"],
        "coral_density": 0.1,
    },
    "parola": {  # Pulo ng Parola: grey windswept rock, pale shingle, a little coral
        "grass": ["#2a4a32", "#34583a", "#3f6a42", "#4f7c4c", "#64905a", "#7ca46a"],
        "sand": ["#a8a29a", "#b8b2a8", "#c6c0b6", "#d4cec4", "#e0dbd2"],
        "wet": ["#7a766e", "#86827a", "#928e86"],
        "dirt": ["#6a5a46", "#7a6a52", "#8a7a5e", "#9a8a6a", "#aa9a76"],
        "mud": ["#4a443a", "#5a5446", "#6a6452"],
        "seabed": ["#8a8a84", "#9a9a92", "#aaaaa0", "#babaae"],
        "seagrass": ["#2a5a4a", "#346a54", "#447a5e"],
        "coral": ["#e86a5a", "#f2c14e", "#7fd0c8"],
        "flowers": ["#f4e9cf", "#f2c14e", "#c86ad0"],
        "coral_density": 0.3,
    },
    "ulap": {  # Lawa ng Ulap: cool highland greens, dark soil, grey pebble shores
        "grass": ["#1f4030", "#27503a", "#2f5e42", "#3a6e4c", "#4a8058", "#5e9468"],
        "sand": ["#8a8a84", "#9a9a92", "#aaa9a0", "#bab9ae", "#c8c7bc"],
        "wet": ["#6a6a66", "#76766f", "#82827a"],
        "dirt": ["#5a4632", "#6a543c", "#7a6246", "#8a7052", "#9a805e"],
        "mud": ["#3a3a30", "#46463a", "#525244"],
        "seabed": ["#7a8a84", "#8a9a92", "#9aa8a0", "#a8b4ac"],
        "seagrass": ["#2d5a4c", "#3b6a58", "#4a7a64"],
        "coral": ["#8a9aa4", "#6a7a84", "#aab4b8"],
        "flowers": ["#ffffff", "#d8c8f0", "#ffd166"],
        "coral_density": 0.2,
    },
    "bahura": {  # Bahura ng Liwanag: white coral sand, sparse grass, the richest reef of all
        "grass": ["#2a5a38", "#346a40", "#3f7c48", "#4f9050", "#66a85c", "#84c06c"],
        "sand": ["#e0d8c4", "#ebe4d2", "#f3eee0", "#f9f6ec", "#fffdf6"],
        "wet": ["#c2b89e", "#ccc3aa", "#d6ceb6"],
        "dirt": ["#8a7a5e", "#9a8a6a", "#aa9a76", "#baaa86", "#cabb96"],
        "mud": ["#5a5446", "#6a6452", "#7a745e"],
        "seabed": ["#e0dcc8", "#ebe6d4", "#f2eedf", "#f8f5ea"],
        "seagrass": ["#2d7a5c", "#3b9068", "#4fa872"],
        "coral": ["#ff6f61", "#ffa94d", "#d65db1", "#ffd166", "#5ee0d0", "#9b7bea", "#7fe8a0", "#ff9ec4"],
        "flowers": ["#ffffff", "#ffd166", "#ff9ec4"],
        "coral_density": 1.5,
    },
    "verde": {  # Isla Verde: brighter sand, lusher grass, lots of coral
        "grass": ["#1f5230", "#2a6c3a", "#368a44", "#47a24c", "#62bb58", "#88d26a"],
        "sand": ["#d9c08a", "#e6cf9c", "#f0deb0", "#f7ebc8", "#fdf6e0"],
        "wet": ["#b39a6a", "#c2a974", "#cfb682"],
        "dirt": ["#7a5834", "#8f6a3e", "#a57d4b", "#b8925c", "#c8a46c"],
        "mud": ["#4e3d26", "#5f4a2e", "#6f5835"],
        "seabed": ["#c9b88a", "#d8c89a", "#e6d8ac", "#f0e4bd"],
        "seagrass": ["#2d6a4c", "#3b8058", "#4f9a62"],
        "coral": ["#ff6f61", "#ffa94d", "#d65db1", "#ffd166", "#5ee0d0", "#9b7bea"],
        "flowers": ["#ffffff", "#ffd166", "#ff6f61", "#d65db1", "#f7a8c4"],
        "coral_density": 1.0,
    },
}


# --- Noise and quantizing --------------------------------------------------------

def vnoise(h: int, w: int, cell: int, seed: int) -> np.ndarray:
    """Smooth value noise in [0, 1], feature size about `cell` pixels."""
    rng = np.random.default_rng(seed)
    gh, gw = h // cell + 3, w // cell + 3
    grid = rng.random((gh, gw)).astype(np.float32)
    img = Image.fromarray(grid, mode="F").resize((gw * cell, gh * cell), Image.BICUBIC)
    arr = np.asarray(img)[cell:cell + h, cell:cell + w]
    return np.clip(arr, 0.0, 1.0)


def fbm(h: int, w: int, seed: int, cells=(64, 24, 8), weights=(0.5, 0.3, 0.2)) -> np.ndarray:
    out = np.zeros((h, w), np.float32)
    for i, (c, wt) in enumerate(zip(cells, weights)):
        out += vnoise(h, w, c, seed + i * 101) * wt
    return out


def bayer(h: int, w: int) -> np.ndarray:
    return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]


def ramp_colors(value: np.ndarray, ramp: list[str], dither: np.ndarray, strength: float = 0.9) -> np.ndarray:
    """Maps values in [0, 1] to a palette ramp with ordered dithering (pixel-art look)."""
    cols = np.stack([hexc(c) for c in ramp])
    n = len(ramp)
    idx = np.floor(value * n + (dither - 0.5) * strength)
    idx = np.clip(idx, 0, n - 1).astype(np.int32)
    return cols[idx]


def organic(mask: np.ndarray, sigma: float, noise: np.ndarray, amp: float) -> np.ndarray:
    f = ndimage.gaussian_filter(mask.astype(np.float32), sigma)
    return (f + (noise - 0.5) * amp) > 0.5


# --- Small stamped details ---------------------------------------------------------

class Painter:
    def __init__(self, rgb: np.ndarray, rng: np.random.Generator):
        self.rgb = rgb
        self.h, self.w = rgb.shape[:2]
        self.rng = rng

    def px(self, x: int, y: int, color, alpha: float = 1.0) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            c = hexc(color) if isinstance(color, str) else np.asarray(color, np.float32)
            self.rgb[y, x] = self.rgb[y, x] * (1 - alpha) + c * alpha

    def darken(self, x: int, y: int, f: float) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.rgb[y, x] = self.rgb[y, x] * f

    def tuft(self, x: int, y: int, ramp: list[str]) -> None:
        dark, mid, light = ramp[0], ramp[2], ramp[-1]
        self.darken(x - 1, y + 1, 0.82); self.darken(x, y + 1, 0.82); self.darken(x + 1, y + 1, 0.82)
        self.px(x - 1, y, dark); self.px(x, y, mid); self.px(x + 1, y, dark)
        self.px(x - 1, y - 1, mid); self.px(x + 1, y - 2, mid); self.px(x, y - 2, light)
        if self.rng.random() < 0.5:
            self.px(x - 2, y - 1, mid); self.px(x + 2, y - 1, light)

    def flower(self, x: int, y: int, color: str, ramp: list[str]) -> None:
        self.px(x, y + 1, ramp[0]); self.px(x + 1, y + 2, ramp[1])
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            self.px(x + dx, y + dy, color)
        self.px(x, y, "#ffd56b" if color != "#f2c14e" and color != "#ffd166" else "#fff4d6")
        self.darken(x - 1, y + 1, 0.85)

    def pebble(self, x: int, y: int, light: str = "#c3c8d2", dark: str = "#6b6f7d") -> None:
        self.darken(x, y + 1, 0.7); self.darken(x + 1, y + 1, 0.7)
        self.px(x, y, dark); self.px(x + 1, y, light)
        if self.rng.random() < 0.4:
            self.px(x + 1, y - 1, light); self.px(x, y - 1, "#9aa0aa")

    def shell(self, x: int, y: int) -> None:
        self.darken(x, y + 1, 0.8); self.darken(x + 1, y + 1, 0.8)
        self.px(x, y, "#f4e9cf"); self.px(x + 1, y, "#f6d6c8"); self.px(x, y - 1, "#e8b8a0")
        if self.rng.random() < 0.5:
            self.px(x - 1, y, "#e9a98a")

    def starfish(self, x: int, y: int) -> None:
        for dx, dy in ((0, -2), (-2, 0), (2, 0), (-1, 2), (1, 2), (0, -1), (-1, 0), (1, 0), (0, 1), (0, 0)):
            self.px(x + dx, y + dy, "#e8743a")
        self.px(x, y, "#f2a65a")

    def seagrass(self, x: int, y: int, ramp: list[str]) -> None:
        height = int(self.rng.integers(3, 6))
        for k in range(height):
            sway = 1 if (k > 1 and self.rng.random() < 0.4) else 0
            self.px(x + sway, y - k, ramp[min(k // 2, len(ramp) - 1)])
        self.px(x + 2, y - 1, ramp[0]); self.px(x + 2, y - 2, ramp[1])

    def coral(self, x: int, y: int, color: str) -> None:
        c = hexc(color)
        dark = c * 0.7
        kind = int(self.rng.integers(0, 3))
        if kind == 0:  # branching
            for k in range(4):
                self.px(x, y - k, dark if k == 0 else c)
            self.px(x - 1, y - 2, c); self.px(x - 2, y - 3, c); self.px(x + 1, y - 1, c); self.px(x + 2, y - 2, c)
            self.px(x + 2, y - 3, np.minimum(c * 1.25, 255))
        elif kind == 1:  # brain / round
            for dy in range(-2, 1):
                for dx in range(-2, 3):
                    if dx * dx + (dy + 1) * (dy + 1) * 2 <= 5:
                        self.px(x + dx, y + dy, c if (dx + dy) % 2 else dark)
            self.px(x - 1, y - 2, np.minimum(c * 1.3, 255))
        else:  # fan
            for dx in range(-2, 3):
                self.px(x + dx, y - 2 - (1 if abs(dx) < 2 else 0), c)
            self.px(x, y, dark); self.px(x, y - 1, c); self.px(x - 1, y - 1, dark); self.px(x + 1, y - 1, dark)


# --- Baking -----------------------------------------------------------------------------

def tile_mask(rows: list[str], chars: str) -> np.ndarray:
    m = np.array([[ch in chars for ch in row] for row in rows], bool)
    return np.repeat(np.repeat(m, T, axis=0), T, axis=1)


def bake(json_path: str, theme_name: str | None = None) -> None:
    with open(json_path, encoding="utf-8") as f:
        data = json.load(f)
    rows: list[str] = data["ground"]
    region_id: str = data["id"]
    theme = THEMES[theme_name or data.get("theme", "baybay")]
    h, w = len(rows) * T, len(rows[0]) * T
    seed = sum(ord(c) for c in region_id) * 7919
    rng = np.random.default_rng(seed)
    dith = bayer(h, w)

    # Masks (tile-accurate) and organic versions for drawing.
    water_t = tile_mask(rows, "wWFdD")
    fresh_t = tile_mask(rows, "F")
    deep_t = tile_mask(rows, "W")
    grass_t = tile_mask(rows, "gf")
    path_t = tile_mask(rows, "p")
    flower_t = tile_mask(rows, "f")
    shell_t = tile_mask(rows, "h")
    dock_t = tile_mask(rows, "dD")

    n_edge = vnoise(h, w, 6, seed + 1)
    n_edge2 = vnoise(h, w, 10, seed + 2)
    water = organic(water_t, 8.0, n_edge, 0.3)
    land = ~water
    fresh = organic(fresh_t, 4.5, n_edge2, 0.3)
    grass = organic(grass_t, 4.5, vnoise(h, w, 5, seed + 3), 0.8) & land
    path = organic(path_t, 2.2, vnoise(h, w, 4, seed + 4), 0.55) & land & ~fresh

    dist_in = ndimage.distance_transform_edt(water)     # inside water: px to the nearest land
    dist_out = ndimage.distance_transform_edt(land)     # on land: px to the nearest water
    sea = water & ~organic(fresh_t, 6.0, n_edge2, 0.3)
    dist_to_sea = ndimage.distance_transform_edt(~sea)
    dist_to_fresh = ndimage.distance_transform_edt(~fresh)

    big = fbm(h, w, seed + 10)
    fine = vnoise(h, w, 3, seed + 11)
    rgb = np.zeros((h, w, 3), np.float32)

    # Sand (base for all land)
    v = 0.2 + big * 0.65 + (fine - 0.5) * 0.15
    rgb[:] = ramp_colors(v, theme["sand"], dith)
    # Wet sand by the sea, darker closer to the water.
    wet_v = np.clip(dist_to_sea / 9.0 + (fine - 0.5) * 0.4, 0, 1)
    wet = land & (dist_to_sea < 9)
    rgb[wet] = ramp_colors(wet_v, theme["wet"], dith)[wet]
    # Mud ring around fresh water.
    mud = land & (dist_to_fresh < 4)
    rgb[mud] = ramp_colors(np.clip(dist_to_fresh / 4.0 + (fine - .5) * .5, 0, 1), theme["mud"], dith)[mud]
    # Grass, with big soft patches of light and dark.
    gv = 0.1 + big * 0.8 + (fine - 0.5) * 0.18
    rgb[grass] = ramp_colors(gv, theme["grass"], dith)[grass]
    # Dirt paths: lighter in the middle where feet wear them down.
    path_core = ndimage.distance_transform_edt(path)
    pv = np.clip(0.2 + np.minimum(path_core, 8) / 12.0 + (fine - 0.5) * 0.35 + (big - 0.5) * 0.3, 0, 1)
    rgb[path] = ramp_colors(pv, theme["dirt"], dith)[path]

    # 3/4 view depth: a soft shadow under grass edges onto sand/paths, a lit rim on top.
    below = np.zeros_like(grass)
    below[2:, :] = grass[:-2, :]
    below1 = np.zeros_like(grass)
    below1[1:, :] = grass[:-1, :]
    lip = (below | below1) & ~grass & land
    rgb[lip] *= 0.78
    above = np.zeros_like(grass)
    above[:-1, :] = grass[1:, :]
    rim = grass & ~above
    rgb[rim] = np.minimum(rgb[rim] * 1.12 + 8, 255)
    # Path edges get a darker rut.
    path_edge = path & (path_core <= 1.0)
    rgb[path_edge] *= 0.86

    # Sea floor: seabed sand that gets darker with depth, seagrass and rocks.
    sv = np.clip(0.85 - np.minimum(dist_in, 80) / 110.0 + (big - 0.5) * 0.35 + (fine - 0.5) * 0.25, 0, 1)
    rgb[water] = ramp_colors(sv, theme["seabed"], dith)[water]
    pond_bed = water & fresh
    rgb[pond_bed] = ramp_colors(np.clip(0.6 - dist_in / 30 + (fine - .5) * .4, 0, 1), theme["mud"], dith)[pond_bed]

    paint = Painter(rgb, rng)

    def scatter(mask: np.ndarray, count: int, fn) -> None:
        ys, xs = np.nonzero(mask)
        if len(xs) == 0:
            return
        for i in rng.choice(len(xs), size=min(count, len(xs)), replace=False):
            fn(int(xs[i]), int(ys[i]))

    area = h * w / 1_000_000
    grass_inner = grass & (ndimage.distance_transform_edt(grass) > 3)
    scatter(grass_inner, int(2600 * area), lambda x, y: paint.tuft(x, y, theme["grass"]))
    # Flower clusters on flower tiles, a few loose ones elsewhere.
    def flower_cluster(x: int, y: int) -> None:
        color = theme["flowers"][int(rng.integers(0, len(theme["flowers"])))]
        for _ in range(int(rng.integers(2, 5))):
            paint.flower(x + int(rng.integers(-4, 5)), y + int(rng.integers(-3, 4)), color, theme["grass"])
    scatter(flower_t & grass_inner, int(160 * area), flower_cluster)
    scatter(grass_inner, int(120 * area), lambda x, y: paint.flower(
        x, y, theme["flowers"][int(rng.integers(0, len(theme["flowers"])))], theme["grass"]))
    # Clover-dark patches.
    scatter(grass_inner, int(700 * area), lambda x, y: (paint.darken(x, y, 0.85), paint.darken(x + 1, y, 0.85)))
    scatter(path & (path_core > 1), int(900 * area), lambda x, y: paint.pebble(x, y, "#c8a46c", "#6f5835"))
    scatter(land & ~grass & ~path & ~wet & ~mud, int(130 * area), lambda x, y: paint.pebble(x, y, "#e4cd95", "#a88a5a"))
    scatter(shell_t & land & ~grass, int(shell_t.sum() / (T * T) * 1.5), lambda x, y: paint.shell(x, y))
    scatter(land & ~grass & ~path & ~mud, int(220 * area), lambda x, y: paint.shell(x, y))
    scatter(wet & (dist_to_sea > 3), int(40 * area), lambda x, y: paint.starfish(x, y))
    # Seaweed washed up along the waterline.
    def wrack(x: int, y: int) -> None:
        for k in range(int(rng.integers(3, 7))):
            paint.px(x + k, y + (1 if k % 3 == 1 else 0), theme["seagrass"][k % 2])
    scatter(wet & (dist_to_sea < 4) & (dist_to_sea > 1), int(260 * area), wrack)
    # Footprints on the dry sand, a trail of pairs.
    for _ in range(int(14 * area)):
        ys, xs = np.nonzero(land & ~grass & ~path & ~wet & ~mud)
        if len(xs) == 0:
            break
        i = int(rng.integers(0, len(xs)))
        x, y = int(xs[i]), int(ys[i])
        dx, dy = (1 if rng.random() < .5 else -1) * int(rng.integers(3, 6)), int(rng.integers(-3, 4))
        for k in range(6):
            fx, fy = x + dx * k + (k % 2) * 2, y + dy * k // 2 + (k % 2) * 2
            if 0 <= fx < w - 1 and 0 <= fy < h and land[fy, fx] and not grass[fy, fx]:
                paint.darken(fx, fy, 0.88); paint.darken(fx + 1, fy, 0.88)

    shallow_floor = water & ~fresh & (dist_in > 4) & (dist_in < 70) & ~dock_t
    scatter(shallow_floor, int(1400 * area), lambda x, y: paint.seagrass(x, y, theme["seagrass"]))
    scatter(shallow_floor, int(500 * area), lambda x, y: paint.pebble(x, y, "#a6a08a", "#55584a"))
    # Coral gardens: fishing zones with a reef habitat, plus a sprinkle on shallow floor.
    for obj in data["objects"]:
        if obj.get("type") == "zone" and obj.get("habitat") == "reef":
            yy, xx = np.ogrid[:h, :w]
            zone = ((xx - obj["x"]) ** 2 + (yy - obj["y"]) ** 2 <= obj["radius"] ** 2) & water & ~fresh & (dist_in > 3)
            scatter(zone, int(zone.sum() / 55 * theme["coral_density"] + 30), lambda x, y: paint.coral(
                x, y, theme["coral"][int(rng.integers(0, len(theme["coral"])))]))
    scatter(shallow_floor, int(160 * area * theme["coral_density"]), lambda x, y: paint.coral(
        x, y, theme["coral"][int(rng.integers(0, len(theme["coral"])))]))

    # Decals: sprites drawn into the ground itself (things under the water, like a giant clam).
    for obj in data["objects"]:
        if obj.get("type") == "decal":
            decal = np.asarray(Image.open(os.path.join(ROOT, "assets/sprites/props", obj["sprite"] + ".png"))
                               .convert("RGBA")).astype(np.float32)
            dh, dw = decal.shape[:2]
            x0, y0 = int(obj["x"]) - dw // 2, int(obj["y"]) - dh // 2
            for yy in range(dh):
                for xx in range(dw):
                    a = decal[yy, xx, 3] / 255.0
                    if a > 0 and 0 <= y0 + yy < h and 0 <= x0 + xx < w:
                        rgb[y0 + yy, x0 + xx] = rgb[y0 + yy, x0 + xx] * (1 - a) + decal[yy, xx, :3] * a

    out_dir = os.path.join(ROOT, "assets", "regions", region_id)
    os.makedirs(out_dir, exist_ok=True)
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").save(os.path.join(out_dir, "ground.png"))

    # Minimap (journal): the ground with the sea and ponds tinted by depth.
    depth = np.clip(dist_in / 80.0 + ndimage.gaussian_filter(deep_t.astype(np.float32), 18.0) * 0.55, 0, 1)
    sea_cols = np.stack([hexc(c) for c in ("#7fe0d6", "#3fb3c0", "#1b8a9a", "#14607a", "#0d3f57")])
    idx = np.clip((depth * 5 + (dith - 0.5) * 0.5).astype(np.int32), 0, 4)
    water_rgb = sea_cols[idx]
    pond_rgb = np.broadcast_to(hexc("#3f8f7a"), water_rgb.shape)
    mini = rgb.copy()
    clarity = np.clip(0.55 + depth * 0.45, 0, 1)[..., None]
    mini[water] = (mini * (1 - clarity) + water_rgb * clarity)[water]
    mini[water & fresh] = (rgb * 0.35 + pond_rgb * 0.65)[water & fresh]
    shore = water & (dist_in < 2.5) & ~fresh
    mini[shore] = hexc("#e9fbf7")
    Image.fromarray(np.clip(mini, 0, 255).astype(np.uint8), "RGB").save(os.path.join(out_dir, "minimap.png"))

    # Water data texture.
    sd = np.where(water, dist_in, -dist_out).astype(np.float32)
    r = np.clip(0.5 + sd / 128.0, 0, 1)
    # Fresh water and the land right around it (so no sea surf is drawn on pond banks).
    g = ((dist_to_fresh < 10) | fresh).astype(np.float32)
    deep_soft = ndimage.gaussian_filter(deep_t.astype(np.float32), 18.0)
    b = np.clip(deep_soft * 1.3, 0, 1)
    data_img = (np.stack([r, g, b], axis=-1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(data_img, "RGB").save(os.path.join(out_dir, "water.png"))

    # Overlay: the dock and lily pads.
    over = np.zeros((h, w, 4), np.float32)

    def opx(x: int, y: int, color, a: float = 255) -> None:
        if 0 <= x < w and 0 <= y < h:
            c = hexc(color) if isinstance(color, str) else color
            over[y, x, :3] = c
            over[y, x, 3] = a

    ys, xs = np.nonzero(dock_t)
    if len(xs):
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        # Shadow on the water to the right and below.
        for y in range(y0 + 3, y1 + 6):
            for x in range(x0 + 2, x1 + 5):
                if not dock_t[min(y, h - 1), min(x, w - 1)] and 0 <= y < h and 0 <= x < w:
                    over[y, x] = (10, 30, 40, 90)
        wood = ["#5b3a1e", "#6e4724", "#8a5a2b", "#9c6a35", "#b07e44"]
        plank_noise = vnoise(h, w, 3, seed + 40)
        for y in range(y0, y1 + 1):
            row = (y - y0) // 4
            within = (y - y0) % 4
            shift = (row * 37) % 11
            for x in range(x0, x1 + 1):
                if not dock_t[y, x]:
                    continue
                base = 2 + ((row * 7) % 3 == 0) - ((row * 5) % 4 == 0)
                tone = base + (1 if plank_noise[y, x] > 0.68 else 0) - (1 if plank_noise[y, x] < 0.3 else 0)
                color = wood[max(0, min(4, tone))]
                if within == 0:
                    color = wood[min(4, tone + 1)]
                if within == 3:
                    color = wood[0]
                if (x - x0 + shift) % 16 == 0 and within != 3:
                    color = wood[0]  # plank seams
                opx(x, y, color)
            if within == 1:  # nails
                opx(x0 + 3, y, "#3a2412"); opx(x1 - 3, y, "#3a2412")
        # Posts every 24 px down both sides, wrapped with rope.
        for y in range(y0 + 6, y1 + 1, 24):
            for x in (x0 - 1, x1 - 2):
                for yy in range(y - 1, y + 5):
                    for xx in (x, x + 1, x + 2):
                        opx(xx, yy, "#3a2412" if xx == x + 2 else "#5b3a1e")
                opx(x, y - 2, "#8a5a2b"); opx(x + 1, y - 2, "#9c6a35"); opx(x + 2, y - 2, "#5b3a1e")
                for xx in (x, x + 1, x + 2):
                    opx(xx, y + 1, "#d4b06a"); opx(xx, y + 2, "#a88a4a")
        # Side beams.
        for y in range(y0, y1 + 1):
            if dock_t[y, x0]:
                opx(x0, y, "#3a2412")
            if dock_t[y, x1]:
                opx(x1, y, "#2a1a0d")
        for x in range(x0, x1 + 1):
            opx(x, y1, "#2a1a0d"); opx(x, y1 - 1, "#3a2412")

    pond_inner = fresh & (dist_in > 6)
    pys, pxs = np.nonzero(pond_inner)
    for _ in range(int(len(pxs) / 260) + (3 if len(pxs) else 0)):
        i = int(rng.integers(0, len(pxs)))
        cx, cy = int(pxs[i]), int(pys[i])
        rad = int(rng.integers(2, 4))
        for yy in range(-rad, rad + 1):
            for xx in range(-rad - 1, rad + 2):
                if (xx / (rad + 1)) ** 2 + (yy / rad) ** 2 <= 1 and not (xx > 0 and abs(yy) <= 0 and xx < rad):
                    opx(cx + xx, cy + yy, "#3f8f45" if (xx + yy) % 3 else "#2e6b3a")
        opx(cx - 1, cy - rad + 1, "#6fbf55")
        if rng.random() < 0.4:
            opx(cx, cy - 1, "#f7a8c4"); opx(cx - 1, cy - 1, "#f4e9cf"); opx(cx + 1, cy - 1, "#f4e9cf")
            opx(cx, cy - 2, "#f7a8c4")
    Image.fromarray(np.clip(over, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(out_dir, "overlay.png"))
    print(f"baked assets/regions/{region_id}/ (ground, water, overlay) {w}x{h}")


if __name__ == "__main__":
    for path in sys.argv[1:] or ["tools/maps/barangay_baybay.json"]:
        bake(os.path.join(ROOT, path) if not os.path.isabs(path) else path)
