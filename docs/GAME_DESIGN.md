# Wildkin — Game Design Document

Version 1.0 · 7 December 2026 · Working title **Wildkin**

This is the full design for the complete game: story, world, regions, stages, the 100 kin, battle rules, progression, saving and the post-game. It replaces the short MVP spec in `docs/DESIGN.md`. Numbers here are first-pass values and will move during balancing; the data files in `game/data/` become the source of truth once each part is built.

Everything in this document is original to this project: names, creatures, places, characters, story and rules.

---

## Contents

1. Overview and pillars
2. Story
3. Characters
4. The world of Aldermere
5. Regions, routes and stages (walkthrough)
6. The 10 elements
7. The 100 kin (Kin Atlas)
8. Battle system
9. Moves, status and abilities
10. Bonding, party and the Kin Box
11. Progression: levels, Sigils, Trail Skills, level caps
12. Items, shops and economy
13. Side quests and activities
14. Post-game
15. Saving and loading
16. Controls, UI and accessibility
17. Audio direction
18. Art direction and asset pipeline
19. Technical design (Godot)
20. Production plan and milestones
21. Acceptance criteria

---

## 1. Overview and pillars

**Genre:** creature-collecting role-playing game. Single player, offline.
**Platforms:** Linux and Windows desktop; Android phones and tablets (APK).
**Engine:** Godot 4.6, GDScript.
**Length target:** 25–35 hours for the main story, 50+ hours to complete the Kin Atlas and post-game.

### The player fantasy
You are a young Keeper from a small valley village. Across the land of Aldermere the kin, the wild creatures that live alongside people, are going quiet. You set out with one partner kin, cross eight regions, earn the trust of eight Wardens, uncover who is silencing the kin and why, and end up deciding what bonds between people and kin should mean.

### Pillars
1. **Every kin is a friend, not a tool.** Bonding is consent: a kin joins you only if it is willing (the Bond Charm asks, it does not trap). The story is built on this idea.
2. **A world worth walking through.** Each region has its own look, music, people and problems. Routes are short and dense; there is always something to find.
3. **Battles that reward thinking.** Ten elements, status effects, switching, and AI that plays to win at the higher levels.
4. **Respect the player's time.** Save anywhere, fast text, run toggle, auto-heal option between Warden battles, quick travel between Hearth Shrines.
5. **Plays great on a phone.** Every screen works with touch, one thumb where possible.

---

## 2. Story

### 2.1 Premise
Long ago, people and kin of Aldermere fought over land and water until the first Keepers made the **Hearth Accord**: kin and people could bond, but only by free choice, and the bond would be shared through eight **Wardstones**, ancient stones that hum with the voices of every bonded pair. The Wardstones sit at the heart of the eight regions, each watched over by a **Warden**.

Now the Wardstones are dimming. Wild kin are becoming listless and silent (the **Hush**). Bonded kin are fine, for now. A movement called the **Quiet Order** blames the Keepers: they claim bonds drain the Wardstones, and that the only way to save the wild kin is to break every bond and seal the stones.

The truth, revealed in Act III: the Wardstones are being drained, but not by bonds. The Order's founder, **Ashlow Venn**, has built the **Stillheart**, a machine-shrine that siphons the Wardstones' power to wake **Nyxhal**, a legendary kin of silence, which she believes will "free" every kin by erasing all bonds at once. She is sincere, grieving and wrong.

### 2.2 Themes
- Consent and trust: bonds must be chosen and can be ended.
- Grief and letting go (Ashlow lost her partner kin during the last Hush, twenty years ago).
- Community: every Warden helps in the final act.

### 2.3 Story structure
The story runs in a **Prologue**, three **Acts**, a **Finale** and an **Epilogue**, with the post-game after the credits.

#### Prologue — Brookhollow (1 hour)
1. The player wakes on their 14th birthday. Their parent (named "Mum" or "Dad" by player choice, default gender-neutral "Parent") sends them to Elder Maren.
2. Tutorial walk through Brookhollow: talking, the Hearth Shrine, the Trade Post.
3. Elder Maren explains the Hush and offers one of three young kin who have refused to go quiet: **Cindrel** (Ember), **Drizzlet** (Tide), **Sproutle** (Grove). The player names their partner (optional).
4. The rival-friend **Juno Ashby** takes the kin with the element that beats the player's.
5. First battle against Juno (scripted to be winnable; losing is allowed and the story continues).
6. Maren gives the **Kin Atlas** (the creature log), 5 Bond Charms and asks the player to carry a sealed letter to Warden Oren in Mossgate.
7. On Fernway Path, a Quiet Order scout releases a captured, frightened Glimmerfin in front of the player: first look at the Order, who seem kind and reasonable.

#### Act I — The Hush (regions 1–3, about 8 hours)
- **Mossgate (Grove Warden Oren):** the Mossgate Wardstone flickers. Oren admits the dimming is spreading. The Order holds a peaceful rally in town; their speaker **Brother Calder** is likeable. After the Sigil battle, Oren asks the player to check on the Saltreach Wardstone.
- **Saltreach Harbor (Tide Warden Marisol):** fishermen report silent kin in the bay. The player finds Order members using a strange lantern on the Sunken Lighthouse's Wardstone. Calder insists it is a "listening lantern" to measure the drain. Juno, angry, starts doubting the Keepers.
- **Cinderpeak (Ember Warden Brann):** a mine collapse traps kin in the Cinder Mines. The player and Order members rescue them together. Brann reveals the Wardstones were dimming before the Order existed. End of Act: the Cinderpeak Wardstone goes dark in front of everyone; Calder looks shocked, but a hooded Order captain carries away a glowing shard. Juno leaves to join the Order "to see from the inside".

#### Act II — The Quiet Order (regions 4–6, about 9 hours)
- **Galewatch Cliffs (Gale Warden Ilka):** the Skyrail bridges are cut. The player crosses the Windstair dungeon. Ilka, an old friend of Ashlow, tells the story of the last Hush and how Ashlow's partner, a Lumora hatchling named Pip, faded in her arms.
- **Voltara City (Volt Warden Dex):** a city run on kin-made power. The Order sabotages the Dynamo Works. The player stops it and finds plans for the Stillheart. Juno secretly passes the player a map of Order hideouts.
- **Rimefall (Frost Warden Sigrun):** a frozen village whose Wardstone is already dark; wild kin there are completely silent. In the Glacier Hollows the player meets **Ashlow Venn** for the first time. She does not fight: she shows the silent kin and asks the player to "let them rest". Calder breaks with Ashlow after seeing the silent kin hurt.

#### Act III — The Stillheart (regions 7–8, about 7 hours)
- **Ironhold (Metal Warden Kael):** the Order has taken the Foundry to build the Stillheart's core. With Calder's help, the player and Kael storm the Foundry. Juno is revealed as a double agent and rejoins the player.
- **Hollowmoor (Shade Warden Nyra):** the moor ruins hide the Stillheart Citadel's entrance. Nyra teaches that Shade kin are not evil; Nyxhal is a guardian of rest, not death. The Hollowmoor Wardstone is the last one lit.

