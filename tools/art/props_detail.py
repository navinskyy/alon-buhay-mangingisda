"""Detailed prop sprites (Phase 4 visual upgrade). Imported by generate_art.py.

Replaces the palm tree, bush and rock with more detailed versions and adds
village dressing: banana plants, a mango tree, hibiscus, reeds, tall grass,
a bamboo fence, a laundry line, a beached bangka, a fish-drying rack (daing),
coconuts, firewood, a water pump (poso), a basketball hoop, flower pots.
Also ambient critter sheets: chicken, seagull, butterfly. All original art.
"""
from __future__ import annotations

import math
import random

from generate_art import P, Canvas, shade, shadow  # noqa: F401  (P used via colors)


def lerp_col(a, b, t: float):
    from generate_art import rgba
    ca, cb = rgba(a), rgba(b)
    return tuple(int(ca[i] + (cb[i] - ca[i]) * t) for i in range(4))


LEAF = ["#1d4a2a", "#2a6236", "#3a7f42", "#4f9a4b", "#6db558", "#93cf6e"]


def frond(c: Canvas, cx: float, cy: float, ang: float, ln: float, droop: float, rnd: random.Random,
          dark=LEAF[1], mid=LEAF[3], light=LEAF[4]) -> None:
    """A palm frond: a curved rib with leaflets hanging off both sides."""
    a = math.radians(ang)
    steps = int(ln * 3)
    for s in range(steps):
        t = s / steps
        x = cx + math.cos(a) * t * ln
        y = cy + math.sin(a) * t * ln + droop * t * t
        c.px(round(x), round(y), light if t < 0.7 else mid)
        if s % 2 == 0 and 0.12 < t < 0.98:
            leaflet = 1 + round((1 - abs(t - 0.45) * 1.6) * 3)
            for side in (-1, 1):
                nx, ny = -math.sin(a) * side, math.cos(a) * side
                for k in range(1, leaflet + 1):
                    lx = round(x + nx * k * 0.9 + math.cos(a) * k * 0.35)
                    ly = round(y + ny * k * 0.9 + k * 0.55)
                    c.px(lx, ly, dark if (side > 0 or k == leaflet) else mid)


def palm_tree() -> Canvas:
    c = Canvas(40, 56)
    rnd = random.Random(5)
    shadow(c, 20, 53, 11, 2.6, 80)
    top_x = 0
    for y in range(54, 18, -1):  # trunk: curved, ringed, shaded
        t = (54 - y) / 36
        x = 18 + round(4 * t * t)
        top_x = x
        ring = (y % 3 == 0)
        c.px(x - 1, y, shade("wood3", 1.05) if not ring else "wood2")
        c.px(x, y, "wood3" if not ring else "wood2")
        c.px(x + 1, y, "wood2" if not ring else "wood1")
        c.px(x + 2, y, "wood1")
        if ring and y % 6 == 0:
            c.px(x + 3, y, "wood1")
    c.px(17, 54, "wood1"); c.px(22, 54, "wood1"); c.px(16, 54, "wood0")
    cx, cy = top_x + 1, 18
    # back fronds (darker), then front fronds
    for ang, ln, dr in ((-150, 15, 6), (-110, 12, 3), (-60, 12, 3), (-25, 15, 6), (200, 13, 9)):
        frond(c, cx, cy, ang, ln, dr, rnd, LEAF[0], LEAF[1], LEAF[2])
    for ang, ln, dr in ((-175, 16, 9), (-5, 17, 10), (25, 13, 10), (150, 14, 10), (95, 9, 5), (60, 11, 8)):
        frond(c, cx, cy, ang, ln, dr, rnd)
    for (x, y) in ((cx - 2, cy + 1), (cx + 1, cy + 2), (cx - 1, cy + 3)):  # coconuts
        c.ellipse(x, y, 1.7, 1.7, "#5b4220")
        c.px(x - 1, y - 1, "#8a6a34")
    c.outline(0.4)
    return c


def bush(variant: int = 0) -> Canvas:
    c = Canvas(20, 18)
    rnd = random.Random(30 + variant)
    shadow(c, 10, 16, 8, 2.0, 75)
    blobs = [(6, 11, 5), (14, 11, 5), (10, 7, 5.5), (10, 12, 5.5)]
    for (x, y, r) in blobs:
        c.ellipse(x, y, r, r - 0.6, LEAF[1])
    for (x, y, r) in blobs:  # lit top-left
        c.ellipse(x - 0.8, y - 1.2, r - 1.6, r - 2.2, LEAF[3])
    for _ in range(26):  # leaf texture
        x, y = rnd.randrange(2, 18), rnd.randrange(3, 15)
        if c.get(x, y)[3]:
            c.px(x, y, rnd.choice((LEAF[2], LEAF[4], LEAF[1])))
    for (x, y) in ((8, 3), (9, 3), (5, 7), (12, 4), (4, 8)):
        if c.get(x, y)[3]:
            c.px(x, y, LEAF[5])
    if variant == 1:  # berries
        for (x, y) in ((6, 12), (13, 9), (10, 13), (15, 13)):
            c.px(x, y, "#c23a3a"); c.px(x, y - 1, "#f06a5a")
    c.outline(0.42)
    return c


def hibiscus() -> Canvas:
    c = bush(2)
    rnd = random.Random(77)
    for _ in range(6):
        x, y = rnd.randrange(4, 16), rnd.randrange(4, 13)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)):
            c.px(x + dx, y + dy, "#e2383f" if (dx or dy) else "#ffd56b")
        c.px(x + 1, y - 1, "#ff6b6b")
    return c


def rock(variant: int = 0) -> Canvas:
    c = Canvas(18, 16)
    shadow(c, 9, 13, 7.5, 2, 85)
    if variant == 0:
        pts = [(9, 9, 6.5, 4.6)]
    else:
        pts = [(7, 10, 5, 3.6), (12, 8.5, 4, 3.4)]
    for (x, y, rx, ry) in pts:
        c.ellipse(x, y, rx, ry, "grey1")
        c.ellipse(x - 0.6, y - 1, rx - 1.2, ry - 1.4, "grey2")
        c.ellipse(x - 1.6, y - 2, rx - 3.2, ry - 2.8, "grey3")
        c.px(round(x + rx - 2), round(y + 1), "grey0"); c.px(round(x + rx - 3), round(y + 2), "grey0")
    c.px(6, 9, "grey1"); c.px(7, 10, "grey1")  # crack
    for (x, y) in ((4, 11), (5, 12), (13, 11)):  # moss
        if c.get(x, y)[3]:
            c.px(x, y, LEAF[2])
    c.outline(0.4)
    return c


