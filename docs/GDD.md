# ALON: Buhay Mangingisda — Game Design Document

**Version:** 0.2 (Phase 2) · **Status:** Living document

---

## 1. Vision

ALON is a top-down 2D pixel-art fishing and exploration game set in a fictional Philippine archipelago. It follows an ordinary fisherman who builds a livelihood one catch at a time, from a borrowed-feeling bamboo rod and an old bangka to a reputation known across the islands.

**Inspirations:** Stardew Valley (community, seasons of routine), DREDGE (the pull of the unknown sea), Dave the Diver (satisfying catch-and-sell loop), Terraria (gear-driven exploration).

**What makes ALON its own:**
- Filipino coastal life is the heart, not a skin: the palengke, the sari-sari store, the barangay, the bangka with its katig (outriggers), *pasalubong*, fiesta.
- Fishing respects the sea. Sustainable choices are part of progression, not a lecture.
- Small, warm, human stories about the people of Barangay Baybay.

## 2. Design pillars

1. **Every catch feels earned.** The reeling minigame reflects each species' behavior.
2. **Tomorrow, a little further.** Each day ends with a reason to come back: new bait, a repaired boat, a rumor about a far island.
3. **A living barangay.** NPCs remember what you did, and the market reacts to what you sell.
4. **Respect the sea.** Overfishing and protected species carry real gameplay consequences.
5. **Readable, beautiful pixels.** Clarity first, atmosphere second, detail third.

## 3. Player start

| Item | Starting value |
|---|---|
| Money | ₱100 |
| Rod | Bamboo rod (Kawayang Pamingwit) |
| Boat | Old wooden bangka (paddle-powered, small storage) |
| Bait | Small amount of bread bait (tinapay) and worms (bulate) |
| Home | Small nipa hut in Barangay Baybay |

## 4. Core loop

1. Prepare gear (rod, bait, line) at home or the sari-sari store.
2. Walk to the dock and board the bangka.
3. Travel to a fishing spot.
4. Cast.
5. Wait for a bite, then win the reeling minigame.
6. Store the catch (personal inventory, or boat storage while aboard).
7. Return to the village before the fish lose freshness.
8. Sell at Aling Rosa's market stall or fill NPC orders.
9. Spend pesos on bait, gear, repairs and upgrades.
10. Unlock new regions and repeat with bigger ambitions.

**Session rhythm:** an in-game day is about 15–20 real minutes. The player is encouraged, but never forced, to head home at night.

## 5. World: the archipelago

| # | Region | Type | Unlock (draft) | Mood |
|---|---|---|---|---|
| 1 | Barangay Baybay | Starting village and shallow coast | Start | Warm, sleepy, nipa huts, morning market |
| 2 | Isla Verde | Coral reef | Reputation 1 and a working bangka | Turquoise water, colorful reef fish |
| 3 | Lawa ng Ulap | Freshwater lake | Junjun repairs the old road bridge (quest) | Misty mornings, still water |
| 4 | Isla ng Kawayan | Mangroves | Motorized bangka | Tangled roots, tides matter |
| 5 | Port San Isidro | Commercial harbor | Reputation 3 | Busy, bigger orders, better shops |
| 6 | Dagat ng Silangan | Deep ocean | Fishing vessel, enough fuel range | Huge swells, storms, big game fish |
| 7 | Bahura ng Liwanag | Endgame reef | Deep-sea boat and a main-story quest | Bioluminescent, mythic |

Only **Barangay Baybay** is built first. Each later region needs its own fish, NPCs, quests, fishing spots, environment art and atmosphere before it ships.

## 6. Fish (initial species)

The live values are in `data/fish/*.tres` (editable in the Godot inspector). Prices are for an average-sized, fresh, ordinary fish, before market demand.

| ID | Filipino | English | Rarity | Habitat | Active | Bait | Base price | Difficulty / style |
|---|---|---|---|---|---|---|---|---|
| `tilapia` | Tilapia | Nile tilapia | Common | Fresh water | 5:00–20:00 | bread, worm | ₱30 | 2, steady |
| `bangus` | Bangus | Milkfish | Common | Coastal, mangrove | 6:00–18:00 | bread, shrimp | ₱55 | 3, darting |
| `galunggong` | Galunggong | Round scad | Common | Coastal, reef | Always | shrimp, worm | ₱15 | 1, steady |
| `dalag` | Dalag | Mudfish | Uncommon | Fresh water, mangrove | 17:00–7:00 | worm | ₱70 | 5, diving |
| `lapu_lapu` | Lapu-lapu | Orange-spotted grouper | Uncommon | Reef | Always | shrimp, squid | ₱180 | 6, diving |
| `maya_maya` | Maya-maya | Red snapper | Uncommon | Reef, deep sea | 15:00–7:00 | shrimp, squid | ₱160 | 5, darting |
| `tambakol` | Tambakol | Yellowfin tuna | Rare | Deep sea | 5:00–19:00 | squid, shrimp | ₱650 | 8, sprinter |
| `kugtong` | Kugtong | Giant grouper | Very rare, **protected** | Reef, deep sea | Always | squid | — | 9, diving |

