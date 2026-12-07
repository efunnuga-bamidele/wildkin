# Wildkin — handover notes

For whoever picks up the build next (another AI assistant or a person). Read this first, then `PROJECT_STATE.md` for the live status.

Wildkin is an **original** creature-collecting RPG: explore, bond with ("catch") wild kin, turn-based battles, team building. It targets the Linux desktop and Android. Everything must stay original: no names, creatures, art, music, maps or look from any existing franchise.

- Full design: `docs/GAME_DESIGN.md` (story, 8 regions, 100 kin, formulas, saving).
- Art prompts: `docs/ART_PROMPTS.md`.
- `docs/DESIGN.md` is the old MVP spec, kept for reference only.

## 1. Where things stand (7 Dec 2026)

**Branch `dev`** is the integration branch and has everything. `main` is older. There is no git remote; nothing is pushed.

92 automated tests pass.

Playable now, on desktop and on the Android phone:
- **Title screen:** new game (name and one of 3 looks), continue, load, options.
- **Maps:** the home, Brookhollow town, and Fernway Path parts 1 and 2. These are painted maps with collision.
- **Prologue story:**
  - the parent's intro
  - Elder Maren offers 3 starters (Cindrel, Drizzlet, Sproutle)
  - the rival Juno takes the counter-starter
  - Juno battles you on Fernway Path
  - a Quiet Order scout appears
- **Wild encounters:** tall grass on the Fernway maps triggers wild battles.
- **Battles:**
  - full battle engine: 10 elements, statuses, AI tiers 0–2
  - bonding with charm shakes, XP, level-up and learning moves
- **Results:** bonded kin join the party, or go to the Kin Box when the party is full. Losing sends you home healed, minus 10% of your coins.
- **Pause menu:** party, bag, save to slots 1–3, options.
- **Saving:** 3 slots plus an autosave, atomic writes with a `.bak` backup, checksums and version migrations. Autosave runs on map change and when Android pauses the app.
- **Touch controls:** joystick, A and B buttons, and a menu button.

**Art:** 262 of 305 ChatGPT images are made. 43 creature images are missing (12 front, 31 back). Missing kin draw as a placeholder silhouette tinted with their element colour, and swap to the real art automatically once it's imported.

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

1. **Phone playtest of the prologue:** new game, then the parent, Maren's starter, Juno's battle, the scout, and a wild battle with bonding. Fix whatever breaks. Check the touch controls at the phone's aspect ratio (2712×1220).
2. **Art:** when the ChatGPT limit resets (8 Dec, 8:24 PM London), import the 43 missing creature images and commit. A faint square halo shows behind some cutouts (e.g. Pipwind's wings), so tighten the edge cleanup in `import_art.gd`.
3. **Prologue tests:** add a scripted test of the full run (new game → Maren → Drizzlet → Juno gets Sproutle → the Fernway trigger builds Juno's keeper battle → flags, coins and items after a win). Also test that the town exit is blocked until you have a starter. Use the auto mode in `test_story.gd` `_overworld()`.
4. **Missing pieces of shipped screens:**
   - The Kin Atlas screen (the `got_atlas` flag already exists).
   - Party management: reorder, view a summary, use items outside battle.
   - The Kin Box UI at the Hearth Shrine.
   - Evolution: a scene with the option to cancel. The engine already reports `evolve_ready`.
   - The learn-move prompt outside battle.
   - Read the `battle_animations` setting in `battle_ui`.
5. **Audio:** set up audio buses (Music, SFX) so the volume sliders work. Then add CC0 or original music and sound effects, logged in `docs/ASSET_LOG.md`.
6. **Walking sprites:** players and NPCs are round portrait badges for now. Proper 4-direction walk sprites would be a big visual upgrade.
7. **Region 1 (GDD §5.1):** Willowmere Trail, Mossgate town, Thornwood Maze (sap-channel puzzle, boss Ferris), and Warden Oren for the Verdant Sigil and Vineclear. The `mossgate_*`, `willowmere_*` and `thornwood_*` images are in `art/source/areas` (only `willowmere_trail_2` and `mossgate_greenhouse` so far; the others still need generating).
8. **Systems not built yet:** trait effects (data only so far), training points, AI tiers 3–4, shops (the Trade Post), Hearth Shrine relearning moves, the day/night visual tint, and weather in the overworld.
9. **Release:** a release keystore and signed release APK, plus a Windows export if wanted.

## 8. Known issues

- Volume sliders don't change anything yet, because there are no audio buses.
- Some AI-generated cutouts have a faint halo or square edge.
- The town's dirt path seems to cross the stream at about (440–520, 380–440) in source pixels, but it is blocked. Decide whether it should be walkable.
- Godot prints an "ObjectDB instances leaked at exit" warning after the test run. It is harmless.