def banana_plant() -> Canvas:
    c = Canvas(28, 34)
    shadow(c, 14, 31, 9, 2.2, 75)
    for y in range(31, 15, -1):  # pseudo-stem
        c.px(13, y, "#7f9a4a"); c.px(14, y, "#6a8540"); c.px(15, y, "#4f6a30")
    leaves = ((-160, 13, 8), (-120, 12, 3), (-60, 12, 3), (-20, 13, 8), (160, 9, 7), (20, 9, 7))
    for ang, ln, dr in leaves:
        a = math.radians(ang)
        for s in range(int(ln * 3)):
            t = s / (ln * 3)
            x = 14 + math.cos(a) * t * ln
            y = 16 + math.sin(a) * t * ln + dr * t * t
            width = 2.6 * math.sin(t * math.pi) + 0.6
            nx, ny = -math.sin(a), math.cos(a)
            for k in range(-round(width), round(width) + 1):
                col = "#8ccf5a" if k < 0 else "#5fa043"
                if abs(k) == round(width):
                    col = "#3e7a34"
                if (s + k * 3) % 11 == 0 and k != 0:  # torn edges
                    continue
                c.px(round(x + nx * k * 0.8), round(y + ny * k * 0.8), col)
            c.px(round(x), round(y), "#c7e58a")
    for (x, y) in ((16, 19), (17, 20), (16, 21)):  # a hanging bunch
        c.ellipse(x, y, 1.4, 1, "#c7c247")
    c.px(18, 22, "#7a3a5a"); c.px(18, 23, "#5a2a42")  # banana flower
    c.outline(0.42)
    return c


