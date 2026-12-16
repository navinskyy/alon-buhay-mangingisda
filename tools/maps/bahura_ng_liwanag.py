"""Layout generator for Bahura ng Liwanag, the Reef of Light (the story's last island).

Run from the repository root:
    python3 tools/maps/bahura_ng_liwanag.py

A low coral islet of white sand ringed by the widest, richest reef in the
archipelago. At night the reef glows. Apo Tala, the reef keeper, lives in the
one hut; your lolo's marker stands on the sandbar to the west. The mythical
Haring Liwanag swims the glowing lagoon. Reached from Pulo ng Parola's east
buoy once Tatay Ramon has told you the way (quest q_bahura).
"""
from __future__ import annotations

from maplib import MapBuilder, T


def main() -> None:
    m = MapBuilder("bahura_ng_liwanag", "Bahura ng Liwanag", "bahura", seed=20261220)
    m.water = {"shallow_color": [0.42, 0.88, 0.86], "reef_color": [0.18, 0.70, 0.74],
               "mid_color": [0.08, 0.46, 0.62], "deep_color": [0.04, 0.24, 0.42]}
    m.blob(46, 25, 11, 7, "g", 0.12, 0.6)
    m.blob(24, 31, 4.5, 2.6, "s", 0.1, 1.3)  # the sandbar
    m.sand_ring(3)
    m.shelf(10)
    top, _moor = m.dock_north((46, 47), 7)
    m.path([(x, y) for x in (46, 47) for y in range(top, 25)])
    m.sprinkle(0.05, 0.12)

    # --- Apo Tala's hut and the sandbar marker ---
    m.building("nipa_hut_b", 49, 20)
    m.npc("apo_tala", 50 * T, 26 * T, "left")
    m.spawn(46 * T + 8, (top + 1) * T + 8)
    m.sign(44 * T, (top + 2) * T, ["BAHURA NG LIWANAG", "The Reef of Light. Take nothing from the reef. "
                                   "Keeper: Apo Tala."])
    m.prop("lolo_marker", 24 * T, 31 * T + 6)
    m.reserve(23, 29, 3, 3)
    m.discovery("bahura_lolo_marker", 24 * T, 31 * T, 44)
    for (name, x, y) in (("drying_rack", 41 * T, 22 * T), ("firewood", 52 * T, 27 * T + 4),
                         ("coconut_pile", 42 * T, 27 * T), ("fish_basket", 48 * T + 8, 26 * T + 10),
                         ("lamp_post", 45 * T, 24 * T)):
        m.place(name, x, y)

    # --- The reef: coral garden, glowing lagoon, the edge of the deep ---
    cx, cy = m.find_water((62, 30), 2)
    m.prop("brain_coral", cx * T + 8, cy * T + 20)
    m.reserve(cx - 2, cy - 1, 4, 2)
    m.discovery("bahura_coral_garden", cx * T + 8, cy * T + 8, 60)
    gx, gy = m.find_water((34, 36), 2)
    m.discovery("bahura_glowing_reef", gx * T, gy * T, 70)
    for (x, y, r, n) in ((gx * T, gy * T, 110, 70), (60 * T, 34 * T, 120, 70), (36 * T, 16 * T, 100, 55),
                         (58 * T, 15 * T, 100, 55), (24 * T, 24 * T, 90, 45), (68 * T, 24 * T, 80, 40)):
        m.glow(x, y, r, n)
    m.zone("bahura_lagoon", "The glowing lagoon", "reef", gx * T, gy * T, 9 * T)
    m.zone("bahura_garden", "Coral garden", "reef", 60 * T, 33 * T, 8 * T)
    m.zone("bahura_north", "North reef", "reef", 37 * T, 13 * T, 7 * T)
    m.zone("bahura_edge", "The reef edge", "deep_sea", 72 * T, 42 * T, 10 * T)
    m.route("bahura_west", 3 * T, 22 * T, "pulo_ng_parola", "parola_east", "Pulo ng Parola")

    # --- A little life ---
    m.scatter(m.tiles("gf"), 90, lambda: m.rnd.choice(("palm_tree", "palm_tree", "bush", "hibiscus")), 0.8)
    m.scatter(m.tiles("gf"), 120, lambda: m.rnd.choice(("tall_grass", "tall_grass_b")))
    m.scatter(m.tiles("sh"), 40, lambda: m.rnd.choice(("rocks_small", "palm_tree")), 0.5)
    for (kind, x, y, r) in (("seagull", 46 * T, 14 * T, 220), ("seagull", 30 * T, 34 * T, 200),
                            ("fish", 60 * T, 34 * T, 120), ("fish", 34 * T, 36 * T, 110),
                            ("fish", 40 * T, 14 * T, 100), ("heron", 26 * T, 31 * T, 30),
                            ("dolphin", 70 * T, 42 * T, 90), ("butterfly", 44 * T, 26 * T, 50)):
        m.critter(kind, x, y, r)
    m.write()


if __name__ == "__main__":
    main()
