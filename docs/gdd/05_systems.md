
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
