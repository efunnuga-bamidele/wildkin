# Wildkin character art and movement handover

The working tree contains the art, animation and collision changes on `feat/grounded-walk-and-map-solids`. Claude Code's design commit is already on this branch. The following changes are ready to review in the working tree.

## Ready

- **Rhea**, a Brookhollow gardener, and **Tavi**, a bridgekeeper, have original dialogue portraits, front/profile/rear idle poses, and 12-frame walking sheets. Godot assets are `game/assets/portraits/{rhea,tavi}.png` and `game/assets/animation/{rhea,tavi}_{turnaround,walk}.png`. Source PNGs are under `art/source/`. Neither NPC has been placed in a map. [Asset preview](build/art/Wildkin-Rhea-and-Tavi.png)
- Playable humans use the portrait-matched directional frames. The projected mesh stretched faces and clothing during movement, so the rig is available through the debug **3D avatar preview** while gameplay uses the clean frames. Walking now advances with actual travel, with slower cadence, separate running stride, and brief acceleration and braking.
- Collision footprints were refined in Brookhollow and Fernway. Both bridge decks are open and both sets of rails are solid. Brookhollow also uses foreground cutouts for the near bridge rail and selected tall objects so they can cover the character correctly. Scripted pushes use collision sweeps. [Bridge preview](build/art/Wildkin-Bridge-Check.png)
- All **305** source PNGs from the original art brief are present. Godot has all **200** front and back kin sprites. The new NPC assets are additional.

## Verification and pickup

- **103 tests passed.** Both bridge crossings, solid rails, collision-aware pushes, and animation cadence have regression checks. The Android and Linux debug builds were exported locally. The phone still has the previous build.
- To retest from the repo root, run `tools/godot/Godot_v4.6.3-stable_linux.x86_64 --headless --path game -s tests/run_tests.gd`.
- For the next gameplay pass, place Rhea and Tavi on confirmed walkable ground when their dialogue and interactions are ready. Tavi can introduce an optional Keeper battle, and Rhea can give an early Hush clue. The Wardens, Lantern Council, rival organisations, legends, and mysteries are covered by the design commit.
- A production 3D replacement needs individually modelled silhouettes and authored foot-contact poses. Check front, side, and rear views in gameplay before making a new rig the default.
