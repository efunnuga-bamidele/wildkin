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
