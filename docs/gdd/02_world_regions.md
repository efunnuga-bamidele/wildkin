
---

## 4. The world of Aldermere

Aldermere is a temperate land shaped like an open hand: a green valley in the south (the palm), five ridges reaching north (the fingers) and a dark moor to the east (the thumb). The Heartspring lies under the centre of the palm, beneath the Stillheart Citadel.

```
                Rimefall (6)        Ironhold (7)
                    |                    |
   Galewatch (4) ---+--- Voltara (5) ----+
        |                                |
   Cinderpeak (3)                   Hollowmoor (8)
        |                                |
   Saltreach (2) --- Stillheart Citadel (finale)
        |                 |
   Mossgate (1) ---- Brookhollow (start)
```

### 4.1 World rules
- **Hearth Shrines** in every town: heal the party, open the Kin Box, save, and once the Glide Trail Skill is earned, travel instantly to any visited shrine.
- **Trade Posts** sell items; stock grows with Sigils earned.
- **Wild areas**: tall grass, caves, water (once Tidewalk is learned), snowdrifts and moor heather can all hold wild kin. Each area has a day table and a night table.
- **Day and night**: a 24-minute in-game day (1 real minute = 1 in-game hour), shown by lighting tint. Some kin appear only at night, dawn or in rain.
- **Weather**: per-area chance of rain, snow, wind or fog. Weather changes which kin appear and boosts matching elements by 1.2x in battle.

### 4.2 Map conventions
- Tile size 32 px; screen 480×270 internal (15×8.4 tiles), scaled to the device.
- Each map is a Godot scene with a TileMapLayer for ground, one for decoration, one for collision, and an encounter layer marking where wild kin can appear.
- Maps link through door and edge triggers. Every map has a name, music track, encounter table, and a level band.

---

## 5. Regions, routes and stages (walkthrough)

Each region has: a **town** with a Warden, Hearth Shrine and Trade Post; one or two **routes** leading to it; one **stage** (a dungeon with a puzzle mechanic and a boss); and **side areas**. Levels show the wild kin level band. "Keepers" are optional trainer battles on routes.

Level caps: kin above the cap obey but gain no XP until the next Sigil (soft cap, see §11.4).

### 5.0 Brookhollow and Fernway Path (Prologue)
- **Brookhollow (town):** player's home, Elder Maren's study, Hearth Shrine, Trade Post (Bond Charm, Salve only).
- **Fernway Path (Route 1):** 3 tall-grass patches, a pond, 2 Keepers (lv 3–5). Wild lv 2–6.
  - Wild: Glimmerfin, Pipwind, Acornling, Emberpup (rare), Pebbun, Gloomrat (night).
- **Story:** Juno battle 1 (lv 5), Order scout scene.
- **Secret:** a hidden path behind the pond (needs Vineclear later) leads to a Petalpip patch.

### 5.1 Region 1 — Mossgate (Grove)
- **Route 2, Willowmere Trail:** a winding forest path with fallen logs (2 Keepers, lv 6–9). Wild lv 5–9: Acornling, Petalpip, Mossback, Lumibug, Breezel, Flickit (night).
- **Mossgate (town):** a village built in and around huge trees. Warden Oren's greenhouse. Side quest *Seeds for the Hush* (see §13).
- **Stage: Thornwood Maze.** A hedge maze that rearranges when you pull root levers. Puzzle: route the sap channels so the gate blooms open. Boss: Order Scout Ferris (lv 11–12). Wild inside: Sproutle-line (rare), Petalpip, Gravelgrub, Wispurr (night).
- **Warden Oren** (Grove Sigil, lv cap after: 20): Acornling 11, Petalpip 12, Mossmantle 14.
  - Reward: **Verdant Sigil**, Trail Skill **Vineclear** (cut through thorn hedges), TM-style scroll *Vine Snap*.

### 5.2 Region 2 — Saltreach (Tide)
- **Route 3, Brinecoast Road:** sea cliffs and beach (3 Keepers, lv 11–14). Wild lv 10–15: Shellby, Puddlop, Glimmerfin, Pipwind, Chillfin (rare), Buzzbit.
- **Saltreach Harbor (town):** fishing port, ferry dock, the Tidal Market (sells Great Charms after Sigil 2).
- **Stage: Sunken Lighthouse.** Five floors that flood and drain as you turn valves; you must time crossings. Boss: Order Captain Wren (Spirit, lv 16–17) — Juno battle 2 happens at the entrance (lv 15–16).
- **Warden Marisol** (Tide Sigil, cap 26): Shellby 17, Coralance 18, Mirefrog 18, ace Bastioncrab 20.
  - Reward: **Tidal Sigil**, Trail Skill **Tidewalk** (ride your kin across water).
- **Side area:** Gull Isle (by Tidewalk) with Wishwisp (rare, dawn only) and an Accord vault (needs Ironkey).

### 5.3 Region 3 — Cinderpeak (Ember)
- **Route 4, Ashfall Pass:** volcanic switchbacks, steam vents that push you (3 Keepers, lv 16–20). Wild lv 15–20: Emberpup, Cinderwasp, Dustmole, Cragling, Flickit, Staticat.
- **Cinderpeak (town):** mining town on a dormant volcano; smithy upgrades charms.
- **Stage: Cinder Mines.** Mine carts on rails; switch tracks to reach trapped kin (rescue 6 trapped kin to open the boss room). Boss: Order Captain Rusk (Stone, lv 22–23).
- **Warden Brann** (Ember Sigil, cap 32): Kilnhound 23, Cinderwasp 23, Lanternix 24, Magmoth 26.
  - Reward: **Ember Sigil**, Trail Skill **Rockshift** (push boulders).
- **Act I ends**: the Cinderpeak Wardstone goes dark; Juno leaves.

