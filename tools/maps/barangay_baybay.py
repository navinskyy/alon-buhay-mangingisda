"""Layout generator for Barangay Baybay (placeholder map, Phase 1).

Run from the repository root:
    python3 tools/maps/barangay_baybay.py

Writes tools/maps/barangay_baybay.json, which tools/build/build_world.gd turns
into scenes/world/barangay_baybay.tscn. After final art arrives the map will be
hand-edited in the Godot editor instead, and this generator retired.

Ground legend:
  g grass   f grass+flowers   p path   s sand   h sand+shells
  w shallow water   W deep water   F fresh water (pond)   d dock   D dock end
Object coordinates are in pixels; props are positioned by their base (feet).
"""
from __future__ import annotations

import json
import math
import os
import random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
WIDTH, HEIGHT = 80, 50
T = 16
DOCK_X = (40, 41)
DOCK_END_Y = 39
POND = (14, 18, 3.8, 2.3)  # center x, center y, radius x, radius y (tiles)
REEF = (63, 40, 8.5)       # islet reef zone: center x, center y, radius (tiles)
rnd = random.Random(20261120)


def coast_y(x: int) -> int:
    y = 28 + round(1.5 * math.sin(x / 6))
    if x >= 58:
        y = min(y, round(28 - (x - 58) * 0.55))
    return y


def build_ground() -> list[list[str]]:
    g = [["g"] * WIDTH for _ in range(HEIGHT)]
    for x in range(WIDTH):
        cy = coast_y(x)
        sand_top = cy - 4 - (1 if (x * 7) % 5 == 0 else 0)
        for y in range(HEIGHT):
            if y >= cy:
                g[y][x] = "W"
            elif y >= sand_top:
                g[y][x] = "s"
    cx, cy, r = 63, 40, 3.3  # islet
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if (x - cx) ** 2 + ((y - cy) * 1.15) ** 2 <= r * r:
                g[y][x] = "s"
    # shallow water: within 4 tiles (Chebyshev) of land
    land = {(x, y) for y in range(HEIGHT) for x in range(WIDTH) if g[y][x] != "W"}
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if g[y][x] == "W" and any((x + dx, y + dy) in land for dx in range(-4, 5) for dy in range(-4, 5)
                                      if abs(dx) + abs(dy) <= 5):
                g[y][x] = "w"
    # village pond (sapa)
    px, py, prx, pry = POND
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if ((x - px) / prx) ** 2 + ((y - py) / pry) ** 2 <= 1:
                g[y][x] = "F"
    # paths
    for x in range(4, 67):
        for y in (12, 13):
            g[y][x] = "p"
    for (x, y0, y1) in ((16, 9, 11), (28, 10, 11), (29, 10, 11), (46, 8, 11), (7, 11, 11), (60, 11, 11)):
        for y in range(y0, y1 + 1):
            g[y][x] = "p"
    for y in range(14, 20):  # market plaza
        for x in range(30, 41):
            g[y][x] = "p"
    for x in DOCK_X:  # path down to the beach
        for y in range(12, coast_y(x)):
            if g[y][x] != "s":
                g[y][x] = "p"
    for x in DOCK_X:  # the pantalan (dock)
        for y in range(coast_y(x) - 1, DOCK_END_Y + 1):
            if g[y][x] in ("w", "W"):
                g[y][x] = "D" if y == DOCK_END_Y else "d"
    # decoration variants
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if g[y][x] == "g" and rnd.random() < 0.06:
                g[y][x] = "f"
            elif g[y][x] == "s" and rnd.random() < 0.05:
                g[y][x] = "h"
    return g


SIZES = {  # sprite sizes in pixels, for overlap checks
    "palm_tree": (32, 48), "bush": (16, 16), "rock": (16, 16), "nipa_hut": (64, 64), "nipa_hut_b": (64, 64),
    "sari_sari_store": (64, 64), "market_stall": (48, 48), "barangay_hall": (80, 64), "boat_shed": (64, 56),
    "sign": (16, 24), "fish_basket": (16, 16), "crate": (16, 16), "net_rack": (32, 24), "lamp_post": (16, 32),
}


