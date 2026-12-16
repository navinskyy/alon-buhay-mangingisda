"""Shared helpers for island map generators (Phase 4.1).

An island map is a grid of ground characters plus a list of objects; see
barangay_baybay.py for the legend. MapBuilder handles the common work: the
shape of an island, sand rings, shallow shelves, docks, placing props without
overlaps, NPCs, signs, discoveries, critters, sea routes, and writing the JSON.
"""
from __future__ import annotations

import json
import math
import os
import random
from typing import Callable

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
T = 16
NO_COLLISION = {"tall_grass", "tall_grass_b", "reeds"}
SIZES = {"nipa_hut": (64, 64), "nipa_hut_b": (64, 64), "sari_sari_store": (64, 64), "boat_shed": (64, 56)}


class MapBuilder:
    def __init__(self, region_id: str, display_name: str, theme: str, width: int = 80, height: int = 50,
                 seed: int = 1) -> None:
        self.id, self.display_name, self.theme = region_id, display_name, theme
        self.w, self.h = width, height
        self.g = [["W"] * width for _ in range(height)]
        self.objects: list[dict] = []
        self.reserved: list[tuple[int, int, int, int]] = []
        self.rnd = random.Random(seed)
        self.water: dict = {}

    # --- Ground -----------------------------------------------------------------
    def blob(self, cx: float, cy: float, rx: float, ry: float, ch: str = "g", wobble: float = 0.12,
             phase: float = 0.0) -> None:
        """Fills a wobbly ellipse with `ch`."""
        for y in range(self.h):
            for x in range(self.w):
                dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                a = math.atan2(dy, dx)
                k = 1 + wobble * math.sin(a * 3 + phase) + wobble * 0.6 * math.sin(a * 5 + 2 * phase + 1)
                if math.hypot(dx, dy) <= k:
                    self.g[y][x] = ch

    def land(self) -> set[tuple[int, int]]:
        return {(x, y) for y in range(self.h) for x in range(self.w) if self.g[y][x] not in ("w", "W", "F")}

    def sand_ring(self, width: int = 3) -> None:
        land = self.land()
        for (x, y) in land:
            if self.g[y][x] in ("g", "f") and any(
                    (x + dx, y + dy) not in land for dx in range(-width, width + 1) for dy in range(-width, width + 1)
                    if abs(dx) + abs(dy) <= width):
                self.g[y][x] = "s"

    def shelf(self, reach: int = 6) -> None:
        land = self.land()
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] == "W" and any((x + dx, y + dy) in land for dx in range(-reach, reach + 1)
                                               for dy in range(-reach, reach + 1) if abs(dx) + abs(dy) <= reach + 1):
                    self.g[y][x] = "w"

    def sprinkle(self, flowers: float = 0.07, shells: float = 0.06) -> None:
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] == "g" and self.rnd.random() < flowers:
                    self.g[y][x] = "f"
                elif self.g[y][x] == "s" and self.rnd.random() < shells:
                    self.g[y][x] = "h"

    def coast_row(self, x: int, from_north: bool = True) -> int:
        rows = range(self.h) if from_north else range(self.h - 1, -1, -1)
        for y in rows:
            if self.g[y][x] not in ("w", "W", "d", "D"):
                return y
        return self.h // 2

    def path(self, cells: list[tuple[int, int]]) -> None:
        for (x, y) in cells:
            if self.g[y][x] in ("g", "f", "s", "h"):
                self.g[y][x] = "p"

    def dock_north(self, xs: tuple[int, int], length: int) -> tuple[int, int]:
        """A dock running north from the coast; returns (coast row, mooring y px)."""
        top = self.coast_row(xs[0])
        for x in xs:
            for y in range(top - length, top):
                if self.g[y][x] in ("w", "W"):
                    self.g[y][x] = "D" if y == top - length else "d"
        moor_y = (top - length // 2) * T
        left, right = xs[0] * T, (xs[1] + 1) * T
        self.objects.append({
            "type": "dock", "id": f"{self.id}_pantalan", "x": left - 40, "y": (top - length - 1) * T,
            "w": (right - left) + 80, "h": (length + 3) * T,
            "moorings": [
                {"x": right + 13, "y": moor_y, "heading": "north", "land_x": xs[1] * T + 8, "land_y": moor_y + 4},
                {"x": left - 13, "y": moor_y, "heading": "north", "land_x": xs[0] * T + 8, "land_y": moor_y + 4},
            ]})
        self.objects.append({"type": "boat", "id": "bangka", "x": right + 13, "y": moor_y, "heading": "north"})
        for x in xs:
            self.reserve(x, top - 1, 1, 8)
        return top, moor_y

    # --- Placement -----------------------------------------------------------------
    def reserve(self, tx: int, ty: int, tw: int, th: int) -> None:
        self.reserved.append((tx, ty, tw, th))

    def free(self, tx: int, ty: int) -> bool:
        return all(not (rx - 1 <= tx <= rx + rw and ry - 1 <= ty <= ry + rh) for (rx, ry, rw, rh) in self.reserved)

    def prop(self, name: str, px: int, py: int) -> None:
        self.objects.append({"type": "prop", "prop": name, "x": px, "y": py})

    def place(self, name: str, x: int, y: int, grounds: str = "gfsph") -> bool:
        tx, ty = x // T, (y - 2) // T
        if not (0 <= tx < self.w and 0 <= ty < self.h) or self.g[ty][tx] not in grounds:
            return False
        if name not in NO_COLLISION and not self.free(tx, ty):
            return False
        self.prop(name, x, y)
        if name not in NO_COLLISION:
            self.reserve(tx, ty, 1, 1)
        return True

    def building(self, name: str, tx: int, ty: int) -> None:
        w, h = SIZES[name]
        self.prop(name, tx * T + w // 2, ty * T + h)
        self.reserve(tx, ty, (w + 15) // T, (h + 15) // T + 1)

    def npc(self, npc_id: str, x: int, y: int, facing: str = "down") -> None:
        self.objects.append({"type": "npc", "id": npc_id, "x": x, "y": y, "facing": facing})
        self.reserve(x // T - 1, y // T - 1, 3, 3)

    def sign(self, x: int, y: int, lines: list[str]) -> None:
        self.prop("sign", x, y)
        self.objects.append({"type": "info", "x": x, "y": y + 2, "w": 20, "h": 14, "prompt": "Read sign",
                             "speaker": "Signboard", "lines": lines})
        self.reserve(x // T, y // T - 1, 1, 2)

    def spawn(self, x: int, y: int) -> None:
        self.objects.append({"type": "player_spawn", "x": x, "y": y})

    def zone(self, zone_id: str, name: str, habitat: str, x: int, y: int, radius: int) -> None:
        self.objects.append({"type": "zone", "id": zone_id, "name": name, "habitat": habitat,
                             "x": x, "y": y, "radius": radius})

    def discovery(self, discovery_id: str, x: int, y: int, radius: int = 40) -> None:
        self.objects.append({"type": "discovery", "id": discovery_id, "x": x, "y": y, "radius": radius})

    def glow(self, x: int, y: int, radius: int, count: int = 40) -> None:
        """Bioluminescent reef: specks of light in the water that wake up at night."""
        self.objects.append({"type": "glow", "x": x, "y": y, "radius": radius, "count": count})

    def critter(self, kind: str, x: int, y: int, radius: int) -> None:
        self.objects.append({"type": "critter", "kind": kind, "x": x, "y": y, "radius": radius})

    def route(self, point_id: str, x: int, y: int, target_region: str, target_point: str, label: str,
              min_level: int = 0, required_part: str = "", required_quest: str = "", quest_hint: str = "") -> None:
        self.objects.append({"type": "travel", "id": point_id, "x": x, "y": y, "radius": 56,
                             "target_region": target_region, "target_point": target_point, "label": label,
                             "min_level": min_level, "required_part": required_part,
                             "required_quest": required_quest, "quest_hint": quest_hint})

    def tiles(self, chars: str) -> list[tuple[int, int]]:
        cells = [(x, y) for y in range(1, self.h - 1) for x in range(1, self.w - 1) if self.g[y][x] in chars]
        self.rnd.shuffle(cells)
        return cells

    def scatter(self, cells: list[tuple[int, int]], count: int, choose: Callable[[], str], chance: float = 1.0,
                jitter: int = 3) -> None:
        for (tx, ty) in cells[:count]:
            if self.free(tx, ty) and self.rnd.random() < chance:
                name = choose()
                self.prop(name, tx * T + 8 + self.rnd.randrange(-jitter, jitter + 1), ty * T + 14)
                if name not in NO_COLLISION:
                    self.reserve(tx, ty, 1, 1)

    def find_water(self, near: tuple[int, int], margin: int = 2, max_r: int = 15) -> tuple[int, int]:
        """The nearest shallow-water tile with `margin` tiles of shallow water all around."""
        cx, cy = near
        for r in range(max_r):
            for y in range(cy - r, cy + r + 1):
                for x in range(cx - r, cx + r + 1):
                    if all(0 <= y + dy < self.h and 0 <= x + dx < self.w and self.g[y + dy][x + dx] == "w"
                           for dx in range(-margin, margin + 1) for dy in range(-margin, margin + 1)):
                        return x, y
        return near

    # --- Output --------------------------------------------------------------------------
    def write(self) -> None:
        data = {"id": self.id, "display_name": self.display_name, "theme": self.theme, "water": self.water,
                "width": self.w, "height": self.h, "tile_size": T,
                "ground": ["".join(row) for row in self.g], "objects": self.objects}
        out = os.path.join(ROOT, f"tools/maps/{self.id}.json")
        with open(out, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
        print(f"wrote tools/maps/{self.id}.json: {len(self.objects)} objects")