### 5.4 Region 4 — Galewatch Cliffs (Gale)
- **Route 5, Skyrail Steps:** broken rope bridges, wind gusts move the player (2 Keepers, lv 21–25). Wild lv 21–26: Fluffeather, Breezel, Squallow, Stormkite, Geodon, Halolet (rare).
- **Galewatch (town):** cliffside courier post with kites and wind mills.
- **Stage: The Windstair.** A spiral tower open to the sky; change the wind direction with vanes to ride updrafts. Boss: Juno battle 3 (lv 27–28, now with Order kin).
- **Warden Ilka** (Gale Sigil, cap 37): Gustrider 28, Skyfang 29, Zephyrion 30, Stormkite 30.
  - Reward: **Gale Sigil**, Trail Skill **Glide** (fast travel between visited Hearth Shrines).

### 5.5 Region 5 — Voltara City (Volt)
- **Route 6, Copperline Causeway:** power pylons over marshland (4 Keepers, lv 26–30). Wild lv 26–31: Zaplet, Coilworm, Lumibug, Buzzbit, Scrapling, Mirefrog.
- **Voltara City (town):** the biggest city. Department store, kin-powered tram, game corner-style **Arcade** (mini-games for prizes, no gambling).
- **Stage: Dynamo Works.** A power plant; route electricity through switch panels to open doors; rogue drones (Metal kin) patrol. Boss: Brother Calder (lv 31–32, he battles reluctantly).
- **Warden Dex** (Volt Sigil, cap 42): Ampbee 32, Staticat 33, Dynamoil 34, Thundrake 35.
  - Reward: **Volt Sigil**, Trail Skill **Lumen** (lights dark caves; dark caves hide rare kin).

### 5.6 Region 6 — Rimefall (Frost)
- **Route 7, Pale Ridge:** snowfields with ice-slide puzzles (3 Keepers, lv 31–35). Wild lv 31–36: Snowlet, Frostpaw, Chillfin, Flurrina, Crystoad, Rimewisp (night).
- **Rimefall (town):** silent village; its kin are hushed. Side quest *Warm Voices*.
- **Stage: Glacier Hollows.** Ice caves where you slide until you hit something; melt ice blocks with an Ember kin. First meeting with Ashlow (no battle). Boss: Order Captain Holt (Metal, lv 37–38).
- **Warden Sigrun** (Frost Sigil, cap 47): Hailbear 38, Floebeak 38, Flurrina 39, Glaciarch 40.
  - Reward: **Frost Sigil**, Trail Skill **Frostbridge** (freeze water into paths; reach islands without Tidewalk currents).

### 5.7 Region 7 — Ironhold (Metal)
- **Route 8, Cogwheel Canyon:** rails, lifts and gear bridges (4 Keepers, lv 36–40). Wild lv 36–41: Tinkit, Boltpup, Bellwick, Ironshell, Gearsprout, Scrapjaw.
- **Ironhold (town):** fortress-town of forges. Smithy makes Master Charms after the Sigil.
- **Stage: The Foundry.** Conveyor belts and crushers; time your moves and reverse belts. Juno is revealed as a double agent; double battle with Juno vs two Order grunts (the only double battle in the story). Boss: Captain Holt rematch (lv 42–43).
- **Warden Kael** (Metal Sigil, cap 52): Rivethound 43, Carillon 44, Ironshell 44, Mechanis 46.
  - Reward: **Iron Sigil**, Trail Skill **Ironkey** (open old Accord vaults: optional treasure rooms in every region).

### 5.8 Region 8 — Hollowmoor (Shade)
- **Route 9, Mistveil Moor:** fog lowers sight radius; follow lantern posts (4 Keepers, lv 41–45). Wild lv 41–46: Wispurr, Hexcat, Veilmoth, Duskfang, Gloomrat, Dreamoth.
- **Hollowmoor (town):** stone circles and a storyteller's hall.
- **Stage: Moor Ruins.** Light and shadow puzzle: shadows of statues form bridges when lit by Lumen from the right angle. Boss: Juno and the player together vs Captain Wren and Captain Rusk (tag battle, lv 46–47).
- **Warden Nyra** (Shade Sigil, cap 58): Nightgnaw 48, Umbraleth 49, Veilmoth 49, Nocturrine 51.
  - Reward: **Shade Sigil**. With all 8 Sigils the Citadel gate opens.

### 5.9 Finale — Stillheart Citadel and the Heartspring
- **Citadel floors:** 3 floors, each with an element puzzle (Stone pillars, Spirit mirrors, Metal locks) and a captain (lv 52–54).
- **Ashlow Venn** (lv 55–57): Seraphion, Monolux, Glaciarch, Scrapjaw, Nocturrine, ace Aeon-touched Umbraleth.
- **Nyxhal** (lv 60, battle only, cannot be bonded in the story).
- **Heartspring:** Lumora awakens; story ending.

### 5.10 Level bands summary

| Area | Wild lv | Keepers lv | Boss lv | Cap after |
|---|---|---|---|---|
| Fernway | 2–6 | 3–5 | 5 | 14 |
| Mossgate | 5–12 | 6–9 | 14 | 20 |
| Saltreach | 10–17 | 11–14 | 20 | 26 |
| Cinderpeak | 15–23 | 16–20 | 26 | 32 |
| Galewatch | 21–28 | 21–25 | 30 | 37 |
| Voltara | 26–32 | 26–30 | 35 | 42 |
| Rimefall | 31–38 | 31–35 | 40 | 47 |
| Ironhold | 36–43 | 36–40 | 46 | 52 |
| Hollowmoor | 41–47 | 41–45 | 51 | 58 |
| Citadel | — | 52–54 | 60 | 70 |
| Post-game | 50–65 | 60–70 | 70+ | 100 |
