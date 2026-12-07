"""Build docs/ART_PROMPTS.md: the ready-to-paste ChatGPT image prompt list.

Run: python3 art/prompts/build_art_prompts.py
Kin rows come from game/data/kin_roster.csv; LOOK below adds a body description per kin.
"""
import csv
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "ART_PROMPTS.md"

# ---------------------------------------------------------------- style
STYLE = """Original game art for a cozy creature-collecting adventure called "Wildkin".
Style: soft painterly 3D chibi, like a hand-painted clay diorama. Rounded, chunky shapes,
big heads and big glossy eyes on creatures and people, short limbs, simple readable silhouettes.
Materials are matte and soft (felt, clay, velvet, smooth stone, painted wood), with gentle
subsurface glow, no hard plastic shine. Lighting is warm golden-hour key light from the upper left,
soft cool fill from the right, soft ambient occlusion and a faint warm rim light.
Colours are rich but gently desaturated, with warm highlights and cool, slightly blue shadows.
Clean edges, no outlines, no noise, no film grain. Everything is an original design that does not
resemble any character from an existing game, film or franchise. No text, no watermark, no logo,
no signature."""

ELEMENT = {
    "Ember": "Ember (fire): orange #E8642C with warm red and soft yellow accents; small flames, glowing embers, warm inner glow.",
    "Tide": "Tide (water): blue #2F8FD6 with teal and white accents; droplets, ripples, glossy wet highlights.",
    "Grove": "Grove (plants): green #4FA83D with moss, cream and blossom-pink accents; leaves, buds, vines, bark.",
    "Gale": "Gale (wind): sky blue #8CCFE6 with white and pale lilac accents; feathers, swirling wind ribbons, fluffy down.",
    "Stone": "Stone (earth): tan #A6865A with grey and amber-crystal accents; smooth pebbles, rock plates, small crystals.",
    "Shade": "Shade (night): violet #6A4B9C with deep indigo and soft lantern-yellow accents; smoky wisps, starry specks, glowing eyes.",
    "Frost": "Frost (ice): pale ice blue #A9E4F5 with white and soft lavender accents; frosted fur, clear ice crystals, snow puffs.",
    "Volt": "Volt (lightning): yellow #F2C230 with charcoal and electric-cyan accents; zigzag markings, small sparks, glowing tips.",
    "Metal": "Metal (iron): steel grey #8D97A8 with brass and copper accents; rivets, gears, brushed-metal plates (matte, not chrome).",
    "Spirit": "Spirit (light): gold-white #F7E7A8 with pearl and soft rose accents; halos, light motes, gentle radiant glow.",
}

