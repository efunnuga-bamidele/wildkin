# Wildkin — project state

_Last updated: 10 Dec 2026, 21:30 (London). Keep this file current when you finish a piece of work._

## Status
- Branch: `feat/campaign-to-credits` has all current work (`dev` is behind). Tests: **251 passed, 0 failed**.
- The phone (POCO X7, Android 16) has the debug APK built from this branch at 21:27 on 10 Dec.
- Progress log: `docs/BUILD_PHASES.md`. Chapter plan and battle budget: `docs/CAMPAIGN.md`. Next tasks: `HANDOVER.md` §7.

## Recent work (10 Dec, Claude)
- Saved ChatGPT's uncommitted campaign work to `feat/campaign-to-credits`.
- Phone playtest of the start: title, new game, home, parent and town all work. Fixed two snags: the new-game start sat beside the Workroom exit, and walking straight down beside the door canopy didn't leave the house.
- Opening balance: built `game/tools/opening_sim.gd`, which plays the real story to the Grove Sigil in the battle engine. Juno now uses a level-4 counter-starter with beginner AI, and Oren's Petalpip and Mossmantle are levels 11 and 12. `tests/test_balance.gd` gates the results.

## Decisions log
- Godot 4.6 + GDScript. Painted art made by Dele in ChatGPT; Claude doesn't use the image API.
- 100 kin, 10 elements, single-element kin only.
- Soft level cap: XP stops at the cap level. Flee: the current attempt counts toward the bonus.
- Juno's first battle is recoverable on a loss, so it targets roughly a coin flip, not a sure win.
