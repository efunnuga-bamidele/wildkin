> **Superseded:** the full design now lives in [GAME_DESIGN.md](GAME_DESIGN.md) (10 elements, 100 kin, full campaign, saving). This file is the original MVP spec, kept for reference.

# Wildkin — Game Design Spec (MVP)

Working title **Wildkin**. An original creature-collecting RPG. Every name, creature,
map, sprite, sound and rule below was made for this project (see `docs/ASSET_LOG.md`).

## 1. Pillars
- Explore a small hand-made region, meet wild **kin** in tall grass and caves.
- Befriend them with a **Bond Charm**, train a party of up to 6.
- Win 1v1 turn-based battles against wild kin, **Keepers** (rival tamers) and the **Warden**.

## 2. Platforms & controls
- Desktop (Linux x86_64; Windows export possible) and Android APK (arm64).
- Keyboard: arrows/WASD move, Z/Enter/Space confirm, X/Esc/Backspace back, M/Tab menu.
- Gamepad: d-pad/left stick, A confirm, B back, Start menu.
- Touch: on-screen d-pad bottom-left, A/B buttons bottom-right, menu button top-right.
  Touch controls show automatically on touchscreen devices.
- Internal resolution 480x270 (16:9), pixel-snapped, integer-scaled where possible.

## 3. Elements (6)
Ember, Tide, Grove, Gale, Stone, Shade.

Damage multiplier, attacker (row) vs defender (column). Blank = 1.0.

| atk \ def | Ember | Tide | Grove | Gale | Stone | Shade |
|-----------|-------|------|-------|------|-------|-------|
| Ember     | 0.5   | 0.5  | 2     | 2    | 0.5   |       |
| Tide      | 2     | 0.5  | 0.5   |      | 2     |       |
| Grove     | 0.5   | 2    | 0.5   | 0.5  | 2     |       |
| Gale      |       |      | 2     |      | 0.5   | 2     |
| Stone     | 2     |      | 0.5   | 2    |       | 0.5   |
| Shade     |       |      |       | 0.5  | 2     | 2     |

Moves of the attacker's own element get a 1.25x **kinship bonus**.

## 4. Stats & formulas
Each species has base HP, ATK, DEF, SPD (20–120), a bond rate (0.05–0.6),
a base XP yield and a learnset.

- **HP at level L** = floor(baseHP * 2 * L / 100) + L + 10
- **ATK/DEF/SPD at L** = floor(base * 2 * L / 100) + 5
- **Damage** = max(1, floor((floor((2L/5 + 2) * power * ATK / DEF / 50) + 2) * kinship * element * crit * roll))
  - crit: 1.5x with chance 1/16; roll: uniform 0.85..1.0.
  - Status moves (power 0) deal no damage.
- **Accuracy**: move hits if rng < accuracy (0..1).
- **Turn order**: switch / item / flee first; then moves by SPD (ties random).
  Dazed creatures act at half SPD for ordering.
- **Flee** (wild only): chance = clamp(0.5 + (playerSPD - wildSPD) / 100 + 0.1 * attempts, 0.1, 1.0).
- **Bond (catch) chance** = clamp(((3*maxHP - 2*HP) / (3*maxHP)) * bond_rate * charm * status, 0, 1)
  - charm: Bond Charm 1.0, Great Charm 1.6. status: sleep 2.0, other status 1.5, none 1.0.
  - Single roll. Keeper/Warden kin cannot be bonded.
- **XP gained** = floor(xp_yield * enemyLevel / 6), x1.5 against Keepers/Warden.
  Only the active creature gains XP.
- **XP needed to go from L to L+1** = 2*L*L + 10*L. Max level 50.
- **Evolution**: when a creature reaches its species' evolve level, it evolves after battle.
  HP keeps the same damage taken (current = new max - damage).
- **Learning**: on reaching a level in its learnset it learns the move; if it already
  knows 4, the oldest move is replaced (MVP simplification, shown in a message).

### Status effects (one at a time)
| Status | Effect | Ends |
|--------|--------|------|
| Scorch | loses 1/12 max HP at end of turn | healed / battle end + Hearth |
| Blight | loses 1/8 max HP at end of turn | healed |
| Drowse | cannot act | after 1–3 turns |
| Daze   | 25% chance to lose its turn, half SPD for ordering | after 3 turns |

Status persists outside battle except Drowse and Daze, which clear when battle ends.
Hearth Shrine heals everything.

