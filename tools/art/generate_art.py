"""Generates ALON's original placeholder pixel art.

Run from the repository root:
    python3 tools/art/generate_art.py

Everything here is drawn procedurally so the art is 100% original and
reproducible. Outputs go to assets/. Re-running overwrites the PNGs.
Placeholder art follows docs/ART_STYLE_GUIDE.md and is meant to be replaced
by hand-drawn final art later (same file names and frame layouts).
"""
from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from font_glyphs import BASELINE, CELL_HEIGHT, G, SPACE_ADVANCE  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# ----------------------------------------------------------------------------
# Palette (docs/ART_STYLE_GUIDE.md)
# ----------------------------------------------------------------------------
P = {
    "deep0": "#0d3f57", "deep1": "#14607a",
    "reef0": "#1b8a9a", "reef1": "#3fb3c0", "reef2": "#7fe0d6",
    "sand0": "#e8d39a", "sand1": "#d4b574", "sand2": "#b8955a",
    "leaf0": "#2e6b3a", "leaf1": "#3f8f45", "leaf2": "#6fbf55",
    "wood0": "#3a2412", "wood1": "#5b3a1e", "wood2": "#8a5a2b", "wood3": "#c9a26a",
    "nipa0": "#a88a4a", "nipa1": "#d4b06a",
    "red": "#d8433a", "yellow": "#f2c14e", "blue": "#2f7fd0",
    "sun0": "#e0724a", "sun1": "#f29e4c", "sun2": "#ffd56b",
    "night0": "#141a33", "night1": "#232a52",
    "cream": "#f4e9cf", "ink": "#1a1420",
    "grey0": "#4a4e5a", "grey1": "#6b6f7d", "grey2": "#9aa0aa", "grey3": "#c3c8d2",
    "wall": "#e6dccb", "foam": "#e9fbf7",
}


def rgba(c: str | tuple, a: int = 255) -> tuple[int, int, int, int]:
    if isinstance(c, tuple):
        return c if len(c) == 4 else (*c, a)
    c = P.get(c, c)
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def shade(c, f: float) -> tuple[int, int, int, int]:
    """Darken (f<1) with a slight hue shift toward purple, or lighten (f>1) toward yellow."""
    r, g, b, a = rgba(c)
    if f < 1:
        r, g, b = r * f, g * f * 0.97, b * f + (1 - f) * 18
    else:
        k = f - 1
        r, g, b = r + (255 - r) * k, g + (255 - g) * k, b + (235 - b) * k * 0.8
    return (max(0, min(255, int(r))), max(0, min(255, int(g))), max(0, min(255, int(b))), a)


