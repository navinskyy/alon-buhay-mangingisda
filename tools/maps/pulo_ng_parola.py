"""Layout generator for Pulo ng Parola, the lighthouse island (Phase 4.1).

Run from the repository root:
    python3 tools/maps/pulo_ng_parola.py

A small, windswept rock far out at sea: a lighthouse on the hill, the keeper's
house, sea stacks, a sea cave, an old shipwreck in the shallows and dolphins
in the deep. Reached from Isla Verde's south buoy with reputation 3 and a
reinforced outrigger. Deep-sea fish live here, including the legendary marlin.
"""
from __future__ import annotations

from maplib import MapBuilder, T


def main() -> None:
    m = MapBuilder("pulo_ng_parola", "Pulo ng Parola", "parola", seed=20261216)
    m.water = {"shallow_color": [0.45, 0.80, 0.82], "reef_color": [0.22, 0.60, 0.72],
               "mid_color": [0.10, 0.42, 0.58], "deep_color": [0.06, 0.28, 0.44]}
    m.blob(42, 23, 15, 9.5, "g", 0.14, 0.9)
    m.blob(30, 27, 6, 4, "g", 0.2, 2.0)
    m.sand_ring(2)
    m.shelf(4)
    top, _moor = m.dock_north((42, 43), 7)
    m.path([(x, y) for x in (42, 43) for y in range(top, 22)])
    m.path([(x, y) for x in range(43, 51) for y in (20, 21)])
    m.path([(x, y) for x in (50, 51) for y in range(17, 21)])
    m.sprinkle(0.04, 0.02)

    # --- The lighthouse on the hill, and the keeper ---
    m.prop("lighthouse", 51 * T, 17 * T)
    m.reserve(49, 10, 5, 8)
    m.objects.append({"type": "beacon", "x": 51 * T, "y": 17 * T - 92})
    m.discovery("parola_lighthouse", 51 * T, 17 * T + 10, 36)
    m.building("nipa_hut_b", 35, 14)
    m.npc("tatay_ramon", 45 * T, 21 * T + 8, "left")
    m.spawn(42 * T + 8, (top + 1) * T + 8)
    m.sign(40 * T, (top + 2) * T, ["PULO NG PAROLA", "Lighthouse station. Strong currents: reinforced boats only. "
                                   "Keeper: Tatay Ramon."])
    m.route("parola_north", 40 * T, 3 * T, "isla_verde", "verde_south", "Isla Verde")
    m.route("parola_east", 77 * T, 22 * T, "bahura_ng_liwanag", "bahura_west", "Bahura ng Liwanag",
            required_quest="q_bahura", quest_hint="ask Tatay Ramon the way")
    for (name, x, y) in (("lamp_post", 44 * T, 18 * T), ("drying_rack", 33 * T, 21 * T),
                         ("firewood", 39 * T, 18 * T + 4), ("crate", 46 * T, 22 * T + 8),
                         ("coconut_pile", 36 * T, 21 * T)):
        m.place(name, x, y)

    # --- The sea: shipwreck, sea cave, sea stacks, dolphins ---
    wx, wy = m.find_water((22, 18), 2)
    m.prop("shipwreck", wx * T + 8, wy * T + 22)
    m.reserve(wx - 3, wy - 1, 7, 3)
    m.discovery("parola_shipwreck", wx * T + 8, wy * T + 8, 64)
    south = m.coast_row(44, from_north=False)
    m.prop("sea_cave", 44 * T, (south + 1) * T + 6)
    m.discovery("parola_sea_cave", 44 * T, (south + 2) * T, 56)
    m.objects.append({"type": "discovery", "id": "parola_dolphins", "x": 66 * T, "y": 36 * T, "radius": 70})
    for k in range(3):
        m.critter("dolphin", 66 * T + (k - 1) * 30, 36 * T + (k % 2) * 20, 90)
    for (sx, sy) in ((60, 14), (63, 26), (24, 34), (56, 33), (27, 13)):
        x, y = m.find_water((sx, sy), 1)
        m.prop("sea_stack" if (x + y) % 2 else "sea_stack_b", x * T + 8, y * T + 14)
        m.reserve(x, y, 1, 1)
    m.zone("parola_deep", "Parola deep", "deep_sea", 66 * T, 36 * T, 12 * T)
    m.zone("parola_drop", "The drop-off", "deep_sea", 18 * T, 40 * T, 10 * T)

    # --- Windswept nature ---
    m.scatter(m.tiles("sh"), 60, lambda: m.rnd.choice(("rock", "rocks_small", "rocks_small", "palm_tree")), 0.6)
    m.scatter(m.tiles("gf"), 120, lambda: m.rnd.choice(("bush", "bush", "rock", "palm_tree", "hibiscus")), 0.8)
    m.scatter(m.tiles("gf"), 160, lambda: m.rnd.choice(("tall_grass", "tall_grass_b")))
    for (kind, x, y, r) in (("seagull", 42 * T, 10 * T, 240), ("seagull", 30 * T, 30 * T, 200),
                            ("seagull", 55 * T, 30 * T, 220), ("fish", 30 * T, 8 * T, 100),
                            ("fish", 60 * T, 40 * T, 100), ("butterfly", 40 * T, 24 * T, 50)):
        m.critter(kind, x, y, r)
    m.write()


if __name__ == "__main__":
    main()
