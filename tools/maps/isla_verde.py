"""Layout generator for Isla Verde, the coral-reef island (Phase 4).

Run from the repository root:
    python3 tools/maps/isla_verde.py

Writes tools/maps/isla_verde.json, which tools/build/build_world.gd turns into
scenes/world/isla_verde.tscn and tools/art/bake_region.py into its art.
Same legend and object format as barangay_baybay.py.
"""
from __future__ import annotations

import json
import math
import os
import random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
WIDTH, HEIGHT = 80, 50
T = 16
CENTER = (40.0, 26.0)
RADII = (21.0, 12.0)
DOCK_X = (40, 41)
SPRING = (47, 27, 2.6, 1.7)
REEFS = [("verde_reef_east", "East reef", 64, 30, 8.5), ("verde_reef_west", "West reef", 16, 31, 8.5),
         ("verde_reef_south", "South reef", 40, 40, 7.0)]
rnd = random.Random(20261214)


def island_value(x: float, y: float) -> float:
    dx, dy = (x - CENTER[0]) / RADII[0], (y - CENTER[1]) / RADII[1]
    angle = math.atan2(dy, dx)
    wobble = 1 + 0.11 * math.sin(angle * 3 + 0.6) + 0.07 * math.sin(angle * 5 + 2.1) + 0.04 * math.sin(angle * 9)
    return math.hypot(dx, dy) / wobble


def build_ground() -> list[list[str]]:
    g = [["W"] * WIDTH for _ in range(HEIGHT)]
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if island_value(x + 0.5, y + 0.5) <= 1.0:
                g[y][x] = "g"
            if (x - 69) ** 2 + ((y - 11) * 1.2) ** 2 <= 2.8 ** 2:  # little sand cay
                g[y][x] = "s"
    land = {(x, y) for y in range(HEIGHT) for x in range(WIDTH) if g[y][x] != "W"}
    # sand ring: land within 3 tiles of water
    for (x, y) in land:
        if g[y][x] == "g" and any((x + dx, y + dy) not in land
                                  for dx in range(-3, 4) for dy in range(-3, 4) if abs(dx) + abs(dy) <= 3):
            g[y][x] = "s"
    # wide shallow shelf
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if g[y][x] == "W" and any((x + dx, y + dy) in land for dx in range(-6, 7) for dy in range(-6, 7)
                                      if abs(dx) + abs(dy) <= 7):
                g[y][x] = "w"
    # the spring (bukal)
    sx, sy, srx, sry = SPRING
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if ((x - sx) / srx) ** 2 + ((y - sy) / sry) ** 2 <= 1:
                g[y][x] = "F"
    # paths: dock -> plaza -> spring
    top = coast_top(g)
    for x in DOCK_X:
        for y in range(top, 23):
            if g[y][x] in ("g", "s"):
                g[y][x] = "p"
    for y in range(19, 23):  # plaza
        for x in range(36, 46):
            g[y][x] = "p"
    for x in range(45, sx - 2):
        for y in (21, 22):
            g[y][x] = "p"
    # the dock, out to the north
    for x in DOCK_X:
        for y in range(top - 8, top):
            if g[y][x] in ("w", "W"):
                g[y][x] = "D" if y == top - 8 else "d"
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if g[y][x] == "g" and rnd.random() < 0.08:
                g[y][x] = "f"
            elif g[y][x] == "s" and rnd.random() < 0.07:
                g[y][x] = "h"
    return g


def coast_top(g: list[list[str]]) -> int:
    """First land row (from the north) under the dock."""
    for y in range(HEIGHT):
        if g[y][DOCK_X[0]] not in ("w", "W", "d", "D"):
            return y
    return HEIGHT // 2


SIZES = {
    "palm_tree": (40, 56), "bush": (20, 18), "bush_berries": (20, 18), "hibiscus": (20, 18), "rock": (18, 16),
    "rocks_small": (18, 16), "banana_plant": (28, 34), "mango_tree": (56, 64), "nipa_hut": (64, 64),
    "nipa_hut_b": (64, 64), "sign": (16, 24), "fish_basket": (16, 16), "crate": (16, 16), "net_rack": (32, 24),
    "lamp_post": (16, 32), "laundry_line": (48, 34), "beached_bangka": (56, 26), "drying_rack": (40, 26),
    "coconut_pile": (16, 14), "firewood": (18, 14), "flower_pot": (14, 16), "flower_pot_b": (14, 16),
}
NO_COLLISION = {"tall_grass", "tall_grass_b", "reeds"}


