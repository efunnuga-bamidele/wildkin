# Wildkin — handover notes

For whoever picks up the build next (another AI assistant or a person). Read this first, then `PROJECT_STATE.md` for the live status.

Wildkin is an **original** creature-collecting RPG: explore, bond with ("catch") wild kin, turn-based battles, team building. It targets the Linux desktop and Android. Everything must stay original: no names, creatures, art, music, maps or look from any existing franchise.

- Full design: `docs/GAME_DESIGN.md` (story, 8 regions, 100 kin, formulas, saving).
- Art prompts: `docs/ART_PROMPTS.md`.
- `docs/DESIGN.md` is the old MVP spec, kept for reference only.

## 1. Where things stand (10 Dec 2026)

**`docs/BUILD_PHASES.md` is the live progress log** and `docs/CAMPAIGN.md` the chapter plan; read both. `PROJECT_STATE.md` has the short status.

The whole campaign is built: chapters 1–9 from the prologue to the Lantern Council and credits (80 required and 411 optional battles, including Order Captains Rusk and Holt), 36 maps (including two optional villages: Canopy Hollow up a ladder in Thornwood Gate, with its greenhouse, and Rillbrook west of Brinecoast Meadow, with Ivo's house), field skills (Glide, Lumen, Frostbridge, Tidewalk, Nightsight), fishing, the Echo Arena, Council and faction rematches, and Nyxhal, Lumora and Aeonhart. Most of it was written by ChatGPT/Codex and left uncommitted; it was saved as-is on branch `feat/campaign-to-credits`, which now holds all current work. `dev` is behind it.

294 automated tests pass, including a scripted route through all 80 main battles and an opening-balance gate (`tests/test_balance.gd`).

Still open: a full Android playthrough, balance past the first Sigil, remaining postgame activities, and release work (see §7).

## 2. Tools (all inside the project folder; `tools/` is gitignored)

| Tool | Path |
|---|---|
| Godot 4.6.3 | `tools/godot/Godot_v4.6.3-stable_linux.x86_64` |
| JDK 17 | `tools/jdk` |
| Android SDK | `tools/android-sdk` (platform-tools, build-tools 35/36, platforms 35/36) |
| adb | `tools/android-sdk/platform-tools/adb` (the phone is authorized) |
| Export templates | `~/.local/share/godot/export_templates/4.6.3.stable/` |
| Debug keystore | `~/.local/share/godot/keystores/debug.keystore` (password `android`) |
| Blender 5.3 | flatpak `org.blender.Blender` (used only by the old pixel-art scripts in `art/blender/`) |

Paths contain a space ("Game Development"): always quote them.

## 3. Commands (run from the project root)

```bash
G="tools/godot/Godot_v4.6.3-stable_linux.x86_64"

# one-time after a fresh clone (builds .godot/ class cache)
"$G" --headless --path game --import

# tests: last line must be "TESTS: <n> passed, 0 failed"; exit code 0 only when all pass
"$G" --headless --path game -s tests/run_tests.gd

# run the game (desktop)
"$G" --path game
# battle screen on its own
"$G" --path game res://scenes/debug/battle_demo.tscn -- wild

# import new ChatGPT art from art/source/ into game/assets/ (pass the art/ folder)
"$G" --headless --path game -s tools/import_art.gd -- "$PWD/art"

# desktop build -> build/linux/Wildkin.x86_64
"$G" --headless --path game --export-debug "Linux"

# Android build -> build/android/Wildkin.apk, then install on the phone
"$G" --headless --path game --export-debug "Android"
tools/android-sdk/platform-tools/adb install -r build/android/Wildkin.apk
```

**Android export gotcha:** Godot reads the SDK and JDK paths from `~/.config/godot/editor_settings-4.6.tres` (`export/android/android_sdk_path`, `export/android/java_sdk_path`). They must point at `<project>/tools/android-sdk` and `<project>/tools/jdk`. Any Godot process that was already running when you edit the file will write the old values back when it exits. So set the paths again right before exporting, while no other Godot process is running. A "configuration errors" message from the export means this happened.

The package id is `com.dele.wildkin`. The build is arm64 only, uses no Gradle build, and uses ETC2/ASTC textures.

## 4. Architecture and file map

```
docs/                      design doc, art prompts
art/source/<folder>/*.png  raw ChatGPT images (gitignored; the user keeps them)
art/prompts/               build_art_prompts.py -> docs/ART_PROMPTS.md
art/blender/               old Blender pixel-sprite pipeline (not used by the game now)
game/                      Godot project root (project.godot)
  data/                    JSON game data (source of truth at runtime)
    build/build_data.py    GENERATES types/moves/traits/species/items.json from kin_roster.csv — edit this, not the JSON
    kin_roster.csv         the 100 kin: number, name, element, evolution line, rarity, habitat
    maps/<map_id>.json     painted-map data (see below)
  assets/                  processed art (committed): kin/front|back/NNN_species.png, battle_bg/, areas/, portraits/, items/, ui/
  scripts/core/            pure logic, no scenes; all randomness through rng.gd (seeded)
    data.gd (static GameData loader, also the "Data" autoload), type_chart, stats (temperaments, stat formulas),
    kin (one creature + to_dict/from_dict), battler (in-battle temp state), battle_math, bonding, progression (XP/levels/learn/evolve),
    ai (tiers 0-2), battle_engine (start(), submit_action() -> list of event dicts), party (6 + box 20x30), bag,
    game_state (whole save), save_system (slots, atomic write, .bak, checksum), migrations, settings_store (user://settings.cfg)
  scripts/autoload/        game.gd = "Game" (current GameState, SaveSystem, settings, autosave on pause)
                           router.gd = "Router" (fades, go_to_map, start_battle overlay on CanvasLayer 20, say(), touch layer)
  scripts/overworld/       overworld.gd (map building, player movement, NPCs, exits, grass encounters, wild results),
                           story_runner.gd (data-driven story scripts and triggers), encounters.gd, badge.gd (round portrait "character")
  scripts/ui/              title, pause_menu, options_panel, dialog_box, touch_controls, battle_ui (+ kin_card, kin_sprite)
  scenes/                  title/, overworld/, battle/, debug/battle_demo (thin .tscn files, UI mostly built in code)
  tests/                   run_tests.gd (custom runner, no addons), test_case.gd (assert helpers), test_*.gd, fixtures/
  tools/import_art.gd      art import: alpha cleanup, trim, square pad, resize (kin/portraits 512, items/ui 256, battle_bg 1280w)
build/                     export output (gitignored)
tools/                     Godot, JDK, Android SDK (gitignored)
```

**Battle backgrounds** are the painted set in `game/assets/battle_bg/painted/`, listed in `game/data/battle_backgrounds.json` with each painting's two platform spots (fractions of the image). The battle screen shifts, and if needed zooms, the painting so the player's platform always sits just above the message panel; `tests/test_battle_backgrounds.gd` checks every background in use has an entry and both kin stay on screen at phone and desktop sizes. The old glossy set was removed; `tools/import_art.gd` would bring it back from `art/source/battle_bg/bg_*.png`, so don't run its battle_bg step.

**Map JSON** (`game/data/maps/*.json`): coordinates are in pixels of the 1536×1024 source painting, and the game scales them ×1.5. The keys are:
- `image`, `scale`
- `blocked` (polygons), `grass` (polygons)
- `exits` (`{id, rect, to_map, to_entry}`), `entries` (`{id: [x, y]}`)
- `npcs` (`{id, portrait, pos, dialogue | script, requires, unless}`), `signs`, `shrine`, `triggers`
- `encounters` (`{day: [[species, min, max, weight]], night: [...]}`)

**Story scripts:** these are lists of `{"do": ...}` steps: `say`, `choice`, `set_flag`, `give_item`, `give_kin`, `heal_party`, `battle`, `cases`, `push_player`, `warp`, `move_npc` and `hide_npc`.
- Flags live in `state.story.flags` and may be bools or strings (e.g. `starter = "drizzlet"`).
- Conditions: `"flag"` is true when the flag is truthy; `"flag=value"` compares its value.

**Battle screen API:** call `setup(config)` with `player_party: Party`, `enemy_party: Party`, `kind: "wild" | "keeper"`, `ai_tier`, `background`, `bag`, `level_cap`, `is_night` and `seen_counts`. It emits `finished({result, bonded?, evolve_ready})`. Start battles through `Router.start_battle(config, callback)`.

## 5. Conventions

- **Tests:** every rules change needs a test that fails without it. Never weaken, skip or delete a test to get to green. Run the full suite before each commit.
- **Data:** change kin, moves, traits or items in `game/data/build/build_data.py`, then run `python3 game/data/build/build_data.py`. Don't hand-edit the generated JSON.
- **Randomness:** only through `Rng`, never the global `randf()`/`randi()`. Don't name a method after a global GDScript function and then call it bare (`randf`, `load`, ...). Inside a class, a bare call resolves to the global function, so write `self.load(...)`.
- **Autoload names:** use `Game`, not `GameState`, because `class_name GameState` is the save class.
- **JSON numbers:** they load as floats. Cast with `int()` where you need an integer, and compare test tables as floats.
- **Godot `.uid` files:** Godot generates them for new scripts; commit them alongside the scripts.
- **Git:** work on a feature branch off `dev` and merge into `dev` when tests are green. Commit identity: `git -c user.name="Dele" -c user.email="efunnuga-bamidele@users.noreply.github.com" commit ...`.
- **Art:** add raw PNGs to `art/source/<folder>/` with the exact names from `docs/ART_PROMPTS.md`, run the importer, and commit `game/assets/`.

## 6. Do not touch

- `.env`: it may hold the user's API key. Never print, read out, commit or upload it. It is gitignored.
- Players' saves and settings in `~/.local/share/godot/app_userdata/Wildkin/` (`saves/`, `settings.cfg`). Don't delete or edit them. Tests write only to `user://test_saves/`.
- `tools/` (the Godot, JDK and SDK installs) and the keystore.
- `art/source/`: these are the user's originals. Don't modify or delete them.
- The save format: when you change `GameState` fields, add a migration in `migrations.gd`, bump `CURRENT_VERSION`, and add a fixture test. Old saves must keep loading.

## 7. Next tasks, in priority order

1. **Android playthrough of the opening** (new game to the Grove Sigil) by touch, then of later chapters. Start the app with `adb shell monkey -p com.dele.wildkin -c android.intent.category.LAUNCHER 1`; drive the stick with `adb shell "input motionevent DOWN 220 998; input motionevent MOVE <x> <y>; sleep <s>; input motionevent UP <x> <y>"` and press A at (2546, 980). A new game overwrites the phone's autosave, so don't start one there without asking.
2. **Balance past Mossgate.** `game/tools/opening_sim.gd` models the opening; extend its route to later chapters and add gates to `tests/test_balance.gd`. Print a report with `"$G" --headless --path game -s tools/balance_sim.gd -- 80 2 smart`. `game/tools/curve_sim.gd` now records every required battle's enemy levels against the level cap (print it with `"$G" --headless --path game -s tools/curve_report.gd`), and `tests/test_curve.gd` gates it: no required kin above the cap, and each Warden stronger than the last. `game/tools/campaign_sim.gd` plays every required battle in the battle engine (print with `"$G" --headless --path game -s tools/campaign_report.gd -- 10 4`). Its player never uses items and trains only a little, so absolute win rates are low; read it for relative spikes. A 40-run pass flagged Marisol (Cindrel won 20%), Dex and Ashlow, so Marisol and Dex each lost a level on two kin and Ashlow went from six kin to five; the same pass then gave Marisol 44% for Cindrel and Ashlow about 50% for everyone. Ten seeds are too noisy to tune on; use 40 or more before changing teams.
3. **Remaining postgame content** listed as open in `docs/BUILD_PHASES.md` (Wardstone trio hunts and the like). Side content is in: 30 side quests (`game/data/quests.json`, shown in the Journal), the Voltara Arcade (`scripts/core/arcade.gd`, `scripts/ui/arcade_screen.gd`), Kin Contests (`scripts/core/contest.gd`), a daily visitor in Brookhollow and Juno's weekly postgame rematch. Postgame also has the Circle at Summit Sanctum (four battles, no healing, weekly, +5 levels per clear up to 90), wild kin +15 levels after the credits, and the Gleaming Lens from Orla in Voltara.
4. **Art direction question:** `docs/CAMPAIGN.md` asks for 240×160 pixel art, but the game uses painted maps. Confirm with Dele before any pixel work.
5. **Release:** a release keystore, a signed release APK, and save checks from older builds.

## 8. Known issues

- Some AI-generated cutouts have a faint halo or square edge.
- The town's dirt path seems to cross the stream at about (440–520, 380–440) in source pixels, but it is blocked. Decide whether it should be walkable.
- Godot prints an "ObjectDB instances leaked at exit" warning after the test run. It is harmless.