#### Finale — The Stillheart Citadel and the Heartspring (about 2 hours)
1. The eight Wardens hold the line outside while the player, Juno and Calder enter the Citadel.
2. Three captains (Stone, Spirit and Metal specialists) guard the floors.
3. Ashlow wakes **Nyxhal**. Battle: Ashlow's team, then Nyxhal itself (cannot be bonded here).
4. The Stillheart cracks. Nyxhal begins to silence everything. The player's partner kin and every kin the player has bonded call out; their voices wake **Lumora**, the legendary kin of warmth, in the Heartspring below.
5. Lumora and Nyxhal are two halves of the old Accord. The player chooses (dialogue only, both lead to the same ending with different epilogue scenes):
   - "Every bond must be chosen" (Ashlow's point, kept) or
   - "Every kin deserves a voice" (Keepers' point, kept).
6. Ashlow lets go. The Wardstones relight one by one.

#### Epilogue
- Credits roll over scenes from each region, changed by the player's actions (side quests completed change who appears).
- Ashlow, now a guide at the Heartspring, offers the player the chance to meet Lumora again (post-game).

### 2.4 How the story is delivered
- Short dialogue scenes, at most 6 lines before the player gets control back.
- Cutscenes use the in-game engine with simple camera pans and character moves; no full-motion video.
- Every story beat has a marker in the Journal (pause menu) so players returning after a break know where to go.

---

## 3. Characters

| Character | Role | Notes |
|---|---|---|
| The player | Keeper from Brookhollow | Name, skin tone, hair and outfit colour chosen at start. Pronoun choice: they/he/she. |
| Parent | Home and healing | Heals party at home; sends letters with items after each Sigil. |
| Elder Maren | Mentor | Retired Keeper, Spirit kin specialist, runs the Kin Atlas research. |
| Juno Ashby | Rival, later ally | Bold, quick to doubt. Battles the player 6 times in the story. |
| Brother Calder | Order speaker, later ally | Kind, sincere, turns on Ashlow in Act II. |
| Ashlow Venn | Antagonist | Founder of the Quiet Order. Grieving, not cruel. |
| Warden Oren | Grove Warden, Mossgate | Gardener, slow-spoken. |
| Warden Marisol | Tide Warden, Saltreach | Harbour master, loud and generous. |
| Warden Brann | Ember Warden, Cinderpeak | Miner and smith. |
| Warden Ilka | Gale Warden, Galewatch | Old courier, knew Ashlow. |
| Warden Dex | Volt Warden, Voltara | Young engineer, talks fast. |
| Warden Sigrun | Frost Warden, Rimefall | Quiet hunter-guide. |
| Warden Kael | Metal Warden, Ironhold | Foundry boss, gruff. |
| Warden Nyra | Shade Warden, Hollowmoor | Storyteller and keeper of the moor ruins. |
| The Circle | Post-story elite four | Stone, Spirit, mixed and Champion (see §14). |
| Captains of the Order | Mid-bosses | Captain Rusk (Stone), Captain Wren (Spirit), Captain Holt (Metal). |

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

---

## 6. The 10 elements

| Element | Theme | Colour | Field use |
|---|---|---|---|
| Ember | fire, heat, forges | orange `#E8642C` | melts ice blocks |
| Tide | water, rain, sea | blue `#2F8FD6` | Tidewalk |
| Grove | plants, forests, growth | green `#4FA83D` | Vineclear |
| Gale | wind, flight, sky | sky `#8CCFE6` | Glide |
| Stone | rock, earth, caves | tan `#A6865A` | Rockshift |
| Shade | night, shadow, rest | violet `#6A4B9C` | sees hidden paths at night |
| Frost | ice, snow, cold | ice `#A9E4F5` | Frostbridge |
| Volt | lightning, energy | yellow `#F2C230` | powers machines in stages |
| Metal | iron, gears, craft | steel `#8D97A8` | Ironkey |
| Spirit | light, memory, bonds | gold-white `#F7E7A8` | Lumen |

### 6.1 Element chart
Multiplier when the **attacking move's element** (row) hits a kin of the **defending element** (column). Blank means 1.0. There are no immunities: the lowest multiplier is 0.5, so every move can always do some damage.

| atk \ def | Ember | Tide | Grove | Gale | Stone | Shade | Frost | Volt | Metal | Spirit |
|---|---|---|---|---|---|---|---|---|---|---|
| **Ember** | 0.5 | 0.5 | 2 | | 0.5 | | 2 | | 2 | |
| **Tide** | 2 | 0.5 | 0.5 | | 2 | | 0.5 | | | |
| **Grove** | 0.5 | 2 | 0.5 | 0.5 | 2 | | | 2 | 0.5 | |
| **Gale** | | | 2 | | 0.5 | 2 | | 0.5 | 0.5 | |
| **Stone** | 2 | | 0.5 | 2 | | 0.5 | | 2 | 0.5 | |
| **Shade** | | | | 0.5 | 2 | 2 | | | 0.5 | 2 |
| **Frost** | 0.5 | | 2 | 2 | | | 0.5 | | 0.5 | |
| **Volt** | | 2 | 0.5 | 2 | 0.5 | | | 0.5 | 2 | |
| **Metal** | 0.5 | 0.5 | | | 2 | | 2 | | 0.5 | 2 |
| **Spirit** | | | | 2 | | 2 | | | 0.5 | 0.5 |

Design notes:
- Every element is strong against at least two and resisted by at least two, so no single element dominates.
- Shade vs Shade and Shade vs Spirit (both 2x) and Spirit vs Shade (2x) make Shade and Spirit a high-risk, high-reward rivalry, matching the Nyxhal and Lumora story.
- Single-element kin only for the first release. Dual elements are a stretch goal (§20).

### 6.2 Kinship bonus
A move that matches its user's element deals **1.25x** damage.

### 6.3 Weather boosts
Rain boosts Tide and weakens Ember (0.8x). Sun boosts Ember and Grove. Snow boosts Frost. Wind boosts Gale. Storm boosts Volt. Fog boosts Shade and Spirit. Boosted moves deal 1.2x.

---

## 7. The 100 kin (Kin Atlas)

Ten kin per element. 9 starter-line kin, 34 common, 36 uncommon, 18 rare, 2 legendary and 1 mythical. Evolution happens on reaching the level shown (some later lines also need an item; see §11.3). Full stats, learnsets and art are produced batch by batch (§20); this table is the fixed list of names, elements, lines and habitats.

### 7.1 Stat budget

Each kin has HP, ATK, DEF, SPD (and from the full game, Focus and Resolve for special moves: see §8.2). Base stat totals by stage:

| Stage | Base total (6 stats) |
|---|---|
| Single-stage common | 300–360 |
| First stage of a line | 290–320 |
| Middle stage | 400–440 |
| Final stage | 500–540 |
| Single-stage rare | 450–490 |
| Legendary | 600 |
| Mythical | 600 (spread evenly) |

### 7.2 Full list


#### Ember

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 001 | **Cindrel** | base | starter | Brookhollow (starter) | A fox kit whose tail tip burns warmer when it is happy. |
| 002 | **Pyrovane** | from Cindrel at lv 16 | starter | evolution | Runs so fast its tail leaves a ribbon of sparks. |
| 003 | **Solarvane** | from Pyrovane at lv 36 | starter | evolution | Said to carry a piece of the morning sun in its mane. |
| 004 | **Emberpup** | base | uncommon | Fernway Path; Ashfall Pass | A loyal pup that warms its Keeper's hands on cold nights. |
| 005 | **Kilnhound** | from Emberpup at lv 22 | uncommon | evolution | Guards forges; its breath can fire clay in seconds. |
| 006 | **Cinderwasp** | base | common | Ashfall Pass | Nests in warm vents and hums like a kettle. |
| 007 | **Flickit** | base | common | Willowmere Trail (night); Ashfall Pass | A candle-flame sprite that follows travellers home. |
| 008 | **Lanternix** | from Flickit at lv 18 | uncommon | evolution | Lights lost paths; it dims when it senses a lie. |
| 009 | **Pyrelume** | from Lanternix at lv 38 | rare | evolution | A drifting bonfire spirit that sings in crackles. |
| 010 | **Magmoth** | base | rare | Cinder Mines | A heavy moth with lava-rock wings that glow when it flies. |

#### Tide

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 011 | **Drizzlet** | base | starter | Brookhollow (starter) | An otter pup with a raindrop crest that never dries. |
| 012 | **Torrentusk** | from Drizzlet at lv 16 | starter | evolution | Its tusks channel currents strong enough to turn mill wheels. |
| 013 | **Maelstrusk** | from Torrentusk at lv 36 | starter | evolution | Calms storms at sea by circling the eye of the wave. |
| 014 | **Glimmerfin** | base | common | Fernway Path; Brinecoast Road | A little fish whose fins sparkle in sunlight. |
| 015 | **Coralance** | from Glimmerfin at lv 24 | uncommon | evolution | Grows a coral lance and defends its reef fiercely. |
| 016 | **Shellby** | base | common | Brinecoast Road | A beach crab that collects shiny pebbles. |
| 017 | **Bastioncrab** | from Shellby at lv 20 | uncommon | evolution | Its shell is a walking sea wall. |
| 018 | **Puddlop** | base | common | Brinecoast Road; Copperline Causeway | A frog that hops from puddle to puddle after rain. |
| 019 | **Mirefrog** | from Puddlop at lv 14 | common | evolution | Sings to call the rain; marsh folk welcome it. |
| 020 | **Rainvoke** | from Mirefrog at lv 30 | rare | evolution | Its croak can summon a passing shower. |

#### Grove

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 021 | **Sproutle** | base | starter | Brookhollow (starter) | A round seedling kin with two leaves that turn to the sun. |
| 022 | **Bramblehorn** | from Sproutle at lv 16 | starter | evolution | Grows a crown of thorny vines and charges through hedges. |
| 023 | **Elderbramble** | from Bramblehorn at lv 36 | starter | evolution | Old forests grow from the places it sleeps. |
| 024 | **Mossback** | base | common | Willowmere Trail | A slow tortoise with a garden growing on its shell. |
| 025 | **Mossmantle** | from Mossback at lv 28 | uncommon | evolution | Carries a small meadow; kin nest in its flowers. |
| 026 | **Petalpip** | base | common | Willowmere Trail; Thornwood Maze | A bud that spins its petals like a pinwheel. |
| 027 | **Bloomeye** | from Petalpip at lv 18 | uncommon | evolution | Its central flower watches the forest and warns of danger. |
| 028 | **Acornling** | base | common | Fernway Path; Willowmere Trail | A tiny acorn kin that buries itself to nap. |
| 029 | **Oakhusk** | from Acornling at lv 16 | common | evolution | Hard-shelled and stubborn; it never backs down. |
| 030 | **Timbertitan** | from Oakhusk at lv 34 | rare | evolution | A towering tree-walker that shelters travellers in storms. |

#### Gale

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 031 | **Ventail** | base | common | Fernway Path; Skyrail Steps | A swift little bird that rides gusts for fun. |
| 032 | **Zephyrion** | from Ventail at lv 26 | uncommon | evolution | Its wingbeats can turn a windmill from a mile away. |
| 033 | **Fluffeather** | base | common | Skyrail Steps | A puffball chick that floats on breezes. |
| 034 | **Skyfang** | from Fluffeather at lv 22 | uncommon | evolution | A sharp-eyed hunter of the high cliffs. |
| 035 | **Breezel** | base | common | Willowmere Trail; Skyrail Steps | A weasel that glides on a cape of skin. |
| 036 | **Gustrider** | from Breezel at lv 20 | uncommon | evolution | Surfs on the wind ahead of storms. |
| 037 | **Pipwind** | base | common | Fernway Path; Brinecoast Road | A sparrow kin that whistles a different song every morning. |
| 038 | **Squallow** | from Pipwind at lv 14 | common | evolution | Flies in flocks that sound like rain. |
| 039 | **Tempestral** | from Squallow at lv 34 | rare | evolution | A storm-feathered raptor; thunderclouds follow it. |
| 040 | **Stormkite** | base | rare | Skyrail Steps (wind) | A kite-shaped ray that glides on storm fronts. |

#### Stone

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 041 | **Pebbun** | base | common | Fernway Path; Cinder Mines | A rabbit of smooth stones with a crystal on its brow. |
| 042 | **Bouldrake** | from Pebbun at lv 14 | uncommon | evolution | A rock-hided drake that rolls down hills on purpose. |
| 043 | **Gravelgrub** | base | common | Thornwood Maze; Cinder Mines | A grub that eats gravel and leaves polished stones behind. |
| 044 | **Quarrion** | from Gravelgrub at lv 17 | uncommon | evolution | Digs tunnels for other kin to live in. |
| 045 | **Monolux** | from Quarrion at lv 38 | rare | evolution | A living standing stone that glows with old runes. |
| 046 | **Dustmole** | base | common | Ashfall Pass | A mole that surfs through sand and ash. |
| 047 | **Geodon** | base | uncommon | Skyrail Steps; Cinder Mines | A rocky shell hiding a heart of crystal. |
| 048 | **Prismadon** | from Geodon at lv 30 | rare | evolution | Its crystal plates split sunlight into rainbows. |
| 049 | **Cragling** | base | common | Ashfall Pass | A spiky pebble kin that clings to cliff faces. |
| 050 | **Cragmaw** | from Cragling at lv 25 | uncommon | evolution | Its jaws can crack granite. |

#### Shade

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 051 | **Murkling** | base | common | Fernway Path (night); Mistveil Moor | A shy imp that hides in shadows and giggles. |
| 052 | **Umbraleth** | from Murkling at lv 15 | uncommon | evolution | Slips between shadows faster than the eye can follow. |
| 053 | **Duskfang** | base | uncommon | Mistveil Moor | A night wolf with eyes like lanterns. |
| 054 | **Gloomrat** | base | common | Fernway Path (night); Copperline Causeway | A scrappy rat that hoards lost buttons. |
| 055 | **Nightgnaw** | from Gloomrat at lv 20 | uncommon | evolution | Gnaws through locks to free trapped kin. |
| 056 | **Wispurr** | base | common | Thornwood Maze (night); Mistveil Moor | A cat of smoke that purrs in the dark. |
| 057 | **Hexcat** | from Wispurr at lv 16 | uncommon | evolution | Its tail draws glowing signs in the air. |
| 058 | **Nocturrine** | from Hexcat at lv 36 | rare | evolution | A moon-maned cat said to walk through dreams. |
| 059 | **Veilmoth** | base | uncommon | Mistveil Moor | Its wing dust brings deep |
| 060 | **Nyxhal** | base | legendary | Stillheart Citadel (post-game) | The guardian of rest. Its silence is a lullaby for the whole land. |

#### Frost

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 061 | **Snowlet** | base | common | Pale Ridge | A snowball kit with a twig-like tail. |
| 062 | **Rimehorn** | from Snowlet at lv 18 | uncommon | evolution | Grows a horn of clear ice that rings like a bell. |
| 063 | **Glaciarch** | from Rimehorn at lv 38 | rare | evolution | A great ice elk; glaciers move to let it pass. |
| 064 | **Frostpaw** | base | common | Pale Ridge | A bear cub that loves to slide on frozen lakes. |
| 065 | **Hailbear** | from Frostpaw at lv 28 | uncommon | evolution | Hail falls when it roars. |
| 066 | **Chillfin** | base | uncommon | Brinecoast Road (rare); Pale Ridge | A penguin-like swimmer of icy waters. |
| 067 | **Floebeak** | from Chillfin at lv 22 | uncommon | evolution | Breaks ice floes with its beak to open paths for boats. |
| 068 | **Flurrina** | base | uncommon | Pale Ridge (snow) | A dancing snowflake fairy. |
| 069 | **Crystoad** | base | common | Glacier Hollows | A toad with frost crystals on its back. |
| 070 | **Rimewisp** | base | rare | Pale Ridge (night) | A ghostly light seen on the coldest nights. |

#### Volt

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 071 | **Zaplet** | base | common | Copperline Causeway | A static-charged squirrel that zips along wires. |
| 072 | **Voltail** | from Zaplet at lv 18 | uncommon | evolution | Its tail stores enough charge to light a house. |
| 073 | **Thundrake** | from Voltail at lv 36 | rare | evolution | A sky-drake whose roar is thunder. |
| 074 | **Buzzbit** | base | common | Brinecoast Road; Copperline Causeway | A buzzing beetle that sparks when it lands. |
| 075 | **Ampbee** | from Buzzbit at lv 18 | uncommon | evolution | Lives in hives of copper wire. |
| 076 | **Staticat** | base | uncommon | Ashfall Pass; Voltara City | Its fur stands on end and crackles when stroked. |
| 077 | **Coilworm** | base | common | Copperline Causeway | A coiled worm that hums like a transformer. |
| 078 | **Dynamoil** | from Coilworm at lv 26 | uncommon | evolution | Spins its body to generate power for whole streets. |
| 079 | **Lumibug** | base | common | Willowmere Trail (night); Copperline Causeway | A firefly whose light pulses in morse-like patterns. |
| 080 | **Flarefly** | from Lumibug at lv 15 | common | evolution | Swarms make the night sky flash like a festival. |

#### Metal

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 081 | **Boltpup** | base | common | Cogwheel Canyon | A puppy with rivet-like spots that loves fetching bolts. |
| 082 | **Rivethound** | from Boltpup at lv 24 | uncommon | evolution | Armoured guard dog of the forges. |
| 083 | **Tinkit** | base | common | Cogwheel Canyon | A curious tin-shelled kit that takes things apart. |
| 084 | **Gearsprout** | from Tinkit at lv 20 | uncommon | evolution | Gears grow from its back like leaves. |
| 085 | **Mechanis** | from Gearsprout at lv 40 | rare | evolution | A clockwork giant that repairs what it touches. |
| 086 | **Ironshell** | base | uncommon | Cogwheel Canyon | A beetle with a shell harder than steel. |
| 087 | **Bellwick** | base | common | Cogwheel Canyon | A bell-shaped kin whose chime calms frightened kin. |
| 088 | **Carillon** | from Bellwick at lv 28 | uncommon | evolution | Rings a chord that can shatter stone. |
| 089 | **Scrapling** | base | common | Copperline Causeway; Cogwheel Canyon | A scavenger that builds nests from scrap. |
| 090 | **Scrapjaw** | from Scrapling at lv 22 | uncommon | evolution | Bites through iron bars with a grin. |

#### Spirit

| # | Kin | Line | Rarity | Where found | Notes |
|---|---|---|---|---|---|
| 091 | **Halolet** | base | rare | Skyrail Steps (dawn) | A tiny winged light with a ring above its head. |
| 092 | **Auralyn** | from Halolet at lv 20 | rare | evolution | Its glow heals wounded kin nearby. |
| 093 | **Seraphion** | from Auralyn at lv 42 | rare | evolution | A radiant guardian with six wings of light. |
| 094 | **Wishwisp** | base | rare | Gull Isle (dawn) | Grants no wishes but listens to all of them. |
| 095 | **Dreamoth** | base | uncommon | Mistveil Moor | Feeds on happy dreams and leaves sweeter ones behind. |
| 096 | **Somnimoth** | from Dreamoth at lv 24 | uncommon | evolution | Its wings show scenes from the dreamer's memories. |
| 097 | **Runecub** | base | uncommon | Accord vaults | A bear cub covered in glowing runes from the old Accord. |
| 098 | **Glyphion** | from Runecub at lv 30 | rare | evolution | Remembers every promise ever made near it. |
| 099 | **Lumora** | base | legendary | Heartspring (post-game) | The guardian of warmth. Its light is the voice of every bond. |
| 100 | **Aeonhart** | base | mythical | Accord Vault of Origins (post-game) | The first kin to bond with a person. Appears only to those who complete the Kin Atlas. |

---

## 8. Battle system

### 8.1 Battle types
| Type | Who | Bonding | Flee | Notes |
|---|---|---|---|---|
| Wild | one wild kin | yes | yes | most common |
| Keeper | 1–6 kin | no | no | prize coins, may rematch weekly (in-game) |
| Warden | 3–6 kin | no | no | Sigil reward, special arena music |
| Story boss | 3–6 kin | no | no | Order captains, Juno, Ashlow |
| Double (story, 2 times) | 2v2 | no | no | the Foundry and the Moor Ruins only |
| Legendary | one kin | post-game only | no | Nyxhal, Lumora, Aeonhart |

### 8.2 Stats
Six stats: **HP**, **ATK** (Strike power), **DEF** (Strike defence), **FOC** (Focus power), **RES** (Focus defence), **SPD**.

- HP at level L = floor(base × 2 × L / 100) + L + 10
- Other stats at L = floor(base × 2 × L / 100) + 5, then × nature modifier.
- **Temperament** (nature): each kin rolls one of 16 temperaments when met, raising one stat by 10% and lowering another by 10% (4 are neutral). Shown in the summary screen.
- **Training points**: every kin defeated grants 1–3 training points in one stat to every kin that fought; 2 points = +1 stat at level 100, capped at 128 per stat and 256 total. (Hidden-value grinding is optional and never needed for the story.)

### 8.3 Turn order
1. Switching, using items, bonding and fleeing happen first, in that order.
2. Then moves, by **priority** (−2 to +2), then by SPD; ties are random.
3. Daze halves SPD for ordering.

### 8.4 Damage
```
base   = floor(floor((2 × L / 5 + 2) × power × A / D) / 50) + 2
damage = max(1, floor(base × kinship × element × weather × crit × roll × other))
```
- A/D: ATK/DEF for Strike moves, FOC/RES for Focus moves.
- kinship 1.25; element per §6.1; weather 1.2 or 0.8; crit 1.5 (chance 1/16, 1/8 for high-crit moves); roll 0.85–1.0.
- `other`: guard moves, abilities, held charms.

### 8.5 Accuracy and evasion
Hit if `rng < accuracy × acc_stage / eva_stage`. Stage multipliers run from −6 to +6 as in the table below, for ATK, DEF, FOC, RES, SPD, accuracy and evasion.

| Stage | −6 | −4 | −2 | −1 | 0 | +1 | +2 | +4 | +6 |
|---|---|---|---|---|---|---|---|---|---|
| Multiplier | 0.25 | 0.33 | 0.5 | 0.67 | 1 | 1.5 | 2 | 3 | 4 |

### 8.6 Switching and fainting
- Switching uses your turn; the new kin can be hit.
- When a kin faints ("is worn out" in game text: kin never die), the player picks the next one. Keeper AI picks the best counter at Warden level and above.
- If all kin are worn out: return to the last Hearth Shrine fully healed, lose 10% of coins (min 0). Story progress is kept.

### 8.7 Enemy AI tiers
| Tier | Used by | Behaviour |
|---|---|---|
| 0 Wild | wild kin | random move, weighted to damaging moves |
| 1 Keeper | route Keepers | best expected damage 70% of the time, else random |
| 2 Captain | captains, Juno | expected damage plus status when useful; switches out of a 2x weakness 30% of the time |
| 3 Warden | Wardens | scores every move and switch one turn ahead; uses one healing item per battle |
| 4 Champion | Ashlow, the Circle | same as 3, plus predicts the player's best switch and holds items |

Expected damage score = power × accuracy × element × kinship × (1.5 if it would knock out).

### 8.8 Battle flow and UI
- Command menu: **Fight**, **Bag**, **Kin**, **Run**. Fight opens 4 moves with element chip, power and an effectiveness hint ("Strong!", "Weak") once the player has seen that matchup before.
- Text speed: slow / normal / fast / instant.
- Battle animations: each move plays a short effect (particles plus sprite shake or slide). Option to turn animations off.
- Auto-battle for wild battles is a post-game unlock.

---

## 9. Moves, status and abilities

### 9.1 Moves
- About **160 moves**: 12 to 16 per element plus 20 neutral moves.
- Each move: name, element, category (Strike, Focus or Status), power (0–150), accuracy (0.5–1.0, or "always hits"), uses per rest (5–35, refilled at a Hearth Shrine), priority, effect and effect chance.
- Kin learn moves by **level**, by **Move Scroll** (found or bought, reusable), and from **Move Tutors** in towns.
- A kin knows at most 4 moves. When it learns a fifth, the player chooses which to forget (or skips). Forgotten moves can be relearned at the Hearth Shrine for free.

Starter move examples per element (weak, mid, strong, status):

| Element | Weak (40) | Mid (65) | Strong (90) | Status |
|---|---|---|---|---|
| Ember | Spark Flick | Flare Lash | Inferno Crash | Smolder (Scorch) |
| Tide | Splash Jab | Ripple Bolt | Tidal Ram | Lull Wave (Drowse) |
| Grove | Leaf Nick | Vine Snap | Thorn Barrage | Spore Puff (Blight) |
| Gale | Gust Peck | Air Slice | Cyclone Dive | Whirl (Daze) |
| Stone | Pebble Toss | Rock Knock | Quake Slam | Grit Cloud (accuracy −1) |
| Shade | Shadow Nip | Dusk Claw | Night Rend | Hex Whisper (Drowse) |
| Frost | Frost Bite | Ice Shard | Glacier Fall | Chill Mist (Chill) |
| Volt | Zap Tap | Volt Snap | Storm Lance | Static Field (Jolt) |
| Metal | Iron Tap | Gear Grind | Anvil Drop | Polish (DEF +2) |
| Spirit | Glow Touch | Halo Beam | Radiant Surge | Soothe (heal 40%) |

### 9.2 Status effects
One major status at a time; minor states stack.

| Status | Kind | Effect | Ends |
|---|---|---|---|
| Scorch | major | loses 1/12 max HP each turn; ATK ×0.75 | Cleanse, shrine |
| Blight | major | loses 1/8 max HP each turn | Cleanse, shrine |
| Drowse | major | cannot act | after 1–3 turns |
| Chill | major | 20% chance to be frozen each turn (cannot act); Ember moves thaw it | 2–5 turns |
| Jolt | major | SPD ×0.5; 25% chance to lose the turn | Cleanse, shrine |
| Daze | minor | 25% to lose the turn; half SPD for turn order | after 3 turns |
| Guarded | minor | next hit does half damage | after 1 hit |
| Rooted | minor | cannot switch | when user leaves |

Drowse, Chill and Daze clear at the end of battle; the others persist outside battle.

### 9.3 Traits (abilities)
Every kin has one of two possible **Traits**, rolled when met. Examples:
- **Warm Heart** (Ember): heals 1/16 HP each turn in sun.
- **Riptide** (Tide): +1 SPD in rain.
- **Deep Roots** (Grove): cannot be forced to switch; heals 1/16 per turn.
- **Tailwind** (Gale): moves first on the first turn.
- **Bedrock** (Stone): survives a knockout hit at full HP with 1 HP, once per battle.
- **Night Owl** (Shade): +20% accuracy at night.
- **Thick Fur** (Frost): takes half damage from Ember and Frost.
- **Conductor** (Volt): Volt moves aimed at it raise its FOC instead of doing damage.
- **Plated** (Metal): crits deal normal damage.
- **Kindred** (Spirit): heals partner kin 10% when switching out.
About 40 traits total, each kin drawing from its element's pool or one neutral pool.

---

## 10. Bonding, party and the Kin Box

### 10.1 Bonding (catching)
A Bond Charm is offered to a wild kin. It joins if a single roll succeeds:
```
chance = clamp( ((3 × maxHP − 2 × HP) / (3 × maxHP)) × bond_rate × charm × status × friendship_bonus, 0, 1 )
```
- bond_rate per species (0.03 legendary to 0.6 common).
- charm: Bond Charm 1.0, Great Charm 1.5, Master Charm 2.5, Dusk Charm 2.0 at night, Tide Charm 2.0 on Tide/Frost kin, Swift Charm 3.0 on turn 1 only, Heart Charm 100% (one in the game).
- status: Drowse or Chill 2.0, other major status 1.5.
- friendship_bonus: 1.1 if the kin has been seen 10+ times.
- The charm shakes up to three times (pure animation, outcome decided by the single roll) so players can read close calls.
- On success: optional nickname (max 12 characters), Atlas entry marked "Bonded".
- Keeper-owned kin cannot be bonded.

### 10.2 Party
- Up to 6 kin. The first healthy one leads in battle.
- **Follower**: the party leader walks behind the player in the overworld (can be turned off). Talking to it shows its mood.
- Friendship (0–255): rises with walking, battling, healing; at 200+ the kin can shake off a status or hang on at 1 HP (10% chance each). Some evolutions need high friendship.

### 10.3 The Kin Box
- Opened at any Hearth Shrine. 20 boxes × 30 slots = 600 kin.
- Sort by Atlas number, element, level, name, date met. Search by name. Mark favourites.
- **Release** (with confirmation) sends a kin back to the wild in its home habitat: this matters to the story's theme and is shown kindly, not as deletion.

### 10.4 The Kin Atlas
- 100 entries. States: unseen, seen, bonded.
- Each entry: art (front and back), element, height and weight, habitat map, description, cry (sound), moves learned.
- Rewards from Elder Maren at 10, 25, 50, 75, 100 bonded (Great Charms, the Shiny Lens, Master Charm, the Heart Charm, the Vault of Origins key).

### 10.5 Rare colours
Each wild kin has a 1 in 1024 chance of an alternate colour palette ("Gleaming"), shown with a sparkle on entry. Purely cosmetic.

---

## 11. Progression

### 11.1 Experience
- XP gained = floor(xp_yield × enemy_level / 6) × (1.5 for Keeper battles) × (1.2 if the kin is holding a Learning Charm).
- **Shared XP**: every kin in the party gets 50% XP, the kin that fought gets 100%. Can be turned off.
- XP to go from L to L+1 depends on growth rate: Fast `0.8 × L³`, Medium `L³`, Slow `1.25 × L³` (cumulative totals).
- Max level 100.

### 11.2 Sigils
Eight Sigils, one per Warden. Each unlocks: a Trail Skill, a higher level cap, new shop stock, and the next part of the story.

### 11.3 Evolution
- By level (most), by level + friendship (Halolet → Auralyn), by item (Runecub + Old Accord Shard → Glyphion), by place (Snowlet evolves only above the snowline at Pale Ridge, any level 18+).
- The player can stop an evolution by pressing B during the animation; it will try again next level.

### 11.4 Level cap (soft)
Kin above the current cap still obey and fight but gain no XP. Caps: 14, 20, 26, 32, 37, 42, 47, 52, 58, 70, then 100 after the story. This stops grinding from trivialising Wardens while keeping exploration fair.

### 11.5 Trail Skills
| Sigil | Skill | Use |
|---|---|---|
| 1 Verdant | Vineclear | cut thorn hedges |
| 2 Tidal | Tidewalk | cross water riding a Tide or Frost kin (any kin in the party with that element) |
| 3 Ember | Rockshift | push boulders |
| 4 Gale | Glide | fast travel to visited Hearth Shrines |
| 5 Volt | Lumen | light dark caves |
| 6 Frost | Frostbridge | freeze still water into a path |
| 7 Iron | Ironkey | open Accord vaults |
| 8 Shade | Nightsight | see hidden shadow paths at night |

Trail Skills do not use a move slot; any kin of the right element in the party can do them (or the Sigil itself, for Glide and Ironkey).

---

## 12. Items, shops and economy

### 12.1 Bag pockets
**Charms** (bonding), **Care** (healing), **Battle** (one-battle boosts), **Scrolls** (moves), **Key items**, **Treasures** (sell-only).

### 12.2 Item list (first pass)
| Item | Price | Effect | Available from |
|---|---|---|---|
| Bond Charm | 200 | bonding 1.0x | start |
| Great Charm | 600 | 1.5x | Sigil 2 |
| Master Charm | 1500 | 2.5x | Sigil 7 |
| Dusk Charm | 800 | 2.0x at night or in caves | Hollowmoor |
| Tide Charm | 800 | 2.0x on Tide or Frost | Saltreach |
| Swift Charm | 1000 | 3.0x on turn 1 | Voltara |
| Heart Charm | — | always succeeds | Atlas 75 reward |
| Salve | 150 | +30 HP | start |
| Rich Salve | 500 | +90 HP | Sigil 3 |
| Full Salve | 1200 | full HP | Sigil 6 |
| Cleanse | 100 | cures all major status | start |
| Rouse Bell | 300 | cures Drowse | Mossgate |
| Revive Leaf | 1500 | revive at half HP | Sigil 3 |
| Ether Drop | 600 | restores 10 uses to one move | Sigil 4 |
| Focus Tonic | 700 | FOC +2 for one battle | Voltara |
| Learning Charm (held) | 3000 | +20% XP | Voltara department store |
| Repel Incense | 400 | no wild kin weaker than the leader for 200 steps | Sigil 2 |
| Escape Rope | 500 | leave a stage instantly | Sigil 1 |
| Move Scrolls | 1000–5000 | teach a move, reusable | towns, vaults |

### 12.3 Coins
- Keepers pay 40 × their top kin's level; Wardens pay 100 × level.
- Selling: half price. Treasures (Starshard, Old Coin, Pearl) only for selling.
- Target: the player can afford what they need without grinding if they fight most Keepers.

---

## 13. Side quests and activities

At least 30 side quests, 2–4 per region, each 5–20 minutes. Examples:

| # | Quest | Region | Summary | Reward |
|---|---|---|---|---|
| 1 | Lost Pup | Brookhollow | find a neighbour's Emberpup in Fernway | Emberpup can join you |
| 2 | Seeds for the Hush | Mossgate | deliver 5 Glowseeds to hushed kin | Learning Charm |
| 3 | The Mapmaker | all | visit every map of a region | region map scroll + coins |
| 4 | Harbour Choir | Saltreach | find 4 singing Mirefrog | Rainvoke evolution stone |
| 5 | Ghost of the Lighthouse | Saltreach (night) | follow the lights to a hidden floor | Wishwisp hint, Pearl |
| 6 | Cart Race | Cinderpeak | beat a time trial in the mines | Swift Charms |
| 7 | Brann's Masterwork | Cinderpeak | bring rare ore from 3 regions | Master Charm |
| 8 | Kite Festival | Galewatch | win a kite-flying mini-game | Stormkite encounter |
| 9 | Ilka's Letters | Galewatch→Hollowmoor | deliver old letters to Ashlow's family | story scene, Spirit scroll |
| 10 | Tram Trouble | Voltara | fix 5 power nodes | Arcade tokens |
| 11 | Arcade Champion | Voltara | win 3 arcade games | Gleaming charm |
| 12 | Warm Voices | Rimefall | wake 6 hushed kin by bringing a kin of a matching element | Frost scroll |
| 13 | Ice Sculptor | Rimefall | push ice blocks to make a shape | Chillfin encounter |
| 14 | Forge Apprentice | Ironhold | sort gears in a puzzle | Ironshell |
| 15 | Moor Stories | Hollowmoor | listen to 8 stories at the stone circles | lore + Dreamoth |
| 16 | Juno's Journal | after Act III | find Juno's lost pages | rematch, rare kin trade |
| 17 | Kin Atlas milestones | all | bond 10/25/50/75/100 | see §10.4 |
| 18 | Accord vaults (×8) | all regions | puzzle rooms opened by Ironkey | Runecub, scrolls, treasure |

### Activities
- **Fishing** with an Old, Good and Fine Rod (Tide and Frost kin from water tiles).
- **Arcade** in Voltara: three mini-games (Kin Match, Spark Sprint, Stack the Stones). Prizes are bought with tokens earned only by playing (no real-money anything).
- **Kin Contests** in Voltara: show off a kin in Charm, Grace, Might, Wit; rewards cosmetics.
- **Daily visitors**: one NPC per day (real-time clock) offers a small trade or quest.

---

## 14. Post-game

After the credits the player returns to Brookhollow, the save is marked "Champion", and new content opens:
1. **The Circle at Summit Sanctum**: four elite Keepers fought in a row with no healing between (items allowed): Rusk reformed (Stone, lv 62–64), Wren reformed (Spirit, 63–65), Juno (mixed, 64–66), Champion Maren (mixed, 66–70). Repeatable weekly at higher levels (up to 90).
2. **Legendary hunts**: Nyxhal waits at the rebuilt Citadel (lv 70), Lumora at the Heartspring (lv 70). Both can be bonded (bond rate 0.03).
3. **Vault of Origins**: opened by the Atlas 100 reward; Aeonhart (lv 80).
4. **Echo Arena** (battle tower): streaks of 7 battles at fixed level 50 for points spent on rare items.
5. **Wild level boost**: all wild kin +15 levels in post-game; new night and weather spawns.
6. **Gleaming Lens**: triples rare-colour chance.

---

## 15. Saving and loading

### 15.1 Player-facing rules
- **3 save slots** plus **1 autosave slot**.
- **Save anywhere** from the pause menu, except during battles, cutscenes and the moment a map is changing.
- **Autosave** at: every Hearth Shrine heal, entering a new map, after every Warden or boss battle, and when the app is closed or sent to the background on Android.
- The title screen shows each slot: player name, playtime, Sigils, Atlas count, location, last saved time, and the party icons.
- **Continue** loads the most recent of the slots and the autosave.
- Saving takes under 100 ms and shows a small spinning charm icon; no "do not turn off" prompt needed because writes are atomic (below).
- Deleting a slot requires a two-step confirmation.

### 15.2 What is saved
| Section | Contents |
|---|---|
| meta | save version, game version, slot, created/updated time, playtime seconds, checksum |
| player | name, look, pronouns, coins, map id, tile x/y, facing, last shrine, options snapshot |
| party | up to 6 kin (full records) |
| box | all boxed kin, box names and wallpapers |
| kin record | species id, nickname, level, xp, current HP, status, moves with remaining uses, temperament, trait, training points, friendship, gleaming flag, met location and level, original Keeper id |
| bag | item id → count, per pocket; registered quick-use item |
| atlas | per species: seen, bonded, first-seen time |
| story | flags (string → bool or int), current quest stage, beaten Keepers, opened chests, removed obstacles, Sigils, Trail Skills |
| world | in-game time, weather seeds, daily visitor date, respawn timers |
| stats | battles won, kin bonded, steps, longest streak (for fun) |

### 15.3 Technical design
- Format: JSON (human-readable, easy to debug), stored in `user://saves/slot_N.json` (Godot maps `user://` to the app data folder on each platform: `~/.local/share/godot/app_userdata/Wildkin` on Linux, `%APPDATA%` on Windows, app-private storage on Android).
- **Atomic writes**: write to `slot_N.json.tmp`, flush, then rename over the old file; keep the previous file as `slot_N.json.bak`. On load, if the main file fails its checksum, fall back to `.bak` and tell the player.
- **Checksum**: SHA-256 of the JSON body stored in `meta.checksum`, to detect corruption (not to stop editing).
- **Versioning**: `meta.save_version` integer. A list of migration functions upgrades old saves one version at a time on load, so updates never break old saves. Every migration has a unit test with a fixture save.
- **Android lifecycle**: on `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_WM_CLOSE_REQUEST`, write the autosave.
- **Options** (volume, text speed, controls, accessibility) are stored separately in `user://settings.cfg` so they are shared by all slots.
- Export/import of a save file on desktop (copy to/from a chosen folder) for backups. Cloud sync is out of scope for the first release.

---

## 16. Controls, UI and accessibility

### 16.1 Controls
| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | arrows / WASD | d-pad / left stick | on-screen d-pad (or tap-to-walk option) |
| Confirm / talk | Z, Enter, Space | A | A button, or tap the target |
| Back / run (hold) | X, Esc | B | B button; double-tap d-pad to run |
| Menu | M, Tab | Start | menu button (top right) |
| Quick item | Q | Y | long-press A |
- All keys remappable on desktop.
- Touch controls appear automatically on touch devices, with size and opacity options.

### 16.2 Menus
Pause menu: **Kin**, **Atlas**, **Bag**, **Journal**, **Map**, **Keeper Card**, **Save**, **Options**.

### 16.3 Accessibility
- Text size: normal, large, extra large.
- Colour-blind-friendly element icons (each element has a unique symbol, not just a colour).
- Screen shake and flashing effects can be turned off.
- Battle speed and text speed options; hold-to-skip text.
- Full subtitles for every sound cue that carries meaning (e.g. "a rustle in the grass").
- One-handed play mode on phones (all buttons on one side).

---

## 17. Audio direction
- Music: warm, melodic, acoustic-plus-synth. Each region has a day theme, night variation and battle theme; Wardens and the Order have their own themes. About 40 tracks.
- Sources: original compositions made for this game (by a composer, or produced in-house with free tools), or CC0 music. Every track is logged in `docs/ASSET_LOG.md` with its licence.
- Each kin has a short cry, generated by pitch-shifting and layering a small library of original synth sounds, so 100 cries stay distinct.
- SFX: menus, footsteps per surface, move effects by element.

---

## 18. Art direction and asset pipeline

The look is set by the approved mockups. Two candidate pipelines are under review with the user (§20 decision D1):

- **A. Painted look:** backgrounds and area maps painted by an image model following a written style guide; kin drawn as front and back images by the same model with a reference sheet for consistency; walking characters rendered from Blender models in a matching soft style.
- **B. Pixel look:** everything rendered from Blender models through the `art/blender/kinkit.py` pipeline (cel shading, 1px outline, crisp pixels), tiles drawn procedurally in `art/blender/scenes.py`.

Common rules for both:
- Battle sprites: front view for opponents, back view for the player's side, plus a 2-frame idle (bob) and a hit flash.
- Overworld characters: 4 directions × 3 walk frames.
- Party icons: 2-frame wiggle.
- Each kin's silhouette must be readable at 44 px.
- Everything original; every asset is logged in `docs/ASSET_LOG.md` with how it was made.

---

## 19. Technical design (Godot)

### 19.1 Project layout
```
game/
  project.godot
  data/            species.json, moves.json, items.json, types.json, maps/*.json, quests.json
  scripts/core/    pure logic, no scenes: type_chart.gd, stats.gd, battle_math.gd,
                   battle_engine.gd, ai.gd, bonding.gd, party.gd, box.gd, bag.gd,
                   save_system.gd, migrations.gd, rng.gd
  scripts/world/   player.gd, npc.gd, map_loader.gd, encounters.gd, triggers.gd, cutscene.gd
  scripts/ui/      dialog_box.gd, battle_ui.gd, menus/*.gd, touch_controls.gd
  scenes/          title, overworld, battle, menus, maps/*.tscn
  assets/          sprites, tiles, audio, fonts
  tests/           GUT unit tests for every core script, save fixtures
```

### 19.2 Key decisions
- **Data-driven**: kin, moves, items, encounters and Keepers live in JSON; adding a kin needs no code.
- **Pure battle engine**: `battle_engine.gd` runs with a seeded RNG and no scenes, so tests can replay whole battles.
- **Autoloads**: `GameState` (current save in memory), `Data` (loaded JSON), `Audio`, `SceneRouter`.
- **Maps** built in the Godot editor from tilesets (or a painted background + collision layer for pipeline A).
- **Performance**: 60 fps on desktop; 30+ fps on a mid-range Android phone (target device: the user's phone). Texture atlases, no per-frame allocations in battle.

### 19.3 Testing
- GUT unit tests for formulas, element chart, bonding chance, XP curves, evolution, AI choices, save/load round trips and every migration.
- Scripted playthrough test: a headless bot walks the Prologue and wins the first battle.
- Every merge runs the full test suite.

---

## 20. Production plan and milestones

| Milestone | Content | Exit check |
|---|---|---|
| M0 Foundations | Godot project, data loaders, battle engine, save system, tests | all core tests green |
| M1 Vertical slice | Prologue + Region 1 (Brookhollow, Fernway, Willowmere, Mossgate, Thornwood Maze, Warden Oren); first 25 kin with art | playable start to Sigil 1 on desktop and phone |
| M2 Act I | Regions 2–3, kin 26–50 | Sigil 3, Act I ending |
| M3 Act II | Regions 4–6, kin 51–75 | Sigil 6 |
| M4 Act III + Finale | Regions 7–8, Citadel, kin 76–100 | credits roll |
| M5 Post-game + polish | Circle, legendaries, Echo Arena, balance, audio | full acceptance pass |

Open decisions for the user:
- **D1 Art pipeline**: painted (needs an image model account) or pixel (Blender only).
- **D2 Dual elements**: add later or never.

---

## 21. Acceptance criteria (full game)
1. A new save can play from the Prologue to the credits with no crashes or soft-locks, on Linux desktop and on the user's Android phone.
2. All 100 kin exist with stats, learnsets, art (front, back, icon) and Atlas entries, and every one can be obtained in one save file.
3. All 8 Wardens, 3 captains, Juno battles, Ashlow and Nyxhal are fightable and beatable at the intended level caps without grinding.
4. Element chart, damage, bonding, XP and evolution match this document and pass automated tests.
5. Saving works as in §15: 3 slots + autosave, save anywhere outside battle, atomic writes, backup recovery, version migration, autosave on Android pause.
6. Desktop holds 60 fps; the Android build holds 30+ fps on the user's phone.
7. Every asset is original or CC0 and listed in the asset log.

---

## 22. Expansion: cast, factions, champions and mysteries

This chapter grows the game while keeping the genre's structure: eight regional masters, a final council, rival organisations, legends, and side mysteries. Every name, character and story beat here is original to Wildkin.

### 22.1 The Wardens (the eight regional masters)
Each Warden runs a **Warden Hall**: a themed puzzle gauntlet with 3–4 apprentice Keepers before the Warden. The Warden's team scales to the player's Sigil count on a rematch. Winning earns the **Sigil**, a **Trail Skill** and a **Warden Scroll** (a signature move).

| # | Warden | Town | Element | Hall puzzle | Signature kin | Scroll |
|---|---|---|---|---|---|---|
| 1 | Oren Thale | Mossgate | Grove | living hedges that grow as you walk | Mossmantle | Bloom Burst |
| 2 | Marisol Vey | Saltreach | Tide | tide pools that fill and drain | Bastioncrab | Undertow |
| 3 | Brann Kettering | Cinderpeak | Ember | forge bellows that move platforms | Magmoth | Forge Breath |
| 4 | Ilka Moraine | Galewatch | Gale | wind vanes and gliding gaps | Zephyrion | Tempest Howl |
| 5 | Dex Halloran | Voltara | Volt | circuit panels and power routing | Thundrake | Dynamo Burst |
| 6 | Sigrun Aalto | Rimefall | Frost | ice-slide floor | Glaciarch | Whiteout Gale |
| 7 | Kael Brightforge | Ironhold | Metal | conveyor and crusher timing | Mechanis | Resonance Ring |
| 8 | Nyra Duskwell | Hollowmoor | Shade | light-and-shadow bridges | Nocturrine | Moonless Wave |

### 22.2 The Lantern Council (final council)
At **Summit Sanctum**, after all 8 Sigils and the Stillheart finale, four councillors and a Lantern Keeper are fought back to back (items allowed, no shrine between).

| Seat | Councillor | Theme | Team idea | Personality |
|---|---|---|---|---|
| Ember Seat | **Corwin Ashgrave** | Ember + Stone | Solarvane-line, Cragmaw, Kilnhound, Prismadon | old volcanologist, booming laugh |
| Tide Seat | **Isolde Wren-Marr** | Tide + Frost | Maelstrusk, Hailbear, Floebeak, Rainvoke | ship's navigator, calm and exact |
| Night Seat | **Pell Sorrowind** | Shade + Gale | Umbraleth, Tempestral, Duskfang, Hexcat | poet, speaks in riddles |
| Dawn Seat | **Rhea Goldmantle** | Spirit + Metal | Seraphion, Carillon, Glyphion, Mechanis | former Order doctor, redemption arc |
| Lantern Keeper (champion) | **Elder Maren** | mixed | her lifelong partners, ace Auralyn | the mentor's final test |

Post-game the Council can be re-challenged weekly at levels 75–90, and Juno can take a seat for one rematch.

### 22.3 Rival organisations
Four groups, each with its own grunts, admins, boss, outfits, hideout stage and arc. They overlap with the main Quiet Order story so the world feels busy.

| Organisation | Goal (what they believe) | Look | Boss | Admins | Hideout stage | Arc |
|---|---|---|---|---|---|---|
| **The Quiet Order** (main) | silence kin so they can "rest" from people | grey robes, lavender sashes | Ashlow Venn | Captains Rusk, Wren, Holt | Stillheart Citadel | main story (§2) |
| **Gilded Hand Syndicate** | buy, breed and sell rare kin to collectors | gold cuffs, burgundy coats | **Madame Orla Fenwick** | Silas Crane, Bettina Rooke | Voltara auction house basement | Acts I–II side story; ends at the Night Auction |
| **The Feral Vanguard** | free all kin from Keepers by force | patchwork leathers, bone charms | **Thorne "Wildheart" Kessler** | Mira Fang, Dobbs | Thornwood deep camp | Act II; ends in an uneasy truce, Thorne becomes an ally |
| **The Clockwork Assembly** | replace living kin with machine copies | brass masks, white coats | **Dr. Ansel Voss** | Unit Seven (android admin), Prof. Lyle | Ironhold lower foundry | Act III + post-game; ends with Mechanis choosing its own path |

Grunts use set teams by region level. Each boss battle has a unique stage gimmick (auction bidding timer, wild terrain, machine shields).

### 22.4 Full supporting cast (new characters)
| Character | Where | Role |
|---|---|---|
| **Tobias Reed** | Brookhollow | the player's younger neighbour; gives the first fishing rod |
| **Professor Ilse Varga** | Voltara lab | Kin Atlas researcher; hands out Atlas rewards with Maren |
| **Kit Marlowe** | everywhere | travelling trader who sells rare charms; recurring comic relief |
| **Granny Pell** | Hearth Shrines | Shrine keeper network; relearns moves |
| **Detective Rowan Ashby** | Saltreach | Juno's aunt; runs the mystery questlines (§22.6) |
| **Lio & Lumi** | Galewatch | twin couriers; tag-team double battles |
| **Captain Sabeth** | ferry | sails between islands; unlocks Gull Isle |
| **Old Hollis** | Hollowmoor | storyteller who knows the legends (§22.5) |
| **Ferris** | Thornwood | Order scout who later deserts and helps |
| **Wardens' apprentices** | each Hall | 3–4 named Keepers per Hall (24–32 total) |
| **Route Keepers** | routes | about 120 named Keepers with simple classes: Hiker, Angler, Courier, Scholar, Miner, Twins, Skater, Bard |

### 22.5 Legends and rare kin
Normal kin are found on routes (common, uncommon, rare by encounter weight and time). Legendary kin are story-locked and each has its own quest:

| Kin | Tier | Where / how |
|---|---|---|
| **Nyxhal** (Shade) | legendary | story boss; bondable post-game at the rebuilt Citadel |
| **Lumora** (Spirit) | legendary | wakes at the Heartspring in the finale; bondable post-game |
| **Aeonhart** (Spirit) | mythical | complete the Atlas; Vault of Origins |
| **Three Wardstone Guardians** (new, #101–103, post-launch data) — **Terrevast** (Stone), **Tidewyrm** (Tide), **Skyrend** (Gale) | legendary trio | appear after the "Broken Wardstones" mystery; each roams one region and must be tracked |

The trio becomes dex entries 101–103 in a later data update (roster CSV + generator).

### 22.6 Mysteries (detective questlines)
Run by Detective Rowan Ashby. Each has clues to collect (talk, inspect, battle), a deduction screen where the player picks the culprit/answer from the clues, and a reward.

| # | Mystery | Region | Hook | Answer | Reward |
|---|---|---|---|---|---|
| 1 | The Vanishing Glimmerfin | Saltreach | fish kin disappear from the harbour | Gilded Hand nets under the pier | Tide Charms, intro to the Syndicate |
| 2 | Ghost Lights of the Lighthouse | Saltreach (night) | lights on an empty floor | a lonely Wishwisp guarding a keeper's letters | Wishwisp encounter |
| 3 | The Silent Mine | Cinderpeak | miners' kin stop singing | Clockwork Assembly sound dampers | Ironkey early clue |
| 4 | Stolen Sigil | Voltara | Dex's Sigil goes missing before your match | Kit Marlowe "borrowed" it to copy it | double battle + Swift Charm |
| 5 | The Frozen Choir | Rimefall | a whole village is hushed | the Order's first test site | Warm Voices quest, Frost scroll |
| 6 | Broken Wardstones | all regions | cracks appear in old stones | the Wardstone Guardians are waking | unlocks the legendary trio |
| 7 | Ashlow's Letters | Galewatch → Hollowmoor | old letters reveal Ashlow's past | grief over a lost partner kin | story scene, Spirit scroll |
| 8 | The Auction Ledger | Voltara | a coded ledger | lists every Syndicate buyer | ends the Syndicate arc at the Night Auction |

### 22.7 Battle facilities and activities (post-game additions)
- **Echo Arena** (battle tower, see §14), **Council rematches**, **Organisation boss rematches** at the Battle Hall in Voltara.
- **Kin Contests**, **Arcade**, **Fishing**, **Kite Festival**, **Daily visitors** (see §13).

### 22.8 Build order impact
- Next engineering milestones: Warden Hall framework (gauntlet + puzzle hooks), organisation grunt/boss data, mystery system (clue flags + deduction UI), Council run (no-heal chain battle), trio data (#101–103).
- New art needed: portraits for every named character above (~45), grunt outfits (4 organisations × 2), Council arena, auction house, hideouts. These will be added to `docs/ART_PROMPTS.md` as Batch 11+.