# Body description per kin. Evolution lines share colours and signature marks.
LOOK = {
    "Cindrel": "a small round fox kit with oversized ears, cream chest, orange fur and a fluffy tail whose tip is a small soft flame",
    "Pyrovane": "a lean teenage fox, same orange fur and cream chest as Cindrel, longer legs in a running pose, tail streaming a ribbon of sparks",
    "Solarvane": "a proud adult fox standing tall, same orange and cream colouring, a glowing sunburst mane of soft flame around its neck, three flame-tipped tails",
    "Emberpup": "a chubby puppy with floppy ears, warm orange fur, glowing ember freckles on its cheeks and a wagging tail",
    "Kilnhound": "a sturdy adult hound, same orange fur and ember freckles as Emberpup, a brick-and-clay collar, warm glow in its open mouth",
    "Cinderwasp": "a round fuzzy wasp with charcoal and orange stripes, translucent amber wings and a tiny ember at its tail",
    "Flickit": "a tiny candle-flame sprite with a wax-drip body, big eyes inside a soft teardrop flame and stubby arms",
    "Lanternix": "a floating paper-lantern creature with a warm flame face inside, same flame colours as Flickit, a little handle loop on top",
    "Pyrelume": "a drifting bonfire spirit, a ring of floating logs with a large friendly flame face above them, sparks rising like notes",
    "Magmoth": "a heavy fuzzy moth with dark lava-rock wings veined with glowing orange cracks and feathery antennae",
    "Drizzlet": "a small round otter pup with blue fur, cream belly and a raindrop-shaped crest on its head",
    "Torrentusk": "a stocky young walrus-otter, same blue fur and raindrop crest as Drizzlet, two short tusks and swirling water around its paws",
    "Maelstrusk": "a large majestic sea walrus-otter, same blue and cream colouring, long curved tusks, a whirlpool swirling around its body like a cape",
    "Glimmerfin": "a little round fish with big eyes and translucent fins that sparkle with tiny star glints",
    "Coralance": "a sleek fish knight, same sparkle fins as Glimmerfin, a coral lance growing from its snout and coral armour on its back",
    "Shellby": "a small beach crab with a round teal shell decorated with shiny pebbles and one oversized claw",
    "Bastioncrab": "a huge crab whose shell is shaped like a little sea wall with towers, same teal colours as Shellby, barnacles and seaweed",
    "Puddlop": "a tiny round frog with blue skin, white belly and a little puddle splash under its feet",
    "Mirefrog": "a plump marsh frog, same blue as Puddlop with lily-pad green spots and a throat sac like a bubble",
    "Rainvoke": "a big wise frog sitting on a lily pad, same blue and green colours, a small rain cloud floating above its head",
    "Sproutle": "a round seedling creature with a bulb body, tiny feet, rosy cheeks and two leaves on its head",
    "Bramblehorn": "a deer-like young creature, same green as Sproutle, a crown of thorny vine antlers and leafy tufts on its legs",
    "Elderbramble": "a giant ancient stag-creature, same green colouring, moss-covered back with flowers and small trees, great branching vine antlers",
    "Mossback": "a small slow tortoise with a domed shell covered in moss and tiny mushrooms",
    "Mossmantle": "a large tortoise, same mossy shell as Mossback but grown into a small flower meadow with a tiny bird nest",
    "Petalpip": "a little flower bud creature with pink petals arranged like a pinwheel and a leafy body",
    "Bloomeye": "a tall flower creature, same pink as Petalpip, one large calm eye in the centre of its bloom and leaf arms",
    "Acornling": "a tiny acorn creature with a cap like a beret, stubby legs and sleepy eyes",
    "Oakhusk": "a stout acorn warrior, same colours as Acornling, thick bark armour and a determined frown",
    "Timbertitan": "a towering gentle tree-walker with an oak-acorn helmet, broad bark body and a leafy canopy on its shoulders",
    "Ventail": "a swift small swallow-like bird with pale blue feathers and long forked tail streamers",
    "Zephyrion": "a large elegant bird, same pale blue as Ventail, long sweeping wings trailing wind ribbons",
    "Fluffeather": "a perfectly round puffball chick of white and pale blue down with a tiny beak and tiny wings",
    "Skyfang": "a sharp-eyed cliff falcon, same pale blue and white as Fluffeather, a sharp crest and strong talons",
    "Breezel": "a slim weasel with pale blue fur and a skin cape between its legs like a glider",
    "Gustrider": "a larger weasel surfing on a swirl of wind, same colouring as Breezel, a long scarf-like tail",
    "Pipwind": "a small round sparrow with lilac and pale blue feathers and a musical-note-shaped crest",
    "Squallow": "a sleek swallow, same lilac and pale blue as Pipwind, dark cloud-grey wingtips",
    "Tempestral": "a storm-feathered raptor, same lilac and blue colours, dark cloud wings with a small thundercloud trailing behind",
    "Stormkite": "a flat diamond-shaped sky ray with a long ribbon tail, pale blue with cloud-white edges",
    "Pebbun": "a round rabbit made of smooth tan stones with long pebble ears and a small amber crystal on its brow",
    "Bouldrake": "a chunky young drake with rock-plated hide, same tan stones and amber brow crystal as Pebbun, curled into a half-roll",
    "Gravelgrub": "a chubby segmented grub with grey-tan pebbly segments and a happy face",
    "Quarrion": "a burrowing beetle-mole, same pebbly segments as Gravelgrub, big digging claws and a miner's lamp-like crystal",
    "Monolux": "a living standing stone with a calm face, carved glowing amber runes, small rocks orbiting it",
    "Dustmole": "a sandy-brown mole with goggle-like eye rings and big paddle paws",
    "Geodon": "a round rocky shell creature with a cracked top showing a glowing crystal heart",
    "Prismadon": "a four-legged crystal-plated beast, same rock shell as Geodon with tall prism plates casting little rainbows",
    "Cragling": "a small spiky pebble creature with clinging gecko feet",
    "Cragmaw": "a hulking rock beast with an oversized granite jaw, same spikes as Cragling",
    "Murkling": "a small shy imp of violet shadow with big yellow eyes and a mischievous smile",
    "Umbraleth": "a slender shadow creature, same violet and yellow eyes as Murkling, trailing smoky wisps like a cloak",
    "Duskfang": "a young night wolf with indigo fur, starry specks and glowing lantern-yellow eyes",
    "Gloomrat": "a scrappy violet rat with a button stuck on its ear and a little bag of buttons",
    "Nightgnaw": "a larger rat-thief, same violet as Gloomrat, big front teeth and a mask-like marking",
    "Wispurr": "a small cat made of soft violet smoke with glowing eyes and a curling smoke tail",
    "Hexcat": "a slim cat, same smoky violet as Wispurr, its tail tip drawing a glowing sign in the air",
    "Nocturrine": "a graceful large cat, same violet colouring, a flowing mane of moonlight and a crescent moon mark on its brow",
    "Veilmoth": "a soft violet moth with sleepy eyes and wings dusted with shimmering sleep powder",
    "Nyxhal": "a majestic legendary guardian, a large serene night creature with a long flowing body like a moonlit fox-dragon, deep indigo and violet with starry patterns and a crescent halo, eyes closed peacefully",
    "Snowlet": "a round snowball kit with tiny ears, white fur and a twig-like tail",
    "Rimehorn": "a young snow deer, same white fur as Snowlet, a single clear ice horn",
    "Glaciarch": "a great ice elk, same white colouring, huge antlers of clear blue ice and a frosted mane",
    "Frostpaw": "a small pale blue bear cub with frosty fur tips, sitting on an ice patch",
    "Hailbear": "a large polar bear, same pale blue fur as Frostpaw, ice plates on its shoulders",
    "Chillfin": "a round penguin-like swimmer with pale blue and white feathers and tiny flipper fins",
    "Floebeak": "a tall penguin-like seabird, same colouring as Chillfin, a large ice-breaker beak",
    "Flurrina": "a small dancing fairy made of snowflakes with a snowflake skirt and ice wings",
    "Crystoad": "a chubby toad with pale lavender skin and clear frost crystals on its back",
    "Rimewisp": "a ghostly floating light with a pale blue flame face and icy tendrils",
    "Zaplet": "a small yellow squirrel with charcoal zigzag stripes and a lightning-bolt tail",
    "Voltail": "a larger squirrel, same yellow and charcoal as Zaplet, a huge glowing battery-like tail",
    "Thundrake": "a sky drake with yellow scales, charcoal zigzag stripes, wings crackling with small lightning",
    "Buzzbit": "a round little beetle with a yellow shell, charcoal spots and spark-tipped antennae",
    "Ampbee": "a fuzzy bee, same yellow and charcoal as Buzzbit, copper-wire wings and a glowing stinger",
    "Staticat": "a yellow cat whose fluffy fur stands on end with tiny sparks",
    "Coilworm": "a coiled worm with yellow and copper rings that hum with light",
    "Dynamoil": "a large spinning coil serpent, same yellow and copper rings as Coilworm, glowing core",
    "Lumibug": "a small firefly with a round glowing cyan-yellow tail light",
    "Flarefly": "a larger firefly, same colours as Lumibug, with multiple glowing lanterns along its tail",
    "Boltpup": "a steel-grey puppy with brass rivet spots and a wrench-shaped tail",
    "Rivethound": "an armoured guard dog, same steel and brass as Boltpup, riveted plates on back and head",
    "Tinkit": "a curious small kit with a tin shell, brass ears and a tiny screwdriver tail",
    "Gearsprout": "a creature, same tin and brass as Tinkit, with small brass gears growing from its back like leaves",
    "Mechanis": "a large friendly clockwork giant, same tin and brass colours, gears turning in its chest",
    "Ironshell": "a beetle with a thick steel shell and copper rivets",
    "Bellwick": "a bell-shaped creature with a brass bell body, small feet and a clapper tongue",
    "Carillon": "a larger creature made of several stacked brass bells, same brass as Bellwick",
    "Scrapling": "a small scavenger creature wearing a scrap-metal shell with mismatched bolts",
    "Scrapjaw": "a big grinning scrap beast, same scrap-metal colours as Scrapling, a heavy iron jaw",
    "Halolet": "a tiny winged ball of light with a small halo ring above its head",
    "Auralyn": "a graceful small winged spirit, same gold-white light as Halolet, two pairs of feathered wings",
    "Seraphion": "a radiant guardian, same gold-white light, six wings of light and a bright halo",
    "Wishwisp": "a soft glowing wisp shaped like a dandelion seed, with gentle eyes",
    "Dreamoth": "a soft pastel moth with gold-white wings and dreamy eyes",
    "Somnimoth": "a larger moth, same gold-white as Dreamoth, its wings showing soft watercolour dream scenes",
    "Runecub": "a bear cub covered in glowing gold runes",
    "Glyphion": "a wise adult bear, same glowing gold runes as Runecub, a mantle of stone tablets",
    "Lumora": "a majestic legendary guardian, a large serene light creature like a sunlit winged lion-deer, gold-white with soft rose light, a radiant halo and long flowing tail",
    "Aeonhart": "a mythical ancient creature, a gentle stag-like being made of soft golden light with constellations in its body and a crown of light",
}

