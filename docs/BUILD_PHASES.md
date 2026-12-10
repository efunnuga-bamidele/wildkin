# Wildkin build phases

[Campaign outline and battle budget](CAMPAIGN.md)

The release target is 72 main-path battles plus 406 optional authored battles through the credits. Repeatable encounters and postgame are tracked separately. Every phase ends with something playable on Android.

| Phase | Build | Completion check |
| --- | --- | --- |
| 1. Opening chapter and pixel art benchmark | Finish the story script from Home through Mossgate and connect it to Rowan in Saltreach. Build one original GBA-scale playable scene with a tilemap, player and NPC sprites, a kin battle sprite, and a battle backdrop. Set the palette, sprite sizes, camera framing, walk timing, and touch targets. | New game through the Grove Sigil works. The pixel art benchmark runs on Android and reads clearly in motion. Chapter target: 8 required and 38 optional. |
| 2. Gameplay and asset production | Turn the first scene's asset conventions into reusable town, route, indoor and arena kits. Build reusable NPC schedules and event triggers where the story calls for them. Finish bonding, party swaps, defeated-kin recovery, evolution, inventory, shops, journal, Atlas, save and menus. Author grass, water, foliage and weather loops with short animation cycles. | A fresh save can battle, bond, train, evolve, use items, record a quest and reload on Android. Every pixel sheet imports cleanly and map exits have matching entries. |
| 3. Coast, mountain and ridge | Script and build Saltreach, Cinderpeak and Galewatch, along with their connecting routes, interiors, Warden Halls and mysteries. Draw their NPCs, kin, tiles and battle scenes. | The player can earn Sigils 2–4 in order. Chapters 2–4 target 22 required and 134 optional fights. |
| 4. Auction, winter and foundry | Build Voltara, Rimefall and Ironhold. Add faction hideouts, regional encounters, NPC reactions, quests, Warden Halls and the local animation and audio sets. | Sigils 5–7 and all three faction arcs can be completed. Chapters 5–7 target 24 required and 148 optional fights. |
| 5. Finale and Council | Build Hollowmoor, Stillheart Citadel and Summit Sanctum. Finish the eighth Sigil, Ashlow, Nyxhal, the five Council bouts and the ending. Complete their sprites, arenas, event animations and music. | Fresh game to credits on Android. Chapters 8–9 target 18 required and 86 optional fights. Audit the campaign totals and make sure optional bouts can be skipped. |
| 6. Postgame and release | Build legendary hunts, rematches and remaining side activities. Finish audio and settings, balance teams, check saves from older builds and test collision, touch input, performance and progression on device. | Play through from a clean install and from a migrated save. The credits, postgame unlocks, saves and optional content behave as scripted. |

## Work order inside each chapter

1. Write scenes, dialogue, event conditions, required and optional fights, rewards and failure outcomes.
2. Block out routes and interiors. Test spawn points, walking, collision, entrances and exits before detailing the map.
3. Draw tiles, NPC and player poses, kin sprites, portraits, items, props and backgrounds. Review them at gameplay size and keep the source sheets for revisions.
4. Wire wild encounters, trainers, quests, story flags, music and environment animation into the actual map.
5. Play through with a new save and an existing save. Check the battle count, rewards, route transitions and touch controls before expanding to the next chapter.

The opening chapter's route is authored through Oren's Grove Sigil and Rowan's Saltreach investigation. Iris has a pixel walk sheet and a greenhouse practice battle. The Brookhollow Workroom uses full-resolution painted artwork aligned with the original town and character art. A readable notebook adds a persistent field note to the Journal. The Fernway Snare leads to Acolyte Sela and a report the player can bring to Wynn and Oren. The pixel art battle benchmark and full opening touch playtest remain verification items.

Nell offers an optional practice fight by the Fernway bridge. The Adventure menu tracks the next story destination from the player's progress.

Saltreach now leads into Cinderpeak. Marisol gives directions after the Tide Sigil, and Bram offers an optional battle after Rowan’s investigation. Recovering his manifest adds a Journal lead that Tamsin can follow.

Voltara’s first playable square is connected by tram after the Gale Sigil. The depot relay restores clinic power, Dex awards the Volt Sigil, and Pip’s battle yields the Night Auction entrance lead. The auction interior is playable with three battles, an optional ledger deduction, and a story hook toward Rimefall.

