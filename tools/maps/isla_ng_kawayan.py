"""Layout generator for Isla ng Kawayan, the bamboo-and-mangrove island (Phase 4.1).

Run from the repository root:
    python3 tools/maps/isla_ng_kawayan.py

A long island of bamboo groves with a mangrove lagoon on its south side: a
maze of bakawan standing in the water that boats must weave through. Reached
from Barangay Baybay's east buoy once your bangka has a motor.
"""
from __future__ import annotations

from maplib import MapBuilder, T


def main() -> None:
    m = MapBuilder("isla_ng_kawayan", "Isla ng Kawayan", "kawayan", seed=20261215)
    m.water = {"shallow_color": [0.47, 0.72, 0.58], "reef_color": [0.30, 0.58, 0.50],
               "mid_color": [0.16, 0.45, 0.44], "deep_color": [0.10, 0.34, 0.40]}
    m.blob(40, 22, 26, 9.5, "g", 0.1, 0.4)
    m.blob(20, 27, 9, 6, "g", 0.15, 1.3)
    m.blob(61, 27, 8, 5, "g", 0.15, 2.2)
    m.sand_ring(2)
    m.shelf(8)
    # The spring-fed creek pond in the bamboo forest.
    m.blob(52, 20, 2.6, 1.6, "F", 0.05)
    # Paths: the north dock up to a clearing, then east to the nursery and west into the grove.
    top, _moor = m.dock_north((40, 41), 7)
    m.path([(x, y) for x in (40, 41) for y in range(top, 20)])
    m.path([(x, y) for x in range(34, 47) for y in (17, 18, 19)])
    m.path([(x, y) for x in range(22, 34) for y in (18, 19)])
    m.path([(x, y) for x in range(47, 50) for y in (18, 19)])
    m.sprinkle(0.05, 0.03)

    # --- People and places ---
    m.building("nipa_hut", 35, 11)
    m.npc("ka_berto", 38 * T, 17 * T + 4, "down")
    m.spawn(40 * T + 8, (top + 1) * T + 8)
    m.sign(43 * T, 17 * T, ["ISLA NG KAWAYAN", "Bamboo on the hills, bakawan in the lagoon. "
                            "Please don't cut the mangroves: they're the nursery of the sea."])
    m.route("kawayan_west", 4 * T, 12 * T, "barangay_baybay", "baybay_east", "Barangay Baybay")
    m.route("kawayan_east", 77 * T, 14 * T, "lawa_ng_ulap", "ulap_west", "Lawa ng Ulap", min_level=4,
            required_part="boat_motor")

    # --- Fishing ---
    lagoon_x, lagoon_y = m.find_water((40, 34), 2)
    m.zone("kawayan_lagoon", "Mangrove lagoon", "mangrove", lagoon_x * T + 8, lagoon_y * T + 8, 15 * T)
    m.zone("kawayan_east", "Bakawan shallows", "mangrove", 68 * T, 31 * T, 7 * T)

    # --- Discoveries ---
    m.prop("mango_tree", 26 * T, 17 * T)
    m.reserve(24, 14, 4, 4)
    m.discovery("kawayan_fireflies", 26 * T, 17 * T + 10, 44)
    for k in range(10):
        m.critter("firefly", 26 * T + (k % 5 - 2) * 10, 15 * T + (k // 5) * 12, 36)
    m.prop("seedling_rows", 49 * T, 17 * T + 4)
    m.reserve(47, 16, 3, 2)
    m.discovery("kawayan_nursery", 49 * T, 17 * T, 36)
    m.prop("bamboo_clump", 22 * T + 8, 22 * T)
    m.reserve(21, 19, 3, 3)
    m.discovery("kawayan_singing_grove", 22 * T + 8, 22 * T + 6, 40)
    heron_x, heron_y = m.find_water((30, 35), 2)
    m.discovery("kawayan_herons", heron_x * T + 8, heron_y * T + 8, 60)
    for k in range(5):
        m.critter("heron", heron_x * T + (k - 2) * 18, heron_y * T + (k % 2) * 14, 16)

    # --- Mangroves: a maze of bakawan standing in the southern shallows ---
    shallow = [(x, y) for (x, y) in m.tiles("w") if y > 26]
    placed = 0
    for (tx, ty) in shallow:
        if placed >= 70:
            break
        near_land = any(m.g[ty + dy][tx + dx] not in ("w", "W") for dx in range(-4, 5) for dy in range(-4, 5)
                        if 0 <= ty + dy < m.h and 0 <= tx + dx < m.w)
        if near_land and m.free(tx, ty) and abs(tx - heron_x) + abs(ty - heron_y) > 4:
            m.prop("mangrove_tree" if m.rnd.random() < 0.5 else "mangrove_tree_b", tx * T + 8, ty * T + 14)
            m.reserve(tx, ty, 1, 1)
            placed += 1
    # Nipa palms along the muddy edges, bamboo groves inland, the odd fruit tree.
    m.scatter(m.tiles("sh"), 90, lambda: m.rnd.choice(("nipa_palm", "nipa_palm", "palm_tree", "rocks_small")), 0.7)
    m.scatter(m.tiles("gf"), 230, lambda: m.rnd.choice(("bamboo_clump", "bamboo_clump", "bamboo_clump",
                                                        "banana_plant", "bush", "bush_berries", "mango_tree")))
    m.scatter(m.tiles("gf"), 160, lambda: m.rnd.choice(("tall_grass", "tall_grass_b")))
    for (tx, ty) in m.tiles("gfp"):
        if any(m.g[ty + dy][tx + dx] == "F" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) \
                and m.rnd.random() < 0.5:
            m.prop("reeds", tx * T + 8, ty * T + 14)
    for (kind, x, y, r) in (("butterfly", 30 * T, 15 * T, 80), ("butterfly", 50 * T, 22 * T, 70),
                            ("fish", 40 * T, 36 * T, 90), ("fish", 66 * T, 34 * T, 60), ("fish", 15 * T, 36 * T, 70),
                            ("seagull", 40 * T, 6 * T, 200), ("chicken", 37 * T, 18 * T + 6, 24)):
        m.critter(kind, x, y, r)
    m.write()


if __name__ == "__main__":
    main()