# ---------------------------------------------------------------- places
BATTLE_BG = [
    ("bg_grass_day", "a sunny meadow with soft rolling hills, tall grass and wildflowers"),
    ("bg_grass_night", "the same kind of meadow at night under a starry sky with fireflies"),
    ("bg_forest", "a mossy forest clearing with huge trees, ferns and beams of sunlight"),
    ("bg_beach", "a sandy beach with gentle waves, sea cliffs and seashells"),
    ("bg_sea", "open sea with gentle waves and a distant lighthouse"),
    ("bg_volcano", "volcanic switchbacks with dark rock, steam vents and a glowing orange sky"),
    ("bg_mine", "an underground mine with wooden supports, rails and glowing crystals"),
    ("bg_cliffs", "windy sky cliffs with rope bridges, kites and drifting clouds"),
    ("bg_city", "a city street with warm lamp posts, a tram line and power pylons"),
    ("bg_marsh", "a marsh with power pylons, reeds and still water at dusk"),
    ("bg_snow", "a snowfield with pine trees and soft falling snow"),
    ("bg_icecave", "an ice cave with blue glowing ice walls and icicles"),
    ("bg_canyon", "a rocky canyon with gear bridges, rails and lifts"),
    ("bg_moor", "a foggy moor at dusk with standing stones and lantern posts"),
    ("bg_ruins", "ancient moss-covered stone ruins with glowing runes"),
    ("bg_citadel", "a grand quiet citadel hall with tall pillars and violet light"),
    ("bg_heartspring", "a glowing sacred spring in a cave of warm golden light"),
]