class Canvas:
    def __init__(self, w: int, h: int):
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.w, self.h = w, h

    def px(self, x: int, y: int, c, a: int = 255) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((int(x), int(y)), rgba(c, a))

    def rect(self, x: int, y: int, w: int, h: int, c, a: int = 255) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, c, a)

    def hline(self, x0: int, x1: int, y: int, c) -> None:
        for x in range(min(x0, x1), max(x0, x1) + 1):
            self.px(x, y, c)

    def vline(self, x: int, y0: int, y1: int, c) -> None:
        for y in range(min(y0, y1), max(y0, y1) + 1):
            self.px(x, y, c)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, c, a: int = 255) -> None:
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                    self.px(x, y, c, a)

    def line(self, x0: int, y0: int, x1: int, y1: int, c, a: int = 255) -> None:
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.px(x0, y0, c, a)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def get(self, x: int, y: int) -> tuple[int, int, int, int]:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.img.getpixel((x, y))
        return (0, 0, 0, 0)

    def outline(self, factor: float = 0.45) -> None:
        """Adds a 1px outline (a dark tone of the neighbor) around fully opaque pixels."""
        src = self.img.copy()
        for y in range(self.h):
            for x in range(self.w):
                if src.getpixel((x, y))[3] == 255:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and src.getpixel((nx, ny))[3] == 255:
                        self.img.putpixel((x, y), shade(src.getpixel((nx, ny)), factor))
                        break

    def paste(self, other: "Canvas", x: int, y: int) -> None:
        self.img.alpha_composite(other.img, (x, y))

    def save(self, rel: str) -> None:
        path = os.path.join(ROOT, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.img.save(path)
        print("wrote", rel)


def shadow(c: Canvas, cx: float, cy: float, rx: float, ry: float, a: int = 70) -> None:
    c.ellipse(cx, cy, rx, ry, "ink", a)


# ----------------------------------------------------------------------------
# Tiles
# ----------------------------------------------------------------------------
TILE = 16
N, E, S, W = 1, 2, 4, 8


def noise_tile(base: str, specks: list[tuple[str, int]], seed: int) -> Canvas:
    rnd = random.Random(seed)
    c = Canvas(TILE, TILE)
    c.rect(0, 0, TILE, TILE, base)
    for color, count in specks:
        for _ in range(count):
            c.px(rnd.randrange(TILE), rnd.randrange(TILE), color)
    return c


def grass_tile(v: int, flowers: bool = False) -> Canvas:
    c = noise_tile("leaf1", [("leaf0", 10), ("leaf2", 5)], 100 + v)
    rnd = random.Random(200 + v)
    for _ in range(2):  # little tufts
        x, y = rnd.randrange(1, 14), rnd.randrange(3, 15)
        c.px(x, y, "leaf0"); c.px(x + 1, y - 1, "leaf0"); c.px(x + 2, y, "leaf0")
        c.px(x + 1, y - 2, "leaf2")
    if flowers:
        for color in ("cream", "yellow", "red"):
            x, y = rnd.randrange(1, 14), rnd.randrange(1, 14)
            c.px(x, y + 1, "leaf0")
            c.px(x - 1, y, color); c.px(x + 1, y, color); c.px(x, y - 1, color); c.px(x, y + 1, color)
            c.px(x, y, "yellow" if color != "yellow" else "cream")
    return c


def sand_tile(v: int, shells: bool = False) -> Canvas:
    c = noise_tile("sand0", [("sand1", 12), ("cream", 5)], 300 + v)
    if shells:
        c.px(4, 10, "cream"); c.px(5, 10, "cream"); c.px(5, 9, "sun1")
        c.px(11, 4, "cream"); c.px(12, 5, "cream"); c.px(11, 5, "grey3")
    return c


def path_tile(v: int) -> Canvas:
    return noise_tile("sand2", [("wood3", 10), ("wood2", 7), ("sand1", 6)], 400 + v)


WAVES = [(1, 3, 4), (9, 6, 3), (4, 11, 5), (12, 13, 3)]


def water_tile(frame: int, deep: bool, fresh: bool = False) -> Canvas:
    base, mid, hi = ("deep1", "reef0", "reef1") if deep else ("reef1", "reef0", "reef2")
    if fresh:
        base, mid, hi = "#3f8f7a", "#2e6b5a", "#8fd0b0"
    c = noise_tile(base, [(mid, 6)], 500 + (1 if deep else 0) + (2 if fresh else 0))
    for i, (x, y, ln) in enumerate(WAVES):
        shift = (frame * 2 + i) % 16 if i % 2 == 0 else (16 - frame * 2 + i) % 16
        for k in range(ln):
            c.px((x + shift + k) % 16, y, hi)
        c.px((x + shift + 1) % 16, y - 1, hi if not deep else mid)
    return c


def dock_tile(end: bool) -> Canvas:
    c = Canvas(TILE, TILE)
    for row in range(0, 16, 4):  # planks run across (east-west)
        c.rect(0, row, 16, 4, "wood2")
        c.hline(0, 15, row, "wood3")
        c.hline(0, 15, row + 3, "wood1")
        c.px((row * 5) % 13 + 1, row + 1, "wood1")
        c.px((row * 7) % 11 + 3, row + 2, "wood1")
    c.vline(0, 0, 15, "wood1"); c.vline(15, 0, 15, "wood0")
    if end:
        for x in (1, 13):
            c.rect(x, 12, 2, 4, "wood0"); c.px(x, 12, "wood1")
        c.hline(0, 15, 15, "wood0")
    return c


def overlay_tile(mask: int, kind: str) -> Canvas:
    c = Canvas(TILE, TILE)
    rnd = random.Random(900 + mask)
    sides = [s for s in (N, E, S, W) if mask & s]

    def put(side: int, i: int, d: int, color, a: int = 255) -> None:
        # i = position along the edge, d = depth into the tile
        if side == N:
            c.px(i, d, color, a)
        elif side == S:
            c.px(i, 15 - d, color, a)
        elif side == W:
            c.px(d, i, color, a)
        else:
            c.px(15 - d, i, color, a)

    for side in sides:
        for i in range(16):
            if kind == "foam":
                depth = 2 + (1 if (i * 7 + side) % 5 == 0 else 0)
                for d in range(depth):
                    put(side, i, d, "foam", 235 if d < 2 else 170)
                if (i + side) % 3:
                    put(side, i, depth, "reef2", 200)
            elif kind == "grass":
                depth = 2 + (i * 5 + side * 3) % 3
                for d in range(depth):
                    put(side, i, d, "leaf1" if d < depth - 1 else "leaf0")
                if i % 4 == 1:
                    put(side, i, depth, "leaf0")
            elif kind == "deep":
                for d in range(4):
                    if d == 0 or (d == 1 and (i + d) % 2 == 0) or (d == 2 and i % 3 == 0) or (d == 3 and i % 5 == 2):
                        put(side, i, d, "reef0")
    del rnd
    return c


def build_tileset() -> None:
    atlas = Canvas(16 * TILE, 5 * TILE)
    row0 = [grass_tile(0), grass_tile(1), grass_tile(2), grass_tile(3),
            grass_tile(4, True), grass_tile(5, True), path_tile(0), path_tile(1),
            sand_tile(0), sand_tile(1), sand_tile(2), sand_tile(3), sand_tile(4, True),
            dock_tile(False), dock_tile(True)]
    for i, t in enumerate(row0):
        atlas.paste(t, i * TILE, 0)
    for f in range(4):
        atlas.paste(water_tile(f, False), f * TILE, TILE)
        atlas.paste(water_tile(f, True), (4 + f) * TILE, TILE)
        atlas.paste(water_tile(f, False, True), (8 + f) * TILE, TILE)
    for mask in range(16):
        atlas.paste(overlay_tile(mask, "foam"), mask * TILE, 2 * TILE)
        atlas.paste(overlay_tile(mask, "grass"), mask * TILE, 3 * TILE)
        atlas.paste(overlay_tile(mask, "deep"), mask * TILE, 4 * TILE)
    atlas.save("assets/tilesets/baybay_tiles.png")


# ----------------------------------------------------------------------------
# Props
# ----------------------------------------------------------------------------
def thatch_roof(c: Canvas, x0: int, x1: int, y_top: int, y_bot: int, inset: int,
                base="nipa1", dark="nipa0", seed: int = 1) -> None:
    rnd = random.Random(seed)
    h = y_bot - y_top
    for y in range(y_top, y_bot + 1):
        t = (y - y_top) / max(1, h)
        lx = round(x0 + inset * (1 - t))
        rx = round(x1 - inset * (1 - t))
        for x in range(lx, rx + 1):
            col = base
            if (x * 3 + y * 7 + rnd.randrange(3)) % 5 == 0:
                col = dark
            if x > (lx + rx) // 2 + (rx - lx) // 4:
                col = shade(col, 0.88)
            c.px(x, y, col)
    for x in range(x0, x1 + 1):  # ragged eave
        for d in range(1 + (x * 7) % 3):
            c.px(x, y_bot + d, dark)
    c.hline(x0 + inset, x1 - inset, y_top, shade(dark, 0.8))


def sawali(c: Canvas, x0: int, y0: int, w: int, h: int, base="wood3", dark="nipa0") -> None:
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            bx, by = (x - x0) // 3, (y - y0) // 3
            horiz = (bx + by) % 2 == 0
            on_line = ((y - y0) % 3 == 2) if horiz else ((x - x0) % 3 == 2)
            c.px(x, y, dark if on_line else base)


def nipa_hut(roof_seed: int = 1) -> Canvas:
    c = Canvas(64, 64)
    c.rect(4, 58, 56, 4, "ink", 60)
    for x in (8, 22, 40, 54):
        c.rect(x, 48, 3, 12, "wood1"); c.px(x, 48, "wood2")
    c.rect(5, 46, 54, 3, "wood1")
    sawali(c, 6, 28, 52, 18)
    c.rect(6, 28, 52, 2, "wood1"); c.vline(6, 28, 46, "wood1"); c.vline(57, 28, 46, "wood1")
    c.rect(14, 31, 10, 15, "wood0"); c.vline(13, 31, 46, "wood1"); c.vline(24, 31, 46, "wood1")
    c.rect(36, 32, 15, 9, "wood0")
    c.rect(34, 30, 19, 2, "wood2"); c.hline(34, 52, 29, "wood3")
    c.vline(36, 32, 40, "wood1"); c.vline(43, 32, 40, "wood1"); c.vline(50, 32, 40, "wood1")
    for y in range(49, 62, 3):
        c.hline(14, 23, y, "nipa1")
    c.vline(14, 48, 62, "nipa0"); c.vline(23, 48, 62, "nipa0")
    thatch_roof(c, 0, 63, 3, 28, 13, seed=roof_seed)
    c.outline()
    return c


def house_porch() -> Canvas:
    """Lolo's hut, renovated: a fresh roof, a bamboo porch rail, flower pots and a lantern."""
    c = nipa_hut(3)
    for x0, x1 in ((4, 12), (26, 60)):  # porch rail along the front
        c.hline(x0, x1, 44, "nipa1"); c.hline(x0, x1, 45, "nipa0")
        for x in range(x0, x1 + 1, 4):
            c.vline(x, 44, 49, "nipa1")
    for (x, col) in ((30, "red"), (44, "#ff9ec4"), (52, "yellow")):  # potted flowers on the porch
        c.rect(x, 41, 4, 3, "#a8582e"); c.px(x + 1, 40, "leaf2"); c.px(x + 2, 39, col); c.px(x + 1, 39, col)
    c.vline(27, 30, 34, "wood1"); c.rect(26, 35, 3, 4, "#f2c14e"); c.px(27, 36, "#fff3c0")  # lantern
    c.outline()
    return c


def house_bato() -> Canvas:
    """Bahay na bato: a stone ground floor, a wooden upper storey with capiz windows, a tiled roof."""
    c = Canvas(64, 64)
    c.rect(4, 60, 56, 3, "ink", 60)
    for y in range(42, 61):  # stone ground floor
        for x in range(5, 59):
            block = ((x + (4 if (y // 4) % 2 else 0)) // 8, y // 4)
            col = "grey2" if (block[0] + block[1]) % 3 else "grey3"
            if x % 8 == (0 if (y // 4) % 2 == 0 else 4) or y % 4 == 0:
                col = "grey1"
            c.px(x, y, col)
    c.rect(26, 47, 12, 13, "wood0"); c.rect(26, 46, 12, 1, "wood1")  # arched door
    c.vline(32, 47, 59, "wood1"); c.px(30, 53, "sun1"); c.px(34, 53, "sun1")
    c.rect(3, 40, 58, 3, "wood1"); c.hline(3, 60, 40, "wood2")
    for y in range(22, 40):  # wooden upper storey
        c.hline(5, 58, y, "wood2" if (y // 2) % 2 else shade("wood2", 1.1))
    for x0 in (8, 24, 40):  # capiz windows: a grid of pale shell panes
        c.rect(x0, 25, 14, 12, "wood1")
        for wy in range(26, 36, 3):
            for wx in range(x0 + 1, x0 + 13, 3):
                c.rect(wx, wy, 2, 2, "#f4ecd8"); c.px(wx, wy, "#ffffff")
    for y in range(4, 22):  # red clay tile roof
        t = (y - 4) / 18
        lx, rx = round(9 * (1 - t)), round(63 - 9 * (1 - t))
        for x in range(lx, rx + 1):
            col = "#a84a2e" if (x // 3 + y // 2) % 2 else "#c25a38"
            if y % 3 == 0:
                col = "#7a321e"
            c.px(x, y, col)
    c.hline(0, 63, 21, "#6a2a18")
    for (x, col) in ((10, "red"), (50, "#ff9ec4")):  # bougainvillea pots by the door
        c.rect(x, 55, 5, 5, "#a8582e"); c.ellipse(x + 2, 52, 3, 2.5, "leaf2"); c.px(x + 1, 51, col); c.px(x + 3, 52, col)
    c.outline()
    return c


def sari_sari_store() -> Canvas:
    c = Canvas(64, 64)
    c.rect(4, 56, 56, 6, "grey2"); c.hline(4, 59, 56, "grey3"); c.rect(4, 61, 56, 1, "grey1")
    for y in range(26, 56):
        c.hline(6, 57, y, "wood2" if (y // 3) % 2 else shade("wood2", 1.12))
        if y % 3 == 0:
            c.hline(6, 57, y, "wood1")
    c.rect(12, 34, 40, 14, "wood0")
    for x in range(12, 52, 3):
        c.vline(x, 34, 47, "grey2")
    for y in range(34, 48, 3):
        c.hline(12, 51, y, "grey2")
    colors = ["red", "yellow", "blue", "leaf2", "sun1", "cream"]
    for i, x in enumerate(range(14, 50, 4)):
        c.rect(x, 35 + (i % 2), 2, 3, colors[i % len(colors)])
    c.rect(10, 47, 44, 3, "wood3"); c.hline(10, 53, 47, "cream")
    c.rect(16, 27, 32, 6, "cream"); c.rect(18, 29, 10, 2, "red"); c.rect(30, 29, 14, 2, "blue")
    for y in range(4, 26):
        t = (y - 4) / 22
        lx, rx = round(10 * (1 - t)), round(63 - 10 * (1 - t))
        for x in range(lx, rx + 1):
            col = "grey2" if (x // 2) % 2 else "grey1"
            if (x * 13 + y * 7) % 37 == 0:
                col = "sand2"
            c.px(x, y, col)
    c.hline(0, 63, 25, "grey0"); c.hline(10, 53, 4, "grey3")
    c.outline()
    return c


def market_stall() -> Canvas:
    c = Canvas(48, 48)
    c.rect(2, 44, 44, 3, "ink", 60)
    for x in (4, 42):
        c.rect(x, 14, 2, 31, "wood1")
    c.rect(3, 28, 42, 10, "wood2"); c.hline(3, 44, 28, "wood3"); c.hline(3, 44, 37, "wood1")
    c.rect(6, 29, 36, 6, "blue"); c.hline(6, 41, 29, shade("blue", 1.3))
    for i, x in enumerate(range(8, 40, 5)):
        y = 31 + (i % 2)
        c.hline(x, x + 3, y, "grey3"); c.px(x + 3, y, "grey2"); c.px(x, y, "ink"); c.px(x + 4, y, "grey2")
    for x in range(0, 48):
        stripe = "red" if (x // 4) % 2 == 0 else "cream"
        for y in range(4, 18):
            c.px(x, y, stripe if y > 5 else shade(stripe, 0.85))
        if (x % 4) in (1, 2):
            c.px(x, 18, stripe)
    c.outline()
    return c


def barangay_hall() -> Canvas:
    c = Canvas(80, 64)
    c.rect(4, 58, 72, 4, "ink", 60)
    c.rect(8, 26, 64, 30, "wall"); c.rect(8, 26, 64, 2, shade("wall", 0.85)); c.rect(66, 28, 6, 28, shade("wall", 0.9))
    c.rect(34, 38, 12, 18, "wood1"); c.vline(40, 38, 55, "wood0"); c.px(38, 47, "yellow"); c.px(42, 47, "yellow")
    for x in (14, 52):
        c.rect(x, 36, 12, 10, "grey3"); c.rect(x + 1, 37, 10, 8, "#3a5a7a"); c.vline(x + 6, 37, 44, "grey3")
        c.px(x + 2, 38, "reef2")
    c.rect(28, 30, 24, 6, "cream"); c.rect(30, 32, 20, 2, "blue")
    c.rect(30, 56, 20, 2, "grey3"); c.rect(28, 58, 24, 2, "grey2")
    for y in range(6, 27):
        t = (y - 6) / 20
        lx, rx = round(4 + 12 * (1 - t)), round(75 - 12 * (1 - t))
        for x in range(lx, rx + 1):
            c.px(x, y, "blue" if (x // 3) % 2 else shade("blue", 0.8))
    c.hline(4, 75, 26, shade("blue", 0.6))
    c.vline(2, 2, 58, "grey2"); c.vline(3, 2, 58, "grey1")
    c.rect(4, 3, 10, 3, "blue"); c.rect(4, 6, 10, 3, "red")
    for i in range(3):
        c.vline(4 + i, 3 + i, 8 - i, "cream")
    c.px(5, 5, "yellow")
    c.outline()
    return c


def boat_shed() -> Canvas:
    c = Canvas(64, 56)
    c.rect(2, 52, 60, 3, "ink", 60)
    for y in range(18, 50):
        c.hline(6, 57, y, "wood1" if y % 4 else "wood0")
    c.rect(8, 22, 48, 26, "wood0")
    c.ellipse(32, 40, 18, 5, "cream"); c.ellipse(32, 40, 17, 3.6, "blue"); c.hline(16, 48, 40, "red")
    c.rect(12, 24, 2, 14, "wood3"); c.rect(11, 22, 4, 3, "wood3")
    c.ellipse(48, 28, 3.5, 3.5, "nipa1"); c.ellipse(48, 28, 1.5, 1.5, "wood0")
    c.rect(50, 34, 4, 6, "red"); c.rect(51, 33, 2, 1, "grey2")
    for x in (6, 56):
        c.rect(x, 16, 2, 34, "wood2")
    for y in range(4, 18):
        t = (y - 4) / 14
        lx, rx = round(8 * (1 - t)), round(63 - 8 * (1 - t))
        for x in range(lx, rx + 1):
            col = "grey1" if (x // 2) % 2 else "grey2"
            if (x * 11 + y * 5) % 23 == 0:
                col = "sand2"
            c.px(x, y, col)
    c.hline(0, 63, 17, "grey0")
    c.outline()
    return c


def sign() -> Canvas:
    c = Canvas(16, 24)
    shadow(c, 8, 22, 4, 1.2)
    c.rect(7, 10, 2, 13, "wood1")
    c.rect(1, 2, 14, 9, "wood2"); c.hline(1, 14, 2, "wood3")
    c.hline(3, 12, 5, "wood0"); c.hline(3, 10, 7, "wood0")
    c.outline()
    return c


def fish_basket() -> Canvas:
    c = Canvas(16, 16)
    shadow(c, 8, 13, 6, 1.6)
    c.ellipse(8, 9, 6.5, 4.5, "nipa0")
    c.ellipse(8, 8.5, 5, 3, "wood1")
    for x, y in ((5, 8), (8, 9), (10, 7)):
        c.hline(x, x + 2, y, "grey3"); c.px(x + 3, y, "grey2")
    for x in range(2, 15, 2):
        c.px(x, 11, "nipa1")
    c.outline()
    return c


def crate() -> Canvas:
    c = Canvas(16, 16)
    shadow(c, 8, 14, 6, 1.4)
    c.rect(2, 4, 12, 10, "wood2"); c.rect(2, 4, 12, 2, "wood3")
    c.hline(2, 13, 9, "wood1"); c.vline(2, 4, 13, "wood1"); c.vline(13, 4, 13, "wood1")
    c.px(4, 11, "wood1"); c.px(11, 7, "wood1")
    c.outline()
    return c


def net_rack() -> Canvas:
    c = Canvas(32, 24)
    shadow(c, 16, 22, 13, 1.4)
    for x in (2, 29):
        c.rect(x, 2, 2, 20, "nipa0")
    c.hline(1, 30, 3, "nipa1"); c.hline(1, 30, 4, "nipa0")
    for y in range(5, 18):
        for x in range(4, 29):
            if (x + y) % 3 == 0 or (x - y) % 3 == 0:
                c.px(x, y + (1 if 10 < x < 22 and y > 14 else 0), "reef1")
    c.outline(0.5)
    return c


def lamp_post() -> Canvas:
    c = Canvas(16, 32)
    shadow(c, 8, 30, 3, 1)
    c.rect(7, 8, 2, 22, "wood1")
    c.rect(4, 2, 8, 7, "wood0"); c.rect(5, 3, 6, 5, "yellow"); c.rect(6, 4, 2, 2, "cream")
    c.hline(3, 12, 1, "wood1")
    c.outline()
    return c


def build_props() -> None:
    # Trees, bushes, rocks, village dressing and critters (Phase 4 detail pass).
    from props_detail import build_detailed_props
    build_detailed_props()
    nipa_hut(1).save("assets/sprites/props/nipa_hut.png")
    nipa_hut(7).save("assets/sprites/props/nipa_hut_b.png")
    house_porch().save("assets/sprites/props/house_porch.png")
    house_bato().save("assets/sprites/props/house_bato.png")
    sari_sari_store().save("assets/sprites/props/sari_sari_store.png")
    market_stall().save("assets/sprites/props/market_stall.png")
    barangay_hall().save("assets/sprites/props/barangay_hall.png")
    boat_shed().save("assets/sprites/props/boat_shed.png")
    sign().save("assets/sprites/props/sign.png")
    fish_basket().save("assets/sprites/props/fish_basket.png")
    crate().save("assets/sprites/props/crate.png")
    net_rack().save("assets/sprites/props/net_rack.png")
    lamp_post().save("assets/sprites/props/lamp_post.png")


# ----------------------------------------------------------------------------
# Characters (16 x 32 frames; columns: idle0, idle1, walk0..3; rows: down, up, left, right)
# ----------------------------------------------------------------------------
CHARACTERS = {
    "player": dict(skin="#c68a5e", hair="#2a1d1a", shirt="#f4e9cf", trim="#2f7fd0",
                   pants="#8a6a4a", sandals="#d8433a", hat=None, long_hair=False),
    "mang_isko": dict(skin="#a8704a", hair="#c3c8d2", shirt="#f4e9cf", trim="#f4e9cf",
                      pants="#2a3a5a", sandals="#5b3a1e", hat="salakot", long_hair=False),
    "aling_rosa": dict(skin="#c68a5e", hair="#1a1420", shirt="#d8433a", trim="#f2c14e",
                       pants="#d8433a", sandals="#f4e9cf", hat=None, long_hair=True, skirt=True),
    "junjun": dict(skin="#b07850", hair="#1a1420", shirt="#6b6f7d", trim="#4a4e5a",
                   pants="#2f4f8a", sandals="#1a1420", hat="cap", long_hair=False),
    "kapitana_elena": dict(skin="#d09a70", hair="#2a1d1a", shirt="#2f7fd0", trim="#f4e9cf",
                           pants="#232a52", sandals="#1a1420", hat=None, long_hair=True),
    "ate_liza": dict(skin="#c68a5e", hair="#3a2412", shirt="#f2c14e", trim="#f4e9cf",
                     pants="#3f8f45", sandals="#f4e9cf", hat=None, long_hair=True),
    "mang_tomas": dict(skin="#a8704a", hair="#6b6f7d", shirt="#8a5a2b", trim="#5b3a1e",
                       pants="#3a2412", sandals="#1a1420", hat="bandana", long_hair=False),
    # Isla Verde (Phase 4)
    "lola_mercing": dict(skin="#a8704a", hair="#e6e6ea", shirt="#8f5fb0", trim="#f2c14e",
                         pants="#5a3a7a", sandals="#5b3a1e", hat=None, long_hair=True, skirt=True),
    "ka_berto": dict(skin="#9a6040", hair="#9aa0aa", shirt="#5f7f3a", trim="#a88a4a",
                     pants="#4a3a2a", sandals="#3a2412", hat="salakot", long_hair=False),
    "tatay_ramon": dict(skin="#a8704a", hair="#e6e6ea", shirt="#2a3a5a", trim="#f2c14e",
                        pants="#4a4e5a", sandals="#1a1420", hat="cap", long_hair=False),
    # Lawa ng Ulap
    "lolo_ambo": dict(skin="#8a5638", hair="#d8d8dc", shirt="#a83a2e", trim="#1a1420",
                      pants="#2a2a34", sandals="#3a2a1e", hat=None, long_hair=False),
    # Bahura ng Liwanag (story)
    "apo_tala": dict(skin="#9a6040", hair="#f4f4f0", shirt="#2fa0a0", trim="#f2c14e",
                     pants="#1f5a6a", sandals="#5b3a1e", hat=None, long_hair=True, skirt=True),
    "dodong": dict(skin="#9a6040", hair="#1a1420", shirt="#2fb39a", trim="#f4e9cf",
                   pants="#2a3a5a", sandals="#1a1420", hat=None, long_hair=False),
}


# Rod lines per pose, drawn for down/up/left (right is the mirrored left frame).
# Coordinates are inside the 16x32 frame. The game uses ROD_TIPS for the line origin.
ROD_POSES = {
    "hold": {"down": ((12, 20), (15, 29)), "up": ((12, 19), (14, 1)), "left": ((7, 20), (0, 13))},
    "cast": {"down": ((12, 20), (14, 1)), "up": ((12, 20), (15, 30)), "left": ((8, 19), (15, 6))},
}


def draw_rod(c: Canvas, pose: str, direction: str, skin: str) -> None:
    d = "left" if direction == "right" else direction
    (x0, y0), (x1, y1) = ROD_POSES[pose][d]
    c.line(x0, y0, x1, y1, "nipa1")
    steps = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(3, steps, 4):
        c.px(x0 + round((x1 - x0) * i / steps), y0 + round((y1 - y0) * i / steps), "nipa0")
    c.px(x0, y0, skin)


WALK_FRAMES = 8
IDLE_FRAMES = 8


def gait(frame: int, walking: bool) -> dict:
    """Body motion for a frame: an 8-frame walk cycle, or an 8-frame breathing idle with a blink."""
    if walking:
        t = frame / WALK_FRAMES
        s = math.sin(2 * math.pi * t)
        return {"bob": -1 if abs(s) < 0.45 else 0,          # highest when the feet pass each other
                "lf": -1 if s > 0.4 else 0, "rf": -1 if s < -0.4 else 0,  # the stepping foot lifts
                "swing": round(s * 1.3), "stride": round(s), "blink": False}
    return {"bob": 1 if frame >= IDLE_FRAMES // 2 else 0, "lf": 0, "rf": 0, "swing": 0, "stride": 0,
            "blink": frame == IDLE_FRAMES - 1}


def draw_character(pal: dict, direction: str, frame: int, walking: bool, pose: str | None = None) -> Canvas:
    """A 16x32 villager with shading, rounded head, face details and lit clothing (Phase 4 pass)."""
    c = Canvas(16, 32)
    shadow(c, 8, 30, 4.5, 1.3, 80)
    g = gait(frame, walking)
    bob, lf, rf, stride, blink = g["bob"], g["lf"], g["rf"], g["stride"], g["blink"]
    skin, hair, shirt, trim, pants = pal["skin"], pal["hair"], pal["shirt"], pal["trim"], pal["pants"]
    skin_d, skin_l = shade(skin, 0.8), shade(skin, 1.1)
    shirt_d, shirt_l = shade(shirt, 0.78), shade(shirt, 1.12)
    pants_d = shade(pants, 0.75)
    hair_l = shade(hair, 1.45) if rgba(hair)[0] < 120 else shade(hair, 1.15)
    hair_d = shade(hair, 0.7)
    sandal, sandal_d = pal["sandals"], shade(pal["sandals"], 0.7)
    skirt = pal.get("skirt", False)
    side = direction in ("left", "right")

    # --- legs, shorts or skirt, sandals
    if skirt:
        for k, y in enumerate(range(21 + bob, 27 + bob)):
            grow = 1 if k >= 3 else 0
            c.hline(5 - grow, 10 + grow, y, pants)
            c.px(10 + grow, y, pants_d)
            c.px(5 - grow, y, shade(pants, 1.12))
        c.hline(4, 11, 26 + bob, pants_d)
        c.hline(5, 10, 23 + bob, trim)  # a band of pattern
        c.rect(5, 27 + lf, 2, 1, skin); c.rect(9, 27 + rf, 2, 1, skin_d)
    elif side:
        c.rect(8 - stride, 24, 2, 4 + rf, skin_d)            # back leg
        c.rect(6 + stride, 24, 2, 4 + lf, skin); c.px(6 + stride, 24, skin_d)
        c.rect(5, 21 + bob, 6, 3, pants); c.vline(10, 21 + bob, 23 + bob, pants_d); c.hline(5, 10, 23 + bob, pants_d)
    else:
        c.rect(5, 24, 2, 4 + lf, skin); c.vline(6, 24, 27 + lf, skin_d)
        c.rect(9, 24, 2, 4 + rf, skin); c.vline(10, 24, 27 + rf, skin_d)
        c.rect(5, 21 + bob, 6, 3, pants)
        c.vline(10, 21 + bob, 23 + bob, pants_d); c.hline(5, 10, 23 + bob, pants_d)
        c.px(7, 23 + bob, pants_d); c.px(8, 23 + bob, pants_d)  # leg split
    if side:
        c.rect(5 + stride, 28 + lf, 3, 1, sandal); c.px(5 + stride, 28 + lf, sandal_d)
        c.rect(8 - stride, 28 + rf, 2, 1, sandal_d)
    else:
        c.rect(5, 28 + lf, 2, 1, sandal); c.px(6, 28 + lf, sandal_d)
        c.rect(9, 28 + rf, 2, 1, sandal); c.px(10, 28 + rf, sandal_d)

    # --- torso
    ty = 15 + bob
    c.rect(4, ty, 8, 7, shirt)
    c.px(4, ty, (0, 0, 0, 0)); c.px(11, ty, (0, 0, 0, 0))  # rounded shoulders
    c.vline(4, ty + 1, ty + 6, shirt_l)
    c.vline(11, ty + 1, ty + 6, shirt_d)
    c.hline(4, 11, ty + 6, shirt_d)
    if trim != shirt:
        c.hline(4, 11, ty + 3, trim); c.px(11, ty + 3, shade(trim, 0.78))
    if direction == "down":
        c.px(7, ty, skin_d); c.px(8, ty, skin_d); c.px(7, ty + 1, shade(shirt, 0.88))  # V collar
        c.px(8, ty + 1, shade(shirt, 0.88))
        c.px(7, ty + 4, shirt_d)  # button
    elif direction == "up":
        c.px(7, ty, shade(shirt, 0.9)); c.px(8, ty, shade(shirt, 0.9))
        c.vline(8, ty + 1, ty + 5, shade(shirt, 0.92))  # back seam
    else:
        c.px(5, ty, skin_d)

    # --- arms
    swing = g["swing"]
    if side:
        c.rect(7, ty + 1 + swing, 2, 4, shirt_d); c.px(7, ty + 1 + swing, shirt)
        c.rect(7, ty + 5 + swing, 2, 1, skin); c.px(8, ty + 5 + swing, skin_d)
    else:
        c.vline(3, ty + 1, ty + 3, shirt_l); c.vline(3, ty + 4 + swing, ty + 5 + swing, skin)
        c.px(3, ty + 6 + swing, skin_l)
        c.vline(12, ty + 1, ty + 3, shirt_d); c.vline(12, ty + 4 - swing, ty + 5 - swing, skin_d)
        c.px(12, ty + 6 - swing, skin)

    # --- head (8x8, rounded) and face
    hy = 7 + bob
    c.rect(4, hy, 8, 8, skin)
    for (x, y) in ((4, hy), (11, hy), (4, hy + 7), (11, hy + 7)):
        c.px(x, y, (0, 0, 0, 0))
    c.vline(11, hy + 1, hy + 6, skin_d); c.hline(5, 10, hy + 7, skin_d)
    long_hair = pal.get("long_hair")
    if direction == "down":
        c.hline(5, 10, hy, hair); c.rect(4, hy + 1, 8, 2, hair)
        c.px(4, hy + 3, hair); c.px(5, hy + 3, hair); c.px(10, hy + 3, hair); c.px(11, hy + 3, hair)
        c.px(7, hy + 3, hair)  # fringe
        c.px(6, hy, hair_l); c.px(7, hy, hair_l); c.px(5, hy + 1, hair_l)
        c.hline(4, 11, hy + 2, hair_d) if not long_hair else None
        if blink:
            c.px(6, hy + 5, shade(skin, 0.55)); c.px(9, hy + 5, shade(skin, 0.55))
        else:
            c.px(6, hy + 4, "ink"); c.px(6, hy + 5, "ink"); c.px(9, hy + 4, "ink"); c.px(9, hy + 5, "ink")
        c.px(5, hy + 4, shade(skin, 0.92))  # brow shadow
        c.px(7, hy + 6, shade(skin, 0.68)); c.px(8, hy + 6, shade(skin, 0.68))  # mouth
        c.px(5, hy + 5, shade((216, 110, 100), 1.0), 140); c.px(10, hy + 5, shade((216, 110, 100), 1.0), 140)
        c.px(3, hy + 4, skin_d); c.px(12, hy + 4, skin_d)  # ears
        if long_hair:
            c.vline(3, hy + 1, hy + 9, hair); c.vline(12, hy + 1, hy + 9, hair_d)
            c.px(3, hy + 2, hair_l)
    elif direction == "up":
        c.hline(5, 10, hy, hair); c.rect(4, hy + 1, 8, 6, hair)
        c.px(6, hy, hair_l); c.px(5, hy + 1, hair_l); c.px(6, hy + 1, hair_l); c.px(5, hy + 2, hair_l)
        c.vline(11, hy + 1, hy + 6, hair_d); c.hline(5, 10, hy + 6, hair_d)
        c.px(3, hy + 4, skin_d); c.px(12, hy + 4, skin_d)
        if long_hair:
            c.rect(4, hy + 6, 8, 5, hair); c.hline(5, 10, hy + 10, hair_d); c.vline(11, hy + 6, hy + 10, hair_d)
    else:  # facing left (right is mirrored)
        c.hline(5, 10, hy, hair); c.rect(4, hy + 1, 8, 2, hair)
        c.rect(8, hy + 3, 4, 3, hair); c.px(11, hy + 6, hair_d)
        c.px(6, hy, hair_l); c.px(5, hy + 1, hair_l)
        c.px(4, hy + 3, hair)
        if blink:
            c.px(5, hy + 5, shade(skin, 0.55))
        else:
            c.px(5, hy + 4, "ink"); c.px(5, hy + 5, "ink")
        c.px(3, hy + 5, skin); c.px(3, hy + 4, skin_d)  # nose
        c.px(4, hy + 6, shade(skin, 0.7))  # mouth
        c.px(6, hy + 5, (216, 110, 100), 120)
        c.px(8, hy + 4, skin_d); c.px(8, hy + 5, skin)  # ear
        if long_hair:
            c.rect(9, hy + 3, 4, 7, hair); c.vline(12, hy + 3, hy + 9, hair_d)

    hat = pal.get("hat")
    if hat == "salakot":  # conical woven hat
        for k, (x0, x1) in enumerate(((7, 8), (6, 9), (5, 10), (3, 12), (2, 13), (1, 14))):
            y = hy - 4 + k
            for x in range(x0, x1 + 1):
                c.px(x, y, "nipa1" if (x + y) % 3 else "nipa0")
            c.px(x1, y, "nipa0")
        c.hline(1, 14, hy + 2, shade("nipa0", 0.8)); c.px(7, hy - 4, shade("nipa1", 1.2))
    elif hat == "cap":
        c.hline(5, 10, hy - 1, "sun1"); c.rect(4, hy, 8, 2, "sun1"); c.px(6, hy - 1, shade("sun1", 1.2))
        c.hline(4, 11, hy + 1, shade("sun1", 0.75))
        if direction == "down":
            c.hline(3, 12, hy + 2, shade("sun1", 0.85)); c.px(7, hy, "cream")
        elif side:
            c.hline(1, 4, hy + 1, "sun1")
    elif hat == "bandana":
        c.hline(5, 10, hy, "red"); c.hline(4, 11, hy + 1, "red"); c.px(6, hy, shade("red", 1.25))
        c.px(8, hy + 1, "cream"); c.px(5, hy + 1, "cream")
        if direction != "down":
            c.px(12, hy + 2, "red"); c.px(13, hy + 3, shade("red", 0.8))
    if pose:
        draw_rod(c, pose, direction, skin)
    c.outline(0.4)
    if direction == "right":
        c.img = c.img.transpose(Image.FLIP_LEFT_RIGHT)
    return c


def dog_frame(view: str, frame: int) -> Canvas:
    """Bantay, a brown-and-white aspin. view: down/up/side; frames 0-1 idle, 2-5 walk, 6-7 bark."""
    c = Canvas(16, 16)
    fur, light, dark = "#b0743e", "#f4e9cf", "#6a4020"
    walking = 2 <= frame <= 5
    step = (frame - 2) % 4 if walking else 0
    bob = 1 if walking and step in (1, 3) else 0
    wag = (frame % 2) * 2 - 1
    c.ellipse(8, 14, 5, 1.5, "ink", 60)
    if view == "side":
        c.ellipse(7, 10 - bob, 5, 2.6, fur); c.ellipse(7, 11 - bob, 3.5, 1.2, light)  # body
        for i, x in enumerate((4, 6, 9, 11)):  # legs, alternating while walking
            lift = 1 if walking and (i + step) % 2 == 0 else 0
            c.vline(x, 12 - bob, 13 - lift, dark if i % 2 else fur)
        c.ellipse(12, 7 - bob, 2.6, 2.4, fur); c.rect(13, 7 - bob, 3, 2, light)  # head and muzzle
        c.px(15, 7 - bob, "ink"); c.px(12, 6 - bob, "ink")
        c.px(11, 5 - bob, dark); c.px(11, 4 - bob, dark)  # ear
        c.line(2, 9 - bob, 1, 7 - bob + wag, fur)  # tail
        if frame >= 6:
            c.px(15, 9 - bob, "#e05a6a")  # open mouth, barking
    else:
        c.ellipse(8, 10 - bob, 3.6, 3.2, fur)
        if view == "down":
            c.ellipse(8, 11 - bob, 2, 1.8, light)
            c.ellipse(8, 6 - bob, 3, 2.6, fur); c.rect(7, 7 - bob, 3, 2, light)
            c.px(7, 6 - bob, "ink"); c.px(9, 6 - bob, "ink"); c.px(8, 7 - bob, "ink")
            c.px(5, 4 - bob, dark); c.px(11, 4 - bob, dark); c.px(5, 5 - bob, dark); c.px(11, 5 - bob, dark)
            if frame >= 6:
                c.px(8, 9 - bob, "#e05a6a")
        else:
            c.ellipse(8, 6 - bob, 3, 2.6, fur); c.px(5, 4 - bob, dark); c.px(11, 4 - bob, dark)
            c.line(8, 12 - bob, 8 + wag, 14 - bob, fur)  # tail up behind
        for i, x in enumerate((6, 10)):
            lift = 1 if walking and (i + step) % 2 == 0 else 0
            c.vline(x, 12 - bob, 13 - lift, fur)
    c.outline(0.5)
    return c


def build_pets() -> None:
    os.makedirs("assets/sprites/pets", exist_ok=True)
    sheet = Canvas(16 * 8, 16 * 3)
    for row, view in enumerate(("down", "up", "side")):
        for frame in range(8):
            sheet.paste(dog_frame(view, frame), frame * 16, row * 16)
    sheet.save("assets/sprites/pets/bantay.png")


def build_characters() -> None:
    """Columns: idle0-7, walk0-7, and for the player also cast (16) and hold rod (17)."""
    for name, pal in CHARACTERS.items():
        cols = IDLE_FRAMES + WALK_FRAMES + (2 if name == "player" else 0)
        sheet = Canvas(16 * cols, 32 * 4)
        for row, d in enumerate(("down", "up", "left", "right")):
            for f in range(IDLE_FRAMES):
                sheet.paste(draw_character(pal, d, f, False), f * 16, row * 32)
            for f in range(WALK_FRAMES):
                sheet.paste(draw_character(pal, d, f, True), (IDLE_FRAMES + f) * 16, row * 32)
            if name == "player":
                sheet.paste(draw_character(pal, d, 0, False, "cast"), 16 * 16, row * 32)
                sheet.paste(draw_character(pal, d, 0, False, "hold"), 17 * 16, row * 32)
        folder = "player" if name == "player" else "npcs"
        sheet.save(f"assets/sprites/{folder}/{name}.png")


# ----------------------------------------------------------------------------
# Bangka (48 x 48 frames; rows: east, south, west, north; cols: empty, rowing0, rowing1)
# ----------------------------------------------------------------------------
def bangka_east(occupied: bool, stroke: int) -> Canvas:
    c = Canvas(48, 48)
    for x in range(8, 41):  # shadow on water
        c.px(x, 30, "ink", 60); c.px(x, 31, "ink", 40)
    for y_k in (13, 34):  # katig (bamboo outriggers)
        c.hline(9, 38, y_k, "nipa1"); c.hline(9, 38, y_k + 1, "nipa0")
        for x in range(12, 38, 6):
            c.px(x, y_k, "nipa0")
        c.px(39, y_k, "nipa0"); c.px(8, y_k + 1, "nipa0")
    for x_b in (16, 31):  # batangan (cross beams)
        c.vline(x_b, 13, 35, "wood1"); c.vline(x_b + 1, 13, 35, "wood0")
    for x in range(5, 44):  # hull
        t = (x - 5) / 38
        half = 4.6 * math.sin(math.pi * min(1.0, max(0.0, t)) ** 0.8)
        if x > 36:
            half *= max(0, (44 - x) / 8)
        hi = round(half)
        if hi <= 0:
            c.px(x, 24, "cream")
            continue
        for y in range(24 - hi, 24 + hi + 1):
            c.px(x, y, "cream")
        c.px(x, 24 - hi, shade("cream", 1.05)); c.px(x, 24 + hi, "blue")
        if hi >= 2:
            c.px(x, 24 + hi - 1, "red")
        if hi >= 3:
            for y in range(24 - hi + 2, 24 + hi - 1):
                c.px(x, y, "wood2")
    c.px(44, 24, "red"); c.px(45, 24, "red"); c.px(4, 24, "blue")
    for x_s in (12, 21, 27):
        c.vline(x_s, 21, 27, "wood1")
    if occupied:
        px = 23
        off = -3 if stroke == 0 else 3
        for i in range(10):  # paddle shaft from hands to water
            c.px(px + round(off * i / 9), 25 + i, "wood3")
        c.rect(px + off - 1, 35, 3, 3, "wood2")
        c.px(px + off - 2, 38 + (1 if stroke else 0), "foam"); c.px(px + off + 2, 38, "foam")
        c.rect(px - 2, 21, 5, 6, "cream"); c.hline(px - 2, px + 2, 23, "blue")
        c.ellipse(px + 0.5, 23.5, 2.6, 2.6, "#2a1d1a")
        c.px(px + 2, 23, "#c68a5e"); c.px(px + 2, 24, "#c68a5e")
    c.outline(0.5)
    return c


def vessel_east(kind: str, occupied: bool, stroke: int) -> Canvas:
    """A bigger boat seen from above, bow to the east (64x64).
    kind 'lantsa': a long motor banca with a canvas awning; 'basnig': a deep-sea boat with a wheelhouse."""
    c = Canvas(64, 64)
    big = kind == "basnig"
    length, beam = (54, 8.5) if big else (48, 6.0)
    x0 = (64 - length) // 2
    cy = 32
    hull, trim, deck = ("#2a5a9a", "#f4f1e8", "#a8723e") if big else ("#f4f1e8", "#2a6ad0", "#c8945a")
    for x in range(x0 + 3, x0 + length - 3):  # shadow on the water
        c.px(x, cy + round(beam) + 3, "ink", 50)
    reach = 4 if big else 6
    for y_k in (cy - round(beam) - reach, cy + round(beam) + reach):  # long outriggers
        c.hline(x0 + 6, x0 + length - 8, y_k, "nipa1"); c.hline(x0 + 6, x0 + length - 8, y_k + 1, "nipa0")
    for x_b in (x0 + 14, x0 + length - 18):  # cross beams
        c.vline(x_b, cy - round(beam) - reach, cy + round(beam) + reach + 1, "wood1")
    for x in range(x0, x0 + length):  # hull
        t = (x - x0) / (length - 1)
        half = beam * math.sin(math.pi * min(1.0, t) ** 0.75)
        if t > 0.85:
            half *= (1.0 - t) / 0.15
        hi = round(half)
        if hi <= 0:
            c.px(x, cy, trim)
            continue
        for y in range(cy - hi, cy + hi + 1):
            c.px(x, y, hull)
        c.px(x, cy - hi, shade(hull, 1.1)); c.px(x, cy + hi, shade(hull, 0.7))
        if hi >= 2:
            c.px(x, cy - hi + 1, trim); c.px(x, cy + hi - 1, trim)
        if hi >= 4:
            for y in range(cy - hi + 2, cy + hi - 1):
                c.px(x, y, deck)
    c.px(x0 + length - 1, cy, "red"); c.px(x0 + length, cy, "red")
    if big:  # wheelhouse with windows, a mast with lamps, and nets piled aft
        c.rect(x0 + 20, cy - 5, 14, 11, "#f4f1e8"); c.rect(x0 + 20, cy - 5, 14, 2, "#c25a38")
        for wx in (x0 + 22, x0 + 26, x0 + 30):
            c.rect(wx, cy - 1, 2, 2, "#8fd0f0")
        c.ellipse(x0 + 40, cy, 2, 2, "wood1"); c.px(x0 + 40, cy, "#ffd166")
        c.line(x0 + 36, cy, x0 + 46, cy - 5, "grey2"); c.line(x0 + 36, cy, x0 + 46, cy + 5, "grey2")
        for (nx, ny) in ((x0 + 8, cy - 2), (x0 + 10, cy + 1), (x0 + 12, cy - 1), (x0 + 9, cy + 3)):
            c.px(nx, ny, "#3a8a6a"); c.px(nx + 1, ny, "#2a6a5a")
    else:  # a striped canvas awning and the engine box
        for x in range(x0 + 16, x0 + 32):
            stripe = "#e63946" if (x // 3) % 2 else "#f4f1e8"
            for y in range(cy - 4, cy + 5):
                c.px(x, y, stripe)
        c.rect(x0 + 6, cy - 2, 6, 5, "grey1"); c.rect(x0 + 7, cy - 1, 4, 3, "grey2")
    exhaust_x = x0 + (8 if big else 7)
    if stroke == 1:  # puffs from the engine while under way
        c.px(exhaust_x - 3, cy - 1, "#dddddd", 160); c.px(exhaust_x - 5, cy - 2, "#dddddd", 110)
    elif occupied:
        c.px(exhaust_x - 2, cy, "#dddddd", 140)
    if occupied:  # you, at the helm
        hx = x0 + (27 if big else 34)
        c.ellipse(hx, cy, 2.4, 2.4, "#2a1d1a"); c.px(hx + 1, cy, "#c68a5e")
    c.outline(0.5)
    return c


def build_vessels() -> None:
    for kind in ("lantsa", "basnig"):
        sheet = Canvas(64 * 3, 64 * 4)
        for col, fr in enumerate((vessel_east(kind, False, 0), vessel_east(kind, True, 0), vessel_east(kind, True, 1))):
            east = fr.img
            for row, im in enumerate((east, east.rotate(-90), east.transpose(Image.FLIP_LEFT_RIGHT), east.rotate(90))):
                sheet.img.alpha_composite(im, (col * 64, row * 64))
        sheet.save(f"assets/sprites/boats/{kind}.png")
    icon = Canvas(16, 16)  # shop icons: a tiny boat each
    for kind, hull, trim in (("lantsa", "#f4f1e8", "#2a6ad0"), ("basnig", "#2a5a9a", "#f4f1e8")):
        icon = Canvas(16, 16)
        icon.hline(2, 13, 3, "nipa1"); icon.hline(2, 13, 12, "nipa1")
        for x in range(1, 15):
            hi = 2 if 3 < x < 13 else 1
            for y in range(8 - hi, 8 + hi + 1):
                icon.px(x, y, hull)
            icon.px(x, 8 + hi, trim)
        icon.rect(6, 6, 4, 3, "#e63946" if kind == "lantsa" else "#f4f1e8")
        icon.outline(0.45)
        icon.save(f"assets/sprites/items/boat_{kind}.png")


def build_bangka() -> None:
    sheet = Canvas(48 * 3, 48 * 4)
    frames = [bangka_east(False, 0), bangka_east(True, 0), bangka_east(True, 1)]
    for col, fr in enumerate(frames):
        east = fr.img
        variants = [east, east.rotate(-90), east.transpose(Image.FLIP_LEFT_RIGHT), east.rotate(90)]
        for row, im in enumerate(variants):
            sheet.img.alpha_composite(im, (col * 48, row * 48))
    sheet.save("assets/sprites/boats/bangka_wooden.png")


# ----------------------------------------------------------------------------
# Fish icons (16 x 16, facing right)
# ----------------------------------------------------------------------------
FISH = {
    "tilapia": dict(length=12, height=8, back="#6b7a5a", belly="#c3c8b0", fin="#b05a4a", tail="round",
                    pattern="bars", accent="#4a5a40"),
    "bangus": dict(length=14, height=5, back="#4a7a9a", belly="#e6eef2", fin="#9ab0c0", tail="fork"),
    "galunggong": dict(length=11, height=4, back="#3a6a8a", belly="#d6e0e6", fin="#e0c060", tail="fork",
                       pattern="stripe", accent="#9ab4c6"),
    "dalag": dict(length=15, height=5, back="#4a4030", belly="#a89a70", fin="#3a3224", tail="round",
                  pattern="mottled", accent="#2a2418", big_mouth=True),
    "bisugo": dict(length=11, height=5, back="#e8857a", belly="#f6d0c8", fin="#f2c14e", tail="fork",
                   pattern="stripe", accent="#f2c14e"),
    "isdang_loro": dict(length=12, height=7, back="#2fb39a", belly="#8fe8d0", fin="#e86ab0", tail="crescent",
                        pattern="spots", accent="#f2c14e"),
    "labahita": dict(length=11, height=7, back="#3a5aa0", belly="#7f9fe0", fin="#f2c14e", tail="crescent"),
    "talakitok": dict(length=13, height=8, back="#5a6576", belly="#d2d8e2", fin="#2a3040", tail="fork",
                      big_mouth=True),
    "dalagang_bukid": dict(length=11, height=5, back="#3a8ad0", belly="#f4e9cf", fin="#f2c14e", tail="fork",
                           pattern="stripe", accent="#f2c14e"),
    "tanigue": dict(length=14, height=5, back="#4a6a8a", belly="#e0e8f0", fin="#3a4a60", tail="crescent",
                    pattern="bars", accent="#7a9aba", finlets=True),
    "lamadang": dict(length=13, height=8, back="#2fa06a", belly="#f2d84e", fin="#2a80c0", tail="fork",
                     pattern="spots", accent="#1a6a9a"),
    "malasugi": dict(length=14, height=7, back="#1f3a6a", belly="#d8e0ec", fin="#1a2a4a", tail="crescent",
                     pattern="bars", accent="#5a8ad0", finlets=True),
    "apahap": dict(length=13, height=7, back="#7a8a8a", belly="#d8dcd4", fin="#5a6060", tail="round",
                   big_mouth=True),
    "kitang": dict(length=10, height=8, back="#8a7a4a", belly="#c8b88a", fin="#5a4a2a", tail="square",
                   pattern="spots", accent="#3a2a1a"),
    "bulan_bulan": dict(length=13, height=6, back="#8fa0b8", belly="#eef2f6", fin="#5a6a80", tail="fork",
                        pattern="mottled", accent="#c3ccd8"),
    "lapu_lapu": dict(length=13, height=7, back="#8a6a4a", belly="#c8a888", fin="#6a4a30", tail="round",
                      pattern="spots", accent="#e08a3a", big_mouth=True),
    "maya_maya": dict(length=13, height=7, back="#c84a4a", belly="#f0b0a0", fin="#d86a5a", tail="square"),
    "tambakol": dict(length=15, height=6, back="#1e3a6a", belly="#d8dee6", fin="#f2c14e", tail="crescent",
                     pattern="stripe", accent="#e8c04a", finlets=True),
    "ayungin": dict(length=9, height=5, back="#8a9aa4", belly="#e6eef2", fin="#c8d0d8", tail="fork",
                    pattern="bars", accent="#5a6a74"),
    "biya": dict(length=8, height=4, back="#7a6a4a", belly="#c8b890", fin="#5a4a30", tail="round",
                 pattern="spots", accent="#4a3a20", big_mouth=True),
    "kanduli": dict(length=14, height=5, back="#5a5a64", belly="#b8b8c0", fin="#3a3a44", tail="fork",
                    pattern="plain", accent="#2a2a34", big_mouth=True),
    "tawilis": dict(length=10, height=4, back="#4a7a9a", belly="#f4f8fa", fin="#c8d8e0", tail="fork",
                    pattern="plain", accent="#2a5a7a"),
    "danggit": dict(length=11, height=7, back="#8a8a5a", belly="#d8d0a0", fin="#6a6a40", tail="fork",
                    pattern="spots", accent="#f4e9cf"),
    "kugtong": dict(length=15, height=9, back="#4a4e48", belly="#8a8a78", fin="#3a3e38", tail="round",
                    pattern="mottled", accent="#a8a890", big_mouth=True),
}


def fish_icon(spec: dict) -> Canvas:
    c = Canvas(16, 16)
    ln, ht = spec["length"], spec["height"]
    tail_w = 3
    x0 = (16 - ln - tail_w) // 2 + tail_w
    cx, cy = x0 + ln / 2, 8
    rx, ry = ln / 2, ht / 2
    # tail
    tx = x0
    for dy in range(-ht // 2 - 1, ht // 2 + 2):
        a = abs(dy)
        if spec["tail"] == "fork":
            w = 3 if a >= 1 else 1
        elif spec["tail"] == "crescent":
            w = 3 if a >= 2 else 1
        elif spec["tail"] == "square":
            w = 3 if a <= ht // 2 else 0
        else:
            w = 3 if a <= ht // 2 - 1 else 2 if a <= ht // 2 else 0
        for k in range(w):
            c.px(tx - 1 - k, cy + dy, spec["fin"])
    # dorsal and belly fins
    for k in range(max(2, ln // 3)):
        c.px(round(cx - 2 + k), round(cy - ry - 1), spec["fin"])
    c.px(round(cx - 1), round(cy - ry - 2), spec["fin"])
    c.px(round(cx), round(cy + ry + 0.5), spec["fin"]); c.px(round(cx + 1), round(cy + ry + 0.5), spec["fin"])
    # body
    for y in range(16):
        for x in range(16):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                c.px(x, y, spec["back"] if y + 0.5 < cy else spec["belly"])
    pattern, accent = spec.get("pattern"), spec.get("accent")
    rnd = random.Random(len(spec["back"]) * 31 + ln)
    for y in range(16):
        for x in range(16):
            inside = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 0.8
            if not inside:
                continue
            if pattern == "bars" and x % 3 == 0 and y < cy + 1:
                c.px(x, y, accent)
            elif pattern == "stripe" and y == int(cy):
                c.px(x, y, accent)
            elif pattern == "spots" and (x * 3 + y * 5) % 7 == 0:
                c.px(x, y, accent)
            elif pattern == "mottled" and rnd.random() < 0.3:
                c.px(x, y, accent)
    if spec.get("finlets"):
        for k in range(3):
            c.px(x0 + 1 + k * 2, round(cy - ry), spec["fin"]); c.px(x0 + 1 + k * 2, round(cy + ry), spec["fin"])
    hx = round(cx + rx - 2.5)
    c.px(hx, round(cy - 1), "ink"); c.px(hx + 1, round(cy - 1), "cream")
    mouth_y = round(cy + (1 if spec.get("big_mouth") else 0))
    c.px(round(cx + rx - 0.5), mouth_y, shade(spec["belly"], 0.5))
    if spec.get("big_mouth"):
        c.px(round(cx + rx - 1.5), mouth_y, shade(spec["belly"], 0.5))
    c.outline(0.4)
    return c


# ----------------------------------------------------------------------------
# Items and fishing sprites
# ----------------------------------------------------------------------------
def icon_tinapay() -> Canvas:
    c = Canvas(16, 16)
    for (x, y) in ((6, 9), (10, 7)):
        c.ellipse(x, y, 4, 3, "#a8642a")
        c.ellipse(x - 0.5, y - 0.6, 3.2, 2.2, "#d0904a")
        c.px(x - 2, y - 1, "#f0c890"); c.px(x, y - 2, "#f0c890"); c.px(x + 1, y, "#e8d8b0")
    c.outline(0.45)
    return c


def icon_bulate() -> Canvas:
    c = Canvas(16, 16)
    c.rect(3, 8, 10, 6, "grey2"); c.hline(3, 12, 8, "grey3"); c.rect(3, 12, 10, 2, "grey1")
    c.rect(5, 10, 6, 2, "red")
    for (x, y) in ((5, 7), (6, 6), (7, 5), (8, 5), (9, 6), (10, 4), (11, 3)):
        c.px(x, y, "#e08aa0")
    c.px(6, 7, "#c06a80"); c.px(10, 5, "#c06a80")
    c.outline(0.45)
    return c


def icon_hipon() -> Canvas:
    c = Canvas(16, 16)
    pts = [(4, 10), (5, 11), (6, 11), (7, 11), (8, 10), (9, 9), (10, 8), (10, 7), (10, 6), (9, 5)]
    for i, (x, y) in enumerate(pts):
        c.px(x, y, "#f08a6a"); c.px(x, y - 1, "#f8b090")
        if i % 2 == 0:
            c.px(x, y + 1, "#d06a4a")
    c.px(3, 9, "#f08a6a"); c.px(2, 8, "#f08a6a"); c.px(2, 10, "#f08a6a")
    c.px(9, 4, "ink"); c.line(10, 4, 13, 2, "#d06a4a"); c.line(10, 5, 14, 4, "#d06a4a")
    c.outline(0.45)
    return c


def icon_pusit() -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(8, 6, 3, 4.5, "#f0d8d0")
    c.px(6, 2, "#f0d8d0"); c.px(10, 2, "#f0d8d0"); c.px(7, 5, "#b070a0"); c.px(9, 7, "#b070a0")
    for x in (5, 7, 9, 11):
        c.line(x, 10, x + (1 if x > 8 else -1), 14, "#e8c0b8")
    c.px(7, 9, "ink"); c.px(9, 9, "ink")
    c.outline(0.45)
    return c


def icon_rod_kawayan() -> Canvas:
    c = Canvas(16, 16)
    c.line(2, 14, 13, 2, "nipa1"); c.line(3, 14, 14, 2, "nipa0")
    for (x, y) in ((5, 11), (8, 8), (11, 5)):
        c.px(x, y, "wood1")
    c.vline(14, 3, 9, "cream"); c.px(14, 10, "red"); c.px(14, 11, "cream")
    c.rect(2, 12, 2, 3, "wood1")
    c.outline(0.45)
    return c


def icon_kawayan() -> Canvas:
    c = Canvas(16, 16)
    for i, x0 in enumerate((3, 6, 9)):
        c.line(x0, 14, x0 + 5, 2, "nipa1"); c.line(x0 + 1, 14, x0 + 6, 2, "leaf2" if i == 1 else "nipa0")
        for k in (5, 9):
            c.px(x0 + round(5 * (14 - k) / 12), k, "wood1")
    c.hline(4, 12, 9, "red")
    c.outline(0.45)
    return c


def icon_yantok() -> Canvas:
    c = Canvas(16, 16)
    for r, col in ((6, "wood2"), (4.5, "wood3"), (3, "wood2")):
        for ang in range(0, 360, 12):
            a = math.radians(ang)
            c.px(round(8 + math.cos(a) * r), round(8 + math.sin(a) * r * 0.8), col)
    c.line(12, 9, 15, 13, "wood3")
    c.outline(0.45)
    return c


def icon_lubid() -> Canvas:
    c = Canvas(16, 16)
    for r in (6, 4.5, 3):
        for ang in range(0, 360, 10):
            a = math.radians(ang)
            col = "nipa1" if (ang // 30) % 2 else "nipa0"
            c.px(round(8 + math.cos(a) * r), round(8 + math.sin(a) * r * 0.75), col)
    c.line(13, 9, 15, 14, "nipa1")
    c.outline(0.45)
    return c


def icon_alambre() -> Canvas:
    c = Canvas(16, 16)
    for r in (6, 5, 4):
        for ang in range(0, 360, 10):
            a = math.radians(ang)
            c.px(round(8 + math.cos(a) * r), round(8 + math.sin(a) * r * 0.7), "grey3" if ang < 180 else "grey1")
    c.line(2, 9, 0, 14, "grey2")
    c.outline(0.45)
    return c


def icon_kahoy() -> Canvas:
    c = Canvas(16, 16)
    c.rect(1, 5, 14, 6, "wood1"); c.rect(1, 5, 14, 2, "wood2"); c.hline(1, 14, 8, "wood0")
    c.px(5, 9, "wood0"); c.px(10, 6, "wood0"); c.ellipse(13, 8, 1.6, 2.6, "wood3"); c.px(13, 8, "wood1")
    c.outline(0.45)
    return c


def icon_kabibe() -> Canvas:
    c = Canvas(16, 16)
    for y in range(3, 13):
        half = round(6 * math.sin(math.pi * (y - 2) / 11))
        for x in range(8 - half, 8 + half + 1):
            c.px(x, y, "#f6d9c4" if (x - 8) % 3 else "#e0a088")
    c.rect(6, 13, 5, 2, "#e0a088")
    c.outline(0.45)
    return c


def icon_rod(body: str, accent: str, wraps: bool) -> Canvas:
    c = Canvas(16, 16)
    c.line(2, 14, 13, 2, body); c.line(3, 14, 14, 2, shade(body, 0.8))
    if wraps:
        for (x, y) in ((4, 12), (5, 11), (7, 9)):
            c.px(x, y, accent); c.px(x + 1, y, accent)
    else:
        for (x, y) in ((6, 10), (9, 7), (12, 4)):
            c.px(x + 1, y - 1, accent)
    c.ellipse(5, 13, 1.8, 1.8, "grey2")
    c.vline(14, 3, 9, "cream"); c.px(14, 10, "red")
    c.outline(0.45)
    return c


def icon_spool(thread: str, shine: str) -> Canvas:
    c = Canvas(16, 16)
    c.rect(3, 3, 10, 2, "wood2"); c.rect(3, 11, 10, 2, "wood2")
    c.rect(4, 5, 8, 6, thread)
    for y in (6, 8, 10):
        c.hline(4, 11, y, shine)
    c.line(12, 7, 15, 9, thread)
    c.outline(0.45)
    return c


def icon_hook(metal: str, shine: str, barb: bool) -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(8, 2.5, 1.6, 1.6, metal); c.px(8, 2, (0, 0, 0, 0))
    c.vline(8, 4, 10, metal); c.vline(9, 5, 9, shine)
    for (x, y) in ((8, 11), (7, 12), (6, 12), (5, 11), (4, 10), (4, 9)):
        c.px(x, y, metal)
    c.px(4, 8, metal)
    if barb:
        c.px(5, 8, shine); c.px(5, 9, metal)
    c.outline(0.45)
    return c


def icon_reel(body: str, rim: str, metal_handle: bool) -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(7, 8, 5.5, 5.5, rim); c.ellipse(7, 8, 4, 4, body); c.ellipse(7, 8, 1.5, 1.5, rim)
    c.line(7, 8, 13, 4, "grey3" if metal_handle else "wood1"); c.ellipse(13.5, 3.5, 1.4, 1.4, "red")
    c.rect(4, 13, 7, 2, "grey1")
    c.outline(0.45)
    return c


# --- Kitchen: ingredients and dishes -------------------------------------------

def icon_bigas() -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(8, 10, 5, 4.5, "#d8c49a"); c.ellipse(7, 9, 3.5, 3, "#e8d8b0")
    c.rect(5, 4, 6, 3, "#d8c49a"); c.hline(5, 10, 6, "#a8642a")  # tied neck
    for (x, y) in ((6, 3), (8, 2), (10, 3), (7, 3), (9, 3)):
        c.px(x, y, "#fffaf0")
    c.px(7, 11, "#b89a6a"); c.px(9, 12, "#b89a6a")
    c.outline(0.45)
    return c


def icon_kamatis() -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(8, 9, 5, 4.5, "#d8322a"); c.ellipse(7, 8, 3, 2.5, "#f05040")
    c.px(6, 7, "#ffb0a0")
    for (x, y) in ((7, 4), (8, 4), (9, 4), (6, 5), (10, 5), (8, 3)):
        c.px(x, y, "#3f8a3a")
    c.outline(0.45)
    return c


def icon_sampalok() -> Canvas:
    c = Canvas(16, 16)
    for (x0, y0, x1, y1) in ((3, 11, 12, 4), (5, 13, 13, 8)):
        c.line(x0, y0, x1, y1, "#8a5a30"); c.line(x0, y0 - 1, x1, y1 - 1, "#a8723e")
    for (x, y) in ((5, 9), (8, 7), (11, 5), (7, 12), (10, 10)):
        c.px(x, y, "#6a4020")  # the bumps of the seeds inside
    c.outline(0.45)
    return c


def icon_suka() -> Canvas:
    c = Canvas(16, 16)
    c.rect(6, 6, 5, 8, "#d8e8e0"); c.rect(7, 3, 3, 3, "#d8e8e0"); c.rect(7, 2, 3, 1, "#c0392b")
    c.rect(6, 9, 5, 5, "#f0e6c8")  # the vinegar
    c.rect(6, 10, 5, 2, "#f2c14e")  # label
    c.vline(7, 7, 13, "#ffffff")
    c.outline(0.45)
    return c


def icon_gata() -> Canvas:
    c = Canvas(16, 16)
    c.ellipse(8, 10, 6, 4, "#6a4020"); c.ellipse(8, 9, 5, 2.5, "#fffaf0")  # half a coconut, full of milk
    c.hline(4, 12, 12, "#4a2c14")
    c.px(6, 9, "#ffffff"); c.px(10, 8, "#f4ead8")
    c.outline(0.45)
    return c


def icon_kalamansi() -> Canvas:
    c = Canvas(16, 16)
    for (x, y) in ((6, 10), (10, 9), (8, 6)):
        c.ellipse(x, y, 2.8, 2.6, "#4f9a3a"); c.ellipse(x - 0.6, y - 0.6, 1.6, 1.4, "#7cc04e")
        c.px(x, y - 2, "#2f6a2a")
    c.px(9, 10, "#f2c14e")  # one cut open
    c.outline(0.45)
    return c


def icon_dish(soup: str, chunks: list[tuple[int, int, str]], plate: bool = False) -> Canvas:
    """A bowl (or plate) of something good, with a wisp of steam."""
    c = Canvas(16, 16)
    if plate:
        c.ellipse(8, 11, 7, 3, "#f4f1e8"); c.ellipse(8, 11, 5.5, 2, "#e6e0d0")
        c.ellipse(8, 10, 5, 2, soup)
    else:
        for y in range(10, 15):  # bowl body
            half = 6.5 - (y - 10) * 0.9
            c.hline(round(8 - half), round(8 + half), y, "#e8f0f4" if y < 13 else "#c8d6de")
        c.hline(5, 11, 14, "#9ab0bc")
        c.ellipse(8, 8.5, 6.2, 2.6, "#ffffff")  # the rim
        c.ellipse(8, 8.5, 5.2, 1.9, soup)
    for (x, y, col) in chunks:
        c.px(x, y, col)
    for (x, y) in ((6, 4), (7, 3), (6, 2), (10, 4), (11, 3), (10, 2)):  # steam
        c.px(x, y, "#ffffff", 150)
    c.outline(0.45)
    return c


def icon_trophy(metal: str, shine: str) -> Canvas:
    c = Canvas(16, 16)
    c.rect(4, 3, 8, 5, metal); c.ellipse(8, 7, 4, 3, metal)  # the cup
    c.vline(5, 4, 7, shine); c.px(6, 3, shine)
    c.rect(2, 4, 2, 3, metal); c.rect(12, 4, 2, 3, metal)  # handles
    c.px(2, 4, shade(metal, 0.7)); c.px(13, 6, shade(metal, 0.7))
    c.rect(7, 10, 2, 2, metal); c.rect(5, 12, 6, 2, "#6b4524"); c.hline(5, 10, 12, "#8a5a30")
    c.px(8, 5, "#3a8ad8")  # a little fish engraved
    c.outline(0.45)
    return c


def build_kitchen_icons() -> None:
    icon_trophy("#f2c14e", "#fff3c0").save("assets/sprites/items/tropeo_ginto.png")
    icon_trophy("#c8d0d8", "#ffffff").save("assets/sprites/items/tropeo_pilak.png")
    icon_trophy("#c8844a", "#f0c08a").save("assets/sprites/items/tropeo_tanso.png")
    for name, fn in (("bigas", icon_bigas), ("kamatis", icon_kamatis), ("sampalok", icon_sampalok),
                     ("suka", icon_suka), ("gata", icon_gata), ("kalamansi", icon_kalamansi)):
        fn().save(f"assets/sprites/items/{name}.png")
    fish = "#b8c4cc"
    icon_dish("#f4ead0", [(5, 9, fish), (6, 9, fish), (7, 9, fish), (8, 9, fish), (9, 9, fish), (10, 9, fish),
                          (4, 9, "#8a9aa4"), (11, 10, "#8a9aa4"), (7, 8, "#6a4020"), (9, 8, "#6a4020"),
                          (12, 9, "#4f9a3a")], plate=True).save("assets/sprites/items/inihaw_na_isda.png")
    icon_dish("#fffaf0", [(5, 8, "#f2e2b0"), (7, 7, "#f2e2b0"), (9, 8, "#c88a40"), (10, 7, "#f2e2b0"),
                          (6, 7, "#c88a40")]).save("assets/sprites/items/sinangag.png")
    icon_dish("#eef4ea", [(5, 8, "#f8f0f0"), (7, 8, "#f8f0f0"), (9, 7, "#f8f0f0"), (10, 8, "#d8322a"),
                          (6, 7, "#4f9a3a"), (8, 8, "#c0392b")]).save("assets/sprites/items/kinilaw.png")
    icon_dish("#b08a50", [(5, 8, fish), (6, 8, fish), (9, 8, fish), (10, 7, fish), (7, 7, "#f4e9cf"),
                          (8, 8, "#6a4020")]).save("assets/sprites/items/paksiw_na_isda.png")
    icon_dish("#e8c070", [(5, 8, "#d8322a"), (9, 7, "#d8322a"), (7, 8, fish), (8, 7, fish), (10, 8, "#3f8a3a"),
                          (6, 7, "#3f8a3a")]).save("assets/sprites/items/sinigang_na_isda.png")
    icon_dish("#fff4dc", [(6, 8, fish), (7, 8, fish), (9, 7, "#e8a040"), (10, 8, "#3f8a3a"),
                          (5, 7, "#d8322a")]).save("assets/sprites/items/ginataang_isda.png")


def icon_hiwa() -> Canvas:
    c = Canvas(16, 16)
    for (x, y) in ((4, 9), (9, 7), (8, 11)):
        c.rect(x, y, 4, 3, "#e8a0a0"); c.hline(x, x + 3, y, "grey3"); c.px(x + 1, y + 2, "#c86a6a")
    c.outline(0.45)
    return c


def bobber() -> Canvas:
    c = Canvas(8, 8)
    c.vline(4, 0, 2, "ink")
    c.ellipse(4, 5, 2.6, 2.6, "cream")
    c.rect(2, 3, 5, 2, "red"); c.px(3, 2, "red"); c.px(4, 2, "red"); c.px(5, 2, "red")
    c.px(3, 3, shade("red", 1.3))
    return c


def bite_bubble() -> Canvas:
    c = Canvas(10, 14)
    c.rect(1, 0, 8, 10, "cream"); c.px(1, 0, (0, 0, 0, 0)); c.px(8, 0, (0, 0, 0, 0))
    c.rect(4, 2, 2, 4, "red"); c.rect(4, 7, 2, 2, "red")
    c.px(4, 10, "cream"); c.px(5, 10, "cream"); c.px(4, 11, "cream")
    c.outline(0.3)
    return c


def ripple(frame: int) -> Canvas:
    c = Canvas(16, 8)
    r = 2 + frame * 2
    for ang in range(0, 360, 8):
        a = math.radians(ang)
        x, y = 8 + math.cos(a) * r, 4 + math.sin(a) * r * 0.45
        c.px(round(x), round(y), "foam", 220 - frame * 60)
    return c


def turtle_icon() -> Canvas:
    """The pawikan (green sea turtle), seen from above."""
    c = Canvas(16, 16)
    for (x, y) in ((3, 4), (12, 4), (3, 11), (12, 11)):  # flippers
        c.ellipse(x, y, 2.2, 1.4, "#5f8a4a")
    c.ellipse(13.5, 7.5, 2, 1.7, "#7aa05a")  # head
    c.px(14, 7, "ink")
    c.ellipse(7.5, 7.5, 5, 4.3, "#6a4a2a")  # shell
    for (x, y) in ((6, 6), (9, 6), (7, 9), (5, 8), (10, 8)):
        c.px(x, y, "#a8804a"); c.px(x + 1, y, "#8a6a3a")
    c.px(5, 5, "#c9a26a")
    c.outline(0.4)
    return c


def eel_icon() -> Canvas:
    """The igat (mangrove eel): a long wavy body."""
    c = Canvas(16, 16)
    for x in range(1, 15):
        y = round(8 + math.sin(x * 0.7) * 2)
        c.px(x, y, "#4a4a30"); c.px(x, y + 1, "#6a6a40"); c.px(x, y - 1, "#3a3a24")
    c.px(14, 7, "ink"); c.px(1, 8, "#2a2a1a")
    c.outline(0.4)
    return c


def mameng_icon() -> Canvas:
    """Humphead wrasse: a big blue-green wrasse with a bulging forehead."""
    c = fish_icon(dict(length=14, height=9, back="#2a7a8a", belly="#6ac0b0", fin="#1a5a6a", tail="round",
                       pattern="mottled", accent="#9ae0d0", big_mouth=True))
    for (x, y) in ((11, 3), (12, 3), (13, 4), (12, 4), (11, 4), (13, 5)):  # the hump
        c.px(x, y, "#2a7a8a")
    c.px(11, 2, shade("#2a7a8a", 0.45)); c.px(12, 2, shade("#2a7a8a", 0.45)); c.px(14, 4, shade("#2a7a8a", 0.45))
    return c


def haring_liwanag_icon() -> Canvas:
    """The King of Light: a golden fish with glowing fins and a soft halo."""
    c = fish_icon(dict(length=10, height=7, back="#f2b23e", belly="#fff3c0", fin="#7fe8e0", tail="crescent",
                       pattern="spots", accent="#ffffff"))
    for (x, y) in ((8, 3), (10, 2), (12, 3)):  # a crown of fin rays
        c.px(x, y, "#7fe8e0")
    for (x, y, alpha) in ((14, 2, 230), (2, 12, 200), (13, 13, 160), (1, 3, 140)):  # it sparkles
        c.px(x, y, "#e8ffff", alpha)
    return c


def haring_dalag_icon() -> Canvas:
    """The King of the Mudfish: a huge snakehead with golden scales."""
    c = fish_icon(dict(length=15, height=6, back="#8a6a20", belly="#f2d890", fin="#5a4010", tail="round",
                       pattern="mottled", accent="#f2c14e", big_mouth=True))
    for (x, y, alpha) in ((14, 3, 220), (2, 12, 180), (12, 13, 150)):
        c.px(x, y, "#fff3c0", alpha)
    return c


def kanduli_whiskers(c: Canvas) -> Canvas:
    for (x, y) in ((14, 9), (15, 10), (14, 10), (15, 11)):
        c.px(x, y, "#2a2a34")
    return c


def build_fishing() -> None:
    for fish_id, spec in FISH.items():
        fish_icon(spec).save(f"assets/sprites/fish/fish_{fish_id}.png")
    mameng_icon().save("assets/sprites/fish/fish_mameng.png")
    haring_liwanag_icon().save("assets/sprites/fish/fish_haring_liwanag.png")
    haring_dalag_icon().save("assets/sprites/fish/fish_haring_dalag.png")
    kanduli_whiskers(fish_icon(FISH["kanduli"])).save("assets/sprites/fish/fish_kanduli.png")
    turtle_icon().save("assets/sprites/fish/fish_pawikan.png")
    eel_icon().save("assets/sprites/fish/fish_igat.png")
    icon_tinapay().save("assets/sprites/items/bait_tinapay.png")
    icon_bulate().save("assets/sprites/items/bait_bulate.png")
    icon_hipon().save("assets/sprites/items/bait_hipon.png")
    icon_pusit().save("assets/sprites/items/bait_pusit.png")
    icon_rod_kawayan().save("assets/sprites/items/rod_kawayan.png")
    icon_rod("#a8642a", "nipa1", True).save("assets/sprites/items/rod_yantok.png")
    icon_rod("#e6eef2", "red", False).save("assets/sprites/items/rod_fiberglass.png")
    lolo = icon_rod("#7a3a1e", "#f2c14e", True)  # narra with golden wraps...
    for (x, y) in ((2, 13), (3, 13), (2, 12)):  # ...and a carabao-horn butt
        lolo.px(x, y, "#2a2024")
    lolo.px(13, 1, "#fff3c0", 220)
    lolo.save("assets/sprites/items/rod_lolo.png")
    icon_kawayan().save("assets/sprites/items/kawayan.png")
    icon_yantok().save("assets/sprites/items/yantok.png")
    icon_lubid().save("assets/sprites/items/lubid.png")
    icon_alambre().save("assets/sprites/items/alambre.png")
    icon_kahoy().save("assets/sprites/items/matigas_na_kahoy.png")
    icon_kabibe().save("assets/sprites/items/kabibe.png")
    icon_spool("nipa1", "nipa0").save("assets/sprites/items/line_abaca.png")
    icon_spool("#8fd0f0", "#d8f2ff").save("assets/sprites/items/line_nylon.png")
    icon_hook("grey1", "grey2", False).save("assets/sprites/items/hook_kawad.png")
    icon_hook("grey2", "cream", True).save("assets/sprites/items/hook_steel.png")
    icon_reel("wood2", "wood1", False).save("assets/sprites/items/reel_kahoy.png")
    icon_reel("grey2", "grey1", True).save("assets/sprites/items/reel_metal.png")
    icon_hiwa().save("assets/sprites/items/bait_hiwa.png")
    build_kitchen_icons()
    bobber().save("assets/sprites/fishing/bobber.png")
    bite_bubble().save("assets/sprites/fishing/bite_bubble.png")
    sheet = Canvas(48, 8)
    for f in range(3):
        sheet.paste(ripple(f), f * 16, 0)
    sheet.save("assets/sprites/fishing/ripple.png")


# ----------------------------------------------------------------------------
# UI
# ----------------------------------------------------------------------------
def panel(fill="cream", border="wood1", inner="wood3") -> Canvas:
    c = Canvas(24, 24)
    c.rect(1, 1, 22, 22, border)
    c.rect(3, 3, 18, 18, inner)
    c.rect(4, 4, 16, 16, fill)
    c.hline(2, 21, 1, shade(border, 1.2)); c.hline(4, 19, 4, shade(fill, 0.92))
    for (x, y) in ((1, 1), (22, 1), (1, 22), (22, 22)):
        c.px(x, y, (0, 0, 0, 0))
    for (x, y) in ((2, 2), (21, 2), (2, 21), (21, 21)):
        c.px(x, y, "yellow")
    c.outline(0.5)
    return c


def button(state: str) -> Canvas:
    c = Canvas(16, 16)
    base = {"normal": "wood3", "hover": "nipa1", "pressed": "wood2", "disabled": "grey2", "focus": "wood3"}[state]
    oy = 1 if state == "pressed" else 0
    c.rect(1, 1 + oy, 14, 13, base)
    c.hline(2, 13, 1 + oy, shade(base, 1.25))
    if state != "pressed":
        c.rect(1, 14, 14, 1, shade(base, 0.6))
    c.vline(1, 2 + oy, 13 + oy, shade(base, 0.85)); c.vline(14, 2 + oy, 13 + oy, shade(base, 0.8))
    c.outline(0.4)
    if state == "focus":
        for x in range(0, 16):
            c.px(x, 0, "yellow"); c.px(x, 15, "yellow")
        for y in range(0, 16):
            c.px(0, y, "yellow"); c.px(15, y, "yellow")
    return c


def joystick_base() -> Canvas:
    c = Canvas(48, 48)
    c.ellipse(24, 24, 23, 23, "ink", 110)
    c.ellipse(24, 24, 21, 21, "night1", 120)
    for ang in (0, 90, 180, 270):
        a = math.radians(ang)
        x, y = 24 + math.cos(a) * 16, 24 + math.sin(a) * 16
        c.ellipse(x, y, 2, 2, "cream", 160)
    return c


def joystick_knob() -> Canvas:
    c = Canvas(24, 24)
    c.ellipse(12, 12, 11, 11, "ink", 200)
    c.ellipse(12, 12, 10, 10, "cream", 230)
    c.ellipse(11, 10, 6, 5, shade("cream", 1.1), 230)
    return c


def round_button(color: str, size: int = 40) -> Canvas:
    c = Canvas(size, size)
    r = size / 2
    c.ellipse(r, r + 1, r - 1, r - 1, "ink", 200)
    c.ellipse(r, r, r - 2, r - 2, color, 230)
    c.ellipse(r - 2, r - 4, r - 8, r - 9, shade(color, 1.2), 230)
    return c


def icon_coin() -> Canvas:
    c = Canvas(12, 12)
    c.ellipse(6, 6, 5.5, 5.5, "#b8862a")
    c.ellipse(6, 6, 4.5, 4.5, "yellow")
    for y in range(3, 9):
        c.px(5, y, "#b8862a")
    c.hline(5, 7, 3, "#b8862a"); c.px(8, 4, "#b8862a"); c.hline(5, 7, 5, "#b8862a"); c.hline(4, 8, 4, "#b8862a")
    c.outline(0.5)
    return c


def icon_sun() -> Canvas:
    c = Canvas(12, 12)
    c.ellipse(6, 6, 3, 3, "sun2")
    for (x, y) in ((6, 0), (6, 11), (0, 6), (11, 6), (2, 2), (9, 2), (2, 9), (9, 9)):
        c.px(x, y, "sun1")
    c.outline(0.6)
    return c


def _cloud(c: Canvas, x: float, y: float, light="#e9eef5", dark="#9aa6b8") -> None:
    for (cx, cy, r) in ((x, y + 1, 2.6), (x + 3, y - 0.5, 3.1), (x + 6, y + 1, 2.4)):
        c.ellipse(cx, cy, r, r - 0.4, dark)
    for (cx, cy, r) in ((x, y + 0.5, 2.0), (x + 3, y - 1, 2.5), (x + 6, y + 0.5, 1.8)):
        c.ellipse(cx, cy, r, r - 0.4, light)


def icon_moon() -> Canvas:
    c = Canvas(12, 12)
    c.ellipse(6, 6, 4, 4, "#f4e9cf")
    c.ellipse(8, 4.6, 3.4, 3.4, (0, 0, 0, 0))
    for y in range(12):
        for x in range(12):
            if c.get(x, y)[3] and ((x - 8) ** 2 + (y - 4.6) ** 2) <= 3.4 ** 2:
                c.px(x, y, (0, 0, 0, 0))
    c.px(10, 9, "#ffd56b"); c.px(10, 2, "#ffd56b")
    c.outline(0.6)
    return c


def icon_cloud() -> Canvas:
    c = Canvas(12, 12)
    c.ellipse(4, 4, 2.6, 2.6, "sun2")
    _cloud(c, 3, 7)
    c.outline(0.6)
    return c


def icon_rain() -> Canvas:
    c = Canvas(12, 12)
    _cloud(c, 3, 4, "#c3c8d2", "#6b6f7d")
    for (x, y) in ((2, 9), (5, 10), (8, 9), (3, 11), (9, 11)):
        c.px(x, y, "#6fb8e8")
    c.outline(0.6)
    return c


def icon_storm() -> Canvas:
    c = Canvas(12, 12)
    _cloud(c, 3, 4, "#9aa0aa", "#4a4e5a")
    for (x, y) in ((6, 7), (5, 8), (6, 8), (7, 8), (6, 9), (5, 10), (4, 11)):
        c.px(x, y, "#ffd56b")
    c.px(2, 10, "#6fb8e8"); c.px(9, 9, "#6fb8e8")
    c.outline(0.6)
    return c


def icon_pause() -> Canvas:
    c = round_button("night1", 28)
    c.rect(10, 8, 3, 12, "cream"); c.rect(16, 8, 3, 12, "cream")
    return c


def title_background() -> Canvas:
    w, h = 640, 360
    c = Canvas(w, h)
    sky = ["#2a2350", "#4a2f62", "#7a3d68", "#b2506a", "sun0", "sun1", "sun2"]
    horizon = 230
    for y in range(horizon):
        t = y / horizon
        idx = t * (len(sky) - 1)
        i0 = int(idx)
        frac = idx - i0
        for x in range(w):
            thr = ((x % 4) * 4 + (y % 4)) / 16.0  # ordered dither between bands
            col = sky[min(i0 + (1 if frac > thr else 0), len(sky) - 1)]
            c.img.putpixel((x, y), rgba(col))
    c.ellipse(430, 205, 34, 34, "sun2")
    c.ellipse(430, 205, 28, 28, "#fff1b0")
    rnd = random.Random(7)
    for _ in range(14):  # clouds
        cx, cy = rnd.randrange(0, w), rnd.randrange(40, 170)
        for k in range(5):
            c.ellipse(cx + k * 9, cy + (k % 2) * 2, 12, 4, "#f7b98a" if cy > 110 else "#9a5a7a", 180)
    for y in range(horizon, h):
        t = (y - horizon) / (h - horizon)
        base = "deep1" if t < 0.4 else "deep0"
        for x in range(w):
            c.img.putpixel((x, y), rgba(base))
    for y in range(horizon, h, 3):  # sun reflection
        spread = 10 + (y - horizon) * 0.55
        for x in range(int(430 - spread), int(430 + spread)):
            if rnd.random() < 0.35:
                c.px(x, y, "sun2" if rnd.random() < 0.5 else "sun1")
    for _ in range(260):
        x, y = rnd.randrange(w), rnd.randrange(horizon + 4, h)
        c.hline(x, x + rnd.randrange(2, 7), y, "reef0")
    for (x0, x1, ht) in ((0, 170, 26), (120, 260, 14), (520, 640, 34)):  # far islands
        for x in range(x0, x1):
            t = (x - x0) / (x1 - x0)
            hh = int(ht * math.sin(math.pi * t) ** 0.6)
            for y in range(horizon - hh, horizon):
                c.px(x, y, "#2a1f3e")
    for (px, py, s) in ((40, 205, 1.0), (75, 210, 0.8), (585, 198, 1.1), (610, 204, 0.7)):
        for i in range(int(40 * s)):
            c.px(px + int(i * 0.15), py - i, "#1e1630"); c.px(px + 1 + int(i * 0.15), py - i, "#1e1630")
        tx, ty = px + int(40 * s * 0.15), py - int(40 * s)
        for ang in range(0, 360, 40):
            a = math.radians(ang)
            for k in range(int(16 * s)):
                c.px(tx + int(math.cos(a) * k), ty + int(math.sin(a) * k * 0.6 + (k * k) * 0.02), "#1e1630")
    bx, by = 300, 280  # bangka silhouette
    for x in range(bx - 30, bx + 31):
        t = abs(x - bx) / 30
        hh = int(4 * (1 - t ** 2))
        for y in range(by - hh, by + 1):
            c.px(x, y, "#120e1e")
    c.hline(bx - 26, bx + 26, by - 9, "#120e1e"); c.hline(bx - 26, bx + 26, by + 4, "#120e1e")
    c.vline(bx - 10, by - 9, by + 4, "#120e1e"); c.vline(bx + 12, by - 9, by + 4, "#120e1e")
    c.rect(bx - 2, by - 14, 4, 10, "#120e1e"); c.ellipse(bx, by - 16, 3, 3, "#120e1e")
    for i in range(14):
        c.px(bx + 3 + i, by - 10 + i, "#120e1e")
    return c


def render_text(text: str, scale: int, fill: str, outline_col: str | None = None) -> Canvas:
    width = sum((len(G[ch][0]) + 1) if ch in G else SPACE_ADVANCE for ch in text)
    pad = 2 if outline_col else 0
    c = Canvas(width * scale + pad * 2, CELL_HEIGHT * scale + pad * 2)
    x = pad
    for ch in text:
        if ch not in G:
            x += SPACE_ADVANCE * scale
            continue
        rows = G[ch]
        for ry, row in enumerate(rows):
            for rx, v in enumerate(row):
                if v == "#":
                    c.rect(x + rx * scale, pad + ry * scale, scale, scale, fill)
        x += (len(rows[0]) + 1) * scale
    if outline_col:
        for _ in range(pad):
            c.outline(0.3)
    return c


def title_logo() -> Canvas:
    big = render_text("ALON", 8, "cream", "ink")
    for y in range(big.h):  # warm gradient on the letters
        for x in range(big.w):
            p = big.get(x, y)
            if p[3] == 255 and p[:3] == rgba("cream")[:3]:
                t = y / big.h
                big.img.putpixel((x, y), rgba("sun2" if t < 0.45 else "sun1" if t < 0.75 else "sun0"))
    sub = render_text("BUHAY MANGINGISDA", 2, "cream", "ink")
    c = Canvas(max(big.w, sub.w) + 8, big.h + sub.h + 10)
    c.paste(big, (c.w - big.w) // 2, 0)
    c.paste(sub, (c.w - sub.w) // 2, big.h + 6)
    return c


def slider_grabber(highlight: bool) -> Canvas:
    c = Canvas(8, 12)
    base = "yellow" if highlight else "wood3"
    c.rect(1, 1, 6, 10, base)
    c.hline(2, 5, 1, shade(base, 1.25)); c.hline(1, 6, 10, shade(base, 0.7))
    c.vline(3, 4, 7, shade(base, 0.7)); c.vline(4, 4, 7, shade(base, 0.7))
    c.outline(0.4)
    return c


def fish_button() -> Canvas:
    c = round_button("blue", 44)
    icon = fish_icon(FISH["bangus"]).img.resize((32, 32), Image.NEAREST)
    c.img.alpha_composite(icon, (6, 5))
    return c


def bag_button() -> Canvas:
    c = round_button("night1", 28)
    c.rect(8, 11, 12, 10, "nipa1")
    for y in range(12, 21, 2):
        c.hline(8, 19, y, "nipa0")
    for x in range(9, 20, 3):
        c.vline(x, 11, 20, "nipa0")
    c.hline(8, 19, 11, "red"); c.hline(8, 19, 20, "wood1")
    c.line(10, 11, 12, 6, "wood1"); c.line(17, 11, 15, 6, "wood1"); c.hline(12, 15, 6, "wood1")
    return c


def build_ui() -> None:
    fish_button().save("assets/ui/fish_button.png")
    bag_button().save("assets/ui/bag_button.png")
    slider_grabber(False).save("assets/ui/slider_grabber.png")
    slider_grabber(True).save("assets/ui/slider_grabber_highlight.png")
    panel().save("assets/ui/panel.png")
    panel("night1", "wood0", "wood1").save("assets/ui/panel_dark.png")
    for st in ("normal", "hover", "pressed", "disabled", "focus"):
        button(st).save(f"assets/ui/button_{st}.png")
    joystick_base().save("assets/ui/joystick_base.png")
    joystick_knob().save("assets/ui/joystick_knob.png")
    round_button("red").save("assets/ui/action_button.png")
    icon_pause().save("assets/ui/pause_button.png")
    icon_coin().save("assets/ui/icon_coin.png")
    icon_sun().save("assets/ui/icon_sun.png")
    icon_moon().save("assets/ui/icon_moon.png")
    icon_cloud().save("assets/ui/icon_cloud.png")
    icon_rain().save("assets/ui/icon_rain.png")
    icon_storm().save("assets/ui/icon_storm.png")
    title_background().save("assets/ui/title_background.png")
    title_logo().save("assets/ui/title_logo.png")


# ----------------------------------------------------------------------------
# Bitmap font (BMFont text format, imported natively by Godot)
# ----------------------------------------------------------------------------
def build_font() -> None:
    chars = sorted(G.keys(), key=ord)
    cols = 16
    cell_w = 8
    rows = (len(chars) + cols - 1) // cols
    atlas = Canvas(cols * cell_w, rows * CELL_HEIGHT)
    lines = []
    for i, ch in enumerate(chars):
        glyph = G[ch] + ["." * len(G[ch][0])] * (CELL_HEIGHT - len(G[ch]))
        gx, gy = (i % cols) * cell_w, (i // cols) * CELL_HEIGHT
        for ry, row in enumerate(glyph):
            for rx, v in enumerate(row):
                if v == "#":
                    atlas.px(gx + rx, gy + ry, (255, 255, 255))
        w = len(glyph[0])
        lines.append(f"char id={ord(ch)} x={gx} y={gy} width={w} height={CELL_HEIGHT} "
                     f"xoffset=0 yoffset=1 xadvance={w + 1} page=0 chnl=15")
    lines.append(f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={SPACE_ADVANCE} page=0 chnl=15")
    atlas.save("assets/fonts/alon_pixel_0.png")
    header = [
        'info face="ALON Pixel" size=10 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 '
        'padding=0,0,0,0 spacing=1,1',
        f"common lineHeight=11 base={BASELINE + 1} scaleW={atlas.w} scaleH={atlas.h} pages=1 packed=0",
        'page id=0 file="alon_pixel_0.png"',
        f"chars count={len(lines)}",
    ]
    path = os.path.join(ROOT, "assets/fonts/alon_pixel.fnt")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(header + lines) + "\n")
    print("wrote assets/fonts/alon_pixel.fnt", len(lines), "glyphs")


if __name__ == "__main__":
    build_tileset()
    build_props()
    build_characters()
    build_pets()
    build_bangka()
    build_vessels()
    build_fishing()
    build_ui()
    build_font()
