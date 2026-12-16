"""Layout generator for Lawa ng Ulap, the misty crater-lake island.

Run from the repository root:
    python3 tools/maps/lawa_ng_ulap.py

A big highland island east of Isla ng Kawayan, its middle hollowed by a
cold crater lake and its slopes covered in pines. Mist rolls over it every
morning. Lolo Ambo, an old lake fisherman, lives by the shore. Freshwater
fish only here: ayungin, biya, kanduli, tawilis and the Haring Dalag.
Reached from Kawayan's east buoy with reputation Lv 4 and the outboard motor.
"""
from __future__ import annotations

from maplib import MapBuilder, T


def main() -> None:
    m = MapBuilder("lawa_ng_ulap", "Lawa ng Ulap", "ulap", seed=20261222)
    m.water = {"shallow_color": [0.36, 0.56, 0.60], "reef_color": [0.24, 0.44, 0.50],
               "mid_color": [0.12, 0.30, 0.42], "deep_color": [0.05, 0.16, 0.28],
               "fresh_shallow": [0.30, 0.52, 0.62], "fresh_deep": [0.14, 0.32, 0.46]}  # a cold blue crater lake
    m.blob(40, 27, 31, 17.5, "g", 0.12, 0.8)
    m.sand_ring(2)
    m.shelf(6)
    m.blob(45, 30, 11, 6.5, "F", 0.14, 1.1)  # the crater lake
    m.blob(23, 36, 1.8, 1.4, "F", 0.05)  # the spring
    top, _moor = m.dock_north((36, 37), 6)
    m.path([(x, y) for x in (36, 37) for y in range(top, 24)])
    m.path([(x, y) for x in range(30, 37) for y in (22, 23)])
    m.sprinkle(0.06, 0.0)

    # --- Lolo Ambo's hut by the lake ---
    m.building("nipa_hut_b", 28, 18)
    m.npc("lolo_ambo", 33 * T, 25 * T + 4, "right")
    m.spawn(36 * T + 8, (top + 1) * T + 8)
    m.sign(39 * T, (top + 3) * T, ["LAWA NG ULAP", "The Lake of Clouds. Fresh water only: "
                                   "ayungin, biya, kanduli... and at dawn, the tawilis rise."])
    for (name, x, y) in (("drying_rack", 26 * T, 23 * T), ("firewood", 32 * T + 8, 21 * T),
                         ("fish_basket", 34 * T, 24 * T), ("lamp_post", 35 * T, 22 * T)):
        m.place(name, x, y)

    # --- Discoveries ---
    cx, cy = 57, 28
    for dx in range(0, 8):  # the dugout sits on the first dry tile east of the lake
        if m.g[cy][cx + dx] not in ("F", "w", "W"):
            cx += dx
            break
    m.prop("old_canoe", cx * T + 12, cy * T + 10)
    m.reserve(cx - 1, cy - 1, 4, 2)
    m.discovery("ulap_lumang_bangka", cx * T + 8, cy * T + 8, 44)
    m.discovery("ulap_dagat_ng_ulap", 60 * T, 14 * T, 44)
    m.reserve(58, 12, 4, 3)
    m.discovery("ulap_bukal", 23 * T, 36 * T, 40)
    for (x, y) in ((21 * T, 35 * T), (25 * T, 37 * T), (22 * T, 38 * T)):
        m.place("rocks_small", x, y)

    # --- Fishing: the lake, the spring, and the cold sea around ---
    m.zone("ulap_lake", "Lawa ng Ulap", "freshwater", 45 * T, 30 * T, 11 * T)
    m.zone("ulap_spring", "The spring", "freshwater", 23 * T, 36 * T, 3 * T)
    m.zone("ulap_coast", "Highland coast", "coastal", 36 * T, 7 * T, 8 * T)
    m.zone("ulap_deep", "Cold deep", "deep_sea", 74 * T, 44 * T, 10 * T)
    m.route("ulap_west", 3 * T, 16 * T, "isla_ng_kawayan", "kawayan_east", "Isla ng Kawayan")
    m.objects.append({"type": "mist", "w": m.w * T, "h": m.h * T})

    # --- Pines, ferns and a little life ---
    m.scatter(m.tiles("gf"), 230, lambda: m.rnd.choice(("pine_tree", "pine_tree", "pine_tree_b", "bush")), 0.85)
    m.scatter(m.tiles("gf"), 160, lambda: m.rnd.choice(("tall_grass", "tall_grass_b")))
    m.scatter(m.tiles("sh"), 30, lambda: "rocks_small", 0.6)
    for (kind, x, y, r) in (("heron", 38 * T, 33 * T, 40), ("heron", 52 * T, 27 * T, 30),
                            ("fish", 45 * T, 30 * T, 90), ("fish", 48 * T, 32 * T, 70),
                            ("butterfly", 30 * T, 24 * T, 60), ("firefly", 42 * T, 24 * T, 90),
                            ("seagull", 36 * T, 6 * T, 160)):
        m.critter(kind, x, y, r)
    m.write()


if __name__ == "__main__":
    main()