> **Naming decision (Phase 2):** lapu-lapu *is* grouper, so the brief's "Grouper" became **Kugtong (giant grouper)**, a protected species, and "Tuna" became **Tambakol (yellowfin tuna)**. The owner can rename any of them by editing the `.tres` files.

### Where to fish in Barangay Baybay

| Spot | Habitat | How to reach |
|---|---|---|
| Beach and dock | Coastal shallows | On foot, facing the sea |
| Village pond (sapa) | Fresh water | On foot, west of the plaza |
| Open sea | Deep sea | By bangka |
| Islet reef | Reef | By bangka, around the islet |

### Conservation

Some species are protected in-game, inspired by real Philippine fisheries rules (simplified, not legal advice):
- **Protected species** (for example Kugtong, and later Mameng / humphead wrasse) must be released. Releasing grants reputation (+3) and a catch-log entry. *They are release-only. A "keep it anyway" option with a fine and reputation loss is still an open idea (see §12).*
- **Never catchable:** Butanding (whale shark), sea turtles (pawikan) and dugong appear as encounters only.
- **Undersized fish** (below each species' minimum length) can be kept, but the catch card suggests releasing them, which earns +1 reputation. Better spawns at that spot come later.
- **Overfishing:** catching too many of one species at one spot temporarily lowers its spawn rate there.

## 7. Characters

| NPC | Role | Gameplay function |
|---|---|---|
| **Mang Isko** | Veteran fisherman, mentor | Tutorials, fishing tips, story quests |
| **Aling Rosa** | Market vendor | Buys fish, daily orders, market demand hints |
| **Junjun** | Young boat mechanic | Boat repairs, upgrades, fuel |
| **Kapitana Elena** | Barangay captain | Region permits, conservation rules, reputation milestones |
| **Ate Liza** | Sari-sari store owner | Bait, snacks (stamina), basic supplies |
| **Mang Tomas** | Equipment craftsman | Crafting rods, reels, hooks and lines |

## 8. Progression

- **Reputation (Pangalan)**, levels 0 to 10, from fish sold, orders filled, quests done, new species and conservation choices. It unlocks shop goods and recipes (Phase 3), and later regions and story.
- **Gear tiers:** Bamboo, then Rattan-wrapped, Fiberglass, Carbon and finally "Liwanag" endgame gear. A rod is paired with a line, a hook and a reel. Phase 3 has the first three rod tiers.
- **Boats:** Wooden bangka, Motorized bangka, Fishing vessel, Deep-sea boat.
- **Fish Journal** with discovered species, record weight and size, where and when caught.
- **Achievements** for milestones, collection goals and secrets.

## 9. Economy design

- Currency is the Philippine peso (₱), whole numbers only.
- Sell price = base price × quality × freshness × market demand.
- Market demand drops when the player floods the market with one species and recovers over a few days. This encourages variety.
- NPC orders pay a premium for specific fish, sizes or quality.
- Costs come from bait, fuel, repairs, gear and boat upgrades.
- **Phase 3 numbers:** start with ₱100. The crafted rattan rod costs ₱130 in materials and fees, and the top Phase 3 setup (fiberglass rod, nylon line, metal reel) about ₱1,550 plus reputation level 3. Selling one species over and over drops its price by up to half, and it recovers over a few days.

## 10. Tone and narrative

Gentle, hopeful, community-centered. Humor comes from everyday barangay life. Dialogue is English by default, with natural Filipino words and phrases (*po*, *salamat*, *ingat*). A Filipino-language option is a future goal.

## 11. Out of scope for first release

- Multiplayer. Architecture stays ready for it; see TECHNICAL_ARCHITECTURE.md.
- Online services, accounts or backend.
- Combat.

## 12. Open questions

1. Exact day length (currently about 18 real minutes) and whether the player must sleep.
2. Whether spoiled fish can still be sold at a low price or must be thrown away (currently they keep 30% of their value).
3. Dialogue language mix (English with Filipino phrases, or full Filipino with English option).
4. Whether keeping a protected fish should be possible at all (with a fine and reputation loss), or stay release-only.
5. Whether gear should wear out and need repair.