## Environment animation coverage

The opening maps use painted foliage sway, windborne particles, and grass that bends near the player. The Workroom has dust drifting through the sunbeam. Brookhollow, Fernway, Mossgate, Saltreach, Cinderpeak, and Galewatch have local animation zones for features such as streams, sea, hearths, clouds and flowers. Brookhollow, Fernway, and Cinderpeak also have chimney or volcanic smoke. As each map opens, match effect zones to its painting and check edges against the scenery on Android.

Rimefall opens by tram after Rowan receives the auction records. The shelter decision unlocks Sigrun’s Frost Hall battle, and the Frozen Choir investigation reveals the Quiet Order’s first test site. The town art has drifting snow, swaying pines, chimney smoke and brazier flicker.

The high pass adds the winter herd encounter, Mira’s escort practice, Thorne’s truce and Rook’s optional practice. The shelters acknowledge the rescued herd, and Thorne’s foundry mark points to Ironhold. The route has drifting snow, swaying firs, a moving creek and a smoky campfire.

Ironhold is reachable by the ore road after the Vanguard truce. Kael’s bell diagnosis and Warden battle lead into the Assembly foundry, where Arlo, Quill, Unit Seven and Ansel guard a recorder holding a living kin. Its release reveals the next relay. The foundry’s evacuation and cutoff drills complete the eight Chapter 7 story bouts. Seven practice hosts offer 49 optional matches, and the released kin’s call opens the route to Hollowmoor.

Hollowmoor, Stillheart Citadel and Summit Sanctum now connect the Shade Sigil, evacuation, Wardstone restoration and Lantern Council to a homecoming in Brookhollow. Rimefall, Ironhold, Hollowmoor, the Citadel and the Sanctum have 38 additional residents and visitors with individual dialogue. The remaining authored battles, credits presentation, postgame and campaign-wide phone playthrough remain open.

Twenty-two residents now patrol short routes on foot. They pause for nearby players and use the map’s physics collisions. The later maps have solid gateposts, rails and machinery with walkable approaches. Smoke now rises from emitters indoors and outdoors with varying drift, spread and fade.

Brookhollow’s homecoming now opens the closing credits and saves the postgame unlock. Nyxhal can be bonded at the rebuilt Stillheart Wardstone. The first legendary hunt is separate from the pre-credits battle counts. Other hunts, rematches and the release audit remain open.

The opening chapter now has its eight main-path and 38 optional bouts wired into the game. Trailkeepers Nim and Perrin, Sela’s rescue, Sedge, Toma and Fern lead from Juno’s encounter to Oren’s Grove Sigil. Five practice hosts offer 35 individually authored bouts alongside Tavi, Nell and Iris. Touch verification of the entire opening and balance across all teams remain release work.

Saltreach now has seven story bouts and 44 optional matches. The harbour case leads to the headland and Captain Wren, then to Marisol after the lighthouse test. Six practice hosts share the harbour and headland. The headland adds animated surf, sky, wind, flowers, fire and smoke.

Cinderpeak now has eight story bouts and 44 optional matches. The lower mine rescue leads from Olen’s inspection through the cart lane and the brass-box relay, then the repaired safety bell opens the way to Brann’s challenge. Six practice hosts offer the optional matches. The mine adds torch and forge flicker, chimney smoke and suspended dust.

Galewatch has seven story bouts and 46 optional matches. The recovered letter opens the courier ridge, where Lio and Lumi help identify a forged dispatch. The ridge relay must be restored before Ilka’s Gale Hall challenge. The ridge has drifting clouds, moving grass, a swaying wind sock and four walking practice hosts.

Voltara now has eight story bouts and 50 optional matches. The freight-yard investigation adds the inspector, freight broker and dispatch keeper between Pip and the auction. The yard has animated lanterns, drifting steam and walking practice hosts. Existing auction progress preserves access to the hall.

Rimefall now has eight story bouts and 49 optional matches. After the Vanguard truce, four overflow-shelter bouts guide the supply cart around the ice and confirm the signal to Ironhold. The shelter basin has drifting snow, swaying firs, chimney smoke, and a lit brazier.