def mango_tree() -> Canvas:
    c = Canvas(56, 64)
    rnd = random.Random(12)
    shadow(c, 28, 60, 20, 4, 85)
    for y in range(61, 34, -1):  # trunk with roots
        w = 3 + (2 if y > 57 else 0)
        for x in range(27 - w // 2 - 1, 27 + w // 2 + 2):
            col = "wood2" if x < 27 else "wood1"
            if (x + y) % 5 == 0:
                col = "wood0"
            c.px(x, y, col)
    c.line(27, 44, 18, 34, "wood1"); c.line(28, 42, 37, 33, "wood1")
    blobs = [(18, 26, 11), (37, 25, 12), (27, 16, 13), (14, 33, 8), (42, 33, 8), (28, 30, 11)]
    for (x, y, r) in blobs:
        c.ellipse(x, y, r, r - 1, LEAF[1])
    for (x, y, r) in blobs:
        c.ellipse(x - 1.5, y - 2, r - 3, r - 4, LEAF[2])
        c.ellipse(x - 3, y - 4, r - 7, r - 7.5, LEAF[3])
    for _ in range(160):
        x, y = rnd.randrange(2, 54), rnd.randrange(2, 44)
        if c.get(x, y)[3] and c.get(x, y)[1] > 60:
            c.px(x, y, rnd.choice((LEAF[0], LEAF[2], LEAF[3], LEAF[4], LEAF[1])))
    for (x, y) in ((20, 33), (33, 36), (38, 28), (16, 24), (29, 22)):  # mangoes
        c.ellipse(x, y, 1.6, 2, "#f2b33d")
        c.px(x - 1, y - 1, "#ffd97a"); c.px(x, y - 2, "#4f9a4b")
    c.outline(0.4)
    return c


def tall_grass(variant: int = 0) -> Canvas:
    c = Canvas(16, 16)
    rnd = random.Random(50 + variant)
    for i in range(7):
        x = 2 + i * 2 + rnd.randrange(-1, 2)
        hgt = rnd.randrange(6, 12)
        lean = rnd.choice((-1, 0, 1))
        for k in range(hgt):
            xx = x + (lean if k > hgt * 0.6 else 0)
            c.px(xx, 15 - k, LEAF[1 + min(3, k // 3)])
    if variant == 1:
        for (x, y) in ((4, 5), (10, 4)):
            c.px(x, y, "#e9d98a"); c.px(x, y - 1, "#f4e9cf")
    c.outline(0.45)
    return c


def reeds() -> Canvas:
    c = Canvas(18, 26)
    rnd = random.Random(61)
    for i in range(8):
        x = 2 + i * 2
        hgt = rnd.randrange(12, 22)
        for k in range(hgt):
            c.px(x + (1 if k > hgt - 4 and i % 2 else 0), 25 - k, "#5a7f3a" if k < hgt - 6 else "#7fa04a")
        if i % 2 == 0:  # cattail heads
            top = 25 - hgt
            for k in range(4):
                c.px(x, top + k, "#6a4024"); c.px(x + 1, top + k, "#4f2e18")
    c.outline(0.45)
    return c


def bamboo_fence() -> Canvas:
    c = Canvas(16, 22)
    for x in (1, 8, 14):
        for y in range(4, 21):
            c.px(x, y, "#c9b06a"); c.px(x + 1, y, "#a88a4a")
            if y % 6 == 0:
                c.px(x, y, "#8a6f3a"); c.px(x + 1, y, "#7a5f30")
        c.px(x, 3, "#e0c87e"); c.px(x + 1, 3, "#c9b06a")
    for y in (8, 14):
        for x in range(0, 16):
            c.px(x, y, "#d6bd77"); c.px(x, y + 1, "#a88a4a")
    c.outline(0.45)
    return c


def laundry_line() -> Canvas:
    c = Canvas(48, 34)
    shadow(c, 24, 32, 20, 1.6, 50)
    for x in (2, 45):
        c.vline(x, 6, 32, "wood2"); c.vline(x + 1, 6, 32, "wood1")
    for x in range(3, 46):
        sag = round(3 * math.sin((x - 3) / 42 * math.pi))
        c.px(x, 7 + sag, "#f4e9cf")
    clothes = [(7, "#d8433a", 8, 10), (17, "#2f7fd0", 7, 12), (26, "#f2c14e", 8, 9), (36, "#f4e9cf", 6, 11)]
    for (x, col, wdt, hgt) in clothes:
        sag = round(3 * math.sin((x + wdt / 2 - 3) / 42 * math.pi))
        top = 8 + sag
        c.rect(x, top, wdt, hgt, col)
        c.vline(x + wdt - 1, top, top + hgt - 1, shade(col, 0.75))
        c.hline(x, x + wdt - 1, top + hgt - 1, shade(col, 0.8))
        c.px(x + 1, top, "wood3"); c.px(x + wdt - 2, top, "wood3")
        if col == "#2f7fd0":  # shorts
            c.rect(x + 3, top + hgt - 4, 1, 4, (0, 0, 0, 0))
    c.outline(0.5)
    return c


def beached_bangka() -> Canvas:
    c = Canvas(56, 26)
    shadow(c, 28, 20, 24, 3, 80)
    for x in range(6, 50):  # hull, seen from the side, tilted on the sand
        t = (x - 6) / 44
        top = 11 + round(2 * (abs(t - 0.5) * 2) ** 2) - 3 * (x < 9) - 3 * (x > 46)
        bottom = 17 - round(3 * (abs(t - 0.5) * 2) ** 3)
        for y in range(top, bottom + 1):
            col = "#f4e9cf" if y < top + 2 else ("#2f7fd0" if y < top + 4 else "#e6dccb")
            if y == bottom:
                col = "#5b3a1e"
            c.px(x, y, col)
        if x % 7 == 3:
            c.px(x, top + 4, "#d8433a")
    c.line(4, 9, 52, 9, "wood2")  # outrigger poles
    for x in (14, 40):
        c.line(x, 9, x - 2, 14, "wood1")
    c.line(2, 6, 54, 6, "wood3"); c.line(2, 7, 54, 7, "wood2")
    c.outline(0.45)
    return c


def drying_rack() -> Canvas:
    c = Canvas(40, 26)
    shadow(c, 20, 24, 18, 2, 60)
    for x in (2, 37):
        c.vline(x, 9, 24, "wood2"); c.vline(x + 1, 9, 24, "wood1")
    c.rect(1, 9, 38, 3, "#b8955a")  # bamboo slat bed
    for x in range(1, 39, 2):
        c.px(x, 9, "#d4b06a"); c.px(x, 11, "#8a6f3a")
    for i, x in enumerate(range(4, 36, 5)):  # split dried fish (daing)
        col = ("#c9a26a", "#b88a50", "#d4b06a")[i % 3]
        c.ellipse(x + 1.5, 7, 2, 3.4, col)
        c.px(x + 1, 5, shade(col, 1.2)); c.px(x + 1, 10, "#7a5a3a"); c.px(x + 2, 10, "#7a5a3a")
        c.px(x + 1, 4, "#5b4a3a")
    c.outline(0.45)
    return c


def coconut_pile() -> Canvas:
    c = Canvas(16, 14)
    shadow(c, 8, 12, 7, 1.6, 70)
    for (x, y) in ((5, 10), (10, 10), (7.5, 7), (12.5, 8)):
        c.ellipse(x, y, 2.8, 2.6, "#5b4220")
        c.ellipse(x - 0.7, y - 0.8, 1.6, 1.3, "#8a6a34")
        c.px(round(x) + 1, round(y) + 1, "#3a2a12")
    c.px(3, 12, "#6db558"); c.px(4, 12, "#4f9a4b")  # one green coconut leaf
    c.outline(0.45)
    return c


def firewood() -> Canvas:
    c = Canvas(18, 14)
    shadow(c, 9, 12, 8, 1.6, 70)
    for row, (y, n) in enumerate(((10, 4), (7, 3), (4, 2))):
        for i in range(n):
            x = 2 + i * 4 + row * 2
            c.ellipse(x + 1.5, y, 2, 1.8, "wood1")
            c.px(x + 1, y, "wood3"); c.px(x + 2, y, "wood2"); c.px(x + 1, y - 1, "#e0c08a")
    c.outline(0.45)
    return c


def water_pump() -> Canvas:
    c = Canvas(16, 26)
    shadow(c, 8, 24, 7, 1.8, 70)
    c.ellipse(8, 22, 6, 2.5, "grey1"); c.ellipse(8, 21.5, 5, 1.8, "grey2")  # concrete base
    c.ellipse(8, 21.5, 2.6, 1, "#4f8fb0")  # puddle
    for y in range(7, 21):
        c.px(6, y, "#3a5a6a"); c.px(7, y, "#4f7a8a"); c.px(8, y, "#2f4a58")
    c.rect(5, 6, 5, 3, "#2f4a58"); c.px(6, 6, "#6f9aaa")
    c.line(9, 7, 14, 3, "#3a5a6a"); c.px(14, 3, "#6f9aaa")  # handle
    c.rect(9, 11, 3, 2, "#2f4a58"); c.px(11, 13, "#6fb8d8")  # spout and a drip
    c.outline(0.45)
    return c


def basketball_hoop() -> Canvas:
    c = Canvas(26, 52)
    shadow(c, 12, 50, 7, 2, 70)
    for y in range(14, 50):
        c.px(11, y, "grey2"); c.px(12, y, "grey1"); c.px(13, y, "grey0")
    c.rect(3, 2, 20, 13, "#f4e9cf")  # backboard
    c.rect(3, 2, 20, 1, "grey2"); c.rect(3, 14, 20, 1, "grey1")
    c.vline(3, 2, 14, "grey2"); c.vline(22, 2, 14, "grey1")
    c.rect(9, 7, 8, 5, (0, 0, 0, 0)); c.rect(9, 7, 8, 5, "#f4e9cf")
    for x in range(9, 17):
        c.px(x, 7, "#d8433a"); c.px(x, 11, "#d8433a")
    c.vline(9, 7, 11, "#d8433a"); c.vline(16, 7, 11, "#d8433a")
    c.hline(8, 17, 14, "#e8743a"); c.hline(8, 17, 15, "#c25a2a")  # rim
    for i, x in enumerate(range(9, 17, 2)):  # net
        c.line(x, 16, x + (1 if i % 2 else -1), 20, "#f4e9cf")
    c.outline(0.45)
    return c


def flower_pot(variant: int = 0) -> Canvas:
    c = Canvas(14, 16)
    shadow(c, 7, 14, 5, 1.4, 70)
    c.rect(3, 9, 8, 5, "#c2643a"); c.hline(2, 11, 9, "#d97a4a"); c.vline(10, 10, 13, "#9a4a2a")
    flower = ("#e2383f", "#f2c14e", "#c86ad0")[variant % 3]
    for (x, y) in ((4, 6), (7, 4), (10, 6), (6, 7), (8, 7)):
        c.px(x, y + 1, LEAF[2]); c.px(x, y + 2, LEAF[1])
    for (x, y) in ((4, 5), (7, 3), (10, 5)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, -1), (0, 1)):
            c.px(x + dx, y + dy, flower if (dx or dy) else "#ffd56b")
    c.outline(0.45)
    return c


# --- Critters (sprite sheets) -------------------------------------------------

def chicken_sheet() -> Canvas:
    """4 frames of 12x12, facing right: idle, peck, walk a, walk b."""
    sheet = Canvas(48, 12)
    for f in range(4):
        c = Canvas(12, 12)
        shadow(c, 6, 11, 4, 1, 70)
        body_y = 6 + (1 if f == 1 else 0)
        c.ellipse(5.5, body_y + 1, 3.6, 2.6, "#f4e9cf")
        c.ellipse(4.5, body_y + 1.5, 2, 1.4, "#d9cfb8")
        c.px(2, body_y - 1, "#c9b08a"); c.px(1, body_y - 2, "#a88a5a")  # tail
        hx, hy = (9, body_y - 2) if f != 1 else (10, body_y + 1)
        c.ellipse(hx, hy, 1.7, 1.7, "#f4e9cf")
        c.px(hx, hy - 2, "#e2383f"); c.px(hx + 1, hy - 2, "#e2383f")  # comb
        c.px(hx + 2, hy, "#f29e4c")  # beak
        c.px(hx + 1, hy - 1, "#1a1420")  # eye
        c.px(hx + 1, hy + 2, "#e2383f")  # wattle
        legs = {0: (5, 6), 1: (5, 6), 2: (4, 7), 3: (6, 5)}[f]
        for lx in legs:
            c.px(lx, 10, "#f29e4c")
        c.outline(0.45)
        sheet.paste(c, f * 12, 0)
    return sheet


def seagull_sheet() -> Canvas:
    """4 frames of 16x12, flying right: wings up, mid, down, mid. No shadow (drawn separately)."""
    sheet = Canvas(64, 12)
    wing_y = [1, 4, 8, 4]
    for f in range(4):
        c = Canvas(16, 12)
        c.ellipse(8, 6, 4, 1.6, "#f4f4f0")
        c.px(12, 5, "#f4f4f0"); c.px(13, 5, "#f4f4f0"); c.px(14, 5, "#f2c14e")
        c.px(13, 4, "#1a1420")
        c.px(4, 6, "#9aa0aa"); c.px(3, 6, "#6b6f7d")
        wy = wing_y[f]
        for x in range(3, 12):
            t = abs(x - 7.5) / 4.5
            y = round(6 + (wy - 6) * t)
            c.px(x, y, "#c3c8d2" if t < 0.8 else "#4a4e5a")
        c.outline(0.5)
        sheet.paste(c, f * 16, 0)
    return sheet


def butterfly_sheet() -> Canvas:
    """2 frames of 8x8: wings open, wings closed."""
    sheet = Canvas(16, 8)
    for f in range(2):
        c = Canvas(8, 8)
        col, spot = "#f29e4c", "#1a1420"
        if f == 0:
            for (x, y) in ((1, 2), (2, 2), (1, 3), (2, 3), (2, 4), (5, 2), (6, 2), (5, 3), (6, 3), (5, 4)):
                c.px(x, y, col)
            c.px(1, 2, spot); c.px(6, 2, spot)
        else:
            for (x, y) in ((3, 1), (3, 2), (4, 1), (4, 2)):
                c.px(x, y, col)
        c.px(3, 3, "#3a2412"); c.px(4, 3, "#3a2412"); c.px(3, 4, "#3a2412"); c.px(4, 4, "#3a2412")
        sheet.paste(c, f * 8, 0)
    return sheet


# --- Boat parts (16x16 item icons) and the motor sprite ---------------------------

def icon_boat_motor() -> Canvas:
    c = Canvas(16, 16)
    c.rect(4, 2, 8, 6, "#d8433a"); c.hline(4, 11, 2, "#f06a5a"); c.vline(11, 2, 7, "#9a2a24")
    c.rect(5, 3, 3, 1, "#f4e9cf")
    c.rect(7, 8, 2, 6, "#4a4e5a"); c.px(7, 8, "#6b6f7d")
    c.rect(5, 13, 6, 1, "#4a4e5a")
    c.px(4, 14, "#c3c8d2"); c.px(11, 14, "#c3c8d2"); c.px(4, 15, "#9aa0aa"); c.px(11, 12, "#9aa0aa")
    c.line(12, 4, 15, 2, "#3a2412")
    c.outline(0.45)
    return c


def icon_boat_rack() -> Canvas:
    c = Canvas(16, 16)
    for x in (2, 13):
        c.vline(x, 2, 14, "#a88a4a"); c.vline(x + 1, 2, 14, "#8a6f3a")
    for y in (4, 9, 14):
        c.hline(2, 14, y, "#d6bd77"); c.hline(2, 14, y + 1, "#a88a4a")
    c.ellipse(8, 7.5, 3, 1.2, "#9aa0aa"); c.px(10, 7, "#c3c8d2")
    c.outline(0.45)
    return c


def icon_boat_icebox() -> Canvas:
    c = Canvas(16, 16)
    c.rect(2, 5, 12, 9, "#f4f4f0"); c.vline(13, 5, 13, "#c3c8d2"); c.hline(2, 13, 13, "#c3c8d2")
    c.rect(1, 3, 14, 3, "#2f7fd0"); c.hline(1, 14, 3, "#5fa0e8")
    c.rect(6, 7, 4, 2, "#2f7fd0")
    for (x, y) in ((4, 10), (10, 11), (7, 11)):
        c.px(x, y, "#9fd8f0")
    c.outline(0.45)
    return c


def icon_boat_outrigger() -> Canvas:
    c = Canvas(16, 16)
    c.line(1, 11, 14, 4, "#c9b06a"); c.line(1, 12, 14, 5, "#a88a4a"); c.line(2, 13, 15, 6, "#8a6f3a")
    for (x, y) in ((4, 11), (8, 9), (12, 7)):
        c.px(x, y, "#9aa0aa"); c.px(x, y - 1, "#c3c8d2")
    c.outline(0.45)
    return c


def icon_boat_fuel() -> Canvas:
    c = Canvas(16, 16)
    c.rect(3, 4, 10, 11, "#d8433a"); c.vline(12, 4, 14, "#9a2a24"); c.hline(3, 12, 14, "#9a2a24")
    c.hline(3, 12, 4, "#f06a5a")
    c.rect(9, 1, 3, 3, "#4a4e5a"); c.px(9, 1, "#6b6f7d")
    c.rect(4, 2, 4, 2, "#9a2a24")
    c.line(5, 7, 10, 12, "#9a2a24"); c.line(10, 7, 5, 12, "#9a2a24")
    c.outline(0.45)
    return c


def boat_motor_sprite() -> Canvas:
    """The outboard engine drawn at the stern of a bangka (12x12, seen from above)."""
    c = Canvas(12, 12)
    c.rect(3, 2, 6, 6, "#d8433a"); c.hline(3, 8, 2, "#f06a5a"); c.vline(8, 2, 7, "#9a2a24")
    c.rect(4, 3, 2, 1, "#f4e9cf")
    c.rect(5, 8, 2, 3, "#4a4e5a")
    c.outline(0.45)
    return c


def buoy_sheet() -> Canvas:
    """2 frames (16x20): a red and white channel buoy with a little flag, bobbing."""
    sheet = Canvas(32, 20)
    for f in range(2):
        c = Canvas(16, 20)
        y0 = 4 + f
        c.ellipse(8, y0 + 11, 5, 2, "#0d3f57", 90)
        c.ellipse(8, y0 + 9, 4.5, 3.5, "#d8433a")
        c.hline(4, 12, y0 + 8, "#f4e9cf"); c.hline(4, 12, y0 + 9, "#f4e9cf")
        c.ellipse(6.8, y0 + 8, 1.4, 1.2, "#ff8a7a")
        c.vline(8, y0, y0 + 6, "#4a4e5a")
        c.rect(9, y0, 4, 3, "#f2c14e"); c.px(12, y0 + 1, "#d89a2a")
        c.px(8, y0 - 1, "#ffd56b")
        c.outline(0.45)
        sheet.paste(c, f * 16, 0)
    return sheet


# --- Landmarks for discoveries -------------------------------------------------

def balete_tree() -> Canvas:
    """An ancient balete (strangler fig): a wide crown and curtains of hanging roots (72x80)."""
    c = Canvas(72, 80)
    rnd = random.Random(88)
    shadow(c, 36, 76, 28, 5, 95)
    for x in range(22, 50):  # buttressed trunk of twisted roots
        top = 34 + round(abs(x - 36) * 0.4)
        for y in range(top, 77):
            col = ("#6b5236", "#5a4430", "#7d6242", "#4a3826")[(x * 3 + y // 3) % 4]
            if (x + y) % 7 == 0:
                col = "#3a2c1e"
            c.px(x, y, col)
    for x in range(18, 56):  # root flare at the base
        if abs(x - 36) > 13:
            for y in range(70, 77):
                if rnd.random() < 0.7:
                    c.px(x, y, "#5a4430")
    blobs = [(20, 24, 15), (52, 24, 16), (36, 14, 17), (12, 34, 10), (60, 34, 10), (36, 30, 14)]
    for (x, y, r) in blobs:
        c.ellipse(x, y, r, r - 2, LEAF[0])
    for (x, y, r) in blobs:
        c.ellipse(x - 2, y - 2, r - 3, r - 5, LEAF[1])
        c.ellipse(x - 4, y - 5, r - 8, r - 9, LEAF[2])
    for _ in range(260):
        x, y = rnd.randrange(1, 71), rnd.randrange(1, 46)
        if c.get(x, y)[3] and c.get(x, y)[1] > 50:
            c.px(x, y, rnd.choice((LEAF[0], LEAF[1], LEAF[2], LEAF[3], LEAF[4])))
    for i in range(16):  # hanging aerial roots
        x = rnd.randrange(6, 66)
        top = rnd.randrange(34, 44)
        for y in range(top, top + rnd.randrange(10, 26)):
            c.px(x, y, "#8a6a44" if y % 4 else "#6b5236")
    c.outline(0.4)
    return c


def wreck_ribs() -> Canvas:
    """The bleached ribs of an old boat half-buried in sand (48x28)."""
    c = Canvas(48, 28)
    shadow(c, 24, 24, 20, 3, 60)
    c.line(4, 22, 44, 20, "#8a6f4a"); c.line(4, 23, 44, 21, "#6b5236")  # keel
    for i, x in enumerate(range(8, 42, 5)):
        h = 14 - abs(i - 3) * 2
        for k in range(h):
            yy = 21 - k
            xx = x + round(math.sin(k / h * 1.5) * 2)
            c.px(xx, yy, "#d9c8a0" if k < h - 2 else "#efe2c0")
            c.px(xx + 1, yy, "#b8a07a")
    for x in range(3, 46, 3):
        c.px(x, 24, "#e4cd95"); c.px(x + 1, 25, "#d6ba80")
    c.outline(0.45)
    return c


def tide_pool() -> Canvas:
    """Rocks ringing a little pool with a starfish and an urchin (40x24)."""
    c = Canvas(40, 24)
    c.ellipse(20, 13, 16, 8, "grey1")
    c.ellipse(20, 13, 12, 5.5, "#3f9fb0")
    c.ellipse(18, 12, 9, 3.5, "#5fc0cc")
    for (x, y) in ((6, 9), (33, 10), (10, 18), (30, 18), (20, 5)):
        c.ellipse(x, y, 3.5, 2.6, "grey2"); c.px(x - 1, y - 1, "grey3")
    for (dx, dy) in ((0, -2), (-2, 0), (2, 0), (-1, 2), (1, 2), (0, 0), (0, -1), (-1, 0), (1, 0), (0, 1)):
        c.px(15 + dx, 13 + dy, "#e8743a")
    c.ellipse(25, 14, 1.6, 1.4, "#3a2a4a")
    for (dx, dy) in ((-2, 0), (2, 0), (0, -2), (0, 2)):
        c.px(25 + dx, 14 + dy, "#5a4a6a")
    c.px(21, 11, "#ffffff")
    c.outline(0.45)
    return c


def giant_clam() -> Canvas:
    """A taklobo (giant clam) on the reef, seen through the water (28x20)."""
    c = Canvas(28, 20)
    c.ellipse(14, 11, 12, 7, "#d9d4c0")
    for i in range(6):  # wavy shell ridges
        x = 4 + i * 4
        c.vline(x, 6, 16, "#b8b29a")
    c.ellipse(14, 10, 9, 3, "#3f7fd0")
    c.ellipse(14, 10, 7, 2, "#6fb0f0")
    for x in range(7, 22, 3):
        c.px(x, 10, "#a0e0ff")
    c.outline(0.45)
    return c


# --- Isla ng Kawayan --------------------------------------------------------------

def mangrove_tree(variant: int = 0) -> Canvas:
    """A bakawan standing in the water on arching stilt roots (44x44)."""
    c = Canvas(44, 44)
    rnd = random.Random(140 + variant)
    c.ellipse(22, 40, 17, 3, "#0d3f57", 70)  # reflection shadow on the water
    for i in range(9):  # stilt roots arching down into the water
        x0 = 22 + rnd.randrange(-3, 4)
        x1 = 22 + (i - 4) * 4 + rnd.randrange(-1, 2)
        for k in range(14):
            t = k / 13
            x = round(x0 + (x1 - x0) * t)
            y = round(26 + t * 13 - math.sin(t * math.pi) * 5)
            c.px(x, y, "#6b5236" if k % 3 else "#4a3826")
    c.vline(21, 18, 28, "#5a4430"); c.vline(22, 18, 28, "#6b5236"); c.vline(23, 18, 28, "#4a3826")
    blobs = [(14, 14, 9), (30, 14, 9), (22, 8, 10), (22, 17, 9)]
    for (x, y, r) in blobs:
        c.ellipse(x, y, r, r - 1.5, "#1f4a2c")
    for (x, y, r) in blobs:
        c.ellipse(x - 1, y - 2, r - 3, r - 4, "#2f6a3a")
    for _ in range(70):
        x, y = rnd.randrange(2, 42), rnd.randrange(1, 26)
        if c.get(x, y)[3] and c.get(x, y)[1] > 40:
            c.px(x, y, rnd.choice(("#2a5a34", "#3f7f44", "#4f9048", "#1f4a2c")))
    for _ in range(4):  # long propagules hanging down
        x = rnd.randrange(10, 34)
        c.vline(x, 20, 25, "#7a8a3a"); c.px(x, 26, "#5a4430")
    c.outline(0.4)
    return c


def nipa_palm() -> Canvas:
    """Nipa: fronds springing from the mud at the water's edge (36x30)."""
    c = Canvas(36, 30)
    shadow(c, 18, 27, 12, 2, 60)
    for ang in (-160, -130, -100, -75, -45, -20, 200):
        frond(c, 18, 26, ang, 15, -2, random.Random(ang), LEAF[1], LEAF[2], LEAF[4])
    c.ellipse(18, 25, 3, 2, "#5a4430")
    c.outline(0.42)
    return c


def bamboo_clump() -> Canvas:
    """A tall clump of kawayan with joints and feathery leaves (34x60)."""
    c = Canvas(34, 60)
    rnd = random.Random(77)
    shadow(c, 17, 57, 12, 2.5, 80)
    stalks = [(8, 20), (13, 6), (18, 2), (23, 10), (27, 22), (16, 14)]
    for (x, top) in stalks:
        lean = rnd.choice((-1, 0, 1))
        for y in range(top, 58):
            xx = x + (lean if y < top + 12 else 0)
            col = "#9fbf4a" if y % 9 else "#6f8f30"
            c.px(xx, y, col); c.px(xx + 1, y, "#7f9f3a" if y % 9 else "#5a7a28")
        for k in range(3):
            y = top + 4 + k * 9
            for side in (-1, 1):
                for j in range(1, 6):
                    c.px(x + side * j, y + j // 2, LEAF[3] if j < 4 else LEAF[4])
    c.outline(0.42)
    return c


def heron_sheet() -> Canvas:
    """2 frames of 16x22: a white egret standing in the shallows, then dipping its bill."""
    sheet = Canvas(32, 22)
    for f in range(2):
        c = Canvas(16, 22)
        c.ellipse(8, 21, 5, 1.2, "#0d3f57", 70)
        c.vline(7, 15, 20, "#2a2a2a"); c.vline(9, 15, 20, "#2a2a2a")
        c.ellipse(8, 12, 4, 3, "#f4f4f0"); c.px(5, 11, "#d9d9d4")
        if f == 0:
            c.vline(10, 5, 10, "#f4f4f0"); c.vline(11, 4, 6, "#f4f4f0")
            c.px(11, 3, "#f4f4f0"); c.px(12, 3, "#f4f4f0")
            c.px(13, 3, "#f2c14e"); c.px(14, 3, "#f2c14e"); c.px(12, 2, "#1a1420")
        else:
            c.line(10, 10, 13, 15, "#f4f4f0"); c.px(14, 16, "#f2c14e"); c.px(14, 17, "#f2c14e")
        c.outline(0.5)
        sheet.paste(c, f * 16, 0)
    return sheet


def seedling_rows() -> Canvas:
    """A mangrove nursery: rows of seedlings in bamboo pots (44x24)."""
    c = Canvas(44, 24)
    shadow(c, 22, 21, 20, 2.5, 60)
    for row, y in enumerate((9, 15, 21)):
        for x in range(4 + row * 2, 42, 6):
            c.rect(x - 1, y - 2, 3, 3, "#a88a4a"); c.px(x + 1, y - 2, "#8a6f3a")
            c.vline(x, y - 7, y - 3, "#6f8f30")
            c.px(x - 1, y - 6, LEAF[3]); c.px(x + 1, y - 7, LEAF[4]); c.px(x, y - 8, LEAF[3])
    c.outline(0.45)
    return c


# --- Pulo ng Parola ----------------------------------------------------------------

def lighthouse() -> Canvas:
    """A white-and-red lighthouse on a stone base, with a lantern room (52x108)."""
    c = Canvas(52, 108)
    shadow(c, 26, 104, 22, 4, 90)
    for y in range(92, 105):  # stone base
        for x in range(8, 44):
            c.px(x, y, ("#8a8f99", "#7a7f88", "#9aa0aa")[(x // 4 + y // 3) % 3])
        c.px(8, y, "#5a5e66"); c.px(43, y, "#5a5e66")
    for x in range(8, 44):
        c.px(x, 92, "#b8bcc4")
    c.rect(22, 96, 8, 9, "#4a3020"); c.px(25, 100, "#c9a26a")  # door
    for y in range(26, 92):  # tapering tower, red and white bands
        t = (y - 26) / 66
        half = round(9 + t * 7)
        band = ((y - 26) // 11) % 2
        for x in range(26 - half, 26 + half):
            base = "#d8433a" if band else "#f4f4f0"
            if x >= 26 + half - 3:
                base = "#a82a24" if band else "#c8ccd4"
            elif x <= 26 - half + 1:
                base = "#f06a5a" if band else "#ffffff"
            c.px(x, y, base)
    for y in (48, 70):  # little windows
        c.rect(24, y, 4, 5, "#2a3a5a"); c.px(25, y + 1, "#8fd0f0")
    c.rect(14, 22, 24, 4, "#3a3e46")  # gallery
    for x in range(14, 38, 3):
        c.vline(x, 18, 21, "#4a4e5a")
    c.hline(14, 37, 18, "#5a5e66")
    c.rect(18, 8, 16, 10, "#f2e6a8")  # lantern glass
    for x in (18, 22, 26, 30, 33):
        c.vline(x, 8, 17, "#4a4e5a")
    c.rect(20, 10, 12, 6, "#ffe98a")
    for y in range(2, 8):  # dome
        half = 9 - (8 - y)
        c.hline(26 - half, 26 + half, y, "#d8433a" if y > 3 else "#a82a24")
    c.px(26, 0, "#4a4e5a"); c.px(26, 1, "#4a4e5a")
    c.outline(0.4)
    return c


def beam() -> Canvas:
    """A long soft wedge of light for the lighthouse beam (200x40), brightest at the left."""
    c = Canvas(200, 40)
    for x in range(200):
        t = x / 199
        half = 2 + t * 17
        fade = (1 - t) ** 1.4
        for y in range(40):
            d = abs(y - 19.5)
            if d <= half:
                a = int(255 * fade * (1 - (d / half) ** 2) * 0.55)
                if a > 2:
                    c.px(x, y, "#fff6c8", a)
    return c


def shipwreck() -> Canvas:
    """The broken hull of an old sailing ship, listing in the shallows (104x60)."""
    c = Canvas(104, 60)
    rnd = random.Random(31)
    c.ellipse(52, 52, 46, 7, "#0d3f57", 90)
    for x in range(8, 96):  # hull, tilted
        t = (x - 8) / 88
        top = round(30 - t * 8 + math.sin(t * math.pi) * -4)
        bottom = round(50 - t * 6)
        for y in range(top, bottom):
            col = ("#5a3a1e", "#4a2e16", "#6b4524")[(y // 3) % 3]
            if y == top or y == top + 1:
                col = "#7d5530"
            if rnd.random() < 0.05:
                col = "#2a1a0d"
            c.px(x, y, col)
    for x in range(30, 52):  # a hole stove into the hull
        for y in range(36, 46):
            if (x - 41) ** 2 / 110 + (y - 41) ** 2 / 25 < 1:
                c.px(x, y, "#1a0e06")
    c.vline(60, 4, 26, "#4a2e16"); c.vline(61, 4, 26, "#5a3a1e")  # broken mast
    c.line(61, 6, 76, 14, "#5a3a1e")
    for (x, y) in ((62, 10), (66, 12), (70, 14)):  # tattered sail
        c.rect(x, y, 4, 6, "#d9cfb8")
    for x in range(10, 94, 6):  # barnacles and weed at the waterline
        c.px(x, 49 - (x - 8) // 15, "#3f7a4a"); c.px(x + 1, 49 - (x - 8) // 15, "#9a9a8a")
    c.outline(0.4)
    return c


def sea_stack(variant: int = 0) -> Canvas:
    """A pillar of weathered rock standing in the sea (36x46)."""
    c = Canvas(36, 46)
    rnd = random.Random(60 + variant)
    c.ellipse(18, 42, 15, 3.5, "#e9fbf7", 200)  # foam around the base
    for y in range(6, 43):
        t = (y - 6) / 36
        half = round(7 + t * 7 + math.sin(y * 0.7 + variant) * 1.5)
        for x in range(18 - half, 18 + half):
            col = "grey1" if x > 18 + half // 3 else ("grey2" if x > 18 - half // 2 else "grey3")
            if rnd.random() < 0.08:
                col = "grey0"
            c.px(x, y, col)
    for x in range(12, 25):  # grass tuft on top
        c.px(x, 6, LEAF[2]); c.px(x + 1, 5, LEAF[3] if x % 3 else LEAF[1])
    for (x, y) in ((14, 9), (20, 8)):  # nesting seabirds
        c.px(x, y, "#f4f4f0"); c.px(x + 1, y, "#f4f4f0")
    c.outline(0.4)
    return c


def sea_cave() -> Canvas:
    """A rock arch over a dark sea cave mouth (72x48)."""
    c = Canvas(72, 48)
    rnd = random.Random(72)
    for y in range(4, 46):
        for x in range(2, 70):
            d = ((x - 36) / 34) ** 2 + ((y - 46) / 42) ** 2
            inner = ((x - 36) / 18) ** 2 + ((y - 46) / 26) ** 2
            if d <= 1 and inner > 1:
                c.px(x, y, rnd.choice(("grey1", "grey1", "grey2", "grey2", "grey0", "grey3")))
            elif inner <= 1:
                c.px(x, y, "#0a1420" if y < 40 else "#0d3f57")
    for x in range(22, 50, 4):  # glints of water inside
        c.px(x, 42, "#3fb3c0")
    for x in range(6, 66):
        if c.get(x, 5)[3]:
            c.px(x, 4, LEAF[2])
    c.outline(0.4)
    return c


def dolphin() -> Canvas:
    """A dolphin mid-leap (24x14)."""
    c = Canvas(24, 14)
    c.ellipse(11, 7, 9, 3.5, "#6a7f98")
    c.ellipse(11, 8, 7, 2, "#c3ccd8")
    c.px(20, 7, "#6a7f98"); c.px(21, 7, "#6a7f98"); c.px(22, 8, "#6a7f98")  # beak
    c.px(10, 3, "#5a6f88"); c.px(11, 2, "#5a6f88"); c.px(11, 3, "#5a6f88")  # fin
    for (x, y) in ((1, 4), (2, 5), (1, 10), (2, 9), (3, 7)):  # tail flukes
        c.px(x, y, "#5a6f88")
    c.px(17, 6, "ink")
    c.outline(0.45)
    return c


def sparkle_sheet() -> Canvas:
    """4 frames of 8x8: a twinkle that marks an undiscovered place."""
    sheet = Canvas(32, 8)
    for f, r in enumerate((1, 2, 3, 2)):
        c = Canvas(8, 8)
        for k in range(-r, r + 1):
            c.px(4 + k, 4, "#fff6c8" if abs(k) < r else "#ffd56b")
            c.px(4, 4 + k, "#fff6c8" if abs(k) < r else "#ffd56b")
        c.px(4, 4, "#ffffff")
        sheet.paste(c, f * 8, 0)
    return sheet


def lolo_marker() -> Canvas:
    """A cairn of beach stones with an old carved paddle standing in it (28x40)."""
    c = Canvas(28, 40)
    shadow(c, 14, 37, 11, 3)
    for (cx, cy, rx, ry, col) in ((9, 33, 6, 4, "grey2"), (19, 33, 6, 4, "grey1"), (14, 30, 7, 4, "grey3"),
                                  (11, 26, 5, 3, "grey2"), (17, 26, 4, 3, "grey1"), (14, 22, 4, 3, "grey3")):
        c.ellipse(cx, cy, rx, ry, col)
        c.ellipse(cx - 1, cy - 1, max(1, rx - 3), max(1, ry - 2), shade(col, 1.15))
    c.rect(13, 3, 3, 21, "#7d5530")  # the paddle shaft
    c.vline(13, 3, 23, "#5a3a1e")
    c.ellipse(14, 6, 3.5, 5.5, "#8f6a3e")  # blade
    c.vline(14, 2, 10, "#6b4524")
    for y in (5, 8):  # carved marks
        c.px(13, y, "#3a2412"); c.px(15, y, "#3a2412")
    for (x, y, col) in ((10, 19, "#f4e9cf"), (12, 18, "#e8857a"), (16, 18, "#f4e9cf"), (18, 19, "#f2c14e")):
        c.px(x, y, col)  # a garland of shells
    c.outline(0.4)
    return c


def brain_coral() -> Canvas:
    """A giant dome of brain coral breaking the surface, ringed with foam (52x34)."""
    c = Canvas(52, 34)
    c.ellipse(26, 27, 25, 6, "#e9fbf7", 170)
    for y in range(4, 30):
        for x in range(4, 48):
            d = ((x - 26) / 21) ** 2 + ((y - 28) / 23) ** 2
            if d <= 1:
                ridge = math.sin(x * 0.75 + math.sin(y * 0.45) * 2.6 + math.cos(x * 0.2) * 1.5)
                col = "#a86a44" if abs(ridge) < 0.28 else "#e0a870" if ridge > 0 else "#d09460"
                if y < 12 and abs(ridge) >= 0.28:
                    col = "#f0c890" if ridge > 0 else "#e0a870"
                if d > 0.85 and abs(ridge) >= 0.28:
                    col = "#b87a4e"
                c.px(x, y, col)
    for (x, y) in ((10, 24), (40, 22), (33, 12), (18, 10)):  # little fish nibbling
        c.px(x, y, "#ffd166"); c.px(x + 1, y, "#ffd166")
    c.outline(0.35)
    return c


def kalan() -> Canvas:
    """A clay stove with a pot on it and a little fire (24x28)."""
    c = Canvas(24, 28)
    shadow(c, 12, 26, 10, 2)
    c.rect(3, 15, 18, 10, "#a8582e"); c.rect(3, 15, 18, 2, "#c8784a"); c.hline(3, 20, 24, "#7a3a1e")
    c.rect(8, 19, 8, 5, "#3a1e10")  # the fire mouth
    for (x, y, col) in ((10, 22, "#ffd166"), (12, 21, "#ff9a3c"), (13, 22, "#ffd166"), (11, 20, "#ff6a2a"),
                        (9, 23, "#ff9a3c"), (14, 23, "#ff6a2a")):
        c.px(x, y, col)
    c.ellipse(12, 11, 8, 4.5, "#3a3a44"); c.ellipse(12, 9, 7, 2, "#55555f")  # the kaldero
    c.hline(5, 19, 12, "#24242c")
    c.rect(2, 9, 2, 2, "#24242c"); c.rect(20, 9, 2, 2, "#24242c")  # handles
    c.ellipse(12, 8, 5, 1.2, "#e8c070")  # sinigang bubbling
    for (x, y) in ((10, 4), (11, 2), (14, 5), (15, 3), (13, 1)):
        c.px(x, y, "#ffffff", 140)
    c.outline(0.4)
    return c


def pine_tree(seed: int = 3) -> Canvas:
    """A highland pine (Benguet pine): a straight trunk and layered, drooping tiers (32x56)."""
    c = Canvas(32, 56)
    rnd = random.Random(seed)
    shadow(c, 16, 53, 9, 2.4, 80)
    c.rect(15, 38, 3, 16, "wood2"); c.vline(15, 38, 53, "wood3"); c.vline(17, 38, 53, "wood1")
    greens = ("#1f4a3a", "#2a5e44", "#38724e", "#4a8a5a")
    for i, (cy, half) in enumerate(((40, 12), (32, 11), (24, 9), (16, 7), (9, 5), (4, 3))):
        for y in range(cy - 5, cy + 1):
            t = (y - (cy - 5)) / 5
            w = round(half * (0.35 + 0.65 * t))
            for x in range(16 - w, 17 + w):
                edge = abs(x - 16) >= w - 1
                col = greens[1] if edge else greens[2 if (x + y + i) % 3 else 3]
                if y == cy and rnd.random() < 0.35:
                    col = greens[0]
                c.px(x, y, col)
        c.hline(16 - half, 16 + half, cy, greens[0])
    c.px(16, 1, greens[2]); c.px(16, 0, greens[1])
    c.outline(0.4)
    return c


def old_canoe() -> Canvas:
    """A mossy dugout canoe pulled up on the shore (44x16)."""
    c = Canvas(44, 16)
    shadow(c, 22, 13, 20, 2, 70)
    for x in range(3, 41):
        t = abs(x - 22) / 19
        top = 5 + round(2 * t * t)
        bot = 11 - round(2 * t * t)
        for y in range(top, bot + 1):
            c.px(x, y, "#6b4524" if y > top + 1 else "#8a5a30")
        c.px(x, top, "#a8723e")
    c.rect(8, 7, 28, 2, "#3a2412")  # the hollow
    for (x, y) in ((6, 9), (10, 10), (15, 6), (30, 10), (36, 8), (24, 11), (19, 10)):
        c.px(x, y, "#4a8a3a"); c.px(x + 1, y, "#6aa84a")  # moss
    c.line(30, 4, 40, 1, "wood1")  # an old paddle leaning on it
    c.outline(0.4)
    return c


def build_detailed_props() -> None:
    pine_tree(3).save("assets/sprites/props/pine_tree.png")
    pine_tree(11).save("assets/sprites/props/pine_tree_b.png")
    old_canoe().save("assets/sprites/props/old_canoe.png")
    kalan().save("assets/sprites/props/kalan.png")
    lolo_marker().save("assets/sprites/props/lolo_marker.png")
    brain_coral().save("assets/sprites/props/brain_coral.png")
    palm_tree().save("assets/sprites/props/palm_tree.png")
    bush(0).save("assets/sprites/props/bush.png")
    bush(1).save("assets/sprites/props/bush_berries.png")
    hibiscus().save("assets/sprites/props/hibiscus.png")
    rock(0).save("assets/sprites/props/rock.png")
    rock(1).save("assets/sprites/props/rocks_small.png")
    banana_plant().save("assets/sprites/props/banana_plant.png")
    mango_tree().save("assets/sprites/props/mango_tree.png")
    tall_grass(0).save("assets/sprites/props/tall_grass.png")
    tall_grass(1).save("assets/sprites/props/tall_grass_b.png")
    reeds().save("assets/sprites/props/reeds.png")
    bamboo_fence().save("assets/sprites/props/bamboo_fence.png")
    laundry_line().save("assets/sprites/props/laundry_line.png")
    beached_bangka().save("assets/sprites/props/beached_bangka.png")
    drying_rack().save("assets/sprites/props/drying_rack.png")
    coconut_pile().save("assets/sprites/props/coconut_pile.png")
    firewood().save("assets/sprites/props/firewood.png")
    water_pump().save("assets/sprites/props/water_pump.png")
    basketball_hoop().save("assets/sprites/props/basketball_hoop.png")
    flower_pot(0).save("assets/sprites/props/flower_pot.png")
    flower_pot(1).save("assets/sprites/props/flower_pot_b.png")
    chicken_sheet().save("assets/sprites/critters/chicken.png")
    seagull_sheet().save("assets/sprites/critters/seagull.png")
    butterfly_sheet().save("assets/sprites/critters/butterfly.png")
    icon_boat_motor().save("assets/sprites/items/boat_motor.png")
    icon_boat_rack().save("assets/sprites/items/boat_rack.png")
    icon_boat_icebox().save("assets/sprites/items/boat_icebox.png")
    icon_boat_outrigger().save("assets/sprites/items/boat_outrigger.png")
    icon_boat_fuel().save("assets/sprites/items/boat_fuel.png")
    boat_motor_sprite().save("assets/sprites/boats/motor.png")
    buoy_sheet().save("assets/sprites/props/buoy.png")
    balete_tree().save("assets/sprites/props/balete_tree.png")
    wreck_ribs().save("assets/sprites/props/wreck_ribs.png")
    tide_pool().save("assets/sprites/props/tide_pool.png")
    giant_clam().save("assets/sprites/props/giant_clam.png")
    sparkle_sheet().save("assets/sprites/fx/sparkle.png")
    mangrove_tree(0).save("assets/sprites/props/mangrove_tree.png")
    mangrove_tree(1).save("assets/sprites/props/mangrove_tree_b.png")
    nipa_palm().save("assets/sprites/props/nipa_palm.png")
    bamboo_clump().save("assets/sprites/props/bamboo_clump.png")
    seedling_rows().save("assets/sprites/props/seedling_rows.png")
    heron_sheet().save("assets/sprites/critters/heron.png")
    lighthouse().save("assets/sprites/props/lighthouse.png")
    beam().save("assets/sprites/fx/beam.png")
    shipwreck().save("assets/sprites/props/shipwreck.png")
    sea_stack(0).save("assets/sprites/props/sea_stack.png")
    sea_stack(1).save("assets/sprites/props/sea_stack_b.png")
    sea_cave().save("assets/sprites/props/sea_cave.png")
    dolphin().save("assets/sprites/critters/dolphin.png")