### Enemy AI
Wild: random known move. Keepers/Warden: pick the move with the highest expected damage
(power * accuracy * element * kinship); 20% of the time pick a random move;
use a status move if the target has no status and rng < 0.3.

## 5. Kin (15)
| # | Name | Element | HP/ATK/DEF/SPD | Bond | Evolves |
|---|------|---------|----------------|------|---------|
| 1 | Cindrel | Ember | 44/52/40/60 | 0.45 | → Pyrovane at 16 |
| 2 | Pyrovane | Ember | 70/84/62/88 | 0.1 | — |
| 3 | Drizzlet | Tide | 50/46/52/48 | 0.45 | → Torrentusk at 16 |
| 4 | Torrentusk | Tide | 82/76/84/62 | 0.1 | — |
| 5 | Sproutle | Grove | 52/48/50/46 | 0.45 | → Bramblehorn at 16 |
| 6 | Bramblehorn | Grove | 84/80/78/60 | 0.1 | — |
| 7 | Pebbun | Stone | 46/50/64/30 | 0.5 | → Bouldrake at 14 |
| 8 | Bouldrake | Stone | 76/88/96/40 | 0.15 | — |
| 9 | Murkling | Shade | 40/48/38/64 | 0.5 | → Umbraleth at 15 |
| 10 | Umbraleth | Shade | 66/86/58/96 | 0.15 | — |
| 11 | Mossback | Grove | 70/40/72/24 | 0.55 | — |
| 12 | Glimmerfin | Tide | 42/44/40/70 | 0.6 | — |
| 13 | Cinderwasp | Ember | 38/58/34/78 | 0.4 | — |
| 14 | Ventail | Gale | 44/50/40/82 | 0.5 | — |
| 15 | Skyfang | Gale | 60/78/52/90 | 0.2 | — |

Starters: Cindrel, Drizzlet, Sproutle (level 5).
Full learnsets, XP yields and move data live in `game/data/*.json` (the source of truth).

## 6. Moves (summary)
Each element has a weak (power 35–40), mid (55–65) and strong (80–90, lower accuracy)
attack plus one status move. Neutral moves: Tackle-style **Bump** (35), **Rally**
(raises nothing in MVP; heals 25% HP), **Glare** (Daze). Exact data in `moves.json`.

## 7. World
1. **Brookhollow** (town): player home, Elder Maren (gives starter), Hearth Shrine (heal +
   respawn point), Trade Post (shop).
2. **Fernway** (route 1): tall grass, 2 Keepers. Wild: Glimmerfin, Mossback, Pebbun, Ventail (lv 3–6).
3. **Duskmarsh** (route 2): tall grass + water edge, 2 Keepers. Wild: Murkling, Cinderwasp,
   Glimmerfin, Ventail (lv 7–11).
4. **Hollowdeep Cave**: every floor tile can trigger encounters, 1 Keeper. Wild: Pebbun,
   Murkling, Skyfang (lv 10–14).
5. **Warden's Spire**: Warden Sela — Bouldrake 15, Skyfang 15, Umbraleth 17.
   Beating her rolls the credits and sets the "warden_defeated" flag. The game can be continued.

Wild encounter chance: 10% per step on encounter tiles.
Losing all party HP: return to last Hearth Shrine, fully healed, lose 10% coins.
Keepers trigger when the player walks into their line of sight (4 tiles); beaten Keepers stay beaten.

## 8. Items & economy
| Item | Price | Effect |
|------|-------|--------|
| Bond Charm | 200 | try to bond with a wild kin |
| Great Charm | 600 | 1.6x bond chance |
| Salve | 150 | heal 30 HP |
| Rich Salve | 500 | heal 90 HP |
| Cleanse | 100 | cure status |

Start: 500 coins, 5 Bond Charms, 2 Salves. Keepers pay 40 * their top level.

## 9. Party & storage
- Party max 6; bonding when full sends the new kin to the **Kin Box** (unlimited).
- Kin Box accessed at Hearth Shrine; move kin between party and box (party must keep 1).
- Nicknames on bond (optional, max 10 chars).

## 10. Saving
Single save slot in `user://save.json`: player map + tile + facing, party, box,
bag, coins, flags (starter chosen, keepers beaten, warden defeated), last shrine, play time.
Save from the pause menu; auto-save on healing at a shrine.

## 11. Out of scope (MVP)
Online, trading, breeding, double battles, abilities/held items, long story, voice.