The finale now has 13 required bouts across Hollowmoor and Stillheart, followed by the five Council matches. Hollowmoor and Stillheart offer 56 optional bouts, and the Sanctum offers 30. The authored rosters now meet the 72 required and 406 optional targets. Full-campaign playthroughs, remaining postgame activities, and release verification remain open.

The Heartspring and Vault of Origins now host Lumora and Aeonhart after the credits. The Vault checks for a recorded bond with every other kin. The five Council seats offer stronger rematch teams with individual seven-day in-game cooldowns after wins. The Atlas gate and legendary bonding were verified with a completed fixture.

Ten regional tracking sites offer repeatable encounters with every ordinary base form, including the two starters the player did not choose. Kin summaries now let the player accept or defer eligible evolutions. Both forms count toward the Atlas. The roster audit covers all 97 ordinary entries through field encounters and evolution, with Nyxhal and Lumora supplying the last two entries required for the Vault.

The campaign route test advances one fresh journey through all eight sigils and 72 main-path battles to the credits, with no optional wins. It checks map exit destinations, resumes a saved journey mid-campaign and supplies deterministic battle victories. Android touch progression and battle balance still require a full playthrough.

Oren’s greenhouse flowerbeds and hanging vines sway independently, with dust drifting through the sunbeam. The Stillheart Wardstone has a localized turquoise pulse alongside the animated wall torches.

Continue and Load restore the saved field position when it belongs to the loaded map and falls within accessible bounds. Older saves without a map-tagged position use the map entrance. Travel and story warps continue to use their authored entrances.

After the credits, Tavi opens the Echo Arena in Voltara’s square. Its seven level-50 teams span Grove, Tide, Ember, Gale, Shade, Metal and a mixed final round. The arena supplies temporary copies of the active party and its own items. Health and move uses carry between rounds. Players can bank points between rounds or push for the seven-win bonus, then spend points at the arena prize exchange. These rounds are separate from the pre-credits battle count.

Lio hosts four faction rematches at the Battle Hall desk in Voltara’s square after the credits. Orla, Thorne, Ansel and Ashlow bring upgraded teams and award coins and a faction prize on victory. Each win starts its own seven-day in-game cooldown. The rematches leave the original story outcomes and battle counts intact.

Scripted Keeper and wild battles now enforce the same Sigil-based experience cap as field encounters. Nim offers a level-6 Pebbun once to a Keeper who arrives with a single partner. In a seeded battle-engine check with healing between bouts, all three starter parties beat Nim with Pebbun leading. The Cindrel party still lost to Perrin under that strategy, so opening balance remains open.

Perrin now leads with Fluffeather before a lower-level Glimmerfin, then gives two Salves and points the player toward the shrine and local Pipwind. Sela's Shade team remains a step up from Perrin. Wynn explains Oren's elemental weaknesses. After fixing seeded selections, an engine run with healing between fights and a level-6 Pipwind added after Perrin beat Perrin and Sela with all three starters. Cindrel also earned the Grove Sigil under that strategy, while Drizzlet and Sproutle lost to Oren.

Fernway Path 2's return trigger follows the dirt path at the southwest end of the bridge. Both routes label the connection, and the Path 2 arrival is on the same bank just north of the trigger.

The route audit checked 72 entrance points across 26 maps against the player's full collision footprint. All 18 physical exits and 36 scripted warps point to existing map entries. Travel blocks autosaving during the fade until the destination scene records its entrance, and a second travel request cannot replace the pending destination.

Fishing uses the regular wild battle and bonding systems. Tobias gives the Old Rod in Brookhollow after the starter choice. The marked Saltreach pier and Rimefall thaw pool offer stronger rods after their local Sigils. Fernway and Saltreach have Tide catches, and Rimefall has Frost catches. Casts are repeatable field encounters outside the authored battle total.

The Shared experience option applies to every battle launched from the campaign. Restoring Stillheart with all eight Sigils raises the XP cap from 58 to 70 before the Council. The credits raise it to 100. Echo Arena keeps its fixed level 50.

Chimney smoke, windborne leaves, snow, grass, and painted foliage now share the same changing wind. Smoke puffs accumulate drift from the time they rise from a chimney, so a gust bends the trail progressively. Indoor plumes and foliage use weaker airflow.