ARENAS = [
    ("arena_oren", "Warden Oren's greenhouse arena in Mossgate: glass roof, giant plants, vines"),
    ("arena_marisol", "Warden Marisol's harbour arena in Saltreach: a wooden pier platform over the sea"),
    ("arena_brann", "Warden Brann's forge arena in Cinderpeak: anvils, a glowing furnace, lava channels"),
    ("arena_ilka", "Warden Ilka's sky arena in Galewatch: a round platform on a cliff with windmills and kites"),
    ("arena_dex", "Warden Dex's power arena in Voltara: copper coils, glowing switch panels, cables"),
    ("arena_sigrun", "Warden Sigrun's frozen lake arena in Rimefall: a ring of ice under northern lights"),
    ("arena_kael", "Warden Kael's foundry arena in Ironhold: conveyor belts, giant gears, sparks"),
    ("arena_nyra", "Warden Nyra's moonlit stone circle arena in Hollowmoor"),
]

# Overworld area paintings for the first region (vertical slice). Later regions follow the same pattern.
AREAS = [
    ("brookhollow_town", "Brookhollow, a small valley village: about six cottages with round doors, a stream with a little stone bridge, a Hearth Shrine (small round temple with a warm glowing hearth), a trade post, an elder's study with a telescope, flower gardens"),
    ("brookhollow_home", "the inside of the player's cozy cottage: kitchen table, fireplace, stairs, a rug, plants"),
    ("fernway_path_1", "Fernway Path, south half: a dirt path through meadows with three patches of tall grass, a pond with lily pads, fences and a few trees"),
    ("fernway_path_2", "Fernway Path, north half: the dirt path leading into a forest edge, more tall grass, a signpost and a small hill"),
    ("willowmere_trail_1", "Willowmere Trail: a winding forest path with fallen logs, mushrooms, willow trees and tall grass"),
    ("willowmere_trail_2", "Willowmere Trail, deeper forest: stepping stones over a creek, ferns, tall grass and a hollow log tunnel"),
    ("mossgate_town", "Mossgate, a village built in and around huge trees: treehouses joined by rope walkways, lanterns, a greenhouse with a glass dome, a Hearth Shrine at the base of a tree"),
    ("thornwood_maze_1", "Thornwood Maze, entrance: a hedge maze of thorny hedges with wooden root levers and glowing sap channels"),
    ("thornwood_maze_2", "Thornwood Maze, centre: a blooming gate made of vines at the end of sap channels"),
    ("mossgate_greenhouse", "the inside of Warden Oren's greenhouse: rows of giant plants, a central round battle floor"),
]

