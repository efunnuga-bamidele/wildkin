# Wildkin art delivery for Claude

The requested replacement art is saved under `game/assets/`. Galewatch now uses its painted map, with collision polygons aligned to the new buildings and cliff, and Lio and Lumi use their own runtime walking art. Rowan uses her runtime walking art in Saltreach.

| Asset | Size | Use |
| --- | --- | --- |
| `areas/saltreach_town.png` | 1536 × 1024 | Saltreach harbour town background; replaces the Willowmere trail placeholder |
| `areas/cinderpeak_town.png` | 1536 × 1024 | Cinderpeak mining town background; replaces the Willowmere trail placeholder |
| `portraits/rowan.png` | 512 × 512 | Rowan Ashby dialogue portrait |
| `animation/rowan_turnaround.png` | 1774 × 887 | Rowan front, right profile, back reference |
| `animation/rowan_walk.png` | 1448 × 1086 | Rowan 4 columns × 4 rows: down, up, left, right |
| `portraits/tamsin.png` | 512 × 512 | Foreman Tamsin Cole |
| `portraits/odo.png` | 512 × 512 | Old miner Odo |
| `portraits/smith_lad.png` | 512 × 512 | Smith's apprentice |
| `portraits/wynn.png` | 512 × 512 | Mossgate gardener Wynn |
| `areas/galewatch_town.png` | 1536 × 1024 | Galewatch courier town background; replaces the Willowmere trail placeholder |
| `portraits/lio.png` | 512 × 512 | Lio courier dialogue portrait |
| `portraits/lumi.png` | 512 × 512 | Lumi courier dialogue portrait |
| `animation/lio_turnaround.png` | 1774 × 887 | Lio front, right profile, back reference |
| `animation/lumi_turnaround.png` | 1774 × 887 | Lumi front, right profile, back reference |
| `animation/lio_walk.png` | 1448 × 1086 | Lio 4 columns × 4 rows: down, up, left, right |
| `animation/lumi_walk.png` | 1448 × 1086 | Lumi 4 columns × 4 rows: down, up, left, right |

The source sheets retain the requested white background and four-direction rows. `game/tools/prepare_white_sheet_art.gd` creates transparent `*_runtime_*.png` companions in the three-row order expected by the current overworld renderer. Regenerate these after changing the source sheets. The Galewatch map and runtime characters are wired; other town placement and visual collision checks can continue in game. Portraits have a cream background. Images were generated with the built-in image tool, then resized to exact deliverable dimensions without stretching the figures. Tamsin and Wynn were revised to make their faces and outfits distinct from Rhea.
