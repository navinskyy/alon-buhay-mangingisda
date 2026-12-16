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
    "bush_berries": (20, 18), "hibiscus": (20, 18), "rocks_small": (18, 16), "banana_plant": (28, 34),
    "mango_tree": (56, 64), "tall_grass": (16, 16), "tall_grass_b": (16, 16), "reeds": (18, 26),
    "bamboo_fence": (16, 22), "laundry_line": (48, 34), "beached_bangka": (56, 26), "drying_rack": (40, 26),
    "coconut_pile": (16, 14), "firewood": (18, 14), "water_pump": (16, 26), "basketball_hoop": (26, 52),
    "flower_pot": (14, 16), "flower_pot_b": (14, 16),
}
NO_COLLISION = {"tall_grass", "tall_grass_b", "reeds"}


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
    objects[-1]["node_name"] = "PlayerHome"             # renovations swap its look
    info(hx - 13, hy + 4, "Enter home", "Your bahay kubo",
         ["Home, sweet home. It smells of salt and old rope."], 14, 12)
    objects[-1]["script"] = "home"
    prop("kalan", hx + 40, hy + 2)                      # the clay stove for cooking
    info(hx + 40, hy - 4, "Cook (kalan)", "Kalan", ["The clay stove your lolo built."], 22, 14)
    objects[-1]["script"] = "kalan"
    reserve(10, 10, 1, 1)
    info(hx - 44, hy + 2, "Trophy shelf", "Your trophy shelf", ["Your trophies."], 26, 16)
    objects[-1]["script"] = "trophy_shelf"              # appears once the porch is built
    reserve(5, 10, 1, 1)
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
    objects.append({"type": "travel", "id": "baybay_south", "x": 70 * T, "y": 46 * T, "radius": 56,
                    "target_region": "isla_verde", "target_point": "verde_north",
                    "label": "Isla Verde", "min_level": 1})
    objects.append({"type": "travel", "id": "baybay_east", "x": 76 * T, "y": 30 * T, "radius": 56,
                    "target_region": "isla_ng_kawayan", "target_point": "kawayan_west",
                    "label": "Isla ng Kawayan", "min_level": 0, "required_part": "boat_motor"})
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

    # --- Discoveries (Phase 4.1) ---
    def discovery(discovery_id: str, x: int, y: int, radius: int = 40) -> None:
        objects.append({"type": "discovery", "id": discovery_id, "x": x, "y": y, "radius": radius})

    prop("balete_tree", 600, 112)
    reserve(35, 2, 5, 5)
    discovery("baybay_balete", 600, 124, 44)
    prop("tide_pool", 1096, 334)
    reserve(67, 19, 3, 2)
    discovery("baybay_tide_pools", 1096, 330, 34)
    prop("wreck_ribs", 1012, 674)
    discovery("baybay_islet_wreck", 1012, 664, 52)

    # --- Phase 4 dressing: life around the houses, the plaza and the beach ---
    def place(name: str, x: int, y: int, grounds: str = "gfsph") -> bool:
        """Places a prop if the ground under its base is suitable and nothing is reserved there."""
        tx, ty = x // T, (y - 2) // T
        if not (0 <= tx < WIDTH and 0 <= ty < HEIGHT) or ground[ty][tx] not in grounds:
            return False
        if name not in NO_COLLISION and not free(tx, ty):
            return False
        prop(name, x, y)
        if name not in NO_COLLISION:
            reserve(tx, ty, 1, 1)
        return True

    for (name, x, y, grounds) in (
            ("laundry_line", 196, 170, "gf"), ("flower_pot", 100, 184, "gfp"), ("flower_pot_b", 146, 184, "gfp"),
            ("firewood", 82, 172, "gf"), ("banana_plant", 178, 122, "gf"),          # your home
            ("bamboo_fence", 316, 150, "gf"), ("bamboo_fence", 332, 150, "gf"), ("bamboo_fence", 348, 150, "gf"),
            ("coconut_pile", 228, 152, "gf"), ("banana_plant", 330, 112, "gf"),     # Mang Isko's yard
            ("water_pump", 412, 172, "gf"), ("flower_pot", 520, 160, "gf"),        # sari-sari store
            ("flower_pot_b", 410, 120, "gf"),
            ("mango_tree", 640, 172, "gf"), ("basketball_hoop", 836, 156, "gf"),   # barangay hall
            ("hibiscus", 690, 110, "gf"), ("hibiscus", 800, 110, "gf"),
            ("firewood", 912, 184, "gf"), ("banana_plant", 1040, 140, "gf"),       # Mang Tomas
            ("drying_rack", 300, 420, "sh"), ("drying_rack", 360, 400, "sh"),      # the beach
            ("beached_bangka", 190, 432, "sh"), ("beached_bangka", 930, 392, "sh"),
            ("coconut_pile", 470, 398, "sh"), ("coconut_pile", 760, 392, "sh")):
        place(name, x, y, grounds)
    # Critters: chickens by the houses, butterflies in the meadows, gulls over the beach.
    for (kind, x, y, radius) in (("chicken", 150, 205, 30), ("chicken", 170, 200, 30), ("chicken", 250, 165, 26),
                                 ("chicken", 980, 200, 30), ("chicken", 560, 180, 24),
                                 ("butterfly", 330, 250, 60), ("butterfly", 420, 280, 60), ("butterfly", 760, 250, 70),
                                 ("butterfly", 1100, 200, 70), ("butterfly", 90, 300, 50), ("butterfly", 620, 120, 60),
                                 ("seagull", 300, 470, 200), ("seagull", 800, 520, 240), ("seagull", 1050, 600, 160),
                                 ("fish", 640, 560, 70), ("fish", 360, 520, 60), ("fish", 900, 600, 80),
                                 ("fish", 1010, 660, 50), ("fish", 200, 640, 80)):
        objects.append({"type": "critter", "kind": kind, "x": x, "y": y, "radius": radius})

    # Reeds around the pond.
    for ty in range(HEIGHT):
        for tx in range(WIDTH):
            if ground[ty][tx] in ("g", "f") and any(
                    0 <= ty + dy < HEIGHT and 0 <= tx + dx < WIDTH and ground[ty + dy][tx + dx] == "F"
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) and rnd.random() < 0.35:
                prop("reeds", tx * T + 8 + rnd.randrange(-3, 4), ty * T + 14 + rnd.randrange(-2, 3))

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
    for _ in range(150):
        tx, ty = rnd.randrange(1, WIDTH - 1), rnd.randrange(3, 26)
        if ground[ty][tx] in ("g", "f") and free(tx, ty):
            name = rnd.choice(("bush", "bush", "bush_berries", "hibiscus", "palm_tree", "palm_tree",
                               "banana_plant", "rock", "rocks_small"))
            prop(name, tx * T + 8, ty * T + 14)
            reserve(tx, ty, 1, 1)
    for _ in range(4):  # a few big shade trees in open meadow
        tx, ty = rnd.randrange(3, WIDTH - 3), rnd.randrange(4, 24)
        if all(ground[ty + dy][tx + dx] in ("g", "f") and free(tx + dx, ty + dy)
               for dx in (-1, 0, 1) for dy in (-2, -1, 0)):
            prop("mango_tree", tx * T + 8, ty * T + 14)
            reserve(tx - 1, ty - 2, 3, 3)
    for _ in range(260):  # tall grass (walk-through)
        tx, ty = rnd.randrange(1, WIDTH - 1), rnd.randrange(3, 27)
        if ground[ty][tx] in ("g", "f") and free(tx, ty):
            prop(rnd.choice(("tall_grass", "tall_grass", "tall_grass_b")), tx * T + 8 + rnd.randrange(-4, 5),
                 ty * T + 14 + rnd.randrange(-2, 3))
    for _ in range(14):  # beach rocks
        tx = rnd.randrange(2, WIDTH - 2)
        ty = coast_y(tx) - 1
        if ground[ty][tx] in ("s", "h") and free(tx, ty):
            prop(rnd.choice(("rock", "rocks_small")), tx * T + 8, ty * T + 14)
            reserve(tx, ty, 1, 1)

    # Fiesta banderitas over the road and the market (shown only on fiesta day).
    objects.append({"type": "bunting", "points": [[20 * T, 11 * T + 4], [33 * T, 11 * T], [46 * T, 11 * T + 4]]})
    objects.append({"type": "bunting", "points": [[29 * T, 14 * T + 6], [40 * T, 14 * T + 6]]})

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