PORTRAITS = [
    ("player_a", "the player: a young adventurer around 14, brown skin, short curly dark hair, red jacket, satchel with a charm on it, confident smile"),
    ("player_b", "the player (alternative look): a young adventurer around 14, light skin, long auburn hair in a ponytail, teal jacket, satchel, cheerful"),
    ("player_c", "the player (alternative look): a young adventurer around 14, medium-brown skin, straight black bob haircut, yellow raincoat, satchel, curious expression"),
    ("parent", "the player's parent: warm and kind adult in an apron, holding a mug, soft smile"),
    ("elder_maren", "Elder Maren: a retired creature keeper in her seventies, silver braid, round glasses, long cream robe with gold trim, wise smile"),
    ("juno", "Juno Ashby: the rival, a bold teenager with spiky orange hair, freckles, green scarf and a confident grin"),
    ("calder", "Brother Calder: a gentle tall man in a plain grey robe of the Quiet Order with a lavender sash, sincere eyes"),
    ("ashlow", "Ashlow Venn: the founder of the Quiet Order, a tired, grieving man in his fifties with ash-grey hair and a long dark violet coat, a silver pendant, sad eyes (not evil-looking)"),
    ("order_grunt", "a Quiet Order member: hooded grey robe, lavender sash, a soft cloth mask over the mouth"),
    ("captain_rusk", "Captain Rusk of the Quiet Order: a broad, bearded man in grey robes with stone-coloured shoulder plates"),
    ("captain_wren", "Captain Wren of the Quiet Order: a calm young woman with white hair, grey robes and a golden halo-like circlet"),
    ("captain_holt", "Captain Holt of the Quiet Order: a precise man with goggles on his forehead and metal gauntlets over grey robes"),
    ("warden_oren", "Warden Oren: a slow-spoken gardener in a straw hat and green overalls with soil on the knees"),
    ("warden_marisol", "Warden Marisol: a loud, generous harbour master with a captain's hat, blue coat and a big laugh"),
    ("warden_brann", "Warden Brann: a muscular miner-smith with a leather apron, soot on the face and an orange headband"),
    ("warden_ilka", "Warden Ilka: an old courier with a pale blue cloak, aviator goggles and a messenger bag"),
    ("warden_dex", "Warden Dex: a young engineer with yellow hoodie, tool belt and messy hair with a pencil behind the ear"),
    ("warden_sigrun", "Warden Sigrun: a quiet hunter-guide in a white fur-trimmed parka with a lavender scarf"),
    ("warden_kael", "Warden Kael: a gruff foundry boss with a steel-grey beard, welding mask pushed up and heavy gloves"),
    ("warden_nyra", "Warden Nyra: a storyteller with a violet shawl, long dark hair with silver beads and a lantern"),
    ("shrine_keeper", "a Hearth Shrine keeper: a cheerful person in a warm red-and-cream robe holding a small glowing bowl"),
    ("shopkeeper", "a trade post shopkeeper: a friendly round-faced person in a green apron with a pencil"),
]