On Android, fixed-camera frames from the Rimefall shelter basin showed changes in the fir branches, falling snow and thaw pool while the cabin wall stayed pixel-identical. Short SurfaceFlinger samples for Wildkin's game surface averaged 107 presented frames per second standing and 97 while walking, with a 95th-percentile frame interval of about 16.6 ms in both samples. This verifies the 30 FPS target for those sampled conditions. Sustained play and other scenes remain part of release testing.

The Journal tracks optional wins using the existing save flags. The roster audit selected all 402 matches through their 55 map hosts and exercised the four standalone bouts with Tavi, Nell, Iris and Rook. It supplied wins, verified that revisiting each finished roster match starts no new battle, and checked a save round trip at 406 of 406.

Hearth Shrines now autosave healing and record the recovery destination. Losing a random wild encounter returns the party to the last shrine with its health restored and deducts 10% of the Keeper's coins. Six shrines have authored arrival points. An unavailable shrine falls back to Brookhollow Home. A wholly worn-out party cannot enter the battle scene or trigger wild grass encounters.

The Android recovery check used the joystick to trigger an Emberpup encounter in Fernway Path 1 and lost with a wounded Cindrel. The game returned to the previously used Hearth Shrine in Fernway Path 2, restored Cindrel to full HP, deducted 300 of 3,000 coins and autosaved the destination with the original story flags.

The Gale Sigil unlocks Glide from the Adventure page. Resting at a Hearth Shrine adds it to the save's destination list. Existing saves with a recorded shrine can Glide there after earning the Gale Sigil, and travel arrives at the shrine's authored recovery point.

The Volt Sigil unlocks Lumen when a Volt kin is in the active party. The light follows the player through Cinderpeak's lower mine and the Ironhold foundry, where the ambient light is dimmer. Party changes update the light when the field guide closes.

The Frost Sigil and a Frost partner unlock Frostbridge at Rimefall's thaw pool. The ice opens a narrow route to a supply cache, while collision still blocks the water on either side. On Android, the player froze the crossing, walked over it and collected the Starshard. The autosave recorded both the crossing and the one-time reward.

The Iron Sigil opens the Accord cabinet on the foundry's east wall. Its Old Accord Shard can evolve Runecub early from the Party summary. The existing level-30 evolution remains available, and both methods record Glyphion in the Atlas.

The Shade Sigil and a Shade partner reveal Nightsight markings in Hollowmoor after dusk. The bench near the gate lets players wait until dusk, and the markings lead to a one-time cache of Dusk Charms. The bench, walking route and reward autosave were verified together on Android.

The Tide Sigil unlocks a two-way Tidewalk crossing between Saltreach's pier and beach with a Tide or Frost partner. The player rides along a marked route over the shallows, dismounts on walkable ground and autosaves the landing. Ordinary movement still uses the shoreline collision.

Side content, 10 December: a quest log (`game/data/quests.json`) drives 30 side quests across every region, shown in the Journal with the next step for each quest in progress. Story steps `start_quest`, `complete_quest`, `take_item`, `party_check` and `visited` cover fetch, hand-in, element-showing and exploration quests. The Voltara Arcade has three tap mini-games (Kin Match, Spark Sprint, Stack the Stones) that earn tokens for charms; tokens are never bought. Kin Contests in Voltara judge Charm, Grace, Might or Wit from the kin's stats at Normal, Great and Master rank. Brookhollow has a daily visitor with a gift per real day, and Juno returns home after the credits for a weekly rematch.

Postgame, 10 December: the Circle at Summit Sanctum runs four battles back to back with no healing (Thorne, Ashlow, Juno, Champion Maren). The design named reformed captains Rusk and Wren, who have not appeared in the story yet, so the Circle uses characters the player already knows; swap them in once the captains exist. Each clear raises the Circle five levels, up to 90, and it returns weekly. After the credits wild and fished kin are 15 levels higher. Orla in Voltara gives the Gleaming Lens, which rolls the gleaming chance three times. `build_data.py` now also defines the Good and Fine Rods and the Accord Shard's evolution data, which had only existed in `items.json`.