def main() -> None:
    ground = build_ground()
    objects: list[dict] = []
    reserved: list[tuple[int, int, int, int]] = []  # tile rects that scatter must avoid

    def reserve(tx: int, ty: int, tw: int, th: int) -> None:
        reserved.append((tx, ty, tw, th))

    def free(tx: int, ty: int) -> bool:
        for (rx, ry, rw, rh) in reserved:
            if rx - 1 <= tx <= rx + rw and ry - 1 <= ty <= ry + rh:
                return False
        return True

    def prop(name: str, px: int, py: int) -> None:
        objects.append({"type": "prop", "prop": name, "x": px, "y": py})

    def building(name: str, tx: int, ty: int) -> tuple[int, int]:
        w, h = SIZES[name]
        bx, by = tx * T + w // 2, ty * T + h
        prop(name, bx, by)
        reserve(tx, ty, (w + 15) // T, (h + 15) // T + 1)
        return bx, by

    def info(x: int, y: int, prompt: str, speaker: str, lines: list[str], w: int = 16, h: int = 16) -> None:
        objects.append({"type": "info", "x": x, "y": y, "w": w, "h": h, "prompt": prompt,
                        "speaker": speaker, "lines": lines})

    def sign(x: int, y: int, speaker: str, lines: list[str]) -> None:
        prop("sign", x, y)
        info(x, y + 2, "Read sign", speaker, lines, 20, 14)
        reserve(x // T, y // T - 1, 1, 2)

    def npc(npc_id: str, x: int, y: int, facing: str = "down") -> None:
        objects.append({"type": "npc", "id": npc_id, "x": x, "y": y, "facing": facing})
        reserve(x // T - 1, y // T - 1, 3, 3)

    # --- Buildings ---------------------------------------------------------
    hx, hy = building("nipa_hut", 6, 7)                 # player's home
    info(hx - 13, hy + 4, "Enter home", "Your bahay kubo",
         ["Home, sweet home. It smells of salt and old rope.",
          "Sleeping and storage are coming soon."], 14, 12)
    building("nipa_hut_b", 15, 5)                       # Mang Isko's house
    building("sari_sari_store", 27, 6)                  # Ate Liza
    building("barangay_hall", 44, 4)                    # Kapitana Elena
    building("nipa_hut", 58, 7)                         # Mang Tomas's workshop
    building("market_stall", 31, 15)                    # Aling Rosa
    building("market_stall", 35, 15)
    building("boat_shed", 49, 18)                       # Junjun

    # --- People ------------------------------------------------------------
    npc("mang_isko", 38 * T + 8, 26 * T + 10, "right")
    npc("aling_rosa", 33 * T + 4, 19 * T + 6, "down")
    npc("ate_liza", 31 * T, 11 * T + 2, "down")
    npc("kapitana_elena", 49 * T, 9 * T + 4, "down")
    npc("junjun", 54 * T, 22 * T + 4, "left")
    npc("mang_tomas", 64 * T, 11 * T + 6, "left")

    # --- Fishing spots -----------------------------------------------------
    objects.append({"type": "zone", "id": "baybay_reef", "name": "Islet reef", "habitat": "reef",
                    "x": REEF[0] * T + 8, "y": REEF[1] * T + 8, "radius": REEF[2] * T})
    px, py, prx, pry = POND
    reserve(int(px - prx) - 1, int(py - pry) - 1, int(prx * 2) + 3, int(pry * 2) + 3)
    sign(int(px - prx - 1) * T, int(py - 1) * T, "Signboard",
         ["SAPA (Village pond)", "Tilapia by day, dalag after dark. Mind the reeds!"])

    # --- Signs -------------------------------------------------------------
    sign(25 * T + 8, 15 * T, "Signboard",
         ["BARANGAY BAYBAY", "Maligayang pagdating! Welcome to our little fishing village."])
    sign(43 * T, 26 * T, "Signboard",
         ["PANTALAN (Dock)", "Walk up to your bangka and press the action button to climb aboard."])

    # --- Player and boat ---------------------------------------------------
    objects.append({"type": "player_spawn", "x": hx - 13, "y": hy + 14})
    dock_right = (DOCK_X[1] + 1) * T
    dock_left = DOCK_X[0] * T
    moor_y = 36 * T
    objects.append({"type": "boat", "id": "bangka", "x": dock_right + 13, "y": moor_y, "heading": "south"})
    objects.append({
        "type": "dock", "id": "pantalan",
        "x": dock_left - 40, "y": (coast_y(40) - 1) * T, "w": (dock_right - dock_left) + 80,
        "h": (DOCK_END_Y + 3 - coast_y(40) + 1) * T,
        "moorings": [
            {"x": dock_right + 13, "y": moor_y, "heading": "south", "land_x": DOCK_X[1] * T + 8, "land_y": moor_y + 4},
            {"x": dock_left - 13, "y": moor_y, "heading": "south", "land_x": DOCK_X[0] * T + 8, "land_y": moor_y + 4},
        ],
    })
    reserve(DOCK_X[0] - 2, 20, 6, 22)
    reserve(36, 24, 8, 4)

    # --- Village dressing --------------------------------------------------
    for (name, x, y) in (("fish_basket", 30 * T + 4, 19 * T + 2), ("fish_basket", 38 * T + 6, 18 * T + 12),
                         ("crate", 39 * T + 4, 17 * T), ("crate", 44 * T, 25 * T + 4),
                         ("fish_basket", 44 * T + 14, 26 * T + 8), ("net_rack", 56 * T, 20 * T),
                         ("net_rack", 34 * T, 25 * T + 6), ("crate", 62 * T, 11 * T), ("crate", 62 * T + 14, 11 * T + 6),
                         ("lamp_post", 20 * T, 12 * T - 2), ("lamp_post", 37 * T, 12 * T - 2),
                         ("lamp_post", 55 * T, 12 * T - 2), ("lamp_post", 39 * T, 24 * T)):
        prop(name, x, y)
        reserve(x // T, y // T - 1, 1, 1)
    for x in range(4, 67):  # keep paths clear
        reserve(x, 12, 1, 2)
    reserve(30, 14, 11, 6)
    reserve(4, 13, 6, 3)

    # palms along the beach
    for x in range(2, 78, 4):
        cy = coast_y(x)
        tx, ty = x + rnd.choice((0, 1)), cy - 3 - rnd.choice((0, 1))
        if ground[ty][tx] in ("s", "h") and free(tx, ty):
            prop("palm_tree", tx * T + 8, ty * T + 14)
            reserve(tx, ty, 1, 1)
    # islet palms
    prop("palm_tree", 63 * T, 40 * T + 4)
    prop("palm_tree", 64 * T + 10, 41 * T + 2)
    prop("rock", 61 * T + 6, 41 * T + 10)
    # northern tree line and scattered greenery
    for x in range(0, WIDTH, 2):
        prop("palm_tree" if x % 6 == 0 else "bush", x * T + 8 + rnd.randrange(-3, 4), 2 * T + rnd.randrange(-4, 3))
    for y in range(3, 26, 2):
        prop("bush", 8, y * T + 8)
    for _ in range(140):
        tx, ty = rnd.randrange(1, WIDTH - 1), rnd.randrange(3, 26)
        if ground[ty][tx] in ("g", "f") and free(tx, ty):
            name = rnd.choice(("bush", "bush", "palm_tree", "rock"))
            prop(name, tx * T + 8, ty * T + 14)
            reserve(tx, ty, 1, 1)
    for _ in range(14):  # beach rocks
        tx = rnd.randrange(2, WIDTH - 2)
        ty = coast_y(tx) - 1
        if ground[ty][tx] in ("s", "h") and free(tx, ty):
            prop("rock", tx * T + 8, ty * T + 14)
            reserve(tx, ty, 1, 1)

    data = {
        "id": "barangay_baybay",
        "display_name": "Barangay Baybay",
        "width": WIDTH, "height": HEIGHT, "tile_size": T,
        "ground": ["".join(row) for row in ground],
        "objects": objects,
    }
    out = os.path.join(ROOT, "tools/maps/barangay_baybay.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    print("wrote tools/maps/barangay_baybay.json:", len(objects), "objects")


if __name__ == "__main__":
    main()