ITEMS = [
    ("bond_charm", "a round red-and-cream charm like a woven amulet with a small heart knot, used to befriend creatures"),
    ("great_charm", "the same woven amulet shape in blue and silver with a star knot"),
    ("master_charm", "the same woven amulet shape in purple and gold with a crown knot, glowing faintly"),
    ("dusk_charm", "the same woven amulet shape in dark violet with a crescent moon knot"),
    ("tide_charm", "the same woven amulet shape in sea blue with a wave knot and a seashell bead"),
    ("swift_charm", "the same woven amulet shape in yellow with a lightning knot and a feather"),
    ("heart_charm", "the same woven amulet shape in rose gold with a glowing heart gem"),
    ("salve", "a small clay jar of green healing salve with a cork lid"),
    ("rich_salve", "a larger clay jar of blue healing salve with a ribbon"),
    ("full_salve", "a golden jar of glowing healing salve"),
    ("cleanse", "a small glass vial of clear sparkling water with a leaf stopper"),
    ("rouse_bell", "a small brass hand bell with a red ribbon"),
    ("revive_leaf", "a glowing golden leaf"),
    ("ether_drop", "a teardrop-shaped blue crystal"),
    ("focus_tonic", "a small purple potion bottle with a swirl"),
    ("learning_charm", "a small book-shaped pendant on a cord"),
    ("repel_incense", "a small incense stick in a clay holder with lavender smoke"),
    ("escape_rope", "a coiled rope with a brass hook"),
    ("move_scroll", "a rolled parchment scroll tied with a ribbon and a wax seal"),
    ("glowseed", "a small glowing seed"),
    ("old_accord_shard", "a fragment of ancient stone tablet with a glowing rune"),
    ("starshard", "a small glittering star-shaped crystal"),
    ("pearl", "a large shiny pearl"),
    ("old_coin", "an old bronze coin with a creature emblem"),
    ("rod", "a wooden fishing rod with a red float"),
]

SIGILS = ["Verdant (Grove, leaf)", "Tidal (Tide, wave)", "Ember (flame)", "Gale (feather and swirl)",
          "Volt (lightning bolt)", "Frost (snowflake)", "Iron (gear)", "Shade (crescent moon)"]


def kin_rows():
    with open(ROOT / "game" / "data" / "kin_roster.csv", newline="") as f:
        return list(csv.DictReader(f))


def stage_of(row, by_name):
    n, cur = 0, row
    while cur["evolves_from"]:
        n += 1
        cur = by_name[cur["evolves_from"]]
    final = not any(r["evolves_from"] == row["name"] for r in by_name.values())
    if row["rarity"] in ("legendary", "mythical"):
        return "large and majestic, about the size of a horse"
    if n == 0 and not final:
        return "small and cute, a baby first stage"
    if n == 0:
        return "medium sized, a single-stage creature"
    if not final:
        return "medium sized, a middle evolution stage, a bit more athletic than its first stage"
    return "large and impressive, a final evolution stage"


def block(text):
    return "```text\n" + text.strip() + "\n```\n"


