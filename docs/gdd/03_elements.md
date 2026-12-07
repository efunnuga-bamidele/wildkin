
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