def main() -> None:
    ground = build_ground()
    top = coast_top(ground)
    objects: list[dict] = []
    reserved: list[tuple[int, int, int, int]] = []

    def reserve(tx: int, ty: int, tw: int, th: int) -> None:
        reserved.append((tx, ty, tw, th))

    def free(tx: int, ty: int) -> bool:
        return all(not (rx - 1 <= tx <= rx + rw and ry - 1 <= ty <= ry + rh) for (rx, ry, rw, rh) in reserved)

    def prop(name: str, px: int, py: int) -> None:
        objects.append({"type": "prop", "prop": name, "x": px, "y": py})

    def place(name: str, x: int, y: int, grounds: str = "gfsph") -> bool:
        tx, ty = x // T, (y - 2) // T
        if not (0 <= tx < WIDTH and 0 <= ty < HEIGHT) or ground[ty][tx] not in grounds:
            return False
        if name not in NO_COLLISION and not free(tx, ty):
            return False
        prop(name, x, y)
        if name not in NO_COLLISION:
            reserve(tx, ty, 1, 1)
        return True

    def building(name: str, tx: int, ty: int) -> None:
        w, h = SIZES[name]
        prop(name, tx * T + w // 2, ty * T + h)
        reserve(tx, ty, (w + 15) // T, (h + 15) // T + 1)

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

    # --- The hamlet around the plaza ---
    building("nipa_hut_b", 33, 14)   # Lola Mercing
    building("nipa_hut", 44, 14)     # Dodong's family
    for x in range(36, 46):
        reserve(x, 19, 1, 4)
    for x in DOCK_X:
        reserve(x, top - 1, 1, 24 - top)
    npc("lola_mercing", 36 * T + 8, 19 * T + 2, "down")
    npc("dodong", 43 * T, (top + 1) * T + 6, "left")

    # --- Dock, boat and arrival ---
    dock_left, dock_right = DOCK_X[0] * T, (DOCK_X[1] + 1) * T
    moor_y = (top - 4) * T
    objects.append({"type": "player_spawn", "x": DOCK_X[0] * T + 8, "y": (top + 1) * T + 8})
    objects.append({"type": "boat", "id": "bangka", "x": dock_right + 13, "y": moor_y, "heading": "north"})
    objects.append({
        "type": "dock", "id": "verde_pantalan",
        "x": dock_left - 40, "y": (top - 9) * T, "w": (dock_right - dock_left) + 80, "h": 11 * T,
        "moorings": [
            {"x": dock_right + 13, "y": moor_y, "heading": "north", "land_x": DOCK_X[1] * T + 8, "land_y": moor_y + 4},
            {"x": dock_left - 13, "y": moor_y, "heading": "north", "land_x": DOCK_X[0] * T + 8, "land_y": moor_y + 4},
        ],
    })
    objects.append({"type": "travel", "id": "verde_south", "x": 52 * T, "y": 47 * T, "radius": 56,
                    "target_region": "pulo_ng_parola", "target_point": "parola_north",
                    "label": "Pulo ng Parola", "min_level": 3, "required_part": "boat_outrigger"})
    objects.append({"type": "travel", "id": "verde_north", "x": 24 * T, "y": 4 * T, "radius": 56,
                    "target_region": "barangay_baybay", "target_point": "baybay_south",
                    "label": "Barangay Baybay", "min_level": 0})

    # --- Fishing spots ---
    for (zone_id, name, zx, zy, zr) in REEFS:
        objects.append({"type": "zone", "id": zone_id, "name": name, "habitat": "reef",
                        "x": zx * T + 8, "y": zy * T + 8, "radius": zr * T})
    sx, sy, srx, sry = SPRING
    reserve(int(sx - srx) - 1, int(sy - sry) - 1, int(srx * 2) + 3, int(sry * 2) + 3)

    # --- Signs ---
    sign((DOCK_X[0] - 2) * T, (top + 2) * T, "Signboard",
         ["ISLA VERDE Marine Sanctuary", "Coral is alive: don't drop anchor on it. Pawikan (sea turtles) "
          "must be released."])
    sign((sx - 4) * T, (sy + 2) * T, "Signboard",
         ["BUKAL (Spring)", "Fresh water bubbles up from under the island. Lola says dalag hide here at night."])

    # --- Discoveries ---
    def discovery(discovery_id: str, x: int, y: int, radius: int = 40) -> None:
        objects.append({"type": "discovery", "id": discovery_id, "x": x, "y": y, "radius": radius})

    prop("balete_tree", 30 * T, 31 * T)
    reserve(27, 26, 6, 6)
    discovery("verde_balete", 30 * T, 31 * T + 12, 46)
    discovery("verde_spring", sx * T + 8, sy * T + 8, 44)
    objects.append({"type": "decal", "sprite": "giant_clam", "x": 66 * T + 8, "y": 28 * T + 8})
    discovery("verde_giant_clam", 66 * T + 8, 28 * T + 8, 56)

    # --- Hamlet dressing ---
    for (name, x, y) in (("laundry_line", 31 * T, 19 * T + 4), ("flower_pot", 34 * T + 4, 18 * T + 8),
                         ("flower_pot_b", 46 * T + 4, 18 * T + 8), ("firewood", 49 * T, 18 * T + 6),
                         ("coconut_pile", 32 * T, 17 * T), ("lamp_post", 38 * T, 23 * T + 10),
                         ("lamp_post", 44 * T, 23 * T + 10), ("drying_rack", 46 * T, (top + 2) * T + 4),
                         ("net_rack", 36 * T, (top + 1) * T + 10), ("fish_basket", 43 * T + 6, (top + 2) * T),
                         ("beached_bangka", 31 * T, (top + 1) * T + 6), ("crate", 39 * T, (top + 2) * T + 4)):
        place(name, x, y)

    # --- Critters ---
    for (kind, x, y, radius) in (("chicken", 37 * T, 21 * T, 30), ("chicken", 42 * T, 21 * T + 4, 30),
                                 ("butterfly", 30 * T, 27 * T, 70), ("butterfly", 50 * T, 30 * T, 70),
                                 ("butterfly", 40 * T, 31 * T, 60), ("seagull", 40 * T, 8 * T, 220),
                                 ("seagull", 66 * T, 20 * T, 200), ("seagull", 14 * T, 40 * T, 200),
                                 ("fish", 64 * T, 30 * T, 80), ("fish", 16 * T, 31 * T, 80), ("fish", 40 * T, 40 * T, 70),
                                 ("fish", 30 * T, 8 * T, 90), ("fish", 55 * T, 9 * T, 90)):
        objects.append({"type": "critter", "kind": kind, "x": x, "y": y, "radius": radius})

    # --- Nature: palms on the sand, a lush forest inland ---
    sand_tiles = [(x, y) for y in range(1, HEIGHT - 1) for x in range(1, WIDTH - 1) if ground[y][x] in ("s", "h")]
    grass_tiles = [(x, y) for y in range(1, HEIGHT - 1) for x in range(1, WIDTH - 1) if ground[y][x] in ("g", "f")]
    rnd.shuffle(sand_tiles)
    rnd.shuffle(grass_tiles)
    for (tx, ty) in sand_tiles[:110]:
        if free(tx, ty) and rnd.random() < 0.75:
            prop(rnd.choice(("palm_tree", "palm_tree", "palm_tree", "rocks_small", "coconut_pile")),
                 tx * T + 8 + rnd.randrange(-3, 4), ty * T + 14)
            reserve(tx, ty, 1, 1)
    for (tx, ty) in grass_tiles[:260]:
        if free(tx, ty):
            prop(rnd.choice(("palm_tree", "banana_plant", "banana_plant", "bush", "bush_berries", "hibiscus",
                             "hibiscus", "rock")), tx * T + 8 + rnd.randrange(-2, 3), ty * T + 14)
            reserve(tx, ty, 1, 1)
    for _ in range(8):
        tx, ty = rnd.randrange(3, WIDTH - 3), rnd.randrange(4, HEIGHT - 4)
        if all(ground[ty + dy][tx + dx] in ("g", "f") and free(tx + dx, ty + dy)
               for dx in (-1, 0, 1) for dy in (-2, -1, 0)):
            prop("mango_tree", tx * T + 8, ty * T + 14)
            reserve(tx - 1, ty - 2, 3, 3)
    for (tx, ty) in grass_tiles[260:460]:
        if free(tx, ty):
            prop(rnd.choice(("tall_grass", "tall_grass_b")), tx * T + 8 + rnd.randrange(-4, 5), ty * T + 14)
    for ty in range(HEIGHT):  # reeds at the spring
        for tx in range(WIDTH):
            if ground[ty][tx] in ("g", "f", "p") and rnd.random() < 0.45 and any(
                    0 <= ty + dy < HEIGHT and 0 <= tx + dx < WIDTH and ground[ty + dy][tx + dx] == "F"
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                prop("reeds", tx * T + 8, ty * T + 14)

    data = {
        "id": "isla_verde", "display_name": "Isla Verde", "theme": "verde",
        "width": WIDTH, "height": HEIGHT, "tile_size": T,
        "ground": ["".join(row) for row in ground],
        "objects": objects,
    }
    out = os.path.join(ROOT, "tools/maps/isla_verde.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    print("wrote tools/maps/isla_verde.json:", len(objects), "objects; dock coast row", top)


if __name__ == "__main__":
    main()