def main():
    rows = kin_rows()
    by_name = {r["name"]: r for r in rows}
    missing = [r["name"] for r in rows if r["name"] not in LOOK]
    assert not missing, f"no LOOK for {missing}"

    L = []
    w = L.append
    w("# Wildkin — ChatGPT image prompt list\n")
    w("Every image the game needs from ChatGPT, as ready-to-paste prompts, grouped into batches. "
      "Generated by `art/prompts/build_art_prompts.py` from the kin roster.\n")
    w("## How to use this\n")
    w("1. Start a **new ChatGPT chat for each batch**.")
    w("2. Paste the **Style guide** message below first, and wait for ChatGPT to reply. It keeps every image in the same look.")
    w("3. Paste the prompts one at a time. Download each image as PNG.")
    w("4. Save it in the **folder** with the **exact file name** given above each prompt (all folders are inside your `Game Development` folder).")
    w("5. If an image isn't right, reply in the same chat with what to change, for example \"same creature, but rounder and bigger eyes\".")
    w("6. Tell me when a batch is done. I trim, resize and import the images into the game, and check them in the game screens.\n")
    w("**Order:** do Batch 1 first and send it to me. It fixes the look for everything else, so we "
      "can adjust the style guide before you make 200+ images. After that, the batches can be done in any order, "
      "but Batches 2 to 5 cover most of what the first playable region needs.\n")
    w("**Transparent backgrounds:** creatures, portraits, icons and badges must have a transparent background. "
      "If ChatGPT gives a background anyway, ask for \"a plain flat white background\" instead and I will remove it.\n")
    w("**Sizes:** ChatGPT offers square (1024×1024), wide (1536×1024) and tall (1024×1536). Each prompt says which. "
      "Don't resize anything yourself.\n")
    w("**Totals:** 3 style tests, 25 backgrounds, 10 overworld areas, 22 portraits, 200 creature images "
      "(front and back), 25 items, 18 icons and badges, 2 title images = **305 images**.\n")

    w("## Folder layout\n")
    w("```text\nGame Development/art/source/\n"
      "  style/        Batch 1 style tests\n"
      "  battle_bg/    battle backgrounds and Warden arenas\n"
      "  areas/        overworld area paintings\n"
      "  portraits/    character portraits for dialogue\n"
      "  kin/front/    creatures facing the camera (opponent view)\n"
      "  kin/back/     creatures seen from behind (your side in battle)\n"
      "  items/        item icons\n"
      "  ui/           element icons, Sigil badges, title screen\n```\n")

    w("## Style guide (paste this first in every new chat)\n")
    w(block("For this whole chat you are making art for my original video game. Follow this style guide for every image:\n\n"
            + STYLE + "\n\nReply \"Ready\" and wait for my first image request."))
    w("### Element colours (already built into each creature prompt)\n")
    for v in ELEMENT.values():
        w(f"- {v}")
    w("")

    def item(folder, fname, size, transp, prompt):
        w(f"**`art/source/{folder}/{fname}.png`** · {size} · {'transparent' if transp else 'full background'}\n")
        w(block(prompt))

    # Batch 1
    w("---\n\n## Batch 1 — Style tests (3 images, do first)\n")
    item("style", "style_starters", "wide 1536×1024", False,
         "A wide group shot of three original creatures sitting together on a grassy hill at golden hour: "
         f"on the left, {LOOK['Cindrel']}; in the middle, {LOOK['Sproutle']}; on the right, {LOOK['Drizzlet']}. "
         "Each is small and cute, with big glossy eyes, facing the camera at a three-quarter angle. Soft painterly 3D chibi style.")
    item("style", "style_town", "wide 1536×1024", False,
         "A top-down three-quarter view (camera looking down at about 45 degrees, like a cozy role-playing game) of "
         + AREAS[0][1] + ". A small child adventurer in a red jacket stands on the path with a small orange fox kit beside them. "
         "Clear walkable dirt paths. Warm afternoon light.")
    item("style", "style_battle", "wide 1536×1024", False,
         "A creature battle scene in a sunny meadow, seen from slightly behind and above one creature. In the front left, seen from behind, "
         f"{LOOK['Cindrel']}. Facing it on the right, further back, {LOOK['Pebbun']}. Both stand on soft round grassy patches. "
         "Leave the bottom fifth of the image calm and simple, because a text box will cover it.")

    # Batch 2 backgrounds
    w("---\n\n## Batch 2 — Battle backgrounds (25 images)\n")
    w("Battle backgrounds have no creatures and no people. Each has two soft round ground patches: a large one in the lower left foreground "
      "(where the player's creature stands, seen from behind) and a smaller one upper right in the middle distance (the opponent's).\n")
    for fname, desc in BATTLE_BG + ARENAS:
        item("battle_bg", fname, "wide 1536×1024", False,
             f"A battle background for a creature game: {desc}. No creatures, no people. A large soft round ground patch in the lower-left "
             "foreground and a smaller one in the upper-right middle distance, both lit by warm light. Gentle depth of field on the far "
             "background. Keep the bottom fifth calm and simple for a text box.")

    # Batch 3 areas
    w("---\n\n## Batch 3 — Overworld areas, first region (10 images)\n")
    w("These are the maps you walk around on. All use the same camera: top-down three-quarter view, looking down at about 45 degrees. "
      "No people or creatures in them (I add the walking characters). I add the invisible walls and doors myself. "
      "Later regions get their own batch once this one works in game.\n")
    for fname, desc in AREAS:
        item("areas", fname, "wide 1536×1024", False,
             f"A game map in top-down three-quarter view (camera looking down at about 45 degrees, like a cozy role-playing game) of {desc}. "
             "No people and no creatures. Clear, wide walkable paths, the same scale for buildings and trees as a cozy village game, "
             "objects drawn so the player can tell what they can walk behind.")

    # Batch 4 portraits
    w("---\n\n## Batch 4 — Character portraits (22 images)\n")
    w("Portraits are shown next to dialogue. Head and shoulders, facing slightly to the right, same framing for everyone.\n")
    for fname, desc in PORTRAITS:
        item("portraits", fname, "square 1024×1024", True,
             f"A head-and-shoulders character portrait, chibi proportions, facing slightly to the right, of {desc}. "
             "Transparent background. Same framing as a dialogue portrait in a cozy role-playing game.")

    # Kin batches
    w("---\n\n## Batches 5 to 8 — The 100 kin (200 images)\n")
    w("For every creature make the **front** image first, then the **back** image in the same chat right after it, so the colours match. "
      "Evolution families are in order, so keep each family in the same chat.\n")
    for b in range(4):
        chunk = rows[b * 25:(b + 1) * 25]
        w(f"### Batch {5 + b} — kin #{chunk[0]['no']} to #{chunk[-1]['no']}\n")
        for r in chunk:
            name, el = r["name"], r["element"]
            size = stage_of(r, by_name)
            fam = f" It is the evolved form of {r['evolves_from']} (keep the same colours and markings)." if r["evolves_from"] else ""
            no = int(r["no"])
            w(f"#### #{no:03d} {name} ({el})\n")
            item("kin/front", f"{no:03d}_{name.lower()}", "square 1024×1024", True,
                 f"An original creature called {name}: {LOOK[name]}. It is {size}.{fam} Element: {ELEMENT[el]} "
                 f"Personality: {r['description']} Full body, three-quarter front view facing the camera and slightly to the left, "
                 "standing in a lively idle pose, whole creature visible with a little space around it. Transparent background.")
            item("kin/back", f"{no:03d}_{name.lower()}", "square 1024×1024", True,
                 f"The same creature, {name}, from the previous image, now seen from behind: three-quarter back view, looking away from "
                 "the camera toward the upper right, as if facing an opponent. Same colours, markings, size and style. Full body visible. "
                 "Transparent background.")

    # Items and UI
    w("---\n\n## Batch 9 — Items (25 images)\n")
    for fname, desc in ITEMS:
        item("items", fname, "square 1024×1024", True,
             f"A single game item icon: {desc}. Centred, slight top-down angle, soft painterly 3D style, chunky readable shape "
             "that still reads when shrunk to 48 pixels. Transparent background.")

    w("---\n\n## Batch 10 — Element icons, Sigil badges and title (20 images)\n")
    for el, v in ELEMENT.items():
        item("ui", f"element_{el.lower()}", "square 1024×1024", True,
             f"A round game icon for the {el} element: {v} One simple bold symbol in the centre, a soft coloured disc behind it, "
             "readable at 32 pixels, each element must have a different symbol shape. Transparent background.")
    for s in SIGILS:
        key = s.split(" ")[0].lower()
        item("ui", f"sigil_{key}", "square 1024×1024", True,
             f"A badge earned in a creature game: the {s} Sigil, a small round enamel-and-metal medallion with a raised emblem, "
             "soft painterly 3D style, warm highlights. Transparent background.")
    item("ui", "title_background", "wide 1536×1024", False,
         "Title screen art for a cozy creature adventure: a wide valley at sunrise with a village, distant mountains and eight regions "
         f"hinted at on the horizon. In the foreground on a hill, a young adventurer in a red jacket with three creatures: {LOOK['Cindrel']}, "
         f"{LOOK['Sproutle']} and {LOOK['Drizzlet']}. Leave the top third clear sky for the game logo.")
    item("ui", "title_logo", "wide 1536×1024", True,
         'A game logo with the word "Wildkin" (EXACT, verbatim, no extra characters), chunky rounded friendly letters in warm cream '
         "with a soft orange-to-gold gradient and a thin dark brown edge, a small leaf and a small flame woven into the letters. "
         "Ensure the text appears once and is perfectly legible. Transparent background.")

    OUT.write_text("\n".join(L) + "\n")
    print(OUT, sum(1 for x in L if x.startswith("**`art/source")))


if __name__ == "__main__":
    main()
